import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:targrid_progress/targrid_progress.dart';

import '../data/database.dart';
import '../data/picture_client.dart';
import '../domain/picture_kind.dart';

/// What a lease shows.
sealed class PictureView {
  const PictureView();
}

/// No cached picture is available for the current link.
final class MissingPicture extends PictureView {
  const MissingPicture();

  @override
  bool operator ==(Object other) => other is MissingPicture;

  @override
  int get hashCode => 0;
}

/// A complete picture file inside the cache folder.
final class ReadyPicture extends PictureView {
  const ReadyPicture(this.file);

  /// The stored picture, a direct child of the cache folder.
  final File file;

  @override
  bool operator ==(Object other) =>
      other is ReadyPicture && other.file.path == file.path;

  @override
  int get hashCode => file.path.hashCode;
}

/// A hold on one picture. Release it when the picture is no longer shown.
abstract interface class PictureLease implements ValueListenable<PictureView> {
  /// The catalog record ID for the held picture.
  String get pictureId;

  /// Gives the hold back. Calling it again does nothing.
  void release();
}

/// How long after a revalidation a shown icon is revalidated again.
const _revalidateAfter = Duration(days: 30);

/// How long a failed picture and link are left alone.
const _failureWait = Duration(hours: 24);

const _offlineWait = Duration(seconds: 60);

Duration Function() _startElapsedClock() {
  final stopwatch = Stopwatch()..start();
  return () => stopwatch.elapsed;
}

/// A stored `lastShownAt` older than this is refreshed on the next show.
const _touchAfter = Duration(hours: 1);

final _storedName = RegExp(r'[0-9a-f]{16}-[0-9a-f]{16}\.(webp|png|jpg)$');

PictureKey _keyOf(PictureRecord row) => (kind: row.kind, id: row.pictureId);

PictureRecord _withoutFile(PictureRecord row) => row.copyWith(
  fileName: const Value(null),
  byteSize: 0,
  etag: const Value(null),
  validatedAt: const Value(null),
);

/// Downloads shown catalog pictures and keeps them within one disk budget.
///
/// The cache owns the folder, picture records and request queue. The lease
/// methods share work by picture kind and record ID, and supply a file only
/// for the exact link held by the consumer.
class PictureCache {
  /// Creates a cache that stores pictures in [directory].
  ///
  /// [clock] defaults to [DateTime.now] and timestamps stored records.
  /// [elapsedClock] defaults to a [Stopwatch] and measures time for the shared
  /// connection pause. The cache keeps at most [budgetBytes] of recorded files
  /// and runs at most [maxConcurrent] requests at once.
  PictureCache({
    required BlackgridDatabase this._database,
    required PictureClient this._client,
    required Directory this._directory,
    DateTime Function()? clock,
    Duration Function()? elapsedClock,
    this._budgetBytes = 64 * 1024 * 1024,
    this._maxConcurrent = 4,
  }) : _clock = clock ?? DateTime.now,
       _elapsedClock = elapsedClock ?? _startElapsedClock(),
       _enabled = true;

  /// Creates a cache that always shows the generic icon and sends nothing.
  ///
  /// [open] and [dispose] do nothing.
  PictureCache.disabled()
    : _database = null,
      _client = null,
      _directory = null,
      _clock = DateTime.now,
      _elapsedClock = _noElapsedTime,
      _budgetBytes = 0,
      _maxConcurrent = 0,
      _enabled = false;

  final BlackgridDatabase? _database;
  final PictureClient? _client;
  final Directory? _directory;
  final DateTime Function() _clock;
  final Duration Function() _elapsedClock;

  static Duration _noElapsedTime() => Duration.zero;
  final int _budgetBytes;
  final int _maxConcurrent;
  final bool _enabled;

  final Map<PictureKey, PictureRecord> _rows = {};

  /// Admission results by stored file name; see [_viewFor].
  final Map<String, bool> _admitted = {};
  final Map<PictureKey, _Item> _items = {};
  final Queue<_Op> _queue = Queue();
  final List<Completer<void>> _idleWaiters = [];
  final Set<Future<void>> _fetches = {};
  Future<void> _writes = Future.value();
  int _running = 0;
  int _pendingWrites = 0;
  Duration? _offlineUntil;
  bool _opened = false;
  bool _disposed = false;

  /// Loads the index and removes stray files before any acquire is admitted.
  ///
  /// An acquire before this completes gives the generic icon and sends
  /// nothing. When the index or the folder cannot be read, this completes
  /// normally and the cache stays generic, so icons never stop start-up.
  Future<void> open() async {
    if (!_enabled || _opened || _disposed) return;
    try {
      await _load();
    } on Object catch (error) {
      debugPrint('Pictures disabled: cannot open the cache ($error)');
      _rows.clear();
      return;
    }
    if (_disposed) return;
    _opened = true;
  }

  Future<void> _load() async {
    final database = _database!;
    final directory = _directory!;
    final stored = await database.readPictures();
    await directory.create(recursive: true);
    final named = <String>{};
    for (final row in stored) {
      final name = row.fileName;
      final prefix = row.kind.filePrefix;
      final key = _keyOf(row);
      if (name != null) {
        if (!name.startsWith(prefix) ||
            _storedName.matchAsPrefix(name, prefix.length)?.end !=
                name.length) {
          _rows[key] = _withoutFile(row);
          continue;
        }
        named.add(name);
      }
      _rows[key] = row;
    }
    await for (final entity in directory.list(followLinks: false)) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.last;
      if (name.endsWith('.tmp') || !named.contains(name)) {
        await _delete(entity);
      }
    }
  }

  /// Reads a stored icon for exactly [iconLink] without a lease or cache write.
  ///
  /// A missing file, or a cache not open for use, shows the generic icon.
  PictureView peek(String itemId, String? iconLink) {
    if (!_enabled ||
        !_opened ||
        _disposed ||
        acceptedCatalogPictureLink(iconLink) == null) {
      return const MissingPicture();
    }
    final view = _viewFor(
      _rows[(kind: PictureKind.itemIcon, id: itemId)],
      iconLink!,
    );
    return switch (view) {
      ReadyPicture(:final file) when !file.existsSync() =>
        const MissingPicture(),
      _ => view,
    };
  }

  /// Holds the icon of [itemId] for [iconLink] until the lease is released.
  ///
  /// The lease shows the generic icon until a stored file exists for exactly
  /// this link. A null or unusable [iconLink], a cache that is not open, and a
  /// disposed or disabled cache all give a lease that stays generic.
  PictureLease acquire(String itemId, String? iconLink) =>
      _acquire((kind: PictureKind.itemIcon, id: itemId), iconLink);

  /// Holds the catalog portrait until its visible consumer releases it.
  PictureLease acquireTrader(CatalogTraderLevels trader) => _acquire((
    kind: PictureKind.traderPortrait,
    id: trader.id,
  ), trader.portraitLink);

  /// Holds the catalog quest picture until its visible consumer releases it.
  PictureLease acquireQuest(CatalogTask quest) => _acquire((
    kind: PictureKind.questPicture,
    id: quest.id,
  ), quest.pictureLink);

  PictureLease _acquire(PictureKey key, String? candidate) {
    if (!_enabled || !_opened || _disposed) return _InertLease(key.id);
    final link = acceptedCatalogPictureLink(candidate);
    if (link == null) return _InertLease(key.id);
    final item = _items.putIfAbsent(key, () => _Item(key));
    final lease = _Lease(this, item, link);
    item.leases.add(lease);
    item.lastLink = link;
    item.needsNewShow = false;
    _checkFile(key, link);
    _touch(key);
    _drive(item);
    return lease;
  }

  /// Cancels every request, then waits for the cancelled fetches to unwind and
  /// the queued writes to finish.
  ///
  /// Afterwards [acquire] gives the generic icon and nothing is sent. Leases
  /// still held may be released safely.
  Future<void> dispose() async {
    if (!_enabled || _disposed) return;
    _disposed = true;
    for (final item in _items.values) {
      _cancelOp(item);
    }
    _queue.clear();
    // The abort reaches the client only when each fetch has unwound, and the
    // caller closes the shared client right after this returns.
    await Future.wait(_fetches.toList());
    await _writes;
    _notifyIdle();
  }

  // ---- decisions ----

  String _currentLink(_Item item) =>
      item.leases.isEmpty ? item.lastLink : item.leases.last.link;

  bool _waiting(PictureRecord? row, String link) =>
      row != null &&
      row.failedLink == link &&
      row.failedUntil != null &&
      _clock().isBefore(row.failedUntil!);

  bool get _offline {
    final until = _offlineUntil;
    return until != null && _elapsedClock() < until;
  }

  bool _revalidationDue(PictureRecord row) {
    final validated = row.validatedAt;
    return validated == null ||
        _clock().difference(validated) >= _revalidateAfter;
  }

  /// What a holder of [link] sees for [row].
  ///
  /// Every view of a stored file goes through here: lease publishing, [peek]
  /// and the eviction rollback. A file is shown only once admitted: no
  /// longer than its kind's body limit, and with a picture header inside the
  /// decode budget (see [pictureProblem]). The result is kept per file name
  /// and dropped when the cache deletes the file. It is trusted only while
  /// the cache is the sole writer of its folder; a file replaced behind its
  /// back keeps the earlier result until the next start-up.
  PictureView _viewFor(PictureRecord? row, String link) {
    final name = row?.fileName;
    if (row == null || name == null || row.link != link) {
      return const MissingPicture();
    }
    if (!_admit(row.kind, name)) return const MissingPicture();
    return ReadyPicture(_fileFor(name));
  }

  /// Whether the stored file [name] of [kind] may be shown.
  ///
  /// A file that cannot be read now is refused without keeping the result,
  /// so a later download under the same name is checked again.
  bool _admit(PictureKind kind, String name) {
    final known = _admitted[name];
    if (known != null) return known;
    final admitted = _checkStored(_fileFor(name), kind.maxBytes);
    if (admitted != null) _admitted[name] = admitted;
    return admitted ?? false;
  }

  /// Reads at most [maxBytes] of [file] and checks it as a picture, or
  /// returns null when the file cannot be read.
  static bool? _checkStored(File file, int maxBytes) {
    try {
      final handle = file.openSync();
      try {
        final length = handle.lengthSync();
        if (length > maxBytes) return false;
        final bytes = handle.readSync(length);
        if (bytes.length != length) return null;
        return pictureProblem(bytes) == null;
      } finally {
        handle.closeSync();
      }
    } on FileSystemException {
      return null;
    }
  }

  void _publish(_Item item) {
    if (_disposed) return;
    final row = _rows[item.key];
    for (final lease in List.of(item.leases)) {
      lease._set(_viewFor(row, lease.link));
    }
  }

  /// Brings the item's work in line with its leases and stored state.
  void _drive(_Item item) {
    if (_disposed) return;
    _publish(item);
    if (item.leases.isEmpty) {
      _cancelOp(item);
      _forget(item);
      return;
    }
    final link = _currentLink(item);
    final op = item.op;
    if (op != null) {
      if (op.cancelled || op.link == link || op.settling) return;
      if (item.leases.any((l) => l.link == op.link)) return;
      _cancelOp(item);
      // A running op is still unwinding; its result drives the item again.
      if (item.op != null) return;
    }
    final row = _rows[item.key];
    if (item.needsNewShow || _waiting(row, link)) return;
    final missing = row == null || row.fileName == null || row.link != link;
    if (!missing && !_revalidationDue(row)) return;
    if (_offline) {
      item.needsNewShow = true;
      return;
    }
    _startOp(item, link, missing ? null : row.etag);
  }

  void _forget(_Item item) {
    if (item.leases.isEmpty &&
        item.op == null &&
        identical(_items[item.key], item)) {
      _items.remove(item.key);
    }
  }

  /// Resets a row whose file has vanished, cannot be read or is refused by
  /// [_admit], so the item downloads again under the normal rules.
  void _checkFile(PictureKey key, String link) {
    final row = _rows[key];
    final name = row?.fileName;
    if (row == null || name == null || row.link != link) return;
    if (_readable(_fileFor(name)) && _admit(row.kind, name)) return;
    _rows[key] = _withoutFile(row);
    _enqueue(() => _persist(key));
  }

  /// Whether [file] exists and its first byte can be read.
  ///
  /// A file can exist yet refuse reads, for example under a changed ACL;
  /// the image would then never draw.
  static bool _readable(File file) {
    try {
      final handle = file.openSync();
      try {
        handle.readSync(1);
      } finally {
        handle.closeSync();
      }
      return true;
    } on FileSystemException {
      return false;
    }
  }

  /// Refreshes `lastShownAt` at most once an hour per item.
  void _touch(PictureKey key) {
    final row = _rows[key];
    if (row == null || row.fileName == null) return;
    final now = _clock();
    if (now.difference(row.lastShownAt) <= _touchAfter) return;
    _rows[key] = row.copyWith(lastShownAt: now);
    _enqueue(() => _database!.touchPicture(key, now));
  }

  // ---- network operations ----

  void _startOp(_Item item, String link, String? etag) {
    final op = _Op(item, link, etag);
    item.op = op;
    _queue.add(op);
    _pump();
  }

  void _pauseNewRequests() {
    if (!_offline) _offlineUntil = _elapsedClock() + _offlineWait;
    for (final op in _queue) {
      op.item.needsNewShow = true;
      op.item.op = null;
    }
    _queue.clear();
  }

  void _pump() {
    if (_queue.isEmpty || _offline) return;
    while (!_disposed && _running < _maxConcurrent && _queue.isNotEmpty) {
      final op = _queue.removeFirst();
      op.running = true;
      _running++;
      late final Future<void> fetch;
      fetch = _run(op).whenComplete(() => _fetches.remove(fetch));
      _fetches.add(fetch);
    }
  }

  Future<void> _run(_Op op) async {
    PictureFetchResult result;
    try {
      result = await _client!.fetch(
        Uri.parse(op.link),
        etag: op.etag,
        cancel: op.cancel.future,
        maxBytes: op.item.key.kind.maxBytes,
      );
    } on Object {
      result = const IconFailed(IconFailureKind.transport);
    }
    _onResult(op, result);
  }

  /// Frees the op's slot and its item, which a cancelled op holds until its
  /// fetch returns.
  ///
  /// A 304 to an op whose etag is null is a failure. A null etag means the
  /// request sent no validator, not that no file is recorded: a cached file
  /// stored without an ETag stays shown and waits like any other failure.
  /// The production client already turns such a 304 into [IconFailed]; this
  /// guard stays so that no client can make the cache request again at once.
  void _onResult(_Op op, PictureFetchResult result) {
    op.running = false;
    final item = op.item;
    final holdsSlot =
        !op.cancelled &&
        !_disposed &&
        item.key.kind != PictureKind.itemIcon &&
        result is IconFetched;
    if (!holdsSlot) _running--;
    if (op.cancelled) {
      if (identical(item.op, op)) item.op = null;
      if (!_disposed) _drive(item);
      _forget(item);
      _pump();
      _notifyIdle();
      return;
    }
    if (_disposed) {
      if (identical(item.op, op)) item.op = null;
      _notifyIdle();
      return;
    }
    final unsolicited = result is IconNotModified && op.etag == null;
    switch (result) {
      case _ when unsolicited:
        item.op = null;
        _recordFailure(item.key, op.link);
        _enqueue(() => _persist(item.key));
        _drive(item);
      case IconFailed(:final connectionFailure):
        if (connectionFailure) _pauseNewRequests();
        item.op = null;
        _recordFailure(item.key, op.link);
        _enqueue(() => _persist(item.key));
        _drive(item);
      case IconCancelled():
        item.op = null;
        _drive(item);
      case IconFetched() || IconNotModified():
        op.settling = true;
        _enqueue(() => _settle(op, result, holdsSlot: holdsSlot));
    }
    _pump();
    _notifyIdle();
  }

  void _cancelOp(_Item item) {
    final op = item.op;
    if (op == null || op.settling || op.cancelled) return;
    op.cancelled = true;
    if (op.running) {
      // A cancelled op stays the item's op until its fetch returns, so it
      // keeps its slot and the item sends nothing else; see [_onResult].
      if (!op.cancel.isCompleted) op.cancel.complete();
    } else {
      item.op = null;
      _queue.remove(op);
    }
    _pump();
    _notifyIdle();
  }

  void _release(_Lease lease) {
    final item = lease.item;
    item.leases.remove(lease);
    if (_disposed) return;
    _drive(item);
  }

  // ---- writes ----

  void _enqueue(Future<void> Function() task) {
    _pendingWrites++;
    _writes = _writes.then((_) async {
      try {
        await task();
      } on Object {
        // Icons are cosmetic: a failed write never reaches the user.
      } finally {
        _pendingWrites--;
        _notifyIdle();
      }
    });
  }

  void _notifyIdle() {
    if (_running != 0 || _pendingWrites != 0) return;
    for (final waiter in _idleWaiters.toList()) {
      if (!waiter.isCompleted) waiter.complete();
    }
    _idleWaiters.clear();
  }

  Future<void> _idle() {
    if (_running == 0 && _pendingWrites == 0) return Future.value();
    final waiter = Completer<void>();
    _idleWaiters.add(waiter);
    return waiter.future;
  }

  /// Persists the in-memory row for [key] as it is when the write runs.
  Future<void> _persist(PictureKey key) async {
    final row = _rows[key];
    if (row == null) return;
    await _database!.upsertPicture(row.toCompanion(false));
  }

  /// Records the failure wait in memory first, before any database write.
  void _recordFailure(PictureKey key, String link) {
    final now = _clock();
    final base =
        _rows[key] ??
        PictureRecord(
          kind: key.kind,
          pictureId: key.id,
          link: link,
          byteSize: 0,
          lastShownAt: now,
        );
    _rows[key] = base.copyWith(
      failedUntil: Value(now.add(_failureWait)),
      failedLink: Value(link),
    );
  }

  Future<void> _settle(
    _Op op,
    PictureFetchResult result, {
    required bool holdsSlot,
  }) async {
    final item = op.item;
    try {
      if (op.cancelled || op.link != _currentLink(item)) return;
      switch (result) {
        case IconFetched():
          await _store(item.key, op.link, result);
        case IconNotModified():
          await _validated(item.key, op.link);
        default:
          break;
      }
    } finally {
      if (holdsSlot) _running--;
      if (identical(item.op, op)) item.op = null;
      if (!_disposed) _drive(item);
      _forget(item);
      if (holdsSlot) _pump();
    }
  }

  /// A 304 to a conditional request: refreshes the validation time without
  /// touching the file.
  ///
  /// When the file it confirms has gone meanwhile, this resets the row, and
  /// the caller's drive sends one plain GET if the item is still held, its
  /// link unchanged, and neither a wait nor the shared pause blocks it. That
  /// GET carries no validator, so a 304 to it is a failure (see [_onResult]):
  /// at most two GETs follow one show. Treating the vanished file as a
  /// failure instead would show initials for 24 hours after a local file
  /// loss, for a picture the server just confirmed.
  /// A failed write keeps the new time in memory, so the item is not
  /// revalidated again until the next session.
  Future<void> _validated(PictureKey key, String link) async {
    _checkFile(key, link);
    final row = _rows[key];
    if (row == null || row.fileName == null || row.link != link) return;
    final updated = row.copyWith(
      validatedAt: Value(_clock()),
      failedUntil: const Value(null),
      failedLink: const Value(null),
    );
    _rows[key] = updated;
    try {
      await _database!.upsertPicture(updated.toCompanion(false));
    } on Object {
      // Icons are cosmetic: the stored row is only older than memory.
    }
  }

  Future<void> _store(PictureKey key, String link, IconFetched fetched) async {
    final bytes = fetched.bytes;
    if (!_canFit(key, bytes.length)) {
      await _storeFailed(key, link);
      return;
    }
    final old = _rows[key];
    final name = _nameFor(key, bytes, fetched.format);
    final existing = old?.fileName == name && await _fileFor(name).exists();
    var hidden = const <PictureKey, PictureRecord>{};
    var victims = const <PictureRecord>[];
    var evictions = const <PictureKey, PictureRecord?>{};
    var wrote = false;
    try {
      if (!existing) {
        await _writeFile(name, bytes);
        wrote = true;
      }
      final plan = _evictions(key, bytes.length);
      if (plan == null) {
        if (wrote) await _delete(_fileFor(name));
        await _storeFailed(key, link);
        return;
      }
      victims = plan;
      final now = _clock();
      final row = PictureRecord(
        kind: key.kind,
        pictureId: key.id,
        link: link,
        fileName: name,
        byteSize: bytes.length,
        etag: fetched.etag,
        validatedAt: now,
        lastShownAt: now,
      );
      if (victims.isNotEmpty) {
        hidden = {};
        evictions = {};
      }
      for (final victim in victims) {
        final victimKey = _keyOf(victim);
        if (victim.kind == PictureKind.itemIcon) {
          evictions[victimKey] = null;
        } else {
          // A hold arriving during the commit must see a miss, not a file
          // already selected for eviction. Preserve any active failure wait.
          final withoutFile = _withoutFile(victim);
          _rows[victimKey] = hidden[victimKey] = withoutFile;
          final failedUntil = victim.failedUntil;
          evictions[victimKey] =
              failedUntil != null && now.isBefore(failedUntil)
              ? withoutFile
              : null;
        }
      }
      await _database!.upsertPicture(
        row.toCompanion(false),
        evictions: evictions,
      );
      _rows[key] = row;

      for (final victim in victims) {
        final victimKey = _keyOf(victim);
        if (victim.kind == PictureKind.itemIcon ||
            (evictions[victimKey] == null &&
                identical(_rows[victimKey], hidden[victimKey]))) {
          _rows.remove(victimKey);
        }
      }
    } on Object {
      for (final previous in victims) {
        final victimKey = _keyOf(previous);
        if (!hidden.containsKey(victimKey)) continue;
        final current = _rows[victimKey]!;
        _rows[victimKey] = previous.copyWith(
          failedUntil: Value(current.failedUntil),
          failedLink: Value(current.failedLink),
        );
        final item = _items[victimKey];
        if (item != null) _publish(item);
      }
      if (wrote) await _delete(_fileFor(name));
      await _storeFailed(key, link);
      return;
    }
    final superseded = old?.fileName;
    if (superseded != null && superseded != name) {
      await _delete(_fileFor(superseded));
    }
    for (final victim in victims) {
      await _delete(_fileFor(victim.fileName!));
      final item = _items[_keyOf(victim)];
      if (item != null) _publish(item);
    }
  }

  Future<void> _storeFailed(PictureKey key, String link) async {
    _recordFailure(key, link);
    try {
      await _persist(key);
    } on Object {
      // The wait stays in memory for this process.
    }
  }

  bool _isHeld(PictureKey key) => _items[key]?.leases.isNotEmpty ?? false;

  bool _evictable(PictureKey incoming, PictureKey victim) =>
      incoming.kind == PictureKind.itemIcon ||
      (victim.kind != PictureKind.itemIcon && !_isHeld(victim));

  bool _canFit(PictureKey key, int bytes) {
    var remaining = _budgetBytes - bytes;
    if (key.kind != PictureKind.itemIcon) {
      for (final MapEntry(key: victim, value: row) in _rows.entries) {
        if (victim != key && row.fileName != null && !_evictable(key, victim)) {
          remaining -= row.byteSize;
          if (remaining < 0) return false;
        }
      }
    }
    return remaining >= 0;
  }

  /// Selects victims after the file write, using the holds that exist now.
  List<PictureRecord>? _evictions(PictureKey key, int bytes) {
    var needed = bytes - _budgetBytes;
    for (final MapEntry(key: candidate, value: row) in _rows.entries) {
      if (candidate != key && row.fileName != null) needed += row.byteSize;
    }
    if (needed <= 0) return const [];
    final candidates =
        [
          for (final MapEntry(key: candidate, value: row) in _rows.entries)
            if (candidate != key &&
                row.fileName != null &&
                _evictable(key, candidate))
              row,
        ]..sort((a, b) {
          final byGroup = (a.kind == PictureKind.itemIcon ? 1 : 0).compareTo(
            b.kind == PictureKind.itemIcon ? 1 : 0,
          );
          if (byGroup != 0) return byGroup;
          final byLease = (_isHeld(_keyOf(a)) ? 1 : 0).compareTo(
            _isHeld(_keyOf(b)) ? 1 : 0,
          );
          if (byLease != 0) return byLease;
          final byShown = a.lastShownAt.compareTo(b.lastShownAt);
          if (byShown != 0) return byShown;
          final byId = a.pictureId.compareTo(b.pictureId);
          return byId != 0 ? byId : a.kind.index.compareTo(b.kind.index);
        });
    for (var i = 0; i < candidates.length; i++) {
      needed -= candidates[i].byteSize;
      if (needed <= 0) return candidates..length = i + 1;
    }
    return null;
  }

  // ---- files ----

  File _fileFor(String name) =>
      File('${_directory!.path}${Platform.pathSeparator}$name');

  String _nameFor(PictureKey key, Uint8List bytes, IconFormat format) {
    String short(List<int> data) =>
        sha256.convert(data).toString().substring(0, 16);
    return '${key.kind.filePrefix}${short(utf8.encode(key.id))}-${short(bytes)}.${format.extension}';
  }

  /// Writes through a temporary file: write, flush, then rename.
  Future<void> _writeFile(String name, Uint8List bytes) async {
    final target = _fileFor(name);
    final tmp = _fileFor('$name.tmp');
    try {
      final handle = await tmp.open(mode: FileMode.write);
      try {
        await handle.writeFrom(bytes);
        await handle.flush();
      } finally {
        await handle.close();
      }
      await tmp.rename(target.path);
      // The name may have held a damaged copy that admission refused.
      _admitted.remove(name);
    } on Object {
      await _delete(tmp);
      rethrow;
    }
  }

  Future<void> _delete(FileSystemEntity entity) async {
    _admitted.remove(entity.uri.pathSegments.last);
    try {
      await entity.delete();
    } on Object {
      // A file that stays is removed by the next start-up sweep.
    }
  }
}

/// Completes when the cache has no running fetch and no queued write.
@visibleForTesting
Future<void> pictureCacheIdle(PictureCache cache) => cache._idle();

/// The cache's state for one picture.
class _Item {
  _Item(this.key);
  final PictureKey key;
  final LinkedHashSet<_Lease> leases = LinkedHashSet();
  late String lastLink;
  bool needsNewShow = false;
  _Op? op;
}

/// One queued, running or settling request.
class _Op {
  _Op(this.item, this.link, this.etag);
  final _Item item;
  final String link;
  final String? etag;
  final Completer<void> cancel = Completer();
  bool running = false;
  bool cancelled = false;
  bool settling = false;
}

/// A listenable that never asserts, so a release during a notification is safe.
class _Lease implements PictureLease {
  _Lease(this._cache, this.item, this.link);

  final PictureCache _cache;
  final _Item item;
  final String link;
  final List<VoidCallback> _listeners = [];
  PictureView _view = const MissingPicture();
  bool _released = false;

  @override
  String get pictureId => item.key.id;

  @override
  PictureView get value => _view;

  @override
  void addListener(VoidCallback listener) => _listeners.add(listener);

  @override
  void removeListener(VoidCallback listener) => _listeners.remove(listener);

  @override
  void release() {
    if (_released) return;
    _released = true;
    _cache._release(this);
  }

  void _set(PictureView view) {
    if (_released || view == _view) return;
    _view = view;
    for (final listener in List.of(_listeners)) {
      if (_listeners.contains(listener)) listener();
    }
  }
}

/// A lease that stays generic and holds nothing.
class _InertLease implements PictureLease {
  _InertLease(this.pictureId);

  @override
  final String pictureId;

  @override
  PictureView get value => const MissingPicture();

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}

  @override
  void release() {}
}
