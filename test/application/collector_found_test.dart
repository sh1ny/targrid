import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:targrid/application/collector_catalog.dart';
import 'package:targrid/application/manual_progress_controller.dart';
import 'package:targrid/application/progress_authority.dart';
import 'package:targrid/application/quest_checklist.dart';
import 'package:targrid/data/database.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/decision.dart';
import 'package:targrid/domain/decision_engine.dart';
import 'package:targrid/domain/inspection_context.dart';
import 'package:targrid/domain/local_progress.dart';
import 'package:targrid/domain/local_progress_store.dart';
import 'package:targrid_progress/targrid_progress.dart';

import '../support/collector_fixture.dart';
import '../support/quest_test_rig.dart';

Future<void Function()> _holdQueue(QuestTestRig rig) async {
  final entered = Completer<void>();
  final resume = Completer<void>();
  unawaited(
    rig.log.enqueueProgress(() async {
      entered.complete();
      await resume.future;
    }),
  );
  await entered.future;
  return resume.complete;
}

Future<ProgressWriteOutcome> _mark(QuestTestRig rig, bool found) => rig.manual
    .setCollectorFound(collectorItemA, found, fence: rig.manual.writeFence());

Future<void> _waitMark(QuestTestRig rig, bool found) => rig.when(
  () =>
      rig.manual.projectionCurrent &&
      !rig.manual.pending(collectorFoundTarget(collectorItemA)) &&
      rig.manual.value(collectorFoundTarget(collectorItemA)) ==
          ProgressBoolean(found),
);

ShownChange _shown(QuestTestRig rig) {
  final event = rig.manual.winners[collectorFoundTarget(collectorItemA)]!;
  return ShownChange(
    fence: rig.manual.writeFence(),
    eventId: event.eventId,
    undo: event.undoOf == null,
  );
}

void main() {
  test('Collector uses distinct required items and skips explicitly optional objectives', () {
    final snapshot = collectorSnapshot(
      objectives: [
        collectorHandIn(collectorItemA, optional: null),
        collectorHandIn(collectorItemB),
        collectorHandIn('unlisted optional', optional: true),
      ],
    );
    expect(
      CollectorCatalog.read(
        snapshot.progressCatalog,
        snapshot.items,
      )?.byItem.keys,
      unorderedEquals([collectorItemA, collectorItemB]),
    );
  });

  test('missing, ambiguous and unsupported Collector catalog facts yield no partial list', () {
    final a = collectorHandIn(collectorItemA);
    for (final snapshot in [
      collectorSnapshot(includeCollector: false),
      collectorSnapshot(
        otherTasks: [
          CatalogTask(
            id: 'another',
            name: 'Collector',
            normalizedName: 'collector',
          ),
        ],
      ),
      collectorSnapshot(objectives: []),
      collectorSnapshot(
        objectives: [collectorHandIn(collectorItemA, optional: true)],
      ),
      collectorSnapshot(objectives: [a, collectorHandIn('missing')]),
      collectorSnapshot(
        objectives: [
          a,
          collectorHandIn(collectorItemA, objectiveId: 'other'),
        ],
      ),
      collectorSnapshot(
        objectives: [a, collectorHandIn(collectorItemB, count: null)],
      ),
      collectorSnapshot(
        objectives: [a, collectorHandIn(collectorItemB, count: 2)],
      ),
      collectorSnapshot(
        objectives: [
          a,
          collectorHandIn(
            collectorItemB,
            alternatives: [collectorItemA, collectorItemB],
          ),
        ],
      ),
    ]) {
      expect(
        CollectorCatalog.read(snapshot.progressCatalog, snapshot.items),
        isNull,
      );
    }
  });

  test("a saved Collector mark leaves Scanner's Keep decision and remaining need unchanged", () async {
    final snapshot = collectorSnapshot();
    final rig = QuestTestRig();
    addTearDown(rig.close);
    await rig.start(snapshot, attach: true);
    await rig.manual.setTaskState(collectorQuestId, ProgressTaskStatus.started);
    final advice = ProgressAuthority(rig.reader);
    addTearDown(advice.dispose);
    await rig.when(
      () =>
          advice.facts?.taskState(collectorQuestId) ==
          ProgressTaskStatus.started,
    );
    final item = snapshot.items[collectorItemA]!;
    ItemDecision inspect() => const DecisionEngine().evaluate(
      item,
      InspectionContext(
        mode: GameMode.pvp,
        now: rig.now,
        catalog: snapshot,
        progress: advice.facts,
        fir: FirState.yes,
      ),
    );
    expect(inspect().recommendation, Recommendation.keep);
    expect(await _mark(rig, true), isA<ProgressWritten>());
    await _waitMark(rig, true);
    expect(inspect().recommendation, Recommendation.keep);
    expect(inspect().reasons.single.remaining, 1);
    final objective =
        snapshot.progressCatalog!.tasksById[collectorQuestId]!.objectives.first;
    expect(readQuestObjective(objective, rig.manual.winners).done, isNull);
    await rig.manual.setObjectiveComplete(objective.id, true);
    await rig.when(() => advice.facts?.objectiveComplete(objective.id) == true);
    expect(inspect().recommendation, Recommendation.trader);
    expect(inspect().reasons.single.state, NeedState.satisfied);
  });

  test('mark, unmark, Undo and Redo follow committed readback', () async {
    final rig = QuestTestRig();
    addTearDown(rig.close);
    await rig.start(collectorSnapshot(), attach: true);
    final target = collectorFoundTarget(collectorItemA);
    for (final found in [true, false]) {
      expect(await _mark(rig, found), isA<ProgressWritten>());
      await _waitMark(rig, found);
    }
    for (final found in [true, false]) {
      expect(
        await rig.manual.undoOrRedo(target, shown: _shown(rig)),
        isA<ProgressWritten>(),
      );
      await _waitMark(rig, found);
    }
    expect(rig.manual.winners.keys, [target]);
  });

  test('a mark survives reopen in only the original mode and wipe', () async {
    final directory = await Directory.systemTemp.createTemp('collector-found-');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/progress.sqlite');
    QuestTestRig open() =>
        QuestTestRig(database: BlackgridDatabase(NativeDatabase(file)));
    final initial = open();
    late final ProgressScope scope;
    try {
      await initial.start(collectorSnapshot(), attach: true);
      expect(await _mark(initial, true), isA<ProgressWritten>());
      await _waitMark(initial, true);
      scope = initial.manual.scope!;
    } finally {
      await initial.close();
    }
    final rig = open();
    addTearDown(rig.close);
    await rig.start(collectorSnapshot(), attach: true);
    final target = collectorFoundTarget(collectorItemA);
    expect(rig.manual.scope, scope);
    expect(rig.manual.value(target), const ProgressBoolean(true));
    await rig.start(collectorSnapshot(mode: GameMode.pve));
    await rig.when(() => rig.manual.projectionCurrent);
    expect(rig.manual.value(target), const ProgressUnset());
    await rig.use(GameMode.pvp);
    await _waitMark(rig, true);
    await rig.newWipe();
    await rig.when(
      () => rig.manual.projectionCurrent && rig.manual.scope != scope,
    );
    expect(rig.manual.value(target), const ProgressUnset());
    final history = await rig.database.readProgressHistory(scope);
    expect(
      (history as ProgressSuccess<ProgressHistoryPage>)
          .value
          .events
          .single
          .value,
      const ProgressBoolean(true),
    );
  });

  test('the first Collector or Lightkeeper write excludes the other until readback', () async {
    for (final collectorFirst in [true, false]) {
      final rig = QuestTestRig();
      try {
        await rig.start(collectorSnapshot(), attach: true);
        final resume = await _holdQueue(rig);
        Future<ProgressWriteOutcome> access() => rig.manual
            .setLightkeeperAccess(true, fence: rig.manual.writeFence());
        final first = collectorFirst ? _mark(rig, true) : access();
        late Future<ProgressWriteOutcome> second;
        try {
          second = collectorFirst ? access() : _mark(rig, true);
          expect(
            rig.manual.pending(
              collectorFirst
                  ? playerLightkeeperAccessTarget
                  : collectorFoundTarget(collectorItemA),
            ),
            isFalse,
          );
        } finally {
          resume();
        }
        expect(await first, isA<ProgressWritten>());
        expect(await second, isA<ProgressWriteDropped>());
        await rig.log.settled;
        await rig.when(() => rig.manual.projectionCurrent);
        expect(rig.manual.winners, hasLength(1));
        expect(
          await (collectorFirst ? access() : _mark(rig, true)),
          isA<ProgressWritten>(),
        );
      } finally {
        await rig.close();
      }
    }
  });

  test(
    'queued edits drop when scope or item changes and reject a replaced winner',
    () async {
      final rig = QuestTestRig();
      addTearDown(rig.close);
      await rig.start(collectorSnapshot(), attach: true);
      await rig.newWipe();
      await rig.when(() => rig.manual.projectionCurrent);
      final target = collectorFoundTarget(collectorItemA);
      final resume = await _holdQueue(rig);
      final inOldCatalog = _mark(rig, true);
      try {
        await rig.refresh(
          collectorSnapshot(objectives: [collectorHandIn(collectorItemB)]),
        );
      } finally {
        resume();
      }
      expect(await inOldCatalog, isA<ProgressWriteDropped>());
      expect(rig.manual.value(target), const ProgressUnset());
      await rig.refresh(collectorSnapshot());
      expect(await _mark(rig, true), isA<ProgressWritten>());
      await _waitMark(rig, true);
      final shown = _shown(rig);
      final release = await _holdQueue(rig);
      final replacement = rig.log.appendManual(
        GameMode.pvp,
        target,
        const ProgressBoolean(false),
      );
      final undo = rig.manual.undoOrRedo(target, shown: shown);
      release();
      expect(await replacement, isA<ProgressSuccess<ProgressEvent>>());
      expect(
        await undo,
        isA<ProgressWriteFailed>().having(
          (e) => e.kind,
          'kind',
          FailureKind.conflict,
        ),
      );
      await _waitMark(rig, false);
      final oldScope = rig.manual.scope;
      final unfenced = rig.manual.writeFence();
      await rig.newWipe();
      await rig.when(
        () => rig.manual.projectionCurrent && rig.manual.scope != oldScope,
      );
      expect(
        await rig.manual.setCollectorFound(
          collectorItemA,
          true,
          fence: unfenced,
        ),
        isA<ProgressWriteDropped>(),
      );
      expect(rig.manual.winners, isEmpty);
    },
  );
}
