import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/m1_widget_harness.dart';
import '../../support/quest_list_fixtures.dart';
import '../../support/quest_shell_fixture.dart';
import '../../support/quest_test_rig.dart';
import '../../support/real_fonts.dart';
import 'quest_widget_harness.dart';

Finder _key(String key) => find.byKey(ValueKey(key));

void main() {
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
