import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/application/collector_catalog.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/local_progress.dart';
import 'package:targrid/domain/local_progress_store.dart';
import 'package:targrid/ui/quests/quests_screen.dart' show QuestView;
import 'package:targrid_progress/targrid_progress.dart' show CatalogTask;

import '../../support/collector_fixture.dart';
import '../../support/fake_item_icon_cache.dart';
import '../../support/pump_async.dart';
import '../../support/quest_test_rig.dart';
import 'quest_widget_harness.dart';

final _toggle = find.byKey(const ValueKey('collector-toggle'));
final _access = find.widgetWithText(
  CheckboxListTile,
  'I have Lightkeeper access',
);
final _progress = find.byKey(const ValueKey('quest-progress-scroll'));

const _handInNote =
    "Hand-ins are unknown unless you recorded them. The game logs don't include them.";

Finder _row(String id) => find.byKey(ValueKey('collector-row-$id'));
Finder _check(String id) =>
    find.descendant(of: _row(id), matching: find.byType(CheckboxListTile));
Finder _undo(String id) => find.byKey(ValueKey('collector-undo-$id'));
Finder _scroll() =>
    find.descendant(of: _progress, matching: find.byType(Scrollable));

Future<QuestTestRig> _openProgress(
  WidgetTester tester, {
  CatalogSnapshot? snapshot,
  QuestWidgetDatabase? store,
  FakeItemIconCache? cache,
  bool attach = true,
  bool expanded = true,
}) async {
  late final QuestTestRig rig;
  rig = QuestTestRig(
    database:
        store ??
        QuestWidgetDatabase(
          progressClock: () =>
              rig.now = rig.now.add(const Duration(milliseconds: 1)),
        ),
  );
  addPumpedTearDown(tester, rig.close);
  await tester.runAsync(
    () => rig.start(snapshot ?? collectorSnapshot(), attach: attach),
  );
  await pumpQuests(tester, rig.quests, pictures: cache);
  await chooseQuestView(tester, QuestView.progress);
  if (expanded) await _toggleList(tester);
  return rig;
}

Future<void> _toggleList(WidgetTester tester) async {
  await tester.ensureVisible(_toggle);
  await tester.tap(_toggle);
  await tester.pumpAndSettle();
}

Future<void> _act(WidgetTester tester, QuestTestRig rig, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await _finishReadback(tester, rig);
}

Future<void> _finishReadback(WidgetTester tester, QuestTestRig rig) async {
  await pumpUntilComplete(tester, () => rig.log.settled);
  await pumpUntilComplete(tester, () => rig.when(() => !rig.manual.loading));
  await tester.pumpAndSettle();
}

Future<void> _focus(WidgetTester tester, FocusNode node) async {
  node.requestFocus();
  await tester.pump();
  expect(node.hasFocus, isTrue);
}

CheckboxListTile _box(WidgetTester tester, String id) =>
    tester.widget<CheckboxListTile>(_check(id));

void main() {
  testWidgets('Collector announces one disclosure button with its state', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      await _openProgress(tester, expanded: false);
      for (final expanded in [false, true]) {
        final node = tester.getSemantics(_toggle);
        expect(node.label, contains('Collector items found'));
        expect(node.label, contains('None marked yet'));
        expect(
          node,
          isSemantics(
            isButton: true,
            hasExpandedState: true,
            isExpanded: expanded,
            hasTapAction: true,
          ),
        );
        await _toggleList(tester);
      }
    } finally {
      semantics.dispose();
    }
  });

  testWidgets(
    'marking one item replaces None marked yet without changing Unknown hand-ins',
    (tester) async {
      final rig = await _openProgress(tester, expanded: false);
      expect(find.text('Collector items found'), findsOneWidget);
      expect(find.text('None marked yet'), findsOneWidget);
      expect(find.text('Alpha token'), findsNothing);
      await _toggleList(tester);
      expect(find.text(_handInNote), findsOneWidget);
      expect(find.text('Hand-in: Unknown'), findsNothing);
      await _act(tester, rig, find.text('Alpha token'));
      expect(find.text('1 of 2'), findsOneWidget);
      expect(find.text(_handInNote), findsOneWidget);
      expect(find.text('Hand-in: Unknown'), findsNothing);
      expect(_box(tester, collectorItemA).value, isTrue);
      expect(_box(tester, collectorItemB).value, isFalse);
    },
  );

  testWidgets('only the last saved change gets Undo without moving rows', (
    tester,
  ) async {
    final rig = await _openProgress(tester);
    final rows = [_row(collectorItemA), _row(collectorItemB)];
    List<Rect> bounds() => [
      for (final finder in [
        ...rows,
        find.text('Alpha token'),
        find.text('Beta token'),
      ])
        tester.getRect(finder),
    ];

    Future<void> tap(Finder control) async {
      await tester.tap(control);
      await _finishReadback(tester, rig);
    }

    final original = bounds();
    await tap(find.text('Alpha token'));
    expect(bounds(), original);
    expect(_undo(collectorItemA), findsOneWidget);
    expect(_undo(collectorItemB), findsNothing);
    await tap(find.text('Beta token'));
    expect(bounds(), original);
    expect(_undo(collectorItemA), findsNothing);
    expect(_undo(collectorItemB), findsOneWidget);
    expect(find.byTooltip('Undo Beta token found mark'), findsOneWidget);

    await tap(_undo(collectorItemB));
    expect(bounds(), original);
    expect(find.byTooltip('Redo Beta token found mark'), findsOneWidget);
    expect(find.text('1 of 2'), findsOneWidget);
    await _toggleList(tester);
    await _toggleList(tester);
    expect(_undo(collectorItemA), findsNothing);
    expect(_undo(collectorItemB), findsNothing);
    expect(_box(tester, collectorItemA).value, isTrue);
  });

  testWidgets(
    'recorded complete stays found once after undoing the manual mark',
    (tester) async {
      final rig = await _openProgress(tester);
      await _act(tester, rig, _check(collectorItemA));
      await tester.runAsync(() async {
        await rig.manual.setObjectiveComplete('$collectorItemA-hand-in', true);
        await rig.log.settled;
      });
      await tester.pumpAndSettle();
      expect(find.text('Hand-in: Recorded complete'), findsOneWidget);
      expect(_box(tester, collectorItemA).value, isTrue);
      expect(find.text('1 of 2'), findsOneWidget);
      await _act(tester, rig, _undo(collectorItemA));
      expect(
        rig.manual.value(collectorFoundTarget(collectorItemA)),
        isA<ProgressUnset>(),
      );
      expect(find.text('1 of 2'), findsOneWidget);
      expect(_box(tester, collectorItemA).value, isTrue);
    },
  );

  testWidgets('recorded incomplete is distinct from an unknown hand-in', (
    tester,
  ) async {
    final rig = await _openProgress(tester);
    await tester.runAsync(() async {
      await rig.manual.setObjectiveComplete('$collectorItemA-hand-in', false);
      await rig.log.settled;
    });
    await tester.pumpAndSettle();
    expect(find.text('Hand-in: Recorded incomplete'), findsOneWidget);
    expect(find.text(_handInNote), findsOneWidget);
    expect(find.text('Hand-in: Unknown'), findsNothing);
    expect(find.text('None marked yet'), findsOneWidget);
  });

  testWidgets(
    'unavailable catalog and unreadable marks explain different states',
    (tester) async {
      final store = QuestWidgetDatabase();
      final rig = await _openProgress(
        tester,
        store: store,
        snapshot: collectorSnapshot(includeCollector: false),
        expanded: false,
      );
      expect(find.text('Unavailable for this mode'), findsOneWidget);
      expect(_toggle, findsNothing);
      await tester.runAsync(() => rig.refresh(collectorSnapshot()));
      await _finishReadback(tester, rig);
      await _toggleList(tester);
      await _act(tester, rig, _check(collectorItemA));
      await _toggleList(tester);

      Future<void> failRead() async {
        store.readFailure = const ProgressStorageFailure('Read failed.');
        rig.reader.refreshManual();
        await _finishReadback(tester, rig);
        expect(find.text("Progress can't be read for PvP"), findsOneWidget);
        expect(
          find.descendant(of: _toggle, matching: find.text('Unknown')),
          findsOneWidget,
        );
      }

      await failRead();
      expect(
        find.text('Unavailable: Progress could not be read.'),
        findsOneWidget,
      );
      final button = find.descendant(
        of: _toggle,
        matching: find.byType(OutlinedButton),
      );
      final focus = tester.widget<OutlinedButton>(button).focusNode!;
      await _focus(tester, focus);
      final semantics = tester.ensureSemantics();
      try {
        await tester.pump();
        expect(
          tester.getSemantics(_toggle),
          isSemantics(
            label: 'Collector items found. Unknown',
            hint: 'Progress could not be read.',
            isFocusable: true,
            isFocused: true,
            hasEnabledState: true,
            isEnabled: false,
            hasTapAction: false,
          ),
        );
      } finally {
        semantics.dispose();
      }
      await tester.tap(_toggle);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(_row(collectorItemA), findsNothing);

      final read = QuestIoGate();
      addTearDown(read.release);
      store.readFailure = null;
      store.nextRead = read;
      try {
        rig.reader.refreshManual();
        await pumpUntilComplete(tester, () => read.entered);
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
        expect(_row(collectorItemA), findsNothing);
        expect(focus.hasFocus, isTrue);
      } finally {
        read.release();
        await _finishReadback(tester, rig);
      }
      expect(rig.manual.projectionCurrent, isTrue);
      expect(find.text('1 of 2'), findsOneWidget);
      expect(focus.hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      final rowA = _row(collectorItemA);
      final rowB = _row(collectorItemB);
      expect(tester.getTopLeft(rowB).dy, lessThan(tester.getTopLeft(rowA).dy));
      expect(_box(tester, collectorItemA).value, isTrue);

      await failRead();
      expect(tester.getTopLeft(rowB).dy, lessThan(tester.getTopLeft(rowA).dy));
      expect(_box(tester, collectorItemA).onChanged, isNull);
      expect(_box(tester, collectorItemA).tristate, isTrue);
      expect(_box(tester, collectorItemA).value, isNull);
      final unknown = tester.ensureSemantics();
      try {
        await tester.pump();
        expect(
          find.bySemanticsLabel(
            'Alpha token. Found: Unknown. Hand-in: Unknown',
          ),
          findsOneWidget,
        );
      } finally {
        unknown.dispose();
      }
      expect(_undo(collectorItemA), findsNothing);
      store.readFailure = null;
      rig.reader.refreshManual();
      await _finishReadback(tester, rig);
      expect(tester.getTopLeft(rowB).dy, lessThan(tester.getTopLeft(rowA).dy));
      expect(_box(tester, collectorItemA).value, isTrue);
    },
  );

  testWidgets(
    'a closed Collector explains why it cannot open during readback',
    (tester) async {
      final store = QuestWidgetDatabase();
      final rig = await _openProgress(tester, store: store, expanded: false);
      final read = QuestIoGate();
      addTearDown(read.release);
      store.nextRead = read;
      try {
        await pumpUntilComplete(tester, () async {
          await rig.newWipe();
          await read.entered;
        });
        await tester.pump();
        expect(
          find.text('Unavailable: Local progress is still loading.'),
          findsOneWidget,
        );
        await _toggleList(tester);
        expect(_row(collectorItemA), findsNothing);
      } finally {
        read.release();
        await _finishReadback(tester, rig);
      }
      expect(
        find.text('Unavailable: Local progress is still loading.'),
        findsNothing,
      );
      await _toggleList(tester);
      expect(_row(collectorItemA), findsOneWidget);
    },
  );

  testWidgets(
    'a shared hand-in record stays Unknown but a manual find counts',
    (tester) async {
      const shared = ProgressTarget(
        kind: ProgressEntityKind.objective,
        id: '$collectorItemA-hand-in',
        field: ProgressField.complete,
      );
      final rig = await _openProgress(
        tester,
        snapshot: collectorSnapshot(
          otherTasks: [
            CatalogTask(
              id: 'other-quest',
              name: 'Another hand-in',
              traderId: 'fence',
              objectives: [
                collectorHandIn(collectorItemB, objectiveId: shared.id),
              ],
            ),
          ],
        ),
      );
      late ProgressResult<ProgressEvent> result;
      await pumpUntilComplete(tester, () async {
        result = await rig.log.appendManual(
          GameMode.pvp,
          shared,
          const ProgressBoolean(true),
        );
      });
      expect(result, isA<ProgressSuccess<ProgressEvent>>());
      await _finishReadback(tester, rig);
      expect(rig.manual.value(shared), const ProgressBoolean(true));
      final handIn = find.descendant(
        of: _row(collectorItemA),
        matching: find.text('Hand-in: Unknown'),
      );
      expect(handIn, findsOneWidget);
      expect(find.text('None marked yet'), findsOneWidget);
      expect(_box(tester, collectorItemA).value, isFalse);
      await _act(tester, rig, _check(collectorItemA));
      expect(handIn, findsOneWidget);
      expect(find.text('1 of 2'), findsOneWidget);
      expect(_box(tester, collectorItemA).value, isTrue);
    },
  );

  testWidgets(
    'finished Collector does not imply a count of found or handed-in items',
    (tester) async {
      final rig = await _openProgress(tester);
      await _act(tester, rig, _check(collectorItemA));
      await tester.runAsync(
        () => mark(rig, collectorQuestId, ProgressTaskStatus.finished),
      );
      await tester.pumpAndSettle();
      expect(find.text('Collector finished'), findsOneWidget);
      expect(find.text('1 of 2'), findsNothing);
      expect(_toggle, findsNothing);
      expect(_row(collectorItemA), findsNothing);
    },
  );

  testWidgets('the row keeps focus and only reopening reorders the marks', (
    tester,
  ) async {
    final rig = await _openProgress(tester);
    final rowA = _row(collectorItemA);
    final rowB = _row(collectorItemB);
    final focus = _box(tester, collectorItemA).focusNode!;
    await tester.ensureVisible(rowA);
    expect(tester.getTopLeft(rowA).dy, lessThan(tester.getTopLeft(rowB).dy));
    await _focus(tester, focus);
    final semantics = tester.ensureSemantics();
    try {
      await tester.pump();
      expect(
        find.bySemanticsLabel('Alpha token. Hand-in: Unknown'),
        findsOneWidget,
      );
    } finally {
      semantics.dispose();
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await _finishReadback(tester, rig);
    expect(find.text('1 of 2'), findsOneWidget);
    expect(focus.hasFocus, isTrue);
    expect(tester.getTopLeft(rowA).dy, lessThan(tester.getTopLeft(rowB).dy));
    await _toggleList(tester);
    await _toggleList(tester);
    expect(tester.getTopLeft(rowB).dy, lessThan(tester.getTopLeft(rowA).dy));
  });

  testWidgets(
    'keyboard Undo and Redo keep focus and row order through readback',
    (tester) async {
      final store = QuestWidgetDatabase();
      final rig = await _openProgress(tester, store: store);
      await _act(tester, rig, _check(collectorItemA));
      final action = _undo(collectorItemA);
      await tester.ensureVisible(action);
      final focus = tester.widget<IconButton>(action).focusNode!;
      await _focus(tester, focus);
      final gate = QuestIoGate();
      addTearDown(gate.release);
      store.nextRead = gate;
      final target = collectorFoundTarget(collectorItemA);
      try {
        expect(rig.manual.pending(target), isFalse);
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        expect(rig.manual.pending(target), isTrue);
        await pumpUntilComplete(
          tester,
          () => Future.any([
            gate.entered,
            rig.when(() => !rig.manual.pending(target)),
          ]),
        );
        expect(store.nextRead, isNull, reason: rig.manual.failure(target));
        expect(focus.hasFocus, isTrue);
        expect(_box(tester, collectorItemA).value, isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
      } finally {
        gate.release();
        await _finishReadback(tester, rig);
      }
      expect(find.text('None marked yet'), findsOneWidget);
      expect(focus.hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await _finishReadback(tester, rig);
      expect(find.text('1 of 2'), findsOneWidget);
      expect(focus.hasFocus, isTrue);
      expect(
        tester.getTopLeft(_row(collectorItemA)).dy,
        lessThan(tester.getTopLeft(_row(collectorItemB)).dy),
      );
    },
  );

  testWidgets('the first mark holds sibling rows until its wipe is read back', (
    tester,
  ) async {
    final store = QuestWidgetDatabase();
    final rig = await _openProgress(tester, store: store);
    final append = QuestIoGate();
    final read = QuestIoGate();
    addTearDown(append.release);
    addTearDown(read.release);
    store.nextAppend = append;
    store.nextRead = read;
    await tester.ensureVisible(_row(collectorItemA));
    try {
      await tester.tap(_check(collectorItemA));
      await pumpUntilComplete(tester, () => append.entered);
      expect(tester.widget<CheckboxListTile>(_access).onChanged, isNull);
      final sibling = _box(tester, collectorItemB).focusNode!;
      await _focus(tester, sibling);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(rig.manual.pending(collectorFoundTarget(collectorItemB)), isFalse);
      append.release();
      await pumpUntilComplete(tester, () => read.entered);
      expect(_box(tester, collectorItemA).value, isNull);
      expect(sibling.hasFocus, isTrue);
    } finally {
      append.release();
      read.release();
      await _finishReadback(tester, rig);
    }
    expect(_box(tester, collectorItemA).value, isTrue);
    expect(tester.widget<CheckboxListTile>(_access).onChanged, isNotNull);
    await _act(tester, rig, _check(collectorItemB));
    expect(find.text('2 of 2'), findsOneWidget);
  });

  testWidgets('failed save or compensation preserves the row and count', (
    tester,
  ) async {
    final store = QuestWidgetDatabase();
    final rig = await _openProgress(tester, store: store);
    store.appendFailure = const ProgressBusy();
    await _act(tester, rig, _check(collectorItemA));
    expect(find.text('None marked yet'), findsOneWidget);
    expect(find.text('Not saved: Local progress is busy.'), findsOneWidget);
    expect(tester.widget<CheckboxListTile>(_access).onChanged, isNotNull);
    await _act(tester, rig, _check(collectorItemA));
    store.undoFailure = const ProgressStorageFailure('Disk is full.');
    await _act(tester, rig, _undo(collectorItemA));
    expect(find.text('1 of 2'), findsOneWidget);
    expect(find.text('Not saved: Disk is full.'), findsOneWidget);
    expect(_box(tester, collectorItemA).value, isTrue);
  });

  testWidgets(
    'scope or catalog replacement closes the checklist but the first wipe does not',
    (tester) async {
      final rig = await _openProgress(tester);
      await _act(tester, rig, _check(collectorItemA));
      expect(_row(collectorItemA), findsOneWidget);
      await tester.runAsync(() async {
        await rig.newWipe();
        await rig.when(() => rig.manual.projectionCurrent);
      });
      await tester.pumpAndSettle();
      expect(_row(collectorItemA), findsNothing);
      expect(find.text('None marked yet'), findsOneWidget);
      await _toggleList(tester);
      await tester.runAsync(
        () => rig.refresh(
          collectorSnapshot(objectives: [collectorHandIn(collectorItemB)]),
        ),
      );
      await tester.pumpAndSettle();
      expect(_row(collectorItemB), findsNothing);
      await _toggleList(tester);
      expect(_row(collectorItemA), findsNothing);
      expect(_row(collectorItemB), findsOneWidget);
    },
  );

  testWidgets('mode alone closes an open checklist with the same items', (
    tester,
  ) async {
    final rig = await _openProgress(tester);
    expect(_row(collectorItemA), findsOneWidget);
    expect(rig.manual.activeCycleId, isNull);
    await tester.runAsync(
      () => rig.start(collectorSnapshot(mode: GameMode.pve)),
    );
    await _finishReadback(tester, rig);
    expect(rig.manual.projectionCurrent, isTrue);
    expect(rig.manual.activeCycleId, isNull);
    expect(_row(collectorItemA), findsNothing);
    await _toggleList(tester);
    expect(_row(collectorItemA), findsOneWidget);
    expect(_row(collectorItemB), findsOneWidget);
  });

  testWidgets('collapsed and fully clipped Collector rows hold no item icons', (
    tester,
  ) async {
    final cache = FakeItemIconCache();
    final items = [
      for (var index = 0; index < 18; index++)
        collectorItem(
          'token-$index',
          'Token ${index.toString().padLeft(2, '0')}',
        ),
    ];
    await _openProgress(
      tester,
      cache: cache,
      snapshot: collectorSnapshot(items: items),
      expanded: false,
    );
    expect(cache.acquires, isEmpty);
    await _toggleList(tester);
    await tester.ensureVisible(_row('token-0'));
    await tester.pumpAndSettle();
    final first = cache.leasesFor('token-0').last;
    expect(cache.acquires, contains(('token-0', items.first.iconLink)));
    expect(first.released, isFalse);
    expect(cache.leasesFor('token-17'), isEmpty);
    await tester.scrollUntilVisible(
      _row('token-17'),
      150,
      scrollable: _scroll(),
    );
    await tester.pumpAndSettle();
    expect(first.released, isTrue);
    expect(cache.leasesFor('token-17').last.released, isFalse);
    tester.state<ScrollableState>(_scroll()).position.jumpTo(0);
    await tester.pumpAndSettle();
    await _toggleList(tester);
    expect(cache.leases.every((lease) => lease.released), isTrue);
  });
}
