import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/application/quest_tree_controller.dart';
import 'package:targrid/ui/quests/quest_canvas.dart';

import '../../support/quest_test_rig.dart';
import '../../support/real_fonts.dart';
import 'quest_widget_harness.dart';

void main() {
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
            tasks: [
              for (var i = 0; i < 19; i++)
                quest(
                  'q$i',
                  kappa: i < 3,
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
      final fit = find.byTooltip('Fit');
      final zoomIn = find.byTooltip('Zoom in');
      final zoomOut = find.byTooltip('Zoom out');
      expect(fit.hitTestable(), findsOneWidget);
      expect(zoomIn.hitTestable(), findsOneWidget);
      expect(zoomOut.hitTestable(), findsOneWidget);
      await tester.tap(fit);
      await tester.pumpAndSettle();
      expect(tester.getRect(root).width, lessThan(widthAt100 / 2));
      expect(node('q18').hitTestable(), findsOneWidget);
      await tester.tap(node('q18').hitTestable());
      await tester.pump(kDoubleTapTimeout);
      expect(rig.quests.selectedId, 'q18');
      expect(paths(), same(cachedPaths));
      await tester.tap(zoomIn);
      await tester.pumpAndSettle();
      expect(tester.getRect(root).width, closeTo(widthAt100 / 2, .5));
      for (var i = 0; i < 8; i++) {
        final button = tester.widget<IconButton>(
          find.descendant(of: zoomIn, matching: find.byType(IconButton)).first,
        );
        if (button.onPressed == null) break;
        await tester.tap(zoomIn);
        await tester.pumpAndSettle();
      }
      expect(tester.getRect(root).width, closeTo(widthAt100 * 2, .5));
      expect(paths(), same(cachedPaths));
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
