import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/application/quest_tree_controller.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/local_progress.dart';
import 'package:targrid/ui/quests/quest_canvas.dart';
import 'package:targrid_progress/targrid_progress.dart' show CatalogItemReward;

import '../../support/quest_test_rig.dart';
import '../../support/real_fonts.dart';
import 'quest_widget_harness.dart';

void main() {
  testWidgets('Fit includes the whole standalone section label', (
    tester,
  ) async {
    await tester.runAsync(loadRealFonts);
    final rig = QuestTestRig();
    addTearDown(rig.close);
    await tester.runAsync(
      () => rig.start(
        questSnapshot(traders: traders, tasks: [quest('isolated')]),
        attach: true,
      ),
    );
    await pumpQuests(tester, rig.quests);
    rig.quests.chooseQuest('isolated');
    rig.quests.chooseTreeScope(QuestTreeScope.aroundSelected);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Fit'));
    await tester.pumpAndSettle();
    final label = tester.renderObject<RenderParagraph>(
      find.text('Standalone · 1 quest (no links in this view)'),
    );
    expect(
      label.size.width,
      greaterThanOrEqualTo(label.getMaxIntrinsicWidth(double.infinity) - .5),
    );
  });

  testWidgets('mode loading retires only the outgoing camera', (tester) async {
    final rig = QuestTestRig();
    addTearDown(rig.close);
    CatalogSnapshot snapshot(GameMode mode) => questSnapshot(
      mode: mode,
      traders: traders,
      tasks: [
        for (var i = 0; i < 14; i++)
          quest('q$i', prerequisites: i == 0 ? [] : [needs('q${i - 1}')]),
      ],
    );
    await tester.runAsync(
      () => rig.start(snapshot(GameMode.pvp), attach: true),
    );
    await pumpQuests(tester, rig.quests);
    ScrollPosition horizontal() => tester
        .stateList<ScrollableState>(
          find.descendant(
            of: find.byKey(const ValueKey('quest-viewport')),
            matching: find.byType(Scrollable),
          ),
        )
        .singleWhere((state) => state.axisDirection == AxisDirection.right)
        .position;
    horizontal().jumpTo(510);
    await tester.pumpAndSettle();
    Future<void> switchThroughLoading(GameMode mode) async {
      final ready = Completer<CatalogSnapshot?>();
      rig.catalogInputs.heldLoad = ready.future;
      late Future<void> switching;
      await tester.runAsync(() async {
        switching = rig.use(mode);
      });
      await tester.pump();
      expect(node('q0'), findsNothing);
      await tester.runAsync(() async {
        ready.complete(snapshot(mode));
        await switching;
      });
      await tester.pumpAndSettle();
    }

    await switchThroughLoading(GameMode.pve);
    expect(horizontal().pixels, 0);
    horizontal().jumpTo(230);
    await tester.pumpAndSettle();
    await switchThroughLoading(GameMode.pvp);
    expect(horizontal().pixels, 510);
    await switchThroughLoading(GameMode.pve);
    expect(horizontal().pixels, 230);
  });

  for (final (width, height, theme) in [
    (960.0, 720.0, Brightness.light),
    (1081.0, 720.0, Brightness.dark),
    (1920.0, 1080.0, Brightness.dark),
    (960.0, 720.0, Brightness.dark),
    (1920.0, 1080.0, Brightness.light),
  ]) {
    testWidgets('quest-tree: Bounds and layout ($width, $theme)', (
      tester,
    ) async {
      await tester.runAsync(loadRealFonts);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, height);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final rig = QuestTestRig();
      addTearDown(rig.close);
      await tester.runAsync(
        () => rig.start(
          questSnapshot(
            items: [marker],
            tasks: [
              for (var i = 0; i < 19; i++)
                quest(
                  'q$i',
                  kappa: i < 3,
                  finish: const [
                    CatalogItemReward(itemId: 'marker', quantity: 1),
                  ],
                  prerequisites: i == 0 ? [] : [needs('q${i - 1}')],
                ),
            ],
            traders: traders,
          ),
          attach: true,
        ),
      );
      await pumpQuests(
        tester,
        rig.quests,
        brightness: theme,
        inspector: width > 1080,
      );
      final root = node('q0');
      final widthAt100 = tester.getRect(root).width;
      QuestEdgePaths paths() => tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((paint) => paint.painter)
          .whereType<QuestGraphEdges>()
          .single
          .paths;
      final cachedPaths = paths();
      await tester.runAsync(() => mark(rig, 'q0', ProgressTaskStatus.started));
      await tester.pumpAndSettle();
      expect(rig.quests.recordedState('q0'), ProgressTaskStatus.started);
      expect(paths(), same(cachedPaths));
      rig.quests.chooseReward('marker');
      await tester.pumpAndSettle();
      expect(paths(), same(cachedPaths));
      rig.quests.clearRewardFilter();
      await tester.pumpAndSettle();
      expect(paths(), same(cachedPaths));
      final fit = find.byTooltip('Fit');
      final zoomIn = find.byTooltip('Zoom in');
      final zoomOut = find.byTooltip('Zoom out');
      bool enabled(Finder tooltip) =>
          tester
              .widget<IconButton>(
                find.ancestor(of: tooltip, matching: find.byType(IconButton)),
              )
              .onPressed !=
          null;
      expect(tester.getSize(fit), const Size.square(28));
      expect(tester.getCenter(zoomOut).dy - tester.getCenter(zoomIn).dy, 28);
      expect(fit.hitTestable(), findsOneWidget);
      expect(zoomIn.hitTestable(), findsOneWidget);
      expect(zoomOut.hitTestable(), findsOneWidget);
      await tester.tap(fit);
      await tester.pumpAndSettle();
      expect(tester.getRect(root).width, lessThan(widthAt100 / 2));
      expect(enabled(zoomOut), isFalse);
      final fittedWidth = tester.getRect(root).width;
      tester.view.physicalSize = Size(width - 100, height);
      await tester.pumpAndSettle();
      expect(tester.getRect(root).width, lessThan(fittedWidth));
      tester.view.physicalSize = Size(width, height);
      await tester.pumpAndSettle();
      expect(tester.getRect(root).width, closeTo(fittedWidth, .5));
      expect(node('q18').hitTestable(), findsOneWidget);
      await tester.tap(node('q18').hitTestable());
      await tester.pump(kDoubleTapTimeout);
      expect(rig.quests.selectedId, 'q18');
      expect(paths(), same(cachedPaths));
      await tester.tap(zoomIn);
      await tester.pumpAndSettle();
      expect(tester.getRect(root).width, closeTo(widthAt100 / 2, .5));
      await tester.tap(zoomIn);
      await tester.pumpAndSettle();
      expect(tester.getRect(root).width, closeTo(widthAt100 * .5 * 1.25, .5));
      await tester.tap(zoomOut);
      await tester.pumpAndSettle();
      expect(tester.getRect(root).width, closeTo(widthAt100 / 2, .5));
      expect(enabled(zoomOut), isFalse);
      rig.quests.chooseTreeScope(QuestTreeScope.kappaPath);
      await tester.pumpAndSettle();
      expect(tester.getRect(root).width, closeTo(widthAt100 / 2, .5));
      rig.quests.chooseTreeScope(QuestTreeScope.wholeTrader);
      await tester.pumpAndSettle();
      final restoredPaths = paths();
      for (var i = 0; i < 8; i++) {
        if (!enabled(zoomIn)) break;
        await tester.tap(zoomIn);
        await tester.pumpAndSettle();
      }
      expect(tester.getRect(root).width, closeTo(widthAt100 * 2, .5));
      expect(paths(), same(restoredPaths));
      await tester.tap(fit);
      await tester.pumpAndSettle();
      rig.quests.chooseTreeScope(QuestTreeScope.kappaPath);
      await tester.pumpAndSettle();
      expect(tester.getRect(root).width, greaterThan(widthAt100 / 2));
      await tester.tap(root.hitTestable());
      await tester.pump(kDoubleTapTimeout);
      await tester.pumpAndSettle();
      expect(rig.quests.selectedId, 'q0');
      expect(rig.quests.focusedId, 'q0');
      await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
      await tester.pumpAndSettle();
      expect(find.text('Show details'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      rig.quests.chooseTreeScope(QuestTreeScope.aroundSelected);
      await tester.pumpAndSettle();
      expect(zoomIn.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
