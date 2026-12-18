import 'package:targrid/ui/ember/ember_popup_menu_item.dart';
import 'package:targrid/ui/ember/ember_segments.dart';

import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/gestures.dart'
    show PointerDeviceKind, PointerScrollEvent;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/maps/quest_map_lookup.dart' show QuestMap;
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/local_progress.dart';
import 'package:targrid/ui/quests/quest_canvas.dart';
import 'package:targrid/ui/quests/quests_screen.dart'
    show QuestsScreen, QuestView;
import 'package:targrid/ui/settings/settings_section.dart';
import 'package:targrid_progress/targrid_progress.dart';

import '../application/support/gated_database.dart';
import '../support/m1_harness.dart';
import '../support/m1_widget_harness.dart';
import '../support/pump_async.dart';
import '../support/quest_list_fixtures.dart';
import '../support/quest_shell_fixture.dart';
import '../support/quest_test_rig.dart';
import '../support/real_fonts.dart';
import '../support/test_zone_holds.dart';
import 'quests/quest_widget_harness.dart';

Finder _key(String value) => find.byKey(ValueKey(value));
Finder _panel(Finder child) =>
    find.descendant(of: _key('shell-inspector'), matching: child);
Future<void> _tap(WidgetTester tester, String key) async {
  await tester.tap(_key(key));
  await tester.pumpAndSettle();
}

/// Opens Quests and waits for the quest map inventory in `runAsync`.
///
/// With [held], the shell's own map read is still waiting at the hold when
/// `runAsync` starts, so the callback joins a read started in the test zone.
Future<void> _openListWithMaps(
  WidgetTester tester,
  M1Harness h, {
  QuestMapReadHold? held,
}) async {
  await tester.runAsync(() => tester.tap(_key('nav-quests')));
  await tester.pumpAndSettle();
  final list = tester.widget<QuestsScreen>(find.byType(QuestsScreen)).list;
  final maps = h.services.maps;
  if (held != null) {
    expect(held.entered, 1);
    held.release();
  }
  await tester.runAsync(
    () => list.updateMapInventory(maps.pack, loading: maps.inventoryLoading),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final (width, grouped, row) in [
    (960.0, true, 0),
    (960.0, true, 219),
    (1920.0, false, 219),
  ]) {
    testWidgets(
      'quest-list: Destination row is offscreen ($width/$grouped/$row)',
      (tester) async {
        final h = await pumpM1(tester, size: Size(width, 720));
        await installQuestCatalog(
          tester,
          h,
          questSnapshot(
            traders: traders,
            tasks: [
              for (var i = 0; i < 220; i++)
                listQuest(
                  'row-$i',
                  name: 'Supply run $i',
                  trader: 'therapist',
                  level: 20,
                ),
            ],
          ),
        );
        await _tap(tester, 'nav-quests');
        final list = tester
            .widget<QuestsScreen>(find.byType(QuestsScreen))
            .list;
        list.setGroupByMap(grouped);
        list.selectTrader((all: false, id: 'mechanic'));
        list.setKappaOnly(true);
        await chooseQuestView(tester, QuestView.tree);
        final q = h.services.questTree;
        q.chooseQuest('row-$row');
        await tester.pumpAndSettle();
        if (width <= 1080) await _tap(tester, 'inspector-toggle');
        final action = _panel(find.text('Open in List'));
        expect(action.hitTestable(), findsOneWidget);
        if (width == 960 && row == 219) {
          for (final wheel in [false, true]) {
            await tester.tap(action);
            await tester.pump();
            expect(list.reveal?.questId, 'row-219');
            final viewport = _key('quest-list-scroll');
            if (wheel) {
              await tester.sendEventToBinding(
                PointerScrollEvent(
                  position: tester.getCenter(viewport),
                  scrollDelta: const Offset(0, -80),
                ),
              );
            } else {
              await tester.drag(viewport, const Offset(0, -40));
            }
            await tester.pumpAndSettle();
            expect(list.reveal, isNull);
            expect(
              FocusManager.instance.primaryFocus?.debugLabel,
              isNot('Quest List row row-219'),
            );
            await chooseQuestView(tester, QuestView.tree);
            await _tap(tester, 'inspector-toggle');
          }
        }
        await tester.tap(action);
        final frames = await tester.pumpAndSettle();
        expect(frames, lessThan(220));
        if (row == 219) debugPrint('List reveal at $width px: $frames frames');
        final target = _key('quest-list-row-row-$row');
        expect(target.hitTestable(), findsOneWidget);
        expect(
          FocusManager.instance.primaryFocus?.debugLabel,
          'Quest List row row-$row',
        );
        expect(list.status.name, 'locked');
        expect(list.trader.all, isTrue);
        expect(list.kappaOnly, isFalse);
        expect(list.groupByMap, grouped);
        expect(_key('inspector-scrim'), findsNothing);
        final scroll = tester
            .state<ScrollableState>(
              find
                  .descendant(
                    of: _key('quest-list-scroll'),
                    matching: find.byType(Scrollable),
                  )
                  .first,
            )
            .position;
        if (row == 219) {
          expect(scroll.pixels, closeTo(scroll.maxScrollExtent, 4));
        }
      },
    );
  }

  testWidgets('The inspector becomes an overlay', (tester) async {
    final h = await pumpM1(tester, size: const Size(960, 720));
    await installQuestCatalog(
      tester,
      h,
      questSnapshot(
        traders: traders,
        tasks: [listQuest('q', name: 'Supply run')],
      ),
    );
    await _tap(tester, 'nav-quests');
    expect(_key('quest-list-scroll'), findsOneWidget);
    expect(node('q'), findsNothing);
    await _tap(tester, 'quest-list-row-q');
    expect(_key('inspector-scrim'), findsOneWidget);
    expect(_panel(find.text('Supply run')), findsOneWidget);
    expect(_panel(find.text('State')), findsOneWidget);
    expect(_panel(find.text('Unknown')), findsOneWidget);
    expect(
      FocusManager.instance.primaryFocus?.debugLabel,
      isNot('Quest List row q'),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'Quest List row q');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(_panel(find.text('Supply run')), findsOneWidget);

    final q = h.services.questTree;
    await pumpUntilComplete(tester, () async {
      await q.setState(
        'q',
        ProgressTaskStatus.finished,
        fence: q.progress.writeFence(),
      );
    });
    await pumpUntilComplete(tester, () => h.services.localProgress.settled);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(_key('inspector-scrim'), findsNothing);
    expect(_key('quest-list-row-q'), findsNothing);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'Quest List');
    expect(_key('quest-list-scroll'), findsOneWidget);
    await _tap(tester, 'quest-list-status-done');
    final row = _key('quest-list-row-q');
    expect(
      find.descendant(
        of: row,
        matching: find.textContaining('Done · Set by hand'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: _key('trader-badge-ring')),
      findsOneWidget,
    );
  });

  testWidgets('Closing a compact inspector keeps a visible row in place', (
    tester,
  ) async {
    final h = await pumpM1(tester, size: const Size(960, 720));
    await installQuestCatalog(
      tester,
      h,
      questSnapshot(
        traders: traders,
        tasks: [
          for (var i = 0; i < 12; i++)
            listQuest(
              'row-$i',
              name: 'Supply run ${i.toString().padLeft(2, '0')}',
            ),
        ],
      ),
    );
    await _tap(tester, 'nav-quests');
    final row = _key('quest-list-row-row-2');
    final original = tester.getTopLeft(row);
    await _tap(tester, 'quest-list-row-row-2');
    expect(_key('inspector-scrim'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(
      FocusManager.instance.primaryFocus?.debugLabel,
      'Quest List row row-2',
    );
    expect(tester.getTopLeft(row), original);
  });

  for (final scale in [1.0, 1.5]) {
    testWidgets('Compact Inspector fits its Kappa label at $scale', (
      tester,
    ) async {
      await tester.runAsync(loadRealFonts);
      final h = await pumpM1(tester, size: const Size(960, 720), scale: scale);
      await installQuestCatalog(
        tester,
        h,
        questSnapshot(
          traders: traders,
          tasks: [
            listQuest(
              'label',
              name: 'Supply run',
              trader: 'therapist',
              mapId: 'customs',
              level: 8,
              kappa: true,
            ),
          ],
        ),
      );
      // An earlier progress read is queued in the test zone, so the level
      // write in runAsync waits behind it on the same queue.
      final earlierRead = queueProgressInTestZone(h.services.localProgress);
      await tester.runAsync(() => h.recordPlayerLevel(16));
      await earlierRead;
      await _openListWithMaps(tester, h);
      await _tap(tester, 'quest-list-row-label');
      final label = _panel(find.text('Kappa'));
      final metadata = _panel(find.text('Therapist · Customs · level 8'));
      final panel = tester.getRect(_key('shell-inspector'));
      expect(
        tester.getRect(metadata).left,
        lessThan(tester.getRect(label).left),
      );
      expect(tester.getRect(label).right, lessThan(panel.right));
      final semantics = tester.ensureSemantics();
      try {
        await tester.pump();
        expect(tester.getSemantics(label).label, 'Needed for Kappa');
      } finally {
        semantics.dispose();
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Tree destinations work from List', (tester) async {
    final h = await pumpM1(tester);
    await installQuestCatalog(
      tester,
      h,
      questSnapshot(
        traders: traders,
        tasks: [listQuest('q', name: 'Supply run')],
      ),
    );
    await _tap(tester, 'nav-quests');
    await _tap(tester, 'quest-list-row-q');
    expect(h.services.questTree.selectedId, isNull);
    await tester.tap(
      _panel(find.text('Open in Tree')),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(node('q').hitTestable(), findsOneWidget);
    expect(tester.widget<QuestCanvasNode>(node('q')).focused, isFalse);
    expect(h.services.questTree.selectedId, 'q');
    await _tap(tester, 'quest-view-list');
    expect(_panel(find.text('Supply run')), findsOneWidget);
    expect(node('q'), findsNothing);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(node('q'), findsOneWidget);
    expect(
      tester.widget<TextField>(_key('quest-search')).focusNode!.hasPrimaryFocus,
      isTrue,
    );
  });

  testWidgets('Open List and return to the mounted Tree', (tester) async {
    final h = await pumpM1(tester);
    await installQuestCatalog(
      tester,
      h,
      questSnapshot(
        traders: traders,
        tasks: [
          for (var i = 0; i < 13; i++)
            listQuest(
              'chain-$i',
              prerequisites: [if (i > 0) needs('chain-${i - 1}')],
            ),
        ],
      ),
    );
    await _tap(tester, 'nav-quests');
    expect(_key('quest-list-scroll'), findsOneWidget);
    expect(_panel(find.text('No quest selected')), findsOneWidget);
    expect(
      _panel(find.text('Choose a quest in List to see its details.')),
      findsOneWidget,
    );
    await chooseQuestView(tester, QuestView.tree);
    expect(
      _panel(
        find.text(
          'Choose a quest on the Tree to see its prerequisites and rewards.',
        ),
      ),
      findsOneWidget,
    );
    h.services.questTree.openQuest('chain-12');
    await tester.pumpAndSettle();
    final selected = node('chain-12');
    expect(selected.hitTestable(), findsOneWidget);
    final position = tester.getTopLeft(selected);

    await chooseQuestView(tester, QuestView.list);
    expect(selected, findsNothing);
    expect(_panel(find.text('No quest selected')), findsOneWidget);
    await chooseQuestView(tester, QuestView.tree);
    expect(h.services.questTree.selectedId, 'chain-12');
    expect(tester.getTopLeft(selected), position);
  });

  testWidgets('Locked quest has the same reason in both views', (tester) async {
    final h = await pumpM1(tester);
    await installQuestCatalog(
      tester,
      h,
      questSnapshot(
        traders: [
          CatalogTraderLevels(id: 'fence', name: 'Fence', levels: [0, 1, 2]),
          CatalogTraderLevels(
            id: 'therapist',
            name: 'Therapist',
            levels: [1, 2],
          ),
        ],
        tasks: [
          listQuest(
            'locked',
            name: 'Restricted delivery',
            trader: 'fence',
            restartable: true,
            traderRequirements: const [
              TraderRequirement(
                traderId: 'therapist',
                type: TraderRequirementType.level,
                comparison: Comparison.atLeast,
                value: 2,
              ),
              TraderRequirement(
                traderId: 'fence',
                type: TraderRequirementType.level,
                comparison: Comparison.atLeast,
                value: 2,
              ),
            ],
          ),
        ],
      ),
    );
    final quests = h.services.questTree;
    await pumpUntilComplete(tester, () async {
      await quests.setState(
        'locked',
        ProgressTaskStatus.failed,
        fence: quests.progress.writeFence(),
      );
      await quests.progress.setLoyalty('fence', 0);
    });
    await pumpUntilComplete(tester, () => h.services.localProgress.settled);

    await _tap(tester, 'nav-quests');
    await _tap(tester, 'quest-list-status-locked');
    const reason = 'Requires Fence loyalty at least 2. Your loyalty is 0.';
    const unchecked =
        'Needs Therapist loyalty at least 2. Your loyalty is unchecked.';
    const state = 'Failed · Set by hand';
    final row = _key('quest-list-row-locked');
    expect(
      find.descendant(of: row, matching: find.textContaining(reason)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: find.textContaining(state)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: find.text(unchecked)),
      findsNothing,
    );
    void expectDetails() {
      final checkedText = _panel(find.text(reason));
      final uncheckedText = _panel(find.text(unchecked));
      expect(checkedText, findsOneWidget);
      expect(uncheckedText, findsOneWidget);
      expect(
        tester.getTopLeft(checkedText).dy,
        lessThan(tester.getTopLeft(uncheckedText).dy),
      );
      expect(_panel(find.text(state)), findsOneWidget);
    }

    await _tap(tester, 'quest-list-row-locked');
    expectDetails();

    await chooseQuestView(tester, QuestView.tree);
    await rightClick(tester, node('locked'));
    expect(find.byTooltip(reason), findsOneWidget);
    expect(find.byTooltip(unchecked), findsNothing);
    expect(find.text(state), findsNWidgets(2));
    expectDetails();
  });

  testWidgets('A graph cannot be drawn', (tester) async {
    final h = await pumpM1(tester);
    await installQuestCatalog(
      tester,
      h,
      questSnapshot(
        traders: traders,
        tasks: [
          listQuest(
            'q',
            name: 'Readable quest',
            prerequisites: [needs('missing')],
          ),
        ],
      ),
    );
    await _tap(tester, 'nav-quests');
    await _tap(tester, 'quest-list-status-locked');
    await _tap(tester, 'quest-list-row-q');
    expect(_panel(find.text('Readable quest')), findsOneWidget);
    expect(
      _panel(find.text('The path and unlocks cannot be drawn.')),
      findsOneWidget,
    );
    expect(_panel(find.text('Open in Tree')), findsNothing);
    final controls = _panel(find.byType(EmberSegments<ProgressTaskStatus>));
    expect(
      tester.widget<EmberSegments<ProgressTaskStatus>>(controls).onChanged,
      isNotNull,
    );
    final mark = _panel(find.text('Started'));
    await tester.ensureVisible(mark);
    await tester.runAsync(() => tester.tap(mark));
    await pumpUntilComplete(tester, () => h.services.localProgress.settled);
    await tester.pumpAndSettle();
    expect(_panel(find.text('Active · Set by hand')), findsOneWidget);
  });

  testWidgets('Catalog with no quests when changing from List to Tree', (
    tester,
  ) async {
    final h = await pumpM1(tester);
    await installQuestCatalog(
      tester,
      h,
      questSnapshot(tasks: const [], traders: traders),
    );
    await _tap(tester, 'nav-quests');
    expect(find.text('No quest data for PvP yet'), findsOneWidget);
    await _tap(tester, 'quest-view-tree');
    expect(find.text('No quest data for PvP yet'), findsOneWidget);
    await _tap(tester, 'quest-view-list');
    await tester.tap(find.text('Open item data in Settings'));
    await tester.pumpAndSettle();
    expect(
      _key('settings-title-${SettingsSection.itemData.name}'),
      findsOneWidget,
    );
  });

  testWidgets('Quest identities are ambiguous', (tester) async {
    final h = await pumpM1(tester);
    await installQuestCatalog(
      tester,
      h,
      questSnapshot(
        traders: traders,
        tasks: [
          listQuest('duplicate', name: 'One quest'),
          listQuest('duplicate', name: 'Conflicting quest'),
        ],
      ),
    );
    await _tap(tester, 'nav-quests');
    expect(find.text("Quest data can't be shown"), findsOneWidget);
    expect(_key('quest-list-row-duplicate'), findsNothing);
    expect(_key('quest-next-raid'), findsNothing);
    await tester.tap(find.text('Open item data in Settings'));
    await tester.pumpAndSettle();
    expect(
      _key('settings-title-${SettingsSection.itemData.name}'),
      findsOneWidget,
    );
  });

  for (final (destination, keyboard) in [
    ('stay', false),
    ('stay', true),
    ('scanner', false),
    ('tree', false),
  ]) {
    testWidgets(
      keyboard
          ? 'Picking a raid alternate with the keyboard'
          : 'Picking a raid alternate after the popup closes ($destination)',
      (tester) async {
        final db = GatedDatabase(NativeDatabase.memory());
        final held = QuestMapReadHold.install(tester);
        final h = await pumpM1(tester, database: db);
        await installQuestCatalog(
          tester,
          h,
          questSnapshot(
            traders: traders,
            tasks: [
              for (final (id, map) in [
                ('one', 'woods'),
                ('two', 'woods'),
                ('three', 'customs'),
              ])
                listQuest(
                  id,
                  objectives: [
                    TaskObjective(
                      id: '$id-work',
                      optional: false,
                      mapIds: [map],
                    ),
                  ],
                ),
            ],
          ),
        );
        await _openListWithMaps(tester, h, held: held);
        await tester.tap(find.byTooltip('Other ideas'));
        await tester.pumpAndSettle();
        final option = find
            .byWidgetPredicate(
              (widget) =>
                  widget is EmberPopupMenuItem<QuestMap> &&
                  widget.value?.name == 'Customs',
            )
            .hitTestable();
        expect(option, findsOneWidget);
        final gate = db.saveGate = Completer<void>();
        try {
          if (keyboard) {
            await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
            await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          } else {
            await tester.tap(option);
          }
          await pumpUntilComplete(tester, () => db.saveEntered.future);
          await tester.pumpAndSettle();
          expect(option, findsNothing);
          switch (destination) {
            case 'scanner':
              await _tap(tester, 'nav-scanner');
            case 'tree':
              await chooseQuestView(tester, QuestView.tree);
              expect(node('three'), findsOneWidget);
            case 'stay':
              expect(_key('quest-list-scroll'), findsOneWidget);
          }
        } finally {
          gate.complete();
        }
        await pumpUntilComplete(
          tester,
          () => h.services.settings.writesSettled,
        );
        await tester.pumpAndSettle();
        expect(h.services.settings.settings.selectedMap, 'customs');
        expect(_key('quest-list-scroll'), findsNothing);
        expect(
          find.byKey(const PageStorageKey('map')),
          destination == 'stay' ? findsOneWidget : findsNothing,
        );
        expect(
          find.byKey(const PageStorageKey('scanner')),
          destination == 'scanner' ? findsOneWidget : findsNothing,
        );
        expect(
          node('three'),
          destination == 'tree' ? findsOneWidget : findsNothing,
        );
      },
    );
  }

  for (final entry in ['row', 'inspector', 'Next raid']) {
    testWidgets('Map action with no marker on the destination ($entry)', (
      tester,
    ) async {
      final held = QuestMapReadHold.install(tester);
      final h = await pumpM1(tester);
      await installQuestCatalog(
        tester,
        h,
        questSnapshot(
          traders: traders,
          tasks: [
            listQuest(
              'q',
              name: 'Unpinned work',
              objectives: [
                TaskObjective(id: 'work', optional: false, mapIds: ['woods']),
              ],
            ),
          ],
        ),
      );
      await _openListWithMaps(tester, h, held: held);
      if (entry == 'inspector') await _tap(tester, 'quest-list-row-q');
      final button = entry == 'inspector'
          ? _panel(_key('quest-inspector-map'))
          : find.descendant(
              of: _key(entry == 'row' ? 'quest-list-row-q' : 'quest-next-raid'),
              matching: find.widgetWithText(TextButton, 'Map'),
            );
      expect(h.services.maps.selectedMapId, isNot('woods'));
      await tester.runAsync(() => tester.tap(button));
      await pumpUntilComplete(tester, () => h.services.settings.writesSettled);
      await tester.pumpAndSettle();
      expect(h.services.maps.selectedMapId, 'woods');
      expect(h.services.maps.selection, isNull);
      expect(_key('quest-list-scroll'), findsNothing);
    });
  }

  testWidgets('Mode switches while catalog or progress reads are pending', (
    tester,
  ) async {
    final store = QuestWidgetDatabase();
    final h = await pumpM1(tester, database: store);
    await installQuestCatalog(
      tester,
      h,
      questSnapshot(
        mode: GameMode.pve,
        traders: traders,
        tasks: [listQuest('new', name: 'New mode')],
      ),
    );
    await pumpUntilComplete(tester, () => h.recordPlayerLevel(1));
    await installQuestCatalog(
      tester,
      h,
      questSnapshot(
        traders: traders,
        tasks: [listQuest('old', name: 'Old mode')],
      ),
    );
    await _tap(tester, 'nav-quests');
    expect(_key('quest-list-row-old'), findsOneWidget);
    final gate = QuestIoGate();
    store.nextRead = gate;
    // A settings write started in the test zone still holds the writer when
    // the mode pick, which writes settings too, runs in runAsync.
    final earlierWrite = holdSettingsWriterInTestZone(h.services.settings);
    try {
      expect(
        await tester.runAsync(() => h.services.setMode(GameMode.pve)),
        isTrue,
      );
      expect(await earlierWrite, isTrue);
      await pumpUntilComplete(tester, () => gate.entered);
      await tester.pump();
      expect(_key('quest-list-row-old'), findsNothing);
      expect(_key('quest-list-row-new'), findsNothing);
      expect(
        find.descendant(
          of: _key('quest-next-raid-status'),
          matching: find.text('Checking progress'),
        ),
        findsOneWidget,
      );
      expect(find.text('Available now Unknown'), findsOneWidget);
      expect(find.text('No quests match these filters'), findsNothing);
      await _tap(tester, 'quest-list-status-locked');
      expect(_key('quest-list-row-new'), findsOneWidget);
    } finally {
      gate.release();
    }
    await pumpUntilComplete(tester, () => h.services.localProgress.settled);
  });
}
