import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show OffsetLayer, RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/ui/ember/theme_access.dart';
import 'package:targrid_progress/targrid_progress.dart';

import '../../support/m1_widget_harness.dart';
import '../../support/pump_async.dart';
import '../../support/quest_list_fixtures.dart';
import '../../support/quest_shell_fixture.dart';
import '../../support/quest_test_rig.dart';
import '../../support/real_fonts.dart';
import 'quest_widget_harness.dart';

Finder _key(String key) => find.byKey(ValueKey(key));

void main() {
  for (final room in Brightness.values) {
    testWidgets('List filter ticks are readable in ${room.name}', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = room;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final h = await pumpM1(tester);
      await installQuestCatalog(
        tester,
        h,
        questSnapshot(
          traders: traders,
          tasks: [listQuest('quest', kappa: true)],
        ),
      );
      await tester.tap(_key('nav-quests'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilterChip, 'Kappa only'));
      await tester.pumpAndSettle();

      for (final text in ['By map', 'Kappa only']) {
        final chip = find.widgetWithText(FilterChip, text);
        final label = find.descendant(of: chip, matching: find.text(text));
        final bounds = tester.getRect(chip);
        final center = tester.getCenter(label);
        final crop = Rect.fromLTRB(
          bounds.left + 8,
          center.dy - 8,
          tester.getTopLeft(label).dx - 2,
          center.dy + 8,
        );
        final colors = tester.element(chip).ember;
        final layer =
            tester.binding.renderViews.single.debugLayer! as OffsetLayer;
        final image = (await tester.runAsync(
          () => layer.toImage(crop, pixelRatio: 2),
        ))!;
        try {
          final data = (await tester.runAsync(
            () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
          ))!;
          final ink = colors.ink.toARGB32() & 0x00ffffff;
          expect(
            Iterable<int>.generate(
              data.lengthInBytes ~/ 4,
              (i) => data.getUint32(i * 4) >> 8,
            ),
            contains(ink),
            reason: '$text tick must paint in the theme foreground',
          );
          final luminances = [
            colors.ink.computeLuminance(),
            Color(
              0xff000000 |
                  (data.getUint32((image.height ~/ 2) * image.width * 4) >> 8),
            ).computeLuminance(),
          ]..sort();
          expect(
            (luminances.last + .05) / (luminances.first + .05),
            greaterThanOrEqualTo(3),
          );
        } finally {
          image.dispose();
        }
      }
    });
  }

  testWidgets('Docked List keeps trader and state words intact at 150%', (
    tester,
  ) async {
    await tester.runAsync(loadRealFonts);
    final h = await pumpM1(tester, size: const Size(1081, 720), scale: 1.5);
    await installQuestCatalog(
      tester,
      h,
      questSnapshot(
        traders: [CatalogTraderLevels(id: 'peacekeeper', name: 'Peacekeeper')],
        tasks: [
          listQuest(
            'row',
            name: 'Cargo inspection',
            trader: 'peacekeeper',
            mapId: 'woods',
            objectives: [
              TaskObjective(id: 'document'),
              TaskObjective(id: 'folder'),
            ],
          ),
        ],
      ),
    );
    await tester.runAsync(
      () =>
          h.services.questTree.progress.setObjectiveComplete('document', true),
    );
    await pumpUntilComplete(tester, () => h.services.localProgress.settled);
    await tester.tap(_key('nav-quests'));
    await tester.pumpAndSettle();
    expect(_key('shell-inspector').hitTestable(), findsOneWidget);
    expect(_key('inspector-scrim'), findsNothing);

    final row = _key('quest-list-row-row');
    for (final word in ['Peacekeeper', 'Available', '1/2']) {
      final label = find.descendant(of: row, matching: find.text(word));
      final paragraph = tester.renderObject<RenderParagraph>(label);
      final boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: word.length),
      );
      expect(boxes.map((box) => box.top).toSet(), hasLength(1), reason: word);
      expect(tester.getRect(row).contains(tester.getCenter(label)), isTrue);
    }
    expect(tester.takeException(), isNull);
  });

  for (final size in [
    const Size(960, 720),
    const Size(1081, 720),
    const Size(1920, 1080),
  ]) {
    for (final room in Brightness.values) {
      testWidgets('Compact and wide layouts (${size.width}, ${room.name})', (
        tester,
      ) async {
        await tester.runAsync(loadRealFonts);
        tester.platformDispatcher.platformBrightnessTestValue = room;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final h = await pumpM1(tester, size: size);
        final gateName = List.filled(
          12,
          'A very long prerequisite name',
        ).join(' ');
        final longName = List.filled(12, 'A very long quest name').join(' ');
        await installQuestCatalog(
          tester,
          h,
          questSnapshot(
            traders: traders,
            tasks: [
              listQuest('gate', name: gateName, level: 99),
              listQuest('long', name: longName, prerequisites: [needs('gate')]),
              for (var i = 0; i < 30; i++) listQuest('ordinary-$i', level: 99),
              listQuest('last', name: 'Last quest', level: 99),
            ],
          ),
        );
        await tester.tap(_key('nav-quests'));
        await tester.pumpAndSettle();
        final sidebar = _key('quest-list-traders');
        final picker = _key('quest-list-trader-picker');
        expect(size.width > 1081 ? sidebar : picker, findsOneWidget);
        expect(size.width > 1081 ? picker : sidebar, findsNothing);
        for (final tab in ['availableNow', 'active', 'locked', 'done']) {
          expect(_key('quest-list-status-$tab').hitTestable(), findsOneWidget);
        }
        if (size.width <= 1081) {
          await tester.tap(picker);
          await tester.pumpAndSettle();
          expect(find.text('Therapist'), findsWidgets);
          await tester.tap(find.text('Therapist').hitTestable().last);
          await tester.pumpAndSettle();
        }
        await tester.tap(_key('quest-list-status-locked'));
        await tester.pumpAndSettle();
        final scroll = _key('quest-list-scroll');
        final rows = find.descendant(
          of: scroll,
          matching: find.byType(Scrollable),
        );
        expect(
          tester.widget<Scrollable>(rows).axisDirection,
          AxisDirection.down,
        );
        await tester.ensureVisible(_key('quest-list-row-long'));
        await tester.tap(_key('quest-list-row-long'));
        await tester.pumpAndSettle();
        final panel = _key('shell-inspector');
        final reason = find.descendant(
          of: panel,
          matching: find.text('Requires $gateName finished.'),
        );
        expect(
          find.descendant(of: panel, matching: find.text(longName)),
          findsOneWidget,
        );
        expect(reason, findsOneWidget);
        expect(
          tester.getSize(reason).width,
          lessThan(tester.getSize(panel).width),
        );
        if (size.width <= 1080) {
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
        }
        await tester.scrollUntilVisible(
          _key('quest-list-row-last'),
          200,
          scrollable: rows,
        );
        expect(_key('quest-list-row-last').hitTestable(), findsOneWidget);
        expect(tester.getRect(scroll).right, lessThanOrEqualTo(size.width));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
