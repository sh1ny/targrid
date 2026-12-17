import 'dart:async';

import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/local_progress.dart';
import 'package:targrid/domain/local_progress_store.dart';
import 'package:targrid/ui/ember/ember_theme.dart';
import 'package:targrid/ui/ember/ember_icon.dart';
import 'package:targrid/ui/ember/view_states.dart';
import 'package:targrid/ui/map_quests_section.dart';
import 'package:targrid/ui/quests/quest_canvas.dart';
import 'package:targrid/ui/quests/quest_visuals.dart';
import 'package:targrid/ui/trader_badge.dart';
import 'package:targrid_progress/targrid_progress.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/quest_test_rig.dart';
import '../../support/fake_item_icon_cache.dart';
import '../../support/rendered_text_style.dart';

import 'package:targrid/ui/quests/quests_screen.dart' show QuestView;

import '../../support/real_fonts.dart';
import 'quest_widget_harness.dart';

const _reward = CatalogItemReward(itemId: 'marker', quantity: 2);

QuestTestRig _rig({QuestWidgetDatabase? store}) {
  final h = QuestTestRig(database: store);
  addTearDown(h.close);
  return h;
}

CatalogSnapshot _graph({
  bool chain = true,
  List<CatalogTraderLevels>? roster,
}) => questSnapshot(
  traders: roster ?? traders,
  items: [marker],
  tasks: [
    quest('quality', name: 'Quality Standard'),
    quest('hidden', name: 'A hidden job', trader: 'unlisted'),
    quest(
      'airmail',
      name: 'Airmail',
      trader: 'mechanic',
      prerequisites: [needs('quality'), needs('hidden')],
    ),
    quest(
      'signal',
      name: 'Signal',
      trader: 'mechanic',
      prerequisites: chain ? [needs('airmail')] : const [],
    ),
    quest('supply', name: 'Supplies', trader: 'mechanic', finish: [_reward]),
  ],
);

Future<void> _start(
  WidgetTester tester,
  QuestTestRig h,
  CatalogSnapshot snapshot,
) async {
  await tester.runAsync(() => h.start(snapshot, attach: true));
}

void main() {
  testWidgets('quest-tree: Picker keeps all reward match counts', (
    tester,
  ) async {
    final h = _rig();
    await _start(tester, h, _graph());
    h.quests.switchTrader('mechanic');
    await pumpQuests(tester, h.quests);
    h.quests.chooseReward('marker');
    await tester.pumpAndSettle();
    expect(find.text('Rewards MS2000 marker · 1 quest'), findsOneWidget);
    final picker = find.byKey(const ValueKey('quest-trader-picker'));
    final count = find.byKey(const ValueKey('quest-trader-picker-label'));
    expect(
      find.descendant(
        of: count,
        matching: find.byTooltip('1 rewarding quests'),
      ),
      findsOneWidget,
    );
    await tester.tap(picker);
    await tester.pumpAndSettle();
    for (final (trader, matches) in [
      ('mechanic', 1),
      ('therapist', 0),
      ('other', 0),
    ]) {
      expect(
        find.descendant(
          of: find.byKey(ValueKey('quest-trader-$trader')),
          matching: find.byTooltip('$matches rewarding quests'),
        ),
        findsOneWidget,
      );
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Clear reward filter'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Rewards MS2000 marker'), findsNothing);
    expect(find.byTooltip('1 rewarding quests'), findsNothing);
    await tester.tap(picker);
    await tester.pumpAndSettle();
    expect(find.byTooltip('0 rewarding quests'), findsNothing);
  });
  for (final width in [960.0, 1081.0, 1920.0]) {
    testWidgets('recorded quest rings keep written state labels at $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.runAsync(loadRealFonts);
      final h = _rig();
      final cache = FakeItemIconCache();
      const portrait = 'https://assets.tarkov.dev/therapist.png';
      await _start(
        tester,
        h,
        _graph(
          roster: [
            CatalogTraderLevels(
              id: 'therapist',
              name: 'Therapist',
              portraitLink: portrait,
            ),
            traders[1],
          ],
        ),
      );
      h.quests.openQuest('quality');
      await pumpQuests(tester, h.quests, inspector: true, pictures: cache);
      await tester.pumpAndSettle();
      expect(cache.traderAcquires, List.filled(3, ('therapist', portrait)));
      expect(
        find.descendant(
          of: node('quality'),
          matching: find.byType(TraderBadge),
        ),
        findsOneWidget,
      );
      final inspector = find.byKey(const ValueKey('quest-inspector'));
      final ring = find.byKey(const ValueKey('trader-badge-ring'));
      expect(find.descendant(of: inspector, matching: ring), findsOneWidget);
      expect(
        find.descendant(of: inspector, matching: find.text('Locked')),
        findsOneWidget,
      );
      final (state, word) = width == 1081
          ? (ProgressTaskStatus.failed, 'Failed')
          : (ProgressTaskStatus.finished, 'Done');
      await tester.runAsync(() => mark(h, 'quality', state));
      await tester.pumpAndSettle();
      expect(find.descendant(of: inspector, matching: ring), findsOneWidget);
      expect(
        find.descendant(
          of: inspector,
          matching: find.text('$word · Set by hand'),
        ),
        findsWidgets,
      );
      await rightClick(tester, node('quality'));
      expect(cache.traderAcquires, List.filled(4, ('therapist', portrait)));
      expect(find.text('$word · Set by hand'), findsWidgets);
      expect(ring, findsNWidgets(3));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'Progress hides Tree leases and Tree uses the current mode link',
    (tester) async {
      final h = _rig();
      final cache = FakeItemIconCache();
      CatalogSnapshot snapshot(GameMode mode, String suffix) => questSnapshot(
        mode: mode,
        tasks: [quest('quality')],
        traders: [
          CatalogTraderLevels(
            id: 'therapist',
            name: 'Therapist',
            levels: [1, 2],
            portraitLink: 'https://assets.tarkov.dev/therapist-$suffix.png',
          ),
        ],
      );
      await _start(tester, h, snapshot(GameMode.pvp, 'pvp'));
      await pumpQuests(tester, h.quests, pictures: cache);
      await tester.pumpAndSettle();
      final treeLeases = cache.leases.toList();
      expect(treeLeases, hasLength(2));
      await tester.tap(find.text('Progress'));
      await tester.pumpAndSettle();
      expect(treeLeases.every((lease) => lease.released), isTrue);
      final scroll = find.byKey(const ValueKey('quest-progress-scroll'));
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('quest-progress-trader-therapist')),
        140,
        scrollable: find.descendant(
          of: scroll,
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      expect(cache.traderAcquires.skip(treeLeases.length), [
        ('therapist', 'https://assets.tarkov.dev/therapist-pvp.png'),
      ]);
      await tester.runAsync(() async {
        h.catalogInputs.snapshots[GameMode.pve] = snapshot(GameMode.pve, 'pve');
        await h.use(GameMode.pve);
      });
      await tester.pumpAndSettle();
      final before = cache.traderAcquires.length;
      await tester.tap(find.text('Tree'));
      await tester.pumpAndSettle();
      expect(cache.traderAcquires.skip(before), [
        ('therapist', 'https://assets.tarkov.dev/therapist-pve.png'),
        ('therapist', 'https://assets.tarkov.dev/therapist-pve.png'),
      ]);
      expect(find.byKey(const ValueKey('trader-badge-ring')), findsOneWidget);
    },
  );
  for (final brightness in Brightness.values) {
    testWidgets('a roomy empty Quests pane uses X23 in $brightness', (
      tester,
    ) async {
      await tester.runAsync(loadRealFonts);
      final h = _rig();
      await _start(tester, h, questSnapshot());
      await tester.runAsync(() => h.use(GameMode.pve));
      var opens = 0;
      await pumpQuests(
        tester,
        h.quests,
        brightness: brightness,
        onOpenItemData: () => opens++,
      );
      final empty = find.byType(EmberEmptyState);
      expect(empty, findsOneWidget);
      expect(find.text('No quest data for PvE yet'), findsOneWidget);
      expect(
        find.text(
          'Refresh item data in Settings to get the quests for this mode.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Open item data in Settings'));
      expect(opens, 1);
    });
  }

  testWidgets('unknown mode points to the top bar with no graph', (
    tester,
  ) async {
    final h = _rig();
    await _start(tester, h, questSnapshot());
    await tester.runAsync(() => h.use(GameMode.unknown));
    await pumpQuests(tester, h.quests);
    expect(find.text('Choose a game mode'), findsOneWidget);
    expect(
      find.descendant(
        of: find.widgetWithText(EmberEmptyState, 'Choose a game mode'),
        matching: find.byWidgetPredicate(
          (widget) => widget is EmberIcon && widget.glyph == EmberGlyph.target,
        ),
      ),
      findsOneWidget,
    );
    expect(find.text('Use the mode control in the top bar.'), findsOneWidget);
    expect(find.byKey(const Key('quest-viewport')), findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
  });

  testWidgets('quest loading uses still rows at the target height', (
    tester,
  ) async {
    await tester.runAsync(loadRealFonts);
    final h = _rig();
    await _start(
      tester,
      h,
      _graph(
        roster: [
          CatalogTraderLevels(
            id: 'therapist',
            name: 'Therapist',
            levels: [1, 2],
          ),
          traders.last,
        ],
      ),
    );
    await pumpQuests(tester, h.quests);
    final nodeHeight = tester.getSize(node('quality')).height;
    await chooseQuestView(tester, QuestView.progress);
    final loyalty = find.byKey(
      const ValueKey('quest-progress-trader-therapist'),
    );
    final scroll = find.descendant(
      of: find.byKey(const ValueKey('quest-progress-scroll')),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(loyalty, 120, scrollable: scroll);
    final loyaltyHeight = tester.getSize(loyalty).height;

    late Completer<CatalogSnapshot?> release;
    late Future<void> swap;
    await tester.runAsync(() async {
      release = Completer<CatalogSnapshot?>();
      h.catalogInputs.heldLoad = release.future;
      swap = h.use(GameMode.pve);
    });
    try {
      await pumpQuests(tester, h.quests);
      expect(node('quality'), findsNothing);
      expect(find.text('Loading quest data'), findsOneWidget);
      final placeholder = find.byType(EmberLoadingState);
      expect(placeholder, findsOneWidget);
      final firstRow = find
          .descendant(of: placeholder, matching: find.byType(Row))
          .first;
      expect(tester.getSize(firstRow).height, nodeHeight);
      final before = tester.getSize(placeholder);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.getSize(placeholder), before);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      await chooseQuestView(tester, QuestView.list);
      final list = tester.widget<EmberLoadingState>(placeholder);
      expect(list.picture, isTrue);
      final listBounds = tester.getSize(placeholder);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.getSize(placeholder), listBounds);
      await chooseQuestView(tester, QuestView.progress);
      expect(tester.getSize(firstRow).height, loyaltyHeight);
    } finally {
      await tester.runAsync(() async {
        release.complete(null);
        await swap;
        await h.log.settled;
      });
    }
    await tester.pumpAndSettle();
    expect(find.text('No quest data for PvE yet'), findsOneWidget);
  });

  testWidgets('usable List rows remain during refresh', (tester) async {
    await tester.runAsync(loadRealFonts);
    final h = _rig();
    final snapshot = _graph();
    await _start(tester, h, snapshot);
    await pumpQuests(tester, h.quests);
    await chooseQuestView(tester, QuestView.list);
    final rows = find.byKey(const ValueKey('quest-list-scroll'));
    expect(rows.hitTestable(), findsOneWidget);
    late Future<void> refreshing;
    final result = Completer<CatalogSnapshot>();
    await tester.runAsync(() async {
      h.catalogInputs.candidate = result.future;
      refreshing = h.catalog.refresh();
    });
    try {
      await tester.pump();
      expect(rows.hitTestable(), findsOneWidget);
      expect(find.byType(EmberLoadingState), findsNothing);
    } finally {
      result.complete(snapshot);
      await tester.runAsync(() => refreshing);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('quest-tree: Switching trader keeps the area', (tester) async {
    final h = _rig();
    await _start(tester, h, _graph());
    await pumpQuests(tester, h.quests);
    expect(node('quality'), findsOneWidget);
    expect(node('airmail'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('quest-trader-picker')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('quest-trader-mechanic')));
    await tester.pumpAndSettle();
    expect(find.text('Mechanic'), findsAtLeastNWidgets(2));
    expect(node('airmail'), findsOneWidget);
    final summary = find.text(
      '3 quests · 2 in chains · 1 standalone · 2 from other traders',
    );
    expectTabularGeist(renderedTextStyle(tester, summary));
    final chipCount = find.descendant(
      of: find.byKey(const ValueKey('quest-trader-picker-label')),
      matching: find.text('3'),
    );
    expectTabularGeist(renderedTextStyle(tester, chipCount));
    expect(find.text('Find quest or reward item'), findsOneWidget);
  });

  testWidgets('quest-tree: Cross-trader prerequisite', (tester) async {
    final h = _rig();
    await _start(tester, h, _graph());
    h.quests.switchTrader('mechanic');
    await pumpQuests(tester, h.quests);
    expect(
      find.descendant(
        of: node('quality'),
        matching: find.textContaining('Therapist'),
      ),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(node('quality')).dx,
      lessThan(tester.getTopLeft(node('airmail')).dx),
    );
  });

  testWidgets('quest-tree: Opening the owning trader', (tester) async {
    final h = _rig();
    await _start(tester, h, _graph());
    h.quests.switchTrader('mechanic');
    await pumpQuests(tester, h.quests, inspector: true);
    await clickNode(tester, node('quality'));
    await tester.pump();
    await tester.tap(find.text("Open in Therapist's quests"));
    await tester.pumpAndSettle();
    expect(node('airmail'), findsNothing);
    expect(node('quality'), findsOneWidget);
    expect(h.quests.selectedId, 'quality');
    expect(
      find.text('Nothing; this quest has no prerequisite'),
      findsOneWidget,
    );
  });

  testWidgets('quest-tree: Owning trader not in the catalog', (tester) async {
    final h = _rig();
    await _start(tester, h, _graph());
    h.quests.switchTrader('mechanic');
    await pumpQuests(tester, h.quests, inspector: true);
    expect(
      find.descendant(
        of: node('hidden'),
        matching: find.textContaining('Other trader'),
      ),
      findsOneWidget,
    );
    await clickNode(tester, node('hidden'));
    await tester.pump();
    expect(find.textContaining('Open in '), findsNothing);
  });

  testWidgets('quest-tree: Path highlight', (tester) async {
    final h = _rig();
    await _start(tester, h, _graph());
    h.quests.switchTrader('mechanic');
    await pumpQuests(tester, h.quests);
    await clickNode(tester, node('airmail'));
    await tester.pump();
    expect(_dimmed(tester, 'signal'), isTrue);
    expect(_dimmed(tester, 'supply'), isTrue);
    expect(_dimmed(tester, 'quality'), isFalse);
    expect(
      tester.getSemantics(_nodeSemantics('airmail')),
      matchesSemantics(
        label: 'Airmail, Locked',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
        hasTapAction: true,
      ),
    );
  });

  testWidgets('quest-tree: Clearing the selection', (tester) async {
    final h = _rig();
    await _start(tester, h, _graph());
    h.quests.switchTrader('mechanic');
    await pumpQuests(tester, h.quests);
    await clickNode(tester, node('airmail'));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(_dimmed(tester, 'supply'), isFalse);
    await clickNode(tester, node('airmail'));
    await tester.pump();
    final graph = tester.getRect(find.byKey(const ValueKey('quest-viewport')));
    await tester.tapAt(graph.bottomLeft + const Offset(10, -12));
    await tester.pump();
    expect(_dimmed(tester, 'signal'), isFalse);
  });

  testWidgets('quest-tree: States from the store', (tester) async {
    final h = _rig();
    await _start(
      tester,
      h,
      questSnapshot(
        tasks: [
          for (final id in ['start', 'finish', 'fail', 'empty']) quest(id),
        ],
      ),
    );
    await tester.runAsync(() async {
      await mark(h, 'finish', ProgressTaskStatus.finished);
      h.logState('start', ProgressTaskStatus.started, h.now, 1);
      h.logState('fail', ProgressTaskStatus.failed, h.now, 2);
      await h.when(
        () => h.quests.recordedState('fail') == ProgressTaskStatus.failed,
      );
    });
    await pumpQuests(tester, h.quests);
    for (final (id, word) in [
      ('start', 'Active'),
      ('finish', 'Done'),
      ('fail', 'Failed'),
      ('empty', 'Locked'),
    ]) {
      expect(
        find.descendant(
          of: node(id),
          matching: find.text(
            word == 'Finished'
                ? 'Done'
                : word == 'Unknown'
                ? 'Locked'
                : word,
          ),
        ),
        findsOneWidget,
      );
    }
  });

  testWidgets('quest-tree: Cleared state', (tester) async {
    final h = _rig();
    await _start(tester, h, questSnapshot(tasks: [quest('q')]));
    await tester.runAsync(() async {
      await mark(h, 'q', ProgressTaskStatus.finished);
      await mark(h, 'q', null);
    });
    await pumpQuests(tester, h.quests);
    expect(
      find.descendant(of: node('q'), matching: find.text('Locked')),
      findsOneWidget,
    );
  });

  testWidgets('quest-tree: Selection and filter together', (tester) async {
    final h = _rig();
    await _start(tester, h, _graph());
    h.quests.switchTrader('mechanic');
    h.quests.chooseReward('marker');
    await pumpQuests(tester, h.quests);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: node('supply'), matching: find.text('×2')),
      findsOneWidget,
    );
    expect(_dimmed(tester, 'airmail'), isTrue);
    await tester.ensureVisible(node('airmail'));
    await clickNode(tester, node('airmail'));
    await tester.pump();
    expect(
      find.descendant(of: node('supply'), matching: find.text('×2')),
      findsOneWidget,
    );
    expect(_dimmed(tester, 'supply'), isTrue);
    expect(_dimmed(tester, 'airmail'), isFalse);
    await tester.tap(find.byTooltip('Clear reward filter'));
    await tester.pump();
    expect(find.text('×2'), findsNothing);
    expect(_dimmed(tester, 'supply'), isTrue);
    expect(h.quests.selectedId, 'airmail');
  });

  testWidgets('quest-tree: Trader with no match', (tester) async {
    final h = _rig();
    final tasks = [
      quest('tiny', name: 'Only one'),
      for (var i = 0; i < 33; i++)
        quest(
          'm$i',
          trader: 'mechanic',
          prerequisites: [if (i > 0) needs('m${i - 1}')],
          finish: [if (i == 32) _reward],
        ),
    ];
    await _start(
      tester,
      h,
      questSnapshot(traders: traders, items: [marker], tasks: tasks),
    );
    h.quests.switchTrader('mechanic');
    h.quests.chooseReward('marker');
    await pumpQuests(tester, h.quests);
    await tester.pumpAndSettle();
    final right = tester
        .getRect(find.byKey(const ValueKey('quest-viewport')))
        .right;
    expect(tester.getRect(node('m32')).right, lessThanOrEqualTo(right));
    expect(tester.getRect(node('m0')).right, lessThan(0));
    await tester.tap(find.byKey(const ValueKey('quest-trader-picker')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('quest-trader-therapist')));
    await tester.pumpAndSettle();
    expect(
      find.text('No quests from Therapist reward MS2000 marker'),
      findsOneWidget,
    );
    expect(node('tiny').hitTestable(), findsOneWidget);
    expect(tester.getTopLeft(node('tiny')).dx, greaterThan(0));
  });

  testWidgets('quest-tree: Refresh in the same mode', (tester) async {
    final h = _rig();
    await _start(
      tester,
      h,
      questSnapshot(
        traders: traders,
        tasks: [
          quest('a'),
          quest('b', prerequisites: [needs('a')]),
          quest('stock'),
        ],
      ),
    );
    await pumpQuests(tester, h.quests);
    final old = tester.getTopLeft(node('stock')).dy;
    await tester.runAsync(
      () => h.refresh(
        questSnapshot(
          traders: traders,
          tasks: [
            quest('a'),
            quest('b', prerequisites: [needs('a')]),
            quest('c', prerequisites: [needs('a')]),
            quest('stock'),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(node('stock')).dy, greaterThan(old));
  });

  testWidgets('quest-tree: Cycle in the data', (tester) async {
    final h = _rig();
    await _start(
      tester,
      h,
      questSnapshot(
        tasks: [
          quest('loop', prerequisites: [needs('loop')]),
        ],
      ),
    );
    await pumpQuests(tester, h.quests);
    expect(
      find.text("Quest prerequisites in this data can't be drawn"),
      findsOneWidget,
    );
    expect(
      find.textContaining('The prerequisite list loops back on itself.'),
      findsOneWidget,
    );
    expect(node('loop'), findsNothing);
    await tester.pumpWidget(
      MaterialApp(
        theme: blackgridTheme(Brightness.dark),
        home: QuestsSection(
          controller: h.manual,
          objectivesByTask: const {},
          inventory: QuestMapInventory.ready,
        ),
      ),
    );
    expect(find.textContaining('No quest is started.'), findsOneWidget);
  });

  testWidgets('quest-tree: Data fixed by a refresh', (tester) async {
    final h = _rig();
    await _start(
      tester,
      h,
      questSnapshot(
        tasks: [
          quest('loop', prerequisites: [needs('loop')]),
        ],
      ),
    );
    await pumpQuests(tester, h.quests);
    expect(
      find.text("Quest prerequisites in this data can't be drawn"),
      findsOneWidget,
    );
    await tester.runAsync(
      () => h.refresh(questSnapshot(tasks: [quest('loop')])),
    );
    await tester.pumpAndSettle();
    expect(
      find.text("Quest prerequisites in this data can't be drawn"),
      findsNothing,
    );
    expect(node('loop'), findsOneWidget);
  });

  testWidgets('no data routes to Item and map data', (tester) async {
    final h = _rig();
    await _start(tester, h, questSnapshot());
    var opened = false;
    await pumpQuests(tester, h.quests, onOpenItemData: () => opened = true);
    expect(find.text('No quest data for PvP yet'), findsOneWidget);
    expect(
      find.text(
        'Refresh item data in Settings to get the quests for this mode.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Open item data in Settings'));
    expect(opened, isTrue);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
  });

  testWidgets('quest-tree: Progress file locked', (tester) async {
    final store = QuestWidgetDatabase();
    final h = _rig(store: store);
    await _start(
      tester,
      h,
      questSnapshot(traders: traders, tasks: [quest('locked')]),
    );
    await tester.runAsync(() async {
      await mark(h, 'locked', ProgressTaskStatus.finished);
      store.readFailure = const ProgressStorageFailure('Progress file locked.');
      h.logState('unrelated', ProgressTaskStatus.started, h.now, 1);
      await h.when(() => h.manual.progressUnavailableReason != null);
    });
    await pumpQuests(tester, h.quests);
    expect(find.text("Progress can't be read for PvP"), findsOneWidget);
    expect(
      find.descendant(of: node('locked'), matching: find.text('Locked')),
      findsOneWidget,
    );
    final locked = node('locked');
    expect(
      find.descendant(of: locked, matching: find.byType(TraderBadge)),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: locked,
        matching: find.byKey(const ValueKey('trader-badge-ring')),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: locked,
        matching: find.text(' · Progress unavailable'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: locked,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Tooltip &&
              widget.message?.endsWith(h.manual.progressUnavailableReason!) ==
                  true,
        ),
      ),
      findsOneWidget,
    );
    final border =
        tester
                .widget<CustomPaint>(
                  find.descendant(
                    of: locked,
                    matching: find.byWidgetPredicate(
                      (w) => w is CustomPaint && w.painter is QuestBorder,
                    ),
                  ),
                )
                .painter!
            as QuestBorder;
    expect(border.dashed, isTrue);
    await rightClick(tester, node('locked'));
    expect(
      tester
          .widget<MenuItemButton>(
            find.widgetWithText(MenuItemButton, 'Mark finished'),
          )
          .onPressed,
      isNull,
    );
  });

  for (final surface in ['selected quest', 'unlock path', 'reward matches']) {
    testWidgets('quest-tree: Read fails after a known state ($surface)', (
      tester,
    ) async {
      final store = QuestWidgetDatabase();
      final h = _rig(store: store);
      await _start(
        tester,
        h,
        questSnapshot(
          items: [marker],
          tasks: [
            quest('first', finish: [_reward]),
            quest('next', prerequisites: [needs('first')]),
          ],
        ),
      );
      await tester.runAsync(
        () => mark(h, 'first', ProgressTaskStatus.finished),
      );
      if (surface == 'reward matches') {
        h.quests.chooseReward('marker');
      } else {
        h.quests.selectQuest(surface == 'selected quest' ? 'first' : 'next');
      }
      await pumpQuests(tester, h.quests, inspector: true);
      final row = find.byKey(
        ValueKey(switch (surface) {
          'selected quest' => 'quest-inspector-state',
          'unlock path' => 'quest-inspector-path-first',
          _ => 'quest-inspector-reward-first',
        }),
      );
      void state(String word) {
        expect(
          find.descendant(
            of: row,
            matching: find.text(
              surface == 'selected quest' && word == 'Finished'
                  ? 'Done · Set by hand'
                  : word,
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: node('first'),
            matching: find.text(
              word == 'Finished'
                  ? 'Done'
                  : word == 'Unknown'
                  ? 'Locked'
                  : word,
            ),
          ),
          findsOneWidget,
        );
      }

      state('Finished');
      await tester.runAsync(() async {
        store.readFailure = const ProgressStorageFailure(
          'Progress file locked.',
        );
        h.logState('unrelated', ProgressTaskStatus.started, h.now, 1);
        await h.when(() => h.manual.progressUnavailableReason != null);
      });
      await tester.pumpAndSettle();
      state('Unknown');
      expect(find.text("Progress can't be read for PvP"), findsOneWidget);
      await tester.runAsync(() async {
        store.readFailure = null;
        h.logState('unrelated', ProgressTaskStatus.finished, h.now, 2);
        await h.when(() => h.quests.projectionCurrent);
      });
      await tester.pumpAndSettle();
      state('Finished');
      expect(find.text("Progress can't be read for PvP"), findsNothing);
    });
  }

  testWidgets('quest-tree: Screen reader label', (tester) async {
    final semantics = tester.ensureSemantics();
    final h = _rig();
    await _start(tester, h, _graph());
    h.quests.switchTrader('mechanic');
    await pumpQuests(tester, h.quests);
    expect(
      find.bySemanticsLabel('Quality Standard, Therapist, Locked'),
      findsOneWidget,
    );
    await clickNode(tester, node('quality'));
    await tester.pump();
    expect(
      tester.getSemantics(_nodeSemantics('quality')),
      matchesSemantics(
        label: 'Quality Standard, Therapist, Locked',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('dense fallback counts external quests only in the grid total', (
    tester,
  ) async {
    final h = _rig();
    await _start(
      tester,
      h,
      questSnapshot(
        traders: traders,
        tasks: [
          for (var i = 0; i < 60; i++) quest('ext$i'),
          for (var i = 0; i < 40; i++)
            quest(
              'local$i',
              trader: 'mechanic',
              prerequisites: [for (var j = 0; j < 60; j++) needs('ext$j')],
            ),
        ],
      ),
    );
    h.quests.switchTrader('mechanic');
    await pumpQuests(tester, h.quests);
    expect(find.text('All quests · 100 (links not drawn)'), findsOneWidget);
    expect(
      find.text('40 quests · 60 from other traders · links not drawn'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Too many links to draw for Mechanic. The unlock path is in the inspector.',
      ),
      findsOneWidget,
    );
    await clickNode(tester, node('local0'));
    await tester.pump();
    expect(h.quests.unlockPath!.taskIds, hasLength(60));
  });
}

bool _dimmed(WidgetTester tester, String id) =>
    tester.widget<QuestCanvasNode>(node(id)).dimmed;

Finder _nodeSemantics(String id) =>
    find.byKey(ValueKey('quest-node-$id-semantics'));
