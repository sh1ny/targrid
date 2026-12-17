import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/application/manual_progress_controller.dart'
    show playerLevelTarget;
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/local_progress.dart';
import 'package:targrid/domain/local_progress_store.dart';
import 'package:targrid/ui/ember/progress_bar.dart';
import 'package:targrid/ui/ember/theme_access.dart';
import 'package:targrid/ui/quests/quests_screen.dart' show QuestView;
import 'package:targrid_progress/targrid_progress.dart';

import '../../support/m1_widget_harness.dart';
import '../../support/pump_async.dart';
import '../../support/quest_corrections_fixture.dart';
import '../../support/quest_shell_fixture.dart';
import '../../support/quest_test_rig.dart';
import 'quest_widget_harness.dart';

final _fence = CatalogTraderLevels(
  id: 'fence',
  name: 'Fence',
  levels: [0, 1, 2],
  levelRequirements: const {
    1: (playerLevel: 15, standing: 0.2, commerce: 1200),
    2: (playerLevel: 20, standing: 0.0, commerce: 0),
  },
);
const _loyalty = ProgressTarget(
  kind: ProgressEntityKind.trader,
  id: 'fence',
  field: ProgressField.loyalty,
);
final _pane = find.byKey(const ValueKey('quest-progress'));
final _accessBox = find.byKey(
  const ValueKey('quest-progress-lightkeeper-access'),
);
final _search = find.widgetWithText(TextField, 'Find quest or reward item');
final _viewport = find.byKey(const ValueKey('quest-viewport'));

Finder _inProgress(String text) =>
    find.descendant(of: _pane, matching: find.text(text));

Finder _count(String text) =>
    find.descendant(of: _pane, matching: find.bySemanticsLabel(text));

Finder _goalBar(String name) => find.descendant(
  of: find.byKey(ValueKey('quest-progress-goal-$name')),
  matching: find.byType(EmberProgressBar),
);

Future<void> _progress(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('quest-view-progress')));
  await tester.pumpAndSettle();
  expect(_pane, findsOneWidget);
}

Future<void> _tree(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('quest-view-tree')));
  await tester.pumpAndSettle();
}

Future<void> _showTrader(WidgetTester tester, {String id = 'fence'}) async {
  final scroll = find.byKey(const ValueKey('quest-progress-scroll'));
  await tester.scrollUntilVisible(
    find.byKey(ValueKey('quest-progress-trader-$id')),
    140,
    scrollable: find.descendant(of: scroll, matching: find.byType(Scrollable)),
  );
  await tester.pumpAndSettle();
}

QuestTestRig _rig({QuestWidgetDatabase? database}) {
  final rig = QuestTestRig(database: database);
  addTearDown(rig.close);
  return rig;
}

CatalogSnapshot _snapshot({bool cycle = false}) => questSnapshot(
  traders: [_fence],
  tasks: [
    quest(
      'a',
      trader: 'fence',
      kappa: true,
      prerequisites: cycle ? [needs('b')] : [],
    ),
    quest(
      'b',
      trader: 'fence',
      lightkeeper: true,
      prerequisites: cycle ? [needs('a')] : [],
    ),
  ],
);

// Frozen all-false Lightkeeper flags reproduce the missing Seasonal root.
CatalogSnapshot _seasonalSnapshot() => questSnapshot(
  mode: GameMode.seasonal,
  traders: [
    _fence,
    CatalogTraderLevels(id: 'lightkeeper', name: 'Lightkeeper', levels: [1]),
  ],
  tasks: [
    for (final id in ['logged', 'manual', 'failed', 'absent'])
      quest(id, trader: 'fence', kappa: true, lightkeeper: false),
  ],
);

Future<void> _tapAccess(
  WidgetTester tester,
  QuestTestRig rig,
  Finder action,
) async {
  await tester.ensureVisible(action);
  await tester.tap(action);
  await pumpUntilComplete(tester, () => rig.log.settled);
  await tester.pumpAndSettle();
}

Future<void> _recordLoyalty(QuestTestRig rig, int level) async {
  await rig.manual.setLoyalty('fence', level);
  await rig.log.settled;
  expect(rig.manual.failure(_loyalty), isNull);
  expect(rig.manual.disabledReason, isNull);
  await rig
      .when(() => rig.manual.value(_loyalty) == ProgressInteger(level))
      .timeout(const Duration(seconds: 15));
}

ScrollPosition _horizontal(WidgetTester tester) => tester
    .stateList<ScrollableState>(
      find.descendant(of: _viewport, matching: find.byType(Scrollable)),
    )
    .singleWhere((state) => state.position.axis == Axis.horizontal)
    .position;

void main() {
  testWidgets(
    'Kappa open counts agree with the shared statuses and first lock reason',
    (tester) async {
      final rig = _rig();
      CatalogTask entry(
        String id, {
        int? level = 1,
        bool? kappa = true,
        bool restartable = false,
        List<TaskPrerequisite> prerequisites = const [],
      }) => CatalogTask(
        id: id,
        name: id,
        traderId: 'fence',
        faction: TaskFaction.any,
        minPlayerLevel: level,
        kappaRequired: kappa,
        restartable: restartable,
        lightkeeperRequired: false,
        availableDelaySecondsMin: 0,
        availableDelaySecondsMax: 0,
        traderRequirements: const [],
        prerequisites: prerequisites,
        alternatives: const [],
        otherRequirements: const [],
      );

      await tester.runAsync(() async {
        await rig.start(
          questSnapshot(
            traders: [_fence],
            tasks: [
              entry('available'),
              entry('active', level: 50),
              entry(
                'level lock',
                level: 30,
                prerequisites: [needs('available')],
              ),
              entry(
                'prerequisite lock',
                level: null,
                prerequisites: [needs('available')],
              ),
              entry('unchecked level', level: null),
              entry('can restart', restartable: true),
              entry('terminal failure'),
              entry('finished'),
              entry('not Kappa', kappa: false),
              entry('membership unknown', kappa: null),
            ],
          ),
          attach: true,
        );
        await rig.manual.setLevel('20');
        await rig.when(
          () =>
              rig.manual.projectionCurrent &&
              rig.manual.value(playerLevelTarget) == const ProgressInteger(20),
        );
        await mark(rig, 'active', ProgressTaskStatus.started);
        await mark(rig, 'can restart', ProgressTaskStatus.failed);
        await mark(rig, 'terminal failure', ProgressTaskStatus.failed);
        await mark(rig, 'finished', ProgressTaskStatus.finished);
      });
      await pumpQuests(tester, rig.quests);
      await _progress(tester);

      for (final (label, count) in [
        ('Available now', '2'),
        ('Active', '1'),
        ('Need a higher level', '1'),
        ('Prerequisite quests', '1'),
        ('Player level unchecked', '1'),
      ]) {
        expect(_inProgress(label), findsOneWidget);
        final row = find
            .ancestor(of: _inProgress(label), matching: find.byType(Row))
            .first;
        expect(
          find.descendant(of: row, matching: find.text(count)),
          findsOneWidget,
          reason: label,
        );
      }
      expect(_count('1 of 8 listed quests finished'), findsOneWidget);
      expect(_inProgress('Show the path'), findsNothing);
    },
  );

  testWidgets(
    'Progress shows the Settings level or Unknown without an editor',
    (tester) async {
      final rig = _rig();
      await tester.runAsync(() => rig.start(_snapshot(), attach: true));
      await pumpQuests(tester, rig.quests);
      await _progress(tester);
      expect(_inProgress('Level: Unknown'), findsOneWidget);
      await tester.runAsync(() async {
        await rig.manual.setLevel('34');
        await rig.when(
          () =>
              rig.manual.projectionCurrent &&
              rig.manual.value(playerLevelTarget) == const ProgressInteger(34),
        );
      });
      await tester.pumpAndSettle();
      expect(_inProgress('Level 34'), findsOneWidget);
      expect(
        find.descendant(of: _pane, matching: find.byType(TextField)),
        findsNothing,
      );
    },
  );

  testWidgets(
    'reading another wipe never shows stale level or open Kappa counts',
    (tester) async {
      final store = QuestWidgetDatabase();
      final rig = _rig(database: store);
      await tester.runAsync(() async {
        await rig.start(_snapshot(), attach: true);
        await rig.manual.setLevel('42');
        await rig.when(
          () =>
              rig.manual.projectionCurrent &&
              rig.manual.value(playerLevelTarget) == const ProgressInteger(42),
        );
        await mark(rig, 'a', ProgressTaskStatus.started);
      });
      await pumpQuests(tester, rig.quests);
      await _progress(tester);
      expect(_inProgress('Level 42'), findsOneWidget);
      expect(_inProgress('Active'), findsOneWidget);
      final read = QuestIoGate();
      addTearDown(read.release);
      store.nextRead = read;
      late Future<void> change;
      await tester.runAsync(() async {
        change = rig.newWipe();
        await read.entered;
      });
      try {
        await tester.pump();
        expect(_inProgress('Level 42'), findsNothing);
        expect(_inProgress('Level: Unknown'), findsOneWidget);
        expect(_inProgress('Active'), findsNothing);
        expect(_inProgress('Open quests: Unknown'), findsOneWidget);
      } finally {
        read.release();
        await tester.runAsync(() async {
          await change;
          await rig.log.settled;
        });
      }
    },
  );

  testWidgets('goal cards show partial and complete recorded quest counts', (
    tester,
  ) async {
    final rig = _rig();
    await tester.runAsync(() async {
      await rig.start(
        questSnapshot(
          traders: [_fence],
          tasks: [
            for (var i = 0; i < 4; i++)
              quest('q$i', trader: 'fence', kappa: true, lightkeeper: false),
            for (var i = 0; i < 2; i++)
              quest('lk$i', trader: 'fence', kappa: false, lightkeeper: true),
          ],
        ),
        attach: true,
      );
      for (final id in ['q0', 'lk0', 'lk1']) {
        await mark(rig, id, ProgressTaskStatus.finished);
      }
    });
    await pumpQuests(tester, rig.quests);
    await _progress(tester);

    expect(_count('1 of 4 listed quests finished'), findsOneWidget);
    expect(_count('2 of 2 required quests finished'), findsOneWidget);
    final kappa = tester.widget<EmberProgressBar>(_goalBar('Kappa'));
    final lightkeeper = tester.widget<EmberProgressBar>(
      _goalBar('Lightkeeper'),
    );
    expect((kappa.done, kappa.total, kappa.headline), (1, 4, true));
    expect(
      (lightkeeper.done, lightkeeper.total, lightkeeper.allowComplete),
      (2, 2, true),
    );
  });

  testWidgets('unchecked flags keep a full Kappa bar neutral', (tester) async {
    final rig = _rig();
    await tester.runAsync(() async {
      await rig.start(_snapshot(), attach: true);
      await mark(rig, 'a', ProgressTaskStatus.finished);
    });
    await pumpQuests(tester, rig.quests);
    await _progress(tester);

    expect(_count('1 of 1 listed quest finished'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('quest-progress-goal-Kappa')),
        matching: find.text('1 unchecked'),
      ),
      findsOneWidget,
    );
    final kappa = tester.widget<EmberProgressBar>(_goalBar('Kappa'));
    expect((kappa.done, kappa.total, kappa.allowComplete), (1, 1, false));
  });

  for (final unreadable in [false, true]) {
    testWidgets(
      'unknown, unavailable and zero totals do not paint a goal bar ($unreadable)',
      (tester) async {
        final store = QuestWidgetDatabase();
        final rig = _rig(database: store);
        final data = unreadable
            ? _snapshot()
            : questSnapshot(
                traders: [_fence],
                tasks: [
                  quest('a', trader: 'fence', kappa: false, lightkeeper: false),
                ],
              );
        await tester.runAsync(() async {
          await rig.start(data, attach: !unreadable);
          if (unreadable) {
            await rig.newWipe();
            store.readFailure = const ProgressStorageFailure('Read failed.');
            rig.manual.attach();
            await rig.when(() => rig.manual.progressUnavailableReason != null);
          }
        });
        await pumpQuests(tester, rig.quests);
        await _progress(tester);

        expect(
          _inProgress(
            unreadable
                ? 'Finished quests unknown · 1 listed quest'
                : '0 of 0 listed quests finished',
          ),
          findsOneWidget,
        );
        expect(
          _inProgress(
            unreadable
                ? 'Finished quests unknown · 1 required quest'
                : 'Requirements unavailable for this mode',
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: _pane, matching: find.byType(EmberProgressBar)),
          findsNothing,
        );
      },
    );
  }

  testWidgets(
    'Seasonal goals explain missing requirements and count only Kappa finishes',
    (tester) async {
      final rig = _rig();
      await tester.runAsync(() async {
        await rig.start(_seasonalSnapshot(), attach: true);
        await mark(rig, 'manual', ProgressTaskStatus.finished);
        rig.logState('logged', ProgressTaskStatus.finished, rig.now, 1);
        rig.logState('failed', ProgressTaskStatus.failed, rig.now, 2);
        await rig.when(
          () =>
              rig.quests.recordedState('logged') ==
                  ProgressTaskStatus.finished &&
              rig.quests.recordedState('failed') == ProgressTaskStatus.failed,
        );
      });
      rig.quests.chooseQuest('absent');
      await pumpQuests(tester, rig.quests, inspector: true);
      expect(find.text('Lightkeeper: not checked'), findsOneWidget);
      expect(find.text('Lightkeeper: not required'), findsNothing);
      await _progress(tester);
      expect(
        _inProgress('Requirements unavailable for this mode'),
        findsOneWidget,
      );
      expect(_inProgress('0 of 0 required quests finished'), findsNothing);
      expect(_inProgress('0 unchecked'), findsNothing);
      expect(_count('2 of 4 listed quests finished'), findsOneWidget);
      expect(
        _count(
          "This count excludes trader loyalty, player level and Collector's item hand-ins.",
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('quest-progress-trader-lightkeeper')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Lightkeeper access can be checked, unchecked and undone without changing quests',
    (tester) async {
      late final QuestTestRig rig;
      final store = QuestWidgetDatabase(
        progressClock: () =>
            rig.now = rig.now.add(const Duration(milliseconds: 1)),
      );
      rig = QuestTestRig(database: store);
      addPumpedTearDown(tester, rig.close);
      await tester.runAsync(() async {
        await rig.start(_seasonalSnapshot(), attach: true);
        await mark(rig, 'manual', ProgressTaskStatus.finished);
      });
      await pumpQuests(tester, rig.quests);
      await _progress(tester);
      final undo = _inProgress('Undo access change');
      final redo = _inProgress('Redo access change');
      final manual = _inProgress('Set by you. Targrid does not verify access.');
      final notSet = _inProgress('Not set by you.');

      expect(tester.widget<Checkbox>(_accessBox).value, isFalse);
      expect(notSet, findsOneWidget);
      await _tapAccess(tester, rig, _accessBox);
      expect(tester.widget<Checkbox>(_accessBox).value, isTrue);
      expect(manual, findsOneWidget);
      expect(_inProgress('Clear'), findsNothing);
      await _tapAccess(tester, rig, undo);
      expect(tester.widget<Checkbox>(_accessBox).value, isFalse);
      expect(notSet, findsOneWidget);
      expect(manual, findsNothing);
      await _tapAccess(tester, rig, redo);
      expect(tester.widget<Checkbox>(_accessBox).value, isTrue);
      await _tapAccess(tester, rig, _accessBox);
      expect(tester.widget<Checkbox>(_accessBox).value, isFalse);
      expect(manual, findsOneWidget);
      expect(notSet, findsNothing);
      await _tapAccess(tester, rig, undo);
      expect(tester.widget<Checkbox>(_accessBox).value, isTrue);
      expect(_count('1 of 4 listed quests finished'), findsOneWidget);
      expect(rig.quests.recordedState('manual'), ProgressTaskStatus.finished);
      expect(rig.quests.recordedState('absent'), isNull);
      expect(
        find.byKey(const ValueKey('quest-progress-trader-lightkeeper')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Lightkeeper access waits for committed readback before another action',
    (tester) async {
      final store = QuestWidgetDatabase();
      final rig = QuestTestRig(database: store);
      addPumpedTearDown(tester, rig.close);
      await tester.runAsync(() async {
        await rig.start(_seasonalSnapshot(), attach: true);
        await mark(rig, 'manual', ProgressTaskStatus.finished);
      });
      await pumpQuests(tester, rig.quests);
      await _progress(tester);
      await _tapAccess(tester, rig, _accessBox);

      final read = QuestIoGate();
      addTearDown(read.release);
      store.nextRead = read;
      final undo = find.widgetWithText(OutlinedButton, 'Undo access change');
      final pressUndo = tester.widget<OutlinedButton>(undo).onPressed!;
      await tester.runAsync(() async {
        pressUndo();
        await read.entered;
      });
      await tester.pump();

      expect(tester.widget<Checkbox>(_accessBox).value, isTrue);
      expect(tester.widget<Checkbox>(_accessBox).onChanged, isNull);
      expect(tester.widget<OutlinedButton>(undo).onPressed, isNull);
      read.release();
      await pumpUntilComplete(tester, () => rig.log.settled);
      await tester.pumpAndSettle();
      expect(tester.widget<Checkbox>(_accessBox).value, isFalse);
      expect(tester.widget<Checkbox>(_accessBox).onChanged, isNotNull);
    },
  );

  testWidgets(
    'Lightkeeper access reports write and undo failures without changing value',
    (tester) async {
      final store = QuestWidgetDatabase();
      final rig = QuestTestRig(database: store);
      addPumpedTearDown(tester, rig.close);
      await tester.runAsync(() async {
        await rig.start(_seasonalSnapshot(), attach: true);
        await mark(rig, 'manual', ProgressTaskStatus.finished);
      });
      await pumpQuests(tester, rig.quests);
      await _progress(tester);
      await _tapAccess(tester, rig, _accessBox);

      store.appendFailure = const ProgressBusy();
      await _tapAccess(tester, rig, _accessBox);
      expect(_inProgress('Not saved: Local progress is busy.'), findsOneWidget);
      expect(tester.widget<Checkbox>(_accessBox).value, isTrue);
      store.undoFailure = const ProgressStorageFailure('Disk is full.');
      await _tapAccess(tester, rig, _inProgress('Undo access change'));
      expect(_inProgress('Not saved: Disk is full.'), findsOneWidget);
      expect(tester.widget<Checkbox>(_accessBox).value, isTrue);
      final history = await tester.runAsync(
        () => rig.log.enqueueProgress(
          () => store.readProgressHistory(rig.manual.scope!),
        ),
      );
      expect(
        (history! as ProgressSuccess<ProgressHistoryPage>).value.events,
        hasLength(2),
      );
    },
  );

  testWidgets(
    'Progress shows goals and loyalty and preserves the Tree selection and scroll',
    (tester) async {
      final rig = _rig();
      await tester.runAsync(() async {
        await rig.start(
          questSnapshot(
            traders: [_fence],
            items: [marker],
            tasks: [
              for (var i = 0; i < 8; i++)
                quest(
                  'q$i',
                  trader: 'fence',
                  kappa: true,
                  lightkeeper: i == 0 ? true : null,
                  finish: i == 0
                      ? [const CatalogItemReward(itemId: 'marker', quantity: 1)]
                      : [],
                  prerequisites: i == 0 ? [] : [needs('q${i - 1}')],
                ),
            ],
          ),
          attach: true,
        );
        await mark(rig, 'q0', ProgressTaskStatus.finished);
        await _recordLoyalty(rig, 0);
      });
      rig.quests.chooseReward('marker');
      rig.quests.selectQuest('q0');
      await pumpQuests(tester, rig.quests);
      await tester.pumpAndSettle();
      expect(_viewport, findsOneWidget);
      await tester.drag(_viewport, const Offset(-300, 0));
      await tester.pumpAndSettle();
      final offset = _horizontal(tester).pixels;
      expect(offset, greaterThan(0));

      await _progress(tester);
      expect(_viewport, findsNothing);
      expect(_search, findsNothing);
      expect(
        tester
            .widget<Focus>(
              find.byKey(
                const ValueKey('quest-graph-focus'),
                skipOffstage: false,
              ),
            )
            .focusNode!
            .canRequestFocus,
        isFalse,
      );
      expect(_inProgress('Kappa'), findsOneWidget);
      expect(_inProgress('Lightkeeper'), findsOneWidget);
      expect(_count('1 of 8 listed quests finished'), findsOneWidget);
      expect(_count('1 of 1 required quest finished'), findsOneWidget);
      expect(_inProgress('7 unchecked'), findsOneWidget);
      await _showTrader(tester);
      expect(_inProgress('LL0'), findsOneWidget);

      await _tree(tester);
      expect(rig.quests.selectedId, 'q0');
      expect(rig.quests.rewardItemId, 'marker');
      expect(_horizontal(tester).pixels, offset);
    },
  );

  testWidgets('loyalty pips use catalog ranks without guessing unknown ranks', (
    tester,
  ) async {
    final rig = _rig();
    await tester.runAsync(() async {
      await rig.start(
        questSnapshot(
          traders: [
            CatalogTraderLevels(
              id: 'fence',
              name: 'Fence',
              levels: [0, 2, 4],
              levelRequirements: const {
                2: (playerLevel: 15, standing: 0.2, commerce: null),
              },
            ),
            CatalogTraderLevels(id: 'missing', name: 'No rank', levels: [1, 2]),
          ],
          tasks: [quest('a', trader: 'fence')],
        ),
        attach: true,
      );
      await _recordLoyalty(rig, 0);
    });
    await pumpQuests(tester, rig.quests);
    await _progress(tester);

    final fence = find.byKey(const ValueKey('quest-progress-trader-fence'));
    final missing = find.byKey(const ValueKey('quest-progress-trader-missing'));
    await _showTrader(tester);
    expect(
      find.descendant(of: fence, matching: find.text('LL0')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: fence, matching: find.text('LL2')),
      findsOneWidget,
    );
    expect(_inProgress('Player level: 15'), findsOneWidget);
    expect(_inProgress('Standing: 0.20'), findsOneWidget);
    final colors = tester.element(fence).ember;
    for (final (rank, fill) in [
      (0, colors.inkSecondary),
      (2, colors.press),
      (4, colors.press),
    ]) {
      final pip = find.descendant(
        of: fence,
        matching: find.byKey(ValueKey('quest-progress-pip-$rank')),
      );
      expect(
        (tester.widget<DecoratedBox>(pip).decoration as BoxDecoration).color,
        fill,
      );
    }
    await _showTrader(tester, id: 'missing');
    expect(
      find.descendant(of: missing, matching: find.text('Unknown')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: missing,
        matching: find.byKey(const ValueKey('quest-progress-pip-1')),
      ),
      findsNothing,
    );
    expect(
      find.descendant(of: missing, matching: find.text('LL2')),
      findsNothing,
    );
  });

  testWidgets(
    'lists next player level and standing, never spending or a standing input',
    (tester) async {
      final rig = _rig();
      await tester.runAsync(() => rig.start(_snapshot(), attach: true));
      await pumpQuests(tester, rig.quests);
      await tester.runAsync(() => _recordLoyalty(rig, 0));
      await _progress(tester);
      await _showTrader(tester);
      expect(_inProgress('LL1'), findsOneWidget);
      expect(_inProgress('Player level: 15'), findsOneWidget);
      expect(_inProgress('Standing: 0.20'), findsOneWidget);
      expect(
        find.descendant(of: _pane, matching: find.byType(TextField)),
        findsNothing,
      );
      expect(
        find.descendant(
          of: _pane,
          matching: find.textContaining(
            RegExp('commerce|spent|1200|met', caseSensitive: false),
          ),
        ),
        findsNothing,
      );
    },
  );

  testWidgets('unknown current and highest level do not show a target', (
    tester,
  ) async {
    final rig = _rig();
    await tester.runAsync(() => rig.start(_snapshot(), attach: true));
    await pumpQuests(tester, rig.quests);
    await _progress(tester);
    await _showTrader(tester);
    expect(_inProgress('Unknown'), findsOneWidget);
    expect(_inProgress('LL1'), findsNothing);
    expect(_inProgress('No next loyalty level'), findsNothing);

    await tester.runAsync(() => _recordLoyalty(rig, 2));
    await tester.pumpAndSettle();
    expect(_inProgress('LL2'), findsOneWidget);
    expect(_inProgress('No next loyalty level'), findsOneWidget);
    final fence = find.byKey(const ValueKey('quest-progress-trader-fence'));
    for (final rank in [0, 1, 2]) {
      final pip = find.descendant(
        of: fence,
        matching: find.byKey(ValueKey('quest-progress-pip-$rank')),
      );
      expect(
        (tester.widget<DecoratedBox>(pip).decoration as BoxDecoration).color,
        tester.element(fence).ember.ok,
      );
    }
    expect(
      find.descendant(of: _pane, matching: find.textContaining('Standing:')),
      findsNothing,
    );
  });

  testWidgets('Progress does not show facts from an earlier mode or wipe', (
    tester,
  ) async {
    final store = QuestWidgetDatabase();
    final rig = _rig(database: store);
    await tester.runAsync(() async {
      await rig.start(_snapshot(), attach: true);
      await mark(rig, 'a', ProgressTaskStatus.finished);
      await _recordLoyalty(rig, 0);
    });
    await pumpQuests(tester, rig.quests);
    await _progress(tester);
    expect(_count('1 of 1 listed quest finished'), findsOneWidget);
    await _showTrader(tester);
    expect(_inProgress('LL0'), findsOneWidget);
    await _tapAccess(tester, rig, _accessBox);
    expect(tester.widget<Checkbox>(_accessBox).value, isTrue);

    late QuestIoGate read;
    late Future<void> switching;
    await tester.runAsync(() async {
      read = QuestIoGate();
      store.nextRead = read;
      switching = rig.newWipe();
      await read.entered.timeout(const Duration(seconds: 15));
    });
    addTearDown(read.release);
    await tester.pump();
    await _showTrader(tester);
    expect(_inProgress('LL0'), findsNothing);
    expect(_inProgress('Unknown'), findsOneWidget);
    expect(_count('1 of 1 listed quest finished'), findsNothing);
    expect(tester.widget<Checkbox>(_accessBox).value, isFalse);
    expect(tester.widget<Checkbox>(_accessBox).onChanged, isNull);
    await tester.runAsync(() async {
      read.release();
      await switching;
      await rig.log.settled;
    });

    await tester.runAsync(() => rig.use(GameMode.pve));
    await tester.pumpAndSettle();
    expect(find.text('No quest data for PvE yet'), findsOneWidget);
    expect(find.text('Fence'), findsNothing);
    expect(find.text('Kappa'), findsNothing);
  });

  testWidgets('Progress counts corrected flags and a handed-off finish once', (
    tester,
  ) async {
    const local = 'local-quest:fixture-buttons';
    const official = 'official-buttons';
    const title = 'FIXTURE ONLY: Count buttons';
    final rig = QuestTestRig(
      loadQuestCorrections: () async => questCorrectionsFixture(
        corrections: [
          {
            'mode': 'pvp',
            'key': local,
            'gameVersion': '0.0.0-fixture',
            'observedOn': '2000-01-01',
            'kind': 'missing',
            'title': title,
            'traderId': 'fence',
            'facts': {'kappaRequired': true, 'lightkeeperRequired': false},
          },
          {
            'mode': 'pvp',
            'key': 'local-quest:fixture-patch',
            'gameVersion': '0.0.0-fixture',
            'observedOn': '2000-01-01',
            'kind': 'patch',
            'catalogId': 'patched',
            'facts': {'lightkeeperRequired': true},
          },
        ],
      ),
    );
    addTearDown(rig.close);
    CatalogSnapshot source({required bool caughtUp}) => CatalogSnapshot(
      mode: GameMode.pvp,
      revision: 'quest-corrections-fixture',
      observedAt: rig.now,
      items: const {},
      traders: const {'fence': CatalogTrader(id: 'fence', name: 'Fence')},
      requirements: const [],
      progressCatalog: ProgressCatalog(
        traders: [_fence],
        stations: const [],
        tasks: [
          quest('patched', trader: 'fence', kappa: false, lightkeeper: false),
          if (caughtUp)
            quest(
              official,
              trader: 'fence',
              name: title,
              kappa: true,
              lightkeeper: false,
            ),
        ],
      ),
    );

    void expectGoalCounts() {
      for (final (name, count) in [
        ('Kappa', '1 of 1 listed quest finished'),
        ('Lightkeeper', '0 of 1 required quest finished'),
      ]) {
        final goalRow = find.byKey(ValueKey('quest-progress-goal-$name'));
        expect(
          find.descendant(of: goalRow, matching: find.bySemanticsLabel(count)),
          findsOneWidget,
        );
      }
    }

    await tester.runAsync(() async {
      await rig.start(source(caughtUp: false), attach: true);
      expect(rig.manual.progressCatalog?.tasksById, contains(local));
      await mark(
        rig,
        local,
        ProgressTaskStatus.finished,
      ).timeout(const Duration(seconds: 30));
    });
    rig.quests.chooseQuest('patched');
    await pumpQuests(tester, rig.quests, inspector: true);
    expect(find.text('Lightkeeper: required'), findsOneWidget);
    rig.quests.chooseQuest(local);
    await tester.pump();
    expect(find.text('Lightkeeper: not required'), findsNothing);
    await _progress(tester);
    expectGoalCounts();

    await tester.runAsync(() async {
      await rig.refresh(source(caughtUp: true));
      await rig
          .when(
            () =>
                rig.quests.recordedState(official) ==
                ProgressTaskStatus.finished,
          )
          .timeout(const Duration(seconds: 30));
    });
    await tester.pumpAndSettle();
    expectGoalCounts();
  });

  testWidgets('invalid Tree does not hide Progress', (tester) async {
    final rig = _rig();
    await tester.runAsync(() async {
      await rig.start(_snapshot(cycle: true), attach: true);
      await _recordLoyalty(rig, 0);
    });
    await pumpQuests(tester, rig.quests);
    expect(
      find.text("Quest prerequisites in this data can't be drawn"),
      findsOneWidget,
    );
    await _progress(tester);
    expect(_count('0 of 1 listed quest finished'), findsOneWidget);
    expect(_count('0 of 1 required quest finished'), findsOneWidget);
    await _showTrader(tester);
    expect(_inProgress('LL0'), findsOneWidget);
  });

  for (final cycle in [false, true]) {
    testWidgets(
      'read failure leaves catalog counts and names the failure ($cycle)',
      (tester) async {
        final store = QuestWidgetDatabase();
        final rig = _rig(database: store);
        await tester.runAsync(() async {
          await rig.start(_snapshot(cycle: cycle));
          await rig.newWipe();
          store.readFailure = const ProgressStorageFailure(
            'Progress file locked.',
          );
          rig.manual.attach();
          await rig.when(() => rig.manual.progressUnavailableReason != null);
        });
        await pumpQuests(tester, rig.quests);
        await _progress(tester);
        expect(
          _inProgress('Finished quests unknown · 1 required quest'),
          findsOneWidget,
        );
        expect(
          _inProgress('Finished quests unknown · 1 listed quest'),
          findsOneWidget,
        );
        expect(tester.widget<Checkbox>(_accessBox).onChanged, isNull);
        expect(_inProgress('1 unchecked'), findsNWidgets(2));
        await _showTrader(tester);
        expect(_inProgress('Unknown'), findsOneWidget);
        expect(
          _inProgress('Check Local progress in Settings.'),
          findsOneWidget,
        );
        expect(find.textContaining('Progress file locked.'), findsNothing);
      },
    );
  }

  testWidgets('next loyalty keeps known, zero and unknown standing unchecked', (
    tester,
  ) async {
    final app = await pumpM1(tester);
    await installQuestCatalog(
      tester,
      app,
      questSnapshot(
        traders: [
          _fence,
          CatalogTraderLevels(
            id: 'missing',
            name: 'Missing threshold',
            levels: [1, 2],
          ),
        ],
        tasks: [quest('a', trader: 'fence')],
      ),
    );
    await pumpUntilComplete(tester, () async {
      expect(
        await app.services.settings.setFenceReputation(GameMode.pvp, 6),
        isTrue,
      );
      await app.services.manualProgress.setLoyalty('fence', 1);
      await app.services.manualProgress.setLoyalty('missing', 1);
      await app.services.localProgress.settled;
    });
    await tester.tap(find.byKey(const ValueKey('nav-quests')));
    await tester.pumpAndSettle();
    await _progress(tester);
    expect(_inProgress('Standing: 0.00'), findsOneWidget);
    expect(_inProgress('Standing: Unknown'), findsOneWidget);
    expect(_inProgress('Unchecked'), findsNWidgets(2));
    expect(
      _inProgress(
        "Standing is unchecked because the game logs don't record it.",
      ),
      findsOneWidget,
    );
  });

  testWidgets('Kappa count explanation opens from keyboard focus', (
    tester,
  ) async {
    final rig = _rig();
    await tester.runAsync(() => rig.start(_snapshot(), attach: true));
    await pumpQuests(tester, rig.quests);
    await _progress(tester);
    final tooltip = find.byWidgetPredicate(
      (widget) =>
          widget is Tooltip && (widget.message?.contains('Collector') ?? false),
    );
    final message = tester.widget<Tooltip>(tooltip).message!;
    final explanation = find.text(message, findRichText: true);
    expect(explanation, findsNothing);
    Focus.of(tester.element(tooltip)).requestFocus();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(explanation, findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(explanation, findsNothing);
  });

  testWidgets('Recorded level meets next loyalty requirement', (tester) async {
    final rig = QuestTestRig();
    addTearDown(rig.close);
    await tester.runAsync(() async {
      await rig.start(
        questSnapshot(
          traders: [_fence],
          tasks: [quest('a', trader: 'fence')],
        ),
        attach: true,
      );
      await _recordLoyalty(rig, 0);
      await rig.manual.setLevel('14');
      await rig.when(
        () => rig.manual.value(playerLevelTarget) == const ProgressInteger(14),
      );
    });
    await pumpQuests(tester, rig.quests);
    await _progress(tester);
    await _showTrader(tester);
    final requirement = _inProgress('Player level: 15');
    expect(tester.widget<Text>(requirement).semanticsLabel, isNull);
    await tester.runAsync(() async {
      await rig.manual.setLevel('15');
      await rig.when(
        () => rig.manual.value(playerLevelTarget) == const ProgressInteger(15),
      );
    });
    await tester.pumpAndSettle();
    final levelText = tester.widget<Text>(requirement);
    expect(levelText.semanticsLabel, 'Player level requirement met: 15');
    expect(levelText.style!.color, tester.element(requirement).blackgrid.okInk);
    expect(_inProgress('Unchecked'), findsOneWidget);
  });

  testWidgets('Ctrl F on Progress returns to Tree and focuses search', (
    tester,
  ) async {
    final app = await pumpM1(tester);
    await installQuestCatalog(tester, app, _snapshot());
    await tester.tap(find.byKey(const ValueKey('nav-quests')));
    await tester.pumpAndSettle();
    await _tree(tester);
    final inspector = find.byKey(const ValueKey('quest-inspector'));
    app.services.questTree.chooseQuest('a');
    await tester.pumpAndSettle();
    expect(inspector, findsOneWidget);
    final selected = find.descendant(of: inspector, matching: find.text('a'));
    expect(selected, findsOneWidget);
    await _progress(tester);
    expect(inspector, findsNothing);
    await chooseQuestView(tester, QuestView.tree);
    expect(inspector, findsOneWidget);
    expect(selected, findsOneWidget);
    await _progress(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    final editable = find.descendant(
      of: _search,
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(editable).focusNode.hasFocus, isTrue);
    expect(_pane, findsNothing);
    expect(find.byKey(const ValueKey('shell-inspector')), findsOneWidget);
    expect(find.byKey(const ValueKey('inspector-scrim')), findsNothing);
  });

  testWidgets('Progress hides and restores the compact Inspector', (
    tester,
  ) async {
    final app = await pumpM1(tester, size: const Size(960, 720));
    await installQuestCatalog(tester, app, _snapshot());
    await tester.tap(find.byKey(const ValueKey('nav-quests')));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyI);
    await tester.pumpAndSettle();
    final inspector = find.byKey(const ValueKey('shell-inspector'));
    final scrim = find.byKey(const ValueKey('inspector-scrim'));
    final toggle = find.byKey(const ValueKey('inspector-toggle'));
    expect(inspector.hitTestable(), findsOneWidget);
    expect(scrim, findsOneWidget);

    await chooseQuestView(tester, QuestView.progress);
    expect(toggle, findsNothing);
    expect(inspector, findsNothing);
    expect(scrim, findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyI);
    await tester.pumpAndSettle();
    expect(_pane, findsOneWidget);
    expect(inspector, findsNothing);

    await chooseQuestView(tester, QuestView.list);
    expect(inspector.hitTestable(), findsOneWidget);
    expect(scrim, findsOneWidget);
    expect(FocusScope.of(tester.element(inspector)).hasFocus, isTrue);

    await chooseQuestView(tester, QuestView.progress);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    final editable = find.descendant(
      of: _search,
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(editable).focusNode.hasFocus, isTrue);
    expect(inspector, findsNothing);

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    await chooseQuestView(tester, QuestView.progress);
    await tester.tap(find.byKey(const ValueKey('top-search-opener')));
    await tester.pumpAndSettle();
    final query = find.byKey(const ValueKey('palette-query'));
    await tester.enterText(query, 'Inspector');
    await tester.pumpAndSettle();
    Finder command(String id) =>
        find.byKey(ValueKey('palette-row-commands-$id'));
    expect(command('inspector'), findsNothing);
    await tester.enterText(query, 'Find in Quests');
    await tester.pumpAndSettle();
    await tester.tap(command('questSearch'));
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(editable).focusNode.hasFocus, isTrue);
    expect(inspector, findsNothing);
  });

  testWidgets('inspector quest link returns to Tree and reveals its quest', (
    tester,
  ) async {
    final app = await pumpM1(tester);
    await installQuestCatalog(
      tester,
      app,
      questSnapshot(
        traders: traders,
        tasks: [
          quest('quality', name: 'Quality Standard'),
          quest(
            'airmail',
            name: 'Airmail',
            trader: 'mechanic',
            prerequisites: [needs('quality')],
          ),
        ],
      ),
    );
    await tester.tap(find.byKey(const ValueKey('nav-quests')));
    await tester.pumpAndSettle();
    await chooseQuestView(tester, QuestView.tree);
    app.services.questTree.openQuest('airmail');
    await tester.pumpAndSettle();
    final link = find.byKey(const ValueKey('quest-inspector-path-quality'));
    expect(link, findsOneWidget);
    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(_pane, findsNothing);
    expect(app.services.questTree.currentTrader?.id, 'therapist');
    expect(app.services.questTree.selectedId, 'quality');
    expect(
      tester.getRect(_viewport).contains(tester.getCenter(node('quality'))),
      isTrue,
    );
  });
}
