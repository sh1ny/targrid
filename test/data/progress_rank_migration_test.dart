import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:targrid/data/database.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/local_progress.dart';
import 'package:targrid/domain/local_progress_store.dart';
import 'package:targrid/domain/quest_state_aliases.dart';
import 'package:test/test.dart';

import 'generated/schema.dart';

const _pvp = ProgressScope(mode: GameMode.pvp, cycleId: 'pvp-active');
const _oldPvp = ProgressScope(mode: GameMode.pvp, cycleId: 'pvp-old');
const _pve = ProgressScope(mode: GameMode.pve, cycleId: 'pve-active');
const _unchangedEventColumns =
    'sequence, event_id, mode, cycle_id, occurred_at_ms, device_id, entity_kind, '
    'entity_id, field, format_version, canonical_payload, undo_of';

Future<File> _fixture(void Function(Database) seed) async {
  final dir = await Directory.systemTemp.createTemp('targrid-v12-ranks-');
  addTearDown(() => dir.delete(recursive: true));
  final file = File('${dir.path}/fixture.sqlite');
  final fixture = await SchemaVerifier(GeneratedHelper()).schemaAt(12);
  try {
    final db = fixture.rawDatabase;
    db.execute('PRAGMA foreign_keys = ON');
    seed(db);
    db.execute('PRAGMA user_version = 12');
    db.execute('VACUUM INTO ?', [file.path]);
  } finally {
    fixture.close();
  }
  return file;
}

NativeDatabase _openWithForeignKeys(File file) =>
    NativeDatabase(file, setup: (db) => db.execute('PRAGMA foreign_keys = ON'));

void _cycle(Database db, ProgressScope scope, {int revision = 17}) {
  db.execute('INSERT INTO progress_cycles VALUES (?, ?, ?, ?)', [
    scope.cycleId,
    scope.mode.name,
    123,
    revision,
  ]);
}

ProgressEvent _event(
  ProgressScope scope,
  String id,
  String task, {
  ProgressSource source = ProgressSource.manual,
  String device = 'a-device',
  int age = 10,
  ProgressValue value = const ProgressTaskState(ProgressTaskStatus.finished),
}) => ProgressEvent(
  eventId: id,
  deviceId: device,
  occurredAtMs: age,
  scope: scope,
  source: source,
  target: questStateTarget(task),
  value: value,
);

void _insert(Database db, ProgressEvent event, {Object? rank}) {
  db.execute(
    '''INSERT INTO progress_events
       (event_id, mode, cycle_id, occurred_at_ms, source_rank, device_id,
        entity_kind, entity_id, field, format_version, canonical_payload, undo_of)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''',
    [
      event.eventId,
      event.scope.mode.name,
      event.scope.cycleId,
      event.occurredAtMs,
      rank ?? (event.source == ProgressSource.manual ? 0 : 1),
      event.deviceId,
      event.target.kind.name,
      event.target.id,
      event.target.field.name,
      event.formatVersion,
      ProgressEventCodec.encode(event),
      event.undoOf,
    ],
  );
}

void _head(Database db, ProgressEvent winner) {
  db.execute('INSERT INTO progress_heads VALUES (?, ?, ?, ?, ?, ?)', [
    winner.scope.mode.name,
    winner.scope.cycleId,
    winner.target.kind.name,
    winner.target.id,
    winner.target.field.name,
    winner.eventId,
  ]);
}

T _success<T>(ProgressResult<T> result) {
  expect(result, isA<ProgressSuccess<T>>());
  return (result as ProgressSuccess<T>).value;
}

Map<String, List<Map<String, Object?>>> _retained(File file) {
  final db = sqlite3.open(file.path);
  try {
    return {
      for (final (table, sql) in [
        (
          'events',
          'SELECT $_unchangedEventColumns FROM progress_events ORDER BY sequence',
        ),
        ('progress_cycles', 'SELECT * FROM progress_cycles ORDER BY cycle_id'),
        (
          'progress_heads',
          'SELECT * FROM progress_heads ORDER BY mode, cycle_id, entity_kind, entity_id, field',
        ),
        ('progress_wipes', 'SELECT * FROM progress_wipes ORDER BY mode'),
        (
          'progress_task_receipts',
          'SELECT * FROM progress_task_receipts ORDER BY folder, message_id',
        ),
      ])
        table: db.select(sql).map(Map<String, Object?>.of).toList(),
    };
  } finally {
    db.close();
  }
}

Future<int> _version(BlackgridDatabase database) async =>
    (await database.customSelect('PRAGMA user_version').getSingle()).read<int>(
      'user_version',
    );

class _FailBeforeVersionCommit extends BlackgridDatabase {
  _FailBeforeVersionCommit(super.executor);

  @override
  Future<void> customStatement(String statement, [List<Object?>? args]) async {
    if (statement == 'PRAGMA user_version = $schemaVersion') {
      final migrated = await customSelect(
        'SELECT source_rank FROM progress_events',
      ).getSingle();
      expect(migrated.data.values.single, 'log');
      throw StateError('migration interrupted after copy');
    }
    return super.customStatement(statement, args);
  }
}

void main() {
  test(
    'v12 upgrade preserves history, winners, references and the next sequence',
    () async {
      final manual = _event(_pvp, 'manual', 'tie', device: 'z-device');
      final logged = _event(_pvp, 'log', 'tie', source: ProgressSource.log);
      final older = _event(_pvp, 'older', 'clear');
      final clear = _event(
        _pvp,
        'clear',
        'clear',
        age: 11,
        value: const ProgressUnset(),
      );
      final losingDevice = _event(_pvp, 'zz-losing-device', 'ids');
      final deviceTie = _event(_pvp, 'device-tie', 'ids', device: 'b-device');
      final idTie = _event(_pvp, 'z-id-tie', 'ids', device: 'b-device');
      final pve = _event(_pve, 'pve', 'tie');
      final old = _event(_oldPvp, 'inactive', 'tie');
      final byScope = {
        _pvp: [manual, logged, older, clear, losingDevice, deviceTie, idTie],
        _pve: [pve],
        _oldPvp: [old],
      };
      final winners = {
        _pvp: {'log', 'clear', 'z-id-tie'},
        _pve: {'pve'},
        _oldPvp: {'inactive'},
      };
      final file = await _fixture((db) {
        for (final scope in byScope.keys) {
          _cycle(db, scope);
          for (final event in byScope[scope]!) {
            _insert(db, event);
            if (winners[scope]!.contains(event.eventId)) _head(db, event);
          }
        }
        db.execute('INSERT INTO progress_wipes VALUES (?, ?, ?, ?, ?)', [
          'pvp',
          _pvp.cycleId,
          '2026-01-01',
          'fixture-folder',
          1,
        ]);
        db.execute(
          'INSERT INTO progress_task_receipts VALUES (?, ?, ?, ?, ?)',
          ['fixture-folder', 'message', logged.eventId, 1, 200],
        );
        db.execute(
          "UPDATE sqlite_sequence SET seq = 97 WHERE name = 'progress_events'",
        );
      });
      final before = _retained(file);
      var db = BlackgridDatabase(_openWithForeignKeys(file));
      try {
        expect(await _version(db), db.schemaVersion);
        expect(_retained(file), before);
        final names = await db
            .customSelect('SELECT DISTINCT source_rank FROM progress_events')
            .get();
        expect(names.map((row) => row.data.values.single).toSet(), {
          'manual',
          'log',
        });
        expect(
          await db.customSelect('PRAGMA foreign_key_check').get(),
          isEmpty,
        );
        expect(
          (await db.customSelect('PRAGMA foreign_keys').getSingle())
              .data
              .values
              .single,
          1,
        );
        await db.close();
        db = BlackgridDatabase(_openWithForeignKeys(file));
        expect(await _version(db), db.schemaVersion);
        expect(_retained(file), before);
        for (final scope in byScope.keys) {
          final current = _success(await db.readProgressCurrent(scope));
          expect(current.revision, 17);
          expect(
            current.events.map((row) => row.eventId).toSet(),
            winners[scope],
          );
          final history = _success(await db.readProgressHistory(scope));
          expect(
            history.events.map(ProgressEventCodec.encode),
            byScope[scope]!.map(ProgressEventCodec.encode),
          );
        }
        expect(
          _success(await db.appendProgressEvents(_pvp, [manual])).insertedCount,
          0,
        );
        final compensation = _success(
          await db.undoProgress(
            _pvp,
            targetEventId: 'clear',
            requestEventId: 'undo-clear',
          ),
        );
        expect(compensation.value, older.value);
        expect(compensation.undoOf, clear.eventId);
        final inserted = await db
            .customSelect(
              'SELECT sequence, source_rank FROM progress_events WHERE event_id = ?',
              variables: [Variable(compensation.eventId)],
            )
            .getSingle();
        expect(inserted.data, {'sequence': 98, 'source_rank': 'manual'});
      } finally {
        await db.close();
      }
    },
  );

  test(
    'v12 damaged ranks stay unavailable without blocking a healthy cycle',
    () async {
      final damaged = <(String, Object)>[
        ('unknown', 99),
        ('mismatch', 1),
        ('malformed-text', 'placeholder'),
        ('blob', Uint8List.fromList([0, 0xff])),
        ('infinite', double.infinity),
      ];
      final scopes = [
        for (final (id, _) in damaged)
          ProgressScope(mode: GameMode.pvp, cycleId: id),
      ];
      final file = await _fixture((db) {
        _cycle(db, _pve);
        final healthy = _event(
          _pve,
          'healthy',
          'task',
          source: ProgressSource.log,
        );
        _insert(db, healthy);
        _head(db, healthy);
        for (final (i, (id, rank)) in damaged.indexed) {
          final event = _event(scopes[i], id, 'task');
          _cycle(db, event.scope);
          _insert(db, event, rank: rank);
          _head(db, event);
        }
        db.execute(
          "UPDATE progress_events SET source_rank = CAST(x'FF00FE' AS TEXT) WHERE event_id='malformed-text'",
        );
      });
      final before = _retained(file);
      final db = BlackgridDatabase(_openWithForeignKeys(file));
      addTearDown(db.close);
      expect(await _version(db), db.schemaVersion);
      expect(_retained(file), before);
      expect(
        _success(await db.readProgressCurrent(_pve)).events.single.eventId,
        'healthy',
      );
      for (final scope in scopes) {
        expect(
          await db.openProgressCycle(scope),
          isA<ProgressFailure<ProgressCycle>>().having(
            (result) => result.failure,
            'failure',
            isA<ProgressUnavailable>().having(
              (failure) => failure.scope,
              'scope',
              scope,
            ),
          ),
        );
      }
      final ranks = {
        for (final row
            in await db
                .customSelect(
                  'SELECT event_id, source_rank FROM progress_events',
                )
                .get())
          row.read<String>('event_id'): row.read<String>('source_rank'),
      };
      expect(ranks['mismatch'], 'log');
      expect(ranks['malformed-text'], contains('FF00FE'));
      expect(ranks['blob'], contains('00FF'));
      expect(ranks['unknown'], isNot(anyOf('manual', 'log')));
      expect(ranks['infinite'], isNot(anyOf('manual', 'log')));
      expect(_retained(file), before);
    },
  );

  test('v12 accepted text and real ranks keep their winners', () async {
    final plain = _event(_pvp, 'plain', 'text', device: 'z-device');
    final text = _event(_pvp, 'text', 'text', source: ProgressSource.log);
    final real = _event(_pvp, 'real', 'real', source: ProgressSource.log);
    final file = await _fixture((db) {
      _cycle(db, _pvp);
      _insert(db, plain);
      _insert(db, text, rank: '0x1');
      _insert(db, real, rank: 1.5);
      _head(db, text);
      _head(db, real);
    });
    final legacy = GeneratedHelper().databaseForVersion(
      NativeDatabase(file),
      12,
    );
    try {
      final rows = await legacy
          .customSelect(
            'SELECT source_rank, typeof(source_rank) AS rank_type FROM progress_events WHERE event_id != ?',
            variables: const [Variable('plain')],
          )
          .get();
      expect(rows.map((row) => row.read<String>('rank_type')).toSet(), {
        'text',
        'real',
      });
      expect(rows.map((row) => row.read<int>('source_rank')), [1, 1]);
    } finally {
      await legacy.close();
    }
    final before = _retained(file);
    final db = BlackgridDatabase(_openWithForeignKeys(file));
    addTearDown(db.close);
    expect(await _version(db), db.schemaVersion);
    expect(_retained(file), before);
    final read = _success(await db.readProgressCurrent(_pvp));
    expect(read.events.map(ProgressEventCodec.encode).toSet(), {
      ProgressEventCodec.encode(text),
      ProgressEventCodec.encode(real),
    });
  });

  test(
    'interruption before version commit keeps schema 12 and every event',
    () async {
      final event = _event(
        _pvp,
        'before-failure',
        'task',
        source: ProgressSource.log,
      );
      final file = await _fixture((db) {
        _cycle(db, _pvp);
        _insert(db, event);
        _head(db, event);
      });
      final before = _retained(file);
      final interrupted = _FailBeforeVersionCommit(_openWithForeignKeys(file));
      try {
        await expectLater(
          interrupted.readSettings(),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'message',
              'migration interrupted after copy',
            ),
          ),
        );
      } finally {
        await interrupted.close();
      }
      final old = sqlite3.open(file.path);
      try {
        expect(old.select('PRAGMA user_version').single.values.single, 12);
        expect(
          old
              .select('SELECT source_rank FROM progress_events')
              .single
              .values
              .single,
          1,
        );
        expect(old.select('PRAGMA foreign_key_check'), isEmpty);
      } finally {
        old.close();
      }
      expect(_retained(file), before);
      final resumed = BlackgridDatabase(_openWithForeignKeys(file));
      addTearDown(resumed.close);
      expect(await _version(resumed), resumed.schemaVersion);
      expect(_retained(file), before);
      expect(
        _success(await resumed.readProgressCurrent(_pvp)).events.single.eventId,
        event.eventId,
      );
    },
  );
}
