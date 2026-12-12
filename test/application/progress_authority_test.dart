import 'dart:async';

import 'package:targrid/application/catalog_controller.dart';
import 'package:targrid/application/local_progress_access.dart';
import 'package:targrid/application/manual_progress_controller.dart';
import 'package:targrid/application/progress_authority.dart';
import 'package:targrid/application/progress_reader.dart';
import 'package:targrid/data/quest_corrections.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/local_progress.dart';
import 'package:targrid/domain/local_progress_store.dart';
import 'package:targrid/domain/progress_wipe_store.dart';
import 'package:targrid/domain/quest_state_aliases.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

const _shortage = ProgressTarget(
  kind: ProgressEntityKind.task,
  id: 'shortage',
  field: ProgressField.state,
);

ProgressEvent _finished(GameMode mode, {int at = 1}) => ProgressEvent(
  eventId: 'event-${mode.name}-$at',
  deviceId: 'device',
  occurredAtMs: at,
  scope: ProgressScope(mode: mode, cycleId: '${mode.name}-cycle'),
  source: ProgressSource.manual,
  target: _shortage,
  value: const ProgressTaskState(ProgressTaskStatus.finished),
);

/// A mode source the test moves by hand.
class _Mode extends ChangeNotifier implements ProgressCatalogSource {
  GameMode value = GameMode.pvp;

  @override
  GameMode get mode => value;

  @override
  CatalogSnapshot? snapshot;

  @override
  CatalogStatus get status =>
      snapshot == null ? CatalogStatus.missing : CatalogStatus.current;

  @override
  QuestCatalogView? questView;

  void publish(CatalogSnapshot next, QuestCatalogView view) {
    snapshot = next;
    questView = view;
    notifyListeners();
  }

  void change(GameMode mode) {
    value = mode;
    notifyListeners();
  }
}

/// A hand-written access whose reads the test releases one by one.
class _Access extends ChangeNotifier implements LocalProgressAccess {
  @override
  bool loaded = true;
  @override
  String? loadError;
  @override
  int progressRevision = 0;
  @override
  final Map<GameMode, ProgressWipe> wipes = {
    for (final mode in [GameMode.pvp, GameMode.pve])
      mode: ProgressWipe(
        mode: mode,
        cycleId: '${mode.name}-cycle',
        startDate: DateTime(2026, 1, 1),
        lastFolder: null,
        updatedAtMs: 1,
      ),
  };
  @override
  final Set<GameMode> unavailableModes = {};

  /// The winners each mode reads next.
  final Map<GameMode, Map<ProgressTarget, ProgressEvent>> heads = {
    GameMode.pvp: {},
    GameMode.pve: {},
  };

  /// Reads begun and not yet released, oldest first.
  final List<_PendingRead> pending = [];

  /// Every mode a read was begun for, in order.
  final List<GameMode> reads = [];

  /// Whether reads wait for [release] instead of finishing at once.
  bool holdReads = false;

  void signal({bool revision = false}) {
    if (revision) progressRevision++;
    notifyListeners();
  }

  @override
  Future<ProgressResult<LocalProgressSnapshot>> readCurrent(
    GameMode mode,
  ) async {
    reads.add(mode);
    final snapshot = LocalProgressSnapshot(
      scope: wipes[mode]?.scope,
      winners: heads[mode] ?? const {},
    );
    if (!holdReads) return ProgressSuccess(snapshot);
    final read = _PendingRead(mode, snapshot);
    pending.add(read);
    return read.completer.future;
  }

  /// Finishes the oldest held read, with [failure] when given.
  void release({ProgressStoreFailure? failure}) {
    final read = pending.removeAt(0);
    read.completer.complete(
      failure == null
          ? ProgressSuccess(read.snapshot)
          : ProgressFailure(failure),
    );
  }

  @override
  Future<ProgressResult<ProgressEvent>> appendManual(
    GameMode mode,
    ProgressTarget target,
    ProgressValue value, {
    ProgressWriteFence? fence,
  }) => throw UnimplementedError();

  @override
  Future<ProgressResult<ProgressEvent>> undo(
    GameMode mode,
    String cycleId,
    String targetEventId, {
    ProgressWriteFence? fence,
    QuestUndoAnchor? questUndo,
  }) => throw UnimplementedError();

  @override
  Future<ProgressResult<ProgressEvent>> redo(
    GameMode mode,
    String cycleId,
    String undoEventId, {
    ProgressWriteFence? fence,
    QuestUndoAnchor? questUndo,
  }) => throw UnimplementedError();
}

class _PendingRead {
  _PendingRead(this.mode, this.snapshot);

  final GameMode mode;
  final LocalProgressSnapshot snapshot;
  final Completer<ProgressResult<LocalProgressSnapshot>> completer =
      Completer();
}

/// Lets the awaited read and its continuation run.
Future<void> _settle() => pumpEventQueue();

void main() {
  late _Mode mode;
  late _Access access;
  late ProgressAuthority authority;
  late ProgressReader reader;
  late List<ProgressAuthorityStatus> seen;
  var readerDisposed = false;

  ProgressAuthority build() {
    reader = ProgressReader(access: access, catalog: mode);
    final built = ProgressAuthority(reader);
    seen = [built.status];
    built.addListener(() => seen.add(built.status));
    return built;
  }

  setUp(() {
    mode = _Mode();
    access = _Access();
    readerDisposed = false;
  });

  tearDown(() {
    authority.dispose();
    if (!readerDisposed) reader.dispose();
    mode.dispose();
    access.dispose();
  });

  test('progress-authority: Other mode\'s progress is not used', () async {
    access.heads[GameMode.pve]![_shortage] = _finished(GameMode.pve);
    authority = build();
    await _settle();

    expect(authority.mode, GameMode.pvp);
    expect(authority.status, ProgressAuthorityStatus.local);
    expect(authority.facts!.mode, GameMode.pvp);
    expect(authority.facts!.taskState('shortage'), isNull);
    expect(access.reads, [GameMode.pvp]);
  });

  test('progress-authority: Unknown mode', () async {
    mode.value = GameMode.unknown;
    authority = build();
    await _settle();

    expect(authority.status, ProgressAuthorityStatus.unavailable);
    expect(authority.facts, isNull);
    expect(access.reads, isEmpty);
  });

  test('progress-authority: Wipe history unavailable', () async {
    access.unavailableModes.add(GameMode.pvp);
    authority = build();
    await _settle();

    expect(authority.status, ProgressAuthorityStatus.unavailable);
    expect(authority.facts, isNull);
    expect(access.reads, isEmpty);

    // Recovery reads again and publishes local facts.
    access.unavailableModes.clear();
    access.signal(revision: true);
    await _settle();
    expect(authority.status, ProgressAuthorityStatus.local);
    expect(authority.facts, isNotNull);
  });

  test('a load error makes progress unavailable', () async {
    access.loadError = 'broken';
    authority = build();
    await _settle();

    expect(authority.status, ProgressAuthorityStatus.unavailable);
    expect(authority.facts, isNull);
    expect(access.reads, isEmpty);
  });

  test('progress-authority: Old progress still counts', () async {
    // Nothing in the authority reads a clock, so event age cannot matter.
    access.heads[GameMode.pvp]![_shortage] = _finished(GameMode.pvp, at: 1);
    authority = build();
    await _settle();

    expect(authority.status, ProgressAuthorityStatus.local);
    expect(authority.facts!.taskState('shortage'), ProgressTaskStatus.finished);
  });

  test('progress-authority: Read fails after a good read', () async {
    access.heads[GameMode.pvp]![_shortage] = _finished(GameMode.pvp);
    authority = build();
    await _settle();
    expect(authority.facts, isNotNull);

    access.holdReads = true;
    access.signal(revision: true);
    // The last facts stay while the re-read runs.
    expect(authority.status, ProgressAuthorityStatus.local);
    expect(authority.facts, isNotNull);

    access.release(failure: const ProgressInvalidInput('broken'));
    await _settle();
    expect(authority.status, ProgressAuthorityStatus.unavailable);
    expect(authority.facts, isNull);

    // A later successful read brings the facts back.
    access.signal(revision: true);
    access.release();
    await _settle();
    expect(authority.status, ProgressAuthorityStatus.local);
    expect(authority.facts!.taskState('shortage'), ProgressTaskStatus.finished);
  });

  test('workspace-shell: Loading after a mode switch', () async {
    access.heads[GameMode.pve]![_shortage] = _finished(GameMode.pve);
    authority = build();
    await _settle();
    expect(authority.status, ProgressAuthorityStatus.local);

    access.holdReads = true;
    mode.change(GameMode.pve);
    // Facts go at once, so PvP facts never meet PvE item data.
    expect(authority.mode, GameMode.pve);
    expect(authority.status, ProgressAuthorityStatus.loading);
    expect(authority.facts, isNull);

    access.release();
    await _settle();
    expect(authority.status, ProgressAuthorityStatus.local);
    expect(authority.facts!.mode, GameMode.pve);
    expect(authority.facts!.taskState('shortage'), ProgressTaskStatus.finished);
  });

  test('workspace-shell: Edit keeps the label', () async {
    authority = build();
    await _settle();
    expect(authority.status, ProgressAuthorityStatus.local);
    seen.clear();

    access.holdReads = true;
    access.heads[GameMode.pvp]![_shortage] = _finished(GameMode.pvp);
    access.signal(revision: true);
    expect(authority.status, ProgressAuthorityStatus.local);
    expect(authority.facts!.taskState('shortage'), isNull);

    access.release();
    await _settle();
    expect(seen, isNot(contains(ProgressAuthorityStatus.loading)));
    expect(authority.status, ProgressAuthorityStatus.local);
    expect(authority.facts!.taskState('shortage'), ProgressTaskStatus.finished);
  });

  test('a stale PvP read is dropped after a switch to PvE', () async {
    access.holdReads = true;
    access.heads[GameMode.pvp]![_shortage] = _finished(GameMode.pvp);
    authority = build();
    await _settle();
    expect(access.pending.single.mode, GameMode.pvp);

    mode.change(GameMode.pve);
    // One read in flight: the PvE read waits for the PvP read to end.
    expect(access.reads, [GameMode.pvp]);

    access.release();
    await _settle();
    expect(authority.status, ProgressAuthorityStatus.loading);
    expect(authority.facts, isNull);
    expect(access.reads, [GameMode.pvp, GameMode.pve]);

    access.release();
    await _settle();
    expect(authority.status, ProgressAuthorityStatus.local);
    expect(authority.facts!.mode, GameMode.pve);
    expect(authority.facts!.taskState('shortage'), isNull);
  });

  test('requests during a read coalesce into one more read', () async {
    access.holdReads = true;
    authority = build();
    await _settle();
    expect(access.reads, hasLength(1));

    access.signal(revision: true);
    access.signal(revision: true);
    access.signal(revision: true);
    expect(access.reads, hasLength(1));

    access.release();
    await _settle();
    expect(access.reads, hasLength(2));
    expect(authority.status, ProgressAuthorityStatus.local);

    access.release();
    await _settle();
    expect(access.reads, hasLength(2));
    expect(access.pending, isEmpty);
  });

  test('status is loading while the access has not loaded', () async {
    access.loaded = false;
    authority = build();
    await _settle();

    expect(authority.status, ProgressAuthorityStatus.loading);
    expect(authority.facts, isNull);
    expect(access.reads, isEmpty);

    access.loaded = true;
    access.signal();
    await _settle();
    expect(authority.status, ProgressAuthorityStatus.local);
    expect(access.reads, [GameMode.pvp]);
  });

  test('advice and attached Manual share the same revision read', () async {
    authority = build();
    final manual = ManualProgressController(access: access, reader: reader);
    addTearDown(manual.dispose);
    manual.attach();
    await _settle();

    access.reads.clear();
    access.holdReads = true;
    final event = _finished(GameMode.pvp);
    access.heads[GameMode.pvp]![_shortage] = event;
    access.signal(revision: true);
    expect(access.reads, [GameMode.pvp]);

    access.release();
    await _settle();
    expect(manual.winners[_shortage], same(event));
    expect(authority.facts!.taskState('shortage'), ProgressTaskStatus.finished);
  });

  test('Manual shows loading when it attaches during an advice read', () async {
    access.holdReads = true;
    final event = _finished(GameMode.pvp);
    access.heads[GameMode.pvp]![_shortage] = event;
    authority = build();
    final manual = ManualProgressController(access: access, reader: reader);
    addTearDown(manual.dispose);

    manual.attach();
    expect(manual.loading, isTrue);
    expect(manual.projectionCurrent, isFalse);
    expect(access.reads, [GameMode.pvp]);

    access.release();
    await _settle();
    expect(manual.loading, isTrue);
    expect(access.reads, [GameMode.pvp, GameMode.pvp]);
    expect(authority.facts!.taskState('shortage'), ProgressTaskStatus.finished);

    access.release();
    await _settle();
    expect(manual.loading, isFalse);
    expect(manual.winners[_shortage], same(event));
  });

  test('a Manual-only read failure does not invalidate advice', () async {
    access.heads[GameMode.pvp]![_shortage] = _finished(GameMode.pvp);
    authority = build();
    await _settle();
    final previous = authority.facts;
    seen.clear();

    access.holdReads = true;
    final manual = ManualProgressController(access: access, reader: reader);
    addTearDown(manual.dispose);
    manual.attach();
    access.release(failure: const ProgressStorageFailure('manual read failed'));
    await _settle();

    expect(manual.disabledReason, 'Progress could not be read.');
    expect(manual.projectionCurrent, isFalse);
    expect(authority.facts, same(previous));
    expect(seen, isEmpty);
  });

  test('an applied-mode round trip retires the first read', () async {
    access.holdReads = true;
    access.heads[GameMode.pvp]![_shortage] = _finished(GameMode.pvp);
    authority = build();

    mode.change(GameMode.pve);
    mode.change(GameMode.pvp);
    access.heads[GameMode.pvp]!.clear();
    access.release();
    await _settle();

    expect(access.reads, [GameMode.pvp, GameMode.pvp]);
    expect(authority.status, ProgressAuthorityStatus.loading);
    expect(authority.facts, isNull);
    access.release();
    await _settle();
    expect(authority.facts!.taskState('shortage'), isNull);
  });

  test(
    'an obsolete wipe result cannot become current after the wipe changes',
    () async {
      access.holdReads = true;
      access.heads[GameMode.pvp]![_shortage] = _finished(GameMode.pvp);
      authority = build();
      final manual = ManualProgressController(access: access, reader: reader);
      addTearDown(manual.dispose);
      manual.attach();

      access.wipes[GameMode.pvp] = ProgressWipe(
        mode: GameMode.pvp,
        cycleId: 'new-wipe',
        startDate: DateTime(2026, 2, 1),
        lastFolder: null,
        updatedAtMs: 2,
      );
      access.heads[GameMode.pvp]!.clear();
      access.signal(revision: true);
      access.release();
      await _settle();

      expect(manual.activeCycleId, 'new-wipe');
      expect(manual.projectionCurrent, isFalse);
      expect(authority.facts, isNull);
      access.release();
      await _settle();
      expect(manual.scope?.cycleId, 'new-wipe');
      expect(manual.projectionCurrent, isTrue);
      expect(authority.facts!.taskState('shortage'), isNull);
    },
  );

  test(
    'catalog publication during a read joins only the quest winners',
    () async {
      access.holdReads = true;
      final event = _finished(GameMode.pvp);
      access.heads[GameMode.pvp]![_shortage] = event;
      authority = build();
      final snapshot = CatalogSnapshot(
        mode: GameMode.pvp,
        revision: 'new-catalog',
        observedAt: DateTime.utc(2026, 1, 1),
        items: const {},
        traders: const {},
        requirements: const [],
      );
      final view = QuestCatalogView(
        null,
        aliases: QuestStateAliases([
          (
            mode: GameMode.pvp,
            provisionalId: 'shortage',
            officialId: 'official',
          ),
        ]),
      );
      mode.publish(snapshot, view);
      expect(reader.state.catalog.snapshot, same(snapshot));
      expect(reader.state.raw, isNull);

      access.release();
      await _settle();
      final published = reader.state;
      expect(access.reads, [GameMode.pvp]);
      expect(published.catalog.quests, same(view));
      expect(published.raw!.winners[_shortage], same(event));
      expect(published.joined[questStateTarget('official')], same(event));
      expect(published.joined, isNot(contains(_shortage)));
      expect(
        authority.facts!.taskState('shortage'),
        ProgressTaskStatus.finished,
      );
      expect(authority.facts!.taskState('official'), isNull);
    },
  );

  test('disposal retires a held read and queued demand', () async {
    access.holdReads = true;
    authority = build();
    access.signal(revision: true);
    var notices = 0;
    reader.addListener(() => notices++);
    reader.dispose();
    readerDisposed = true;

    access.release();
    await _settle();
    expect(notices, 0);
    expect(access.reads, [GameMode.pvp]);
  });

  test('unrelated access signals start no read', () async {
    authority = build();
    await _settle();
    access.signal();
    await _settle();
    expect(access.reads, hasLength(1));
  });
}
