import 'dart:convert';

import 'package:drift/drift.dart';

import '../domain/semver.dart';
import 'database.dart';

/// The stored facts that can be shown without another request.
typedef ReleaseProfile = ({String? verifiedTag, String? readVersion});

/// The outcome of reserving a request and the next possible attempt time.
typedef ReleaseReservation = ({bool claimed, DateTime? nextAt});

/// The local profile's release metadata and atomic daily admission.
abstract interface class ReleaseAwarenessStore {
  /// Reads the last verified tag and read notes baseline.
  Future<ReleaseProfile> read();

  /// Reserves an attempt at [now], if opted in and due.
  Future<ReleaseReservation> reserve(DateTime now);

  /// Saves [tag] only while the matching [attempt] still owns the slot.
  Future<bool> saveVerifiedTag(DateTime attempt, String tag);

  /// Advances the locally read notes version and returns the stored version.
  Future<String> markNotesRead(String version);
}

/// Keeps release state in row 2, separate from the Settings writer's row 1.
final class SqliteReleaseAwarenessStore implements ReleaseAwarenessStore {
  /// Uses the shared SQLite connection without owning its lifetime.
  SqliteReleaseAwarenessStore(this._db);

  final BlackgridDatabase _db;
  static const _day = Duration(days: 1);
  static const _consented = r'''
    EXISTS (SELECT 1 FROM preferences AS settings WHERE settings.id = 1
      AND CASE WHEN json_valid(settings.payload)
        THEN json_type(settings.payload, '$.checkForUpdates') = 'true'
        ELSE 0 END)
  ''';
  static const _attempt = r"json_extract(preferences.payload, '$.attempt')";
  static const _attemptType = r"json_type(preferences.payload, '$.attempt')";
  static const _object = "json_type(preferences.payload) = 'object'";

  Future<Map<String, Object?>> _readRow() async {
    final row = await _db
        .customSelect('SELECT payload FROM preferences WHERE id = 2')
        .getSingleOrNull();
    if (row == null) return const {};
    final decoded = jsonDecode(row.read<String>('payload'));
    if (decoded is Map<String, Object?>) return decoded;
    throw const FormatException('Invalid release profile');
  }

  @override
  Future<ReleaseProfile> read() async {
    final row = await _readRow();
    final tag = row['verifiedTag'];
    final readVersion = row['readVersion'];
    return (
      verifiedTag: tag is String && SemVer.tryParseStableTag(tag) != null
          ? tag
          : null,
      readVersion: readVersion is String && SemVer.tryParse(readVersion) != null
          ? readVersion
          : null,
    );
  }

  @override
  Future<ReleaseReservation> reserve(DateTime now) async {
    final time = now.microsecondsSinceEpoch;
    final vars = [Variable(time), Variable(time - _day.inMicroseconds)];
    final rows = await _db.customWriteReturning('''
      INSERT INTO preferences (id, payload)
        SELECT 2, json_object('attempt', ?1) WHERE $_consented
      ON CONFLICT(id) DO UPDATE SET
        payload = json_set(preferences.payload, '\$.attempt', ?1)
      WHERE $_object AND ($_attemptType IS NULL OR
        ($_attemptType = 'integer' AND $_attempt <= ?2))
      RETURNING id
      ''', variables: vars);
    if (rows.isNotEmpty) return (claimed: true, nextAt: now.add(_day));

    // Correct an implausibly future timestamp without admitting a request.
    await _db.customUpdate(
      '''
      UPDATE preferences SET payload = json_set(payload, '\$.attempt', ?1)
      WHERE id = 2 AND $_consented AND $_object AND
        $_attemptType = 'integer' AND $_attempt > ?2
      ''',
      variables: [Variable(time), Variable(time + _day.inMicroseconds)],
    );
    final pending = await _db.customSelect('''
      SELECT $_attempt AS attempt, $_attemptType AS kind
      FROM preferences WHERE id = 2 AND $_consented AND $_object
      ''').getSingleOrNull();
    if (pending == null) return (claimed: false, nextAt: null);
    if (pending.readNullable<String>('kind') != 'integer') {
      throw const FormatException('Invalid release attempt');
    }
    final next = DateTime.fromMicrosecondsSinceEpoch(
      pending.read<int>('attempt'),
      isUtc: true,
    ).add(_day);
    return (claimed: false, nextAt: next);
  }

  @override
  Future<bool> saveVerifiedTag(DateTime attempt, String tag) async =>
      await _db.customUpdate(
        '''
        UPDATE preferences SET payload = json_set(payload, '\$.verifiedTag', ?1)
        WHERE id = 2 AND $_consented AND $_attempt = ?2
        ''',
        variables: [Variable(tag), Variable(attempt.microsecondsSinceEpoch)],
      ) ==
      1;

  @override
  Future<String> markNotesRead(String version) async {
    final candidate = SemVer.parseRelease(version);
    while (true) {
      final old = (await _readRow())['readVersion'];
      if (old is String) {
        final read = SemVer.tryParse(old);
        if (read != null && read.compareTo(candidate) >= 0) return old;
      }
      if (old != null && old is! String) {
        throw const FormatException('Invalid read release version');
      }
      final written = await _db.customWriteReturning(
        '''
        INSERT INTO preferences (id, payload) VALUES (2, json_object('readVersion', ?1))
        ON CONFLICT(id) DO UPDATE SET
          payload = json_set(preferences.payload, '\$.readVersion', ?1)
        WHERE preferences.payload ->> '\$.readVersion' IS ?2
        RETURNING id
        ''',
        variables: [Variable(version), Variable(old as String?)],
      );
      if (written.isNotEmpty) return version;
    }
  }
}
