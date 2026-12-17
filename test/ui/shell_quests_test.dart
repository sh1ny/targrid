import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:targrid/application/picture_cache.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/inspection_context.dart';
import 'package:targrid/domain/map_coordinates.dart' show ViewportPoint;
import 'package:targrid/ui/map_inspector.dart';
import 'package:targrid/ui/quests/quest_canvas.dart';
import 'package:targrid/ui/quests/quest_inspector.dart';
import 'package:targrid/ui/quests/quests_screen.dart';
import 'package:targrid/ui/scanner_inspector.dart';
import 'package:targrid/ui/settings/settings_page.dart';
import 'package:targrid/ui/settings/settings_section.dart';
import 'package:targrid_progress/targrid_progress.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/rendering.dart' show OffsetLayer;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:targrid/ui/trader_badge.dart';

import '../support/fake_item_icon_cache.dart';
import '../support/m1_harness.dart';
import '../support/m1_widget_harness.dart';
import '../support/quest_shell_fixture.dart';
import '../support/quest_test_rig.dart';
import '../support/real_fonts.dart';
import 'quests/quest_widget_harness.dart';

Finder _key(String name) => find.byKey(ValueKey(name));
Finder get _inspector => _key('shell-inspector');
Finder get _search => _key('quest-search');

ScrollController _treeHorizontal(WidgetTester tester) => tester
    .widget<SingleChildScrollView>(
      find.descendant(
        of: _key('quest-viewport'),
        matching: find.byWidgetPredicate(
          (w) =>
              w is SingleChildScrollView &&
              w.scrollDirection == Axis.horizontal,
        ),
      ),
    )
    .controller!;
const _compact = Size(960, 720);
const _wide = Size(1660, 870);

Future<M1Harness> _mount(
  WidgetTester tester, {
  Size size = _wide,
  int parts = 13,
  int standalone = 0,
}) async {
  final h = await pumpM1(tester, size: size);
  await installQuestCatalog(
    tester,
    h,
    questSnapshot(
      traders: traders,
      tasks: [
        quest('q', name: 'Debut'),
        for (var i = 1; i <= parts; i++)
          quest(
            'gs$i',
            trader: 'mechanic',
            name: 'Gunsmith Part $i',
            prerequisites: [if (i > 1) needs('gs${i - 1}')],
          ),
        for (var i = 0; i < standalone; i++)
          quest('grid$i', trader: 'mechanic'),
      ],
    ),
  );
  return h;
}

Future<void> _nav(WidgetTester tester, String area) async {
  await tester.tap(_key('nav-$area'));
  await tester.pumpAndSettle();
}

Future<void> _showTree(WidgetTester tester) =>
    chooseQuestView(tester, QuestView.tree);

Future<void> _ctrlF(WidgetTester tester) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Quests opens on List and Tree keeps its selection after a List visit',
    (tester) async {
      final h = await _mount(tester);
      await _nav(tester, 'quests');
      expect(_key('quest-list-scroll'), findsOneWidget);
      expect(_key('quest-viewport'), findsNothing);

      await _showTree(tester);
      h.services.questTree.chooseQuest('gs2');
      await tester.pumpAndSettle();
      final tree = _treeHorizontal(tester);
      expect(tree.position.maxScrollExtent, greaterThan(0));
      tree.jumpTo(tree.position.maxScrollExtent / 2);
      await tester.pumpAndSettle();
      final offset = tree.offset;

      await chooseQuestView(tester, QuestView.list);
      expect(_key('quest-list-scroll'), findsOneWidget);
      await _showTree(tester);
      expect(h.services.questTree.selectedId, 'gs2');
      expect(_treeHorizontal(tester).offset, offset);
    },
  );

  testWidgets(
    'Switching areas through Settings preserves only the latest graph focus',
    (tester) async {
      final h = await _mount(tester);
      await _nav(tester, 'quests');
      await _showTree(tester);
      h.services.questTree.chooseQuest('gs2');
      await tester.pumpAndSettle();
      await clickNode(tester, node('gs2'));
      bool graphFocus() => tester
          .widget<Focus>(_key('quest-graph-focus'))
          .focusNode!
          .hasPrimaryFocus;
      expect(graphFocus(), isTrue);

      await _nav(tester, 'settings');
      await _nav(tester, 'map');
      await _nav(tester, 'quests');
      expect(graphFocus(), isTrue);
      expect(h.services.questTree.focusedId, 'gs2');

      await _nav(tester, 'map');
      await _nav(tester, 'settings');
      await _nav(tester, 'quests');
      expect(graphFocus(), isTrue);
      await tester.tap(_search);
      await tester.pumpAndSettle();
      expect(graphFocus(), isFalse);

      await _nav(tester, 'settings');
      await _nav(tester, 'map');
      await _nav(tester, 'quests');
      expect(graphFocus(), isFalse);
    },
  );
  testWidgets('Returning to Tree keeps rail focus after leaving search', (
    tester,
  ) async {
    final h = await _mount(tester);
    await _nav(tester, 'quests');
    await _showTree(tester);
    h.services.questTree.chooseQuest('gs2');
    await tester.pumpAndSettle();
    await clickNode(tester, node('gs2'));
    await tester.tap(_search);
    await tester.pumpAndSettle();
    final search = tester.widget<EditableText>(
      find.descendant(of: _search, matching: find.byType(EditableText)),
    );
    expect(search.focusNode.hasPrimaryFocus, isTrue);
    await _nav(tester, 'map');
    await _nav(tester, 'quests');
    final graph = tester.widget<Focus>(_key('quest-graph-focus'));
    expect(graph.focusNode!.hasPrimaryFocus, isFalse);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(h.services.questTree.focusedId, 'gs2');
  });
  testWidgets('Tree uses the latest scroll after its position is replaced', (
    tester,
  ) async {
    final h = await _mount(tester);
    await _nav(tester, 'quests');
    await _showTree(tester);
    h.services.questTree.switchTrader('mechanic');
    await tester.pumpAndSettle();
    final horizontal = _treeHorizontal(tester);
    horizontal.jumpTo(500);
    final oldPosition = horizontal.position;
    tester.view.physicalSize = _wide * 2;
    tester.view.devicePixelRatio = 2;
    await tester.pumpAndSettle();
    expect(horizontal.position, isNot(same(oldPosition)));
    horizontal.jumpTo(200);
    tester.view.physicalSize = const Size(1661, 870) * 2;
    await tester.pumpAndSettle();
    expect(horizontal.offset, 200);
  });
  testWidgets('quest-tree: Narrow and wide pane boundary', (tester) async {
    // The 64 px rail and 352 px dock are outside the edge-to-edge pane.
    final h = await _mount(tester, size: const Size(1495, 720));
    await _nav(tester, 'quests');
    await _showTree(tester);
    final mini = _key('quest-minimap');
    final viewport = _key('quest-viewport');
    expect(tester.getSize(viewport).width, 1079 - 44);
    expect(
      tester.getRect(viewport).overlaps(tester.getRect(find.byTooltip('Fit'))),
      isFalse,
    );
    expect(mini, findsNothing);
    tester.view.physicalSize = const Size(1496, 720);
    await tester.pumpAndSettle();
    expect(mini, findsOneWidget);
    expect(tester.getRect(viewport).overlaps(tester.getRect(mini)), isFalse);
    h.services.questTree.chooseQuest('gs13');
    await tester.pumpAndSettle();
    final last = tester.getRect(node('gs13'));
    final visible = tester.getRect(viewport);
    expect(last.left, greaterThanOrEqualTo(visible.left));
    expect(last.right, lessThanOrEqualTo(visible.right));
  });
  testWidgets('quest-tree: Wide graph and scrolling', (tester) async {
    final h = await _mount(
      tester,
      size: const Size(1920, 1080),
      standalone: 80,
    );
    await _nav(tester, 'quests');
    await _showTree(tester);
    final mini = _key('quest-minimap');
    final viewport = _key('quest-viewport');
    expect(mini, findsOneWidget);
    expect(tester.getSize(mini), const Size(168, 92));
    expect(tester.getRect(viewport).overlaps(tester.getRect(mini)), isFalse);
    h.services.questTree.switchTrader('mechanic');
    await tester.pumpAndSettle();
    final rect = tester.getRect(mini);
    Future<List<int>> pixels() async {
      final layer =
          tester.binding.renderViews.single.debugLayer! as OffsetLayer;
      final data = await tester.runAsync(() async {
        final image = await layer.toImage(rect);
        try {
          return await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        } finally {
          image.dispose();
        }
      });
      return data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    }

    final atStart = await pixels();
    await tester.tap(find.byTooltip('Fit'));
    await tester.pumpAndSettle();
    final fitted = await pixels();
    expect(fitted, isNot(atStart));
    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pumpAndSettle();
    expect(await pixels(), isNot(fitted));
    h.services.questTree.chooseQuest('gs13');
    await tester.pumpAndSettle();
    expect(node('gs13').hitTestable(), findsOneWidget);
    final scrolledRight = await pixels();
    expect(scrolledRight, isNot(atStart));
    h.services.questTree.chooseQuest('grid79');
    await tester.pumpAndSettle();
    expect(node('grid79').hitTestable(), findsOneWidget);
    expect(await pixels(), isNot(scrolledRight));
  });
  testWidgets('quest-tree: Settings covers Tree', (tester) async {
    final h = await _mount(tester);
    await _nav(tester, 'quests');
    await _showTree(tester);
    const viewport = ValueKey('quest-viewport');
    expect(find.byKey(viewport), findsOneWidget);
    await tester.tap(_key('nav-settings'));
    await tester.pumpAndSettle();
    expect(find.byKey(viewport, skipOffstage: false), findsNothing);
    tester.view.physicalSize = _compact;
    await installQuestCatalog(
      tester,
      h,
      questSnapshot(traders: traders, tasks: [quest('refreshed')]),
    );
    expect(find.byKey(viewport, skipOffstage: false), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(viewport), findsOneWidget);
    expect(node('refreshed'), findsOneWidget);
    expect(node('q'), findsNothing);
    expect(_key('quest-minimap'), findsNothing);
  });

  testWidgets('quest-tree: Catalog or width changes outside Tree', (
    tester,
  ) async {
    final h = await _mount(tester);
    await _nav(tester, 'quests');
    await _showTree(tester);
    const viewport = ValueKey('quest-viewport');
    expect(_key('quest-minimap'), findsOneWidget);
    await chooseQuestView(tester, QuestView.progress);
    expect(find.byKey(viewport, skipOffstage: false), findsNothing);
    await installQuestCatalog(
      tester,
      h,
      questSnapshot(traders: traders, tasks: [quest('new-task')]),
    );
    await _nav(tester, 'scanner');
    tester.view.physicalSize = const Size(1495, 720);
    await tester.pumpAndSettle();
    expect(find.byKey(viewport, skipOffstage: false), findsNothing);
    await _nav(tester, 'quests');
    await _showTree(tester);
    expect(find.byKey(viewport), findsOneWidget);
    expect(node('new-task').hitTestable(), findsOneWidget);
    expect(node('q'), findsNothing);
    expect(_key('quest-minimap'), findsNothing);
  });

  testWidgets(
    'portraits appear in the Quests toolbar and selected quest inspector',
    (tester) async {
      await tester.runAsync(loadRealFonts);
      final cache = FakeItemIconCache();
      final h = await pumpM1(tester, size: _wide, itemIcons: cache);
      const link = 'https://assets.tarkov.dev/therapist.png';
      await installQuestCatalog(
        tester,
        h,
        questSnapshot(
          traders: [
            CatalogTraderLevels(
              id: 'therapist',
              name: 'Therapist',
              portraitLink: link,
            ),
          ],
          tasks: [quest('q', name: 'Debut')],
        ),
      );
      final folder = h.createTempDirectory('shell-trader-portrait-');
      final portrait = File.fromUri(folder.uri.resolve('portrait.png'))
        ..writeAsBytesSync(tinyPng);

      Future<void> checkPortrait(Finder region) async {
        final image = find.descendant(of: region, matching: find.byType(Image));
        await tester.runAsync(() async {
          for (final lease in cache.leasesFor('therapist')) {
            if (!lease.released) lease.value = ReadyPicture(portrait);
          }
          await tester.pump();
          final stream = tester
              .widget<Image>(image)
              .image
              .resolve(createLocalImageConfiguration(tester.element(image)));
          final decoded = Completer<void>();
          final listener = ImageStreamListener(
            (_, _) => decoded.complete(),
            onError: (error, stack) => decoded.completeError(error, stack),
          );
          stream.addListener(listener);
          try {
            await decoded.future;
          } finally {
            stream.removeListener(listener);
          }
        });
        await tester.pump();
        expect(image, findsOneWidget);
        expect(
          find.descendant(of: region, matching: find.text('T')),
          findsNothing,
        );
      }

      expect(cache.traderAcquires, isEmpty);
      await _nav(tester, 'quests');
      await _showTree(tester);
      final chip = _key('quest-trader-picker-label');
      expect(
        find.descendant(of: chip, matching: find.text('T')),
        findsOneWidget,
      );
      await checkPortrait(chip);
      final badge = find.descendant(
        of: chip,
        matching: find.byType(TraderBadge),
      );
      expect(tester.getSize(badge), const Size.square(20));
      expect(tester.getSize(_key('quest-trader-picker')).height, 28);

      await clickNode(tester, node('q'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: _inspector, matching: find.text('T')),
        findsOneWidget,
      );
      await checkPortrait(_inspector);
    },
  );

  for (final size in [_compact, _wide]) {
    testWidgets(
      'workspace-shell: Three segments at 960 pixels (${size.width})',
      (tester) async {
        await pumpM1(tester, size: size);
        final rail = _key('shell-rail');
        final bounds = tester.getRect(rail);
        for (final area in ['map', 'scanner', 'quests']) {
          expect(_key('nav-$area').hitTestable(), findsOneWidget);
          expect(
            tester.getRect(_key('nav-$area')).right,
            lessThanOrEqualTo(bounds.right),
          );
        }
        for (final tool in ['stats', 'import', 'settings']) {
          expect(_key('nav-$tool').hitTestable(), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('workspace-shell: Areas stay mounted', (tester) async {
    final h = await _mount(tester);
    await tester.runAsync(() => h.services.settings.setMap('woods'));
    await tester.pumpAndSettle();
    expect(h.services.maps.selectedMapId, 'woods');
    final before = h.services.maps.transform;
    final viewport = h.services.maps.viewportSize;
    h.services.maps.zoomAt(
      ViewportPoint(viewport.width / 2, viewport.height / 2),
      1.15,
    );
    await tester.pumpAndSettle();
    final zoomed = h.services.maps.transform;
    expect(zoomed, isNot(before));
    await _nav(tester, 'quests');
    await _showTree(tester);
    h.services.questTree.chooseQuest('gs13');
    await tester.pumpAndSettle();
    final selected = node('gs13');
    expect(selected.hitTestable(), findsOneWidget);
    await clickNode(tester, selected);
    final horizontal = _treeHorizontal(tester);
    horizontal.jumpTo(0);
    await tester.pumpAndSettle();
    expect(selected.hitTestable(), findsNothing);
    final position = tester.getTopLeft(selected);
    final questState = tester.state(find.byType(QuestsScreen));
    await _nav(tester, 'map');
    expect(h.services.maps.selectedMapId, 'woods');
    expect(h.services.maps.transform, zoomed);
    await _nav(tester, 'scanner');
    expect(find.byType(ScannerInspector), findsOneWidget);
    await _nav(tester, 'quests');
    expect(tester.state(find.byType(QuestsScreen)), same(questState));
    expect(h.services.questTree.selectedId, 'gs13');
    expect(tester.getTopLeft(selected), position);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(h.services.questTree.focusedId, 'gs12');
  });

  testWidgets('workspace-shell: Quests inspector follows the selection', (
    tester,
  ) async {
    await _mount(tester);
    expect(find.byType(MapInspector), findsOneWidget);
    await _nav(tester, 'scanner');
    expect(find.byType(ScannerInspector), findsOneWidget);
    await _nav(tester, 'quests');
    await _showTree(tester);
    expect(find.byType(QuestInspector), findsOneWidget);
    await clickNode(tester, node('q'));
    expect(
      find.descendant(of: _inspector, matching: find.text('Debut')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _inspector, matching: find.text('Unlock path')),
      findsOneWidget,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: _inspector, matching: find.text('No quest selected')),
      findsOneWidget,
    );
    expect(find.byType(MapInspector), findsNothing);
    expect(find.byType(ScannerInspector), findsNothing);
  });

  testWidgets('quest-tree: Picking by keyboard at 960 pixels', (tester) async {
    final h = await pumpM1(tester, size: _compact);
    const prefix = 'Search fixture';
    await installQuestCatalog(
      tester,
      h,
      questSnapshot(
        items: [
          for (var i = 0; i < 9; i++)
            CatalogItem(
              id: 'reward-$i',
              name: '$prefix reward $i',
              normalizedName: 'search-fixture-reward-$i',
            ),
        ],
        tasks: [
          for (var i = 0; i < 9; i++)
            quest(
              'q$i',
              name: '$prefix quest $i',
              finish: [CatalogItemReward(itemId: 'reward-$i', quantity: 1)],
            ),
        ],
      ),
    );
    final selection = h.services.selection;
    await tester.runAsync(
      () =>
          selection.selectManual(h.services.catalog.snapshot!.items['item-a']!),
    );
    selection.setFir(FirState.yes);
    await tester.pumpAndSettle();
    final oldHistory = h.services.history.rows.toList();
    await _nav(tester, 'quests');
    await _ctrlF(tester);
    expect(
      tester.widget<TextField>(_search).focusNode!.hasPrimaryFocus,
      isTrue,
    );
    await tester.enterText(_search, prefix);
    await tester.pumpAndSettle();
    final results = _key('quest-search-results');
    expect(
      find.descendant(of: results, matching: find.text('Quests')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: results,
        matching: find.text('Quests that reward an item'),
      ),
      findsOneWidget,
    );
    expect(find.text('More matches, keep typing'), findsNWidgets(2));
    expect(
      tester.getRect(results).bottom,
      lessThanOrEqualTo(_compact.height - 16),
    );
    for (var i = 1; i < 16; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
    }
    expect(find.text('$prefix reward 7').hitTestable(), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(h.services.questTree.rewardItemId, 'reward-7');
    expect(node('q7').hitTestable(), findsOneWidget);
    expect(tester.widget<TextField>(_search).controller!.text, isEmpty);
    expect(selection.selectedId, 'item-a');
    expect(selection.fir, FirState.yes);
    expect(h.services.history.rows, orderedEquals(oldHistory));
  });

  testWidgets(
    'Quest search jumps show an outline only for keyboard activation',
    (tester) async {
      await _mount(tester, size: _compact);
      await _nav(tester, 'quests');
      await _ctrlF(tester);
      final result = find.descendant(
        of: _key('quest-search-results'),
        matching: find.text('Debut'),
      );
      await tester.enterText(_search, 'Debut');
      await tester.pumpAndSettle();
      await tester.tap(result, kind: PointerDeviceKind.mouse);
      await tester.pumpAndSettle();
      final graph = tester.widget<Focus>(_key('quest-graph-focus')).focusNode!;
      expect(graph.hasPrimaryFocus, isTrue);
      expect(tester.widget<QuestCanvasNode>(node('q')).focused, isFalse);

      await _ctrlF(tester);
      await tester.enterText(_search, 'Debut');
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(graph.hasPrimaryFocus, isTrue);
      expect(tester.widget<QuestCanvasNode>(node('q')).focused, isTrue);
    },
  );

  testWidgets('Ctrl F belongs only to unobscured Quests', (tester) async {
    await _mount(tester, size: _compact);
    final hidden = find.byKey(
      const ValueKey('quest-search'),
      skipOffstage: false,
    );
    for (final area in ['map', 'scanner']) {
      await _nav(tester, area);
      await _ctrlF(tester);
      expect(tester.widget<TextField>(hidden).focusNode!.hasFocus, isFalse);
      expect(_key('quest-search-results'), findsNothing);
    }
    await _nav(tester, 'quests');
    await _ctrlF(tester);
    expect(
      tester.widget<TextField>(_search).focusNode!.hasPrimaryFocus,
      isTrue,
    );
    await tester.tap(_key('inspector-toggle'));
    await tester.pumpAndSettle();
    expect(_key('inspector-scrim'), findsOneWidget);
    await _ctrlF(tester);
    expect(tester.widget<TextField>(hidden).focusNode!.hasFocus, isFalse);
    await tester.tap(_key('top-search-opener'));
    await tester.pumpAndSettle();
    await tester.enterText(_key('palette-query'), 'Find in Quests');
    await tester.pumpAndSettle();
    expect(_key('palette-row-commands-questSearch'), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(_key('inspector-scrim'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    await tester.tap(_key('nav-settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    await _ctrlF(tester);
    expect(tester.widget<TextField>(hidden).focusNode!.hasFocus, isFalse);
    expect(find.byType(SettingsPage), findsOneWidget);
  });

  testWidgets('compact inspector returns keyboard focus to the opening quest', (
    tester,
  ) async {
    final h = await _mount(tester, size: _compact);
    await _nav(tester, 'quests');
    await _showTree(tester);
    await clickNode(tester, node('q'));
    expect(_inspector, findsNothing);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.f10);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(MenuItemButton, 'Show details'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(_key('inspector-scrim'), findsOneWidget);
    expect(
      find.descendant(of: _inspector, matching: find.text('Debut')),
      findsOneWidget,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(_key('inspector-scrim'), findsNothing);
    expect(
      tester
          .widget<Focus>(_key('quest-graph-focus'))
          .focusNode!
          .hasPrimaryFocus,
      isTrue,
    );
    expect(h.services.questTree.focusedId, 'q');
    expect(h.services.questTree.selectedId, 'q');
    expect(tester.widget<QuestCanvasNode>(node('q')).focused, isTrue);
  });

  testWidgets(
    'pointer-opened Inspector restores focus without a node outline',
    (tester) async {
      final h = await _mount(tester, size: _compact);
      await _nav(tester, 'quests');
      await _showTree(tester);
      await rightClick(tester, node('q'));
      await tester.tap(find.widgetWithText(MenuItemButton, 'Show details'));
      await tester.pumpAndSettle();
      expect(_key('inspector-scrim'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(_key('inspector-scrim'), findsNothing);
      expect(h.services.questTree.focusedId, 'q');
      expect(
        tester
            .widget<Focus>(_key('quest-graph-focus'))
            .focusNode!
            .hasPrimaryFocus,
        isTrue,
      );
      expect(tester.widget<QuestCanvasNode>(node('q')).focused, isFalse);
    },
  );

  testWidgets(
    'closing quest details after switching to an empty trader focuses the toggle',
    (tester) async {
      final h = await _mount(tester, size: _compact);
      await _nav(tester, 'quests');
      await _showTree(tester);
      await rightClick(tester, node('q'));
      await tester.tap(find.widgetWithText(MenuItemButton, 'Show details'));
      await tester.pumpAndSettle();
      expect(_key('inspector-scrim'), findsOneWidget);

      await installQuestCatalog(tester, h, questSnapshot(traders: traders));
      expect(find.text('No quest data for PvP yet'), findsOneWidget);
      expect(node('q'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(_key('inspector-scrim'), findsNothing);
      expect(
        tester
            .widget<OutlinedButton>(_key('inspector-toggle'))
            .focusNode!
            .hasPrimaryFocus,
        isTrue,
      );
    },
  );

  testWidgets(
    'closing quest details ignores geometry from the previous trader',
    (tester) async {
      final h = await _mount(tester, size: _compact);
      await _nav(tester, 'quests');
      await _showTree(tester);
      await rightClick(tester, node('q'));
      await tester.tap(find.widgetWithText(MenuItemButton, 'Show details'));
      await tester.pumpAndSettle();
      expect(_key('inspector-scrim'), findsOneWidget);

      h.services.questTree.switchTrader('mechanic');
      // Close before the graph can lay out the new trader.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(_key('inspector-scrim'), findsNothing);
      expect(node('gs1'), findsOneWidget);
      expect(
        tester
            .widget<OutlinedButton>(_key('inspector-toggle'))
            .focusNode!
            .hasPrimaryFocus,
        isTrue,
      );
    },
  );

  testWidgets('no quest data opens the Item and map data section', (
    tester,
  ) async {
    final h = await pumpM1(tester);
    await installQuestCatalog(tester, h, questSnapshot());
    await _nav(tester, 'quests');
    await tester.tap(find.text('Open item data in Settings'));
    await tester.pumpAndSettle();
    final title = _key('settings-title-${SettingsSection.itemData.name}');
    expect(Focus.of(tester.element(title)).hasPrimaryFocus, isTrue);
    expect(find.text('Back to Quests'), findsOneWidget);
  });
}
