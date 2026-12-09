import 'package:targrid/domain/raid_timers.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/m1_widget_harness.dart';
import '../support/raid_timer_support.dart';
import '../support/rendered_text_style.dart';

const _strip = Key('raid-timer-strip');
const _scavTooltip = 'Base 25:00 × Fence 1.00 × hideout 1.00';

Finder _inStrip(Finder matching) =>
    find.descendant(of: find.byKey(_strip), matching: matching);

void main() {
  testWidgets('strip shows all three entries on Map and Scanner', (
    tester,
  ) async {
    final h = await pumpTimerApp(tester);
    await useLogLines(tester, h, runningRaidLines);
    await pumpUntil(
      tester,
      () => h.services.raidTimers.view.entries.any(
        (e) => e.text == 'In raid 12:34',
      ),
    );
    for (final nav in const ['nav-map', 'nav-scanner']) {
      await tester.tap(find.byKey(Key(nav)));
      await tester.pumpAndSettle();
      expect(_inStrip(find.text('In raid 12:34')), findsOneWidget);
      expectTabularGeist(
        renderedTextStyle(tester, _inStrip(find.text('In raid 12:34'))),
      );
      expect(_inStrip(find.text('Run-through done')), findsOneWidget);
      expect(_inStrip(find.text('Scav ready')), findsOneWidget);
      final tooltip = tester.widget<Tooltip>(
        find.ancestor(of: find.byKey(_strip), matching: find.byType(Tooltip)),
      );
      expect(
        tooltip.message,
        startsWith('In raid 12:34\nRun-through done\nScav ready'),
      );
      expect(tooltip.message, contains(_scavTooltip));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('scav countdown renders 31:42 in tabular Geist', (tester) async {
    final h = await pumpM1(
      tester,
      clock: () => timerNow,
      shapeWire: (wire) {
        addScavCooldown(wire);
        (wire['items']['data'] as Map)['settings'] = {
          'scavCooldownSeconds': 1920,
        };
      },
    );
    await tester.runAsync(
      () => h.services.settings.recordScavCooldownStart(
        GameMode.pvp,
        timerNow.subtract(const Duration(seconds: 18)),
      ),
    );
    await tester.pumpAndSettle();
    expectTabularGeist(
      renderedTextStyle(tester, _inStrip(find.text('Scav 31:42'))),
    );
  });

  testWidgets('timers off hides the strip', (tester) async {
    final h = await pumpTimerApp(tester);
    await useLogLines(tester, h, runningRaidLines);
    await pumpUntil(tester, () => h.services.raidTimers.view.moving);
    expect(find.byKey(_strip), findsOneWidget);
    expect(_inStrip(find.byType(Text)), findsWidgets);

    await tester.runAsync(
      () => h.services.settings.setRaidTimers(
        (timers) => timers.copyWith(enabled: false),
      ),
    );
    await tester.pumpAndSettle();

    for (final nav in const ['nav-map', 'nav-scanner']) {
      await tester.tap(find.byKey(Key(nav)));
      await tester.pumpAndSettle();
      expect(_inStrip(find.byType(Text)), findsNothing);
      expect(find.byTooltip(_scavTooltip), findsNothing);
      expect(find.textContaining('In raid'), findsNothing);
      expect(find.textContaining('Run-through'), findsNothing);
    }
    final view = h.services.raidTimers.view;
    expect(view.entries, isEmpty);
    // No periodic update: a view that does not move keeps no timer.
    expect(view.moving, isFalse);
  });

  testWidgets('only the chosen entry shows', (tester) async {
    final h = await pumpTimerApp(tester);
    await tester.runAsync(
      () => h.services.settings.setRaidTimers(
        (timers) =>
            timers.copyWith(showTimeInRaid: false, showRunThrough: false),
      ),
    );
    await tester.pumpAndSettle();

    expect(h.services.raidTimers.view.entries.single.kind, RaidTimerKind.scav);
    expect(_inStrip(find.text('Scav ready')), findsOneWidget);
    expect(_inStrip(find.byType(Text)), findsOneWidget);
    expect(find.textContaining('In raid'), findsNothing);
    expect(find.textContaining('Last raid'), findsNothing);
    expect(find.textContaining('Run-through'), findsNothing);
  });
}
