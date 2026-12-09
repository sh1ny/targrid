import 'dart:ui'
    show Tristate, ViewFocusDirection, ViewFocusEvent, ViewFocusState;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/ui/map_screen.dart';
import 'package:targrid/ui/quests/quests_screen.dart';
import 'package:targrid/ui/scanner_screen.dart';
import 'package:targrid/ui/settings/settings_page.dart';

import '../support/m1_widget_harness.dart';
import '../support/real_fonts.dart';

Finder key(String value) => find.byKey(ValueKey(value));

Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('approved rail and labelled tools fit the first compact width', (
    tester,
  ) async {
    await tester.runAsync(loadRealFonts);
    final h = await pumpM1(tester, size: const Size(960, 720));
    final top = key('shell-top-bar');
    final rail = key('shell-rail');
    final bar = tester.getRect(top);
    expect(bar.height, 44);
    expect(tester.getRect(rail).width, 64);
    expect(tester.getRect(rail).top, bar.bottom);
    final areaLabels = find.descendant(of: rail, matching: find.byType(Text));
    expect(tester.widgetList<Text>(areaLabels).map((text) => text.data), [
      'Map',
      'Scanner',
      'Market',
      'Quests',
      'Hideout',
      'Loadout',
      'Stats',
      'Import',
      'New',
      'Settings',
    ]);
    expect(
      tester
          .widgetList<Tooltip>(
            find.descendant(of: rail, matching: find.byType(Tooltip)),
          )
          .map((tooltip) => tooltip.message),
      contains('Map (1)'),
    );
    expect(key('nav-map').hitTestable(), findsOneWidget);
    expect(find.byTooltip('Inspector (I)').hitTestable(), findsOneWidget);
    expect(
      find.descendant(of: top, matching: find.text('Inspector')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: top, matching: key('top-game-mode')),
      findsOneWidget,
    );
    for (final entry in h.services.raidTimers.view.entries) {
      expect(
        find.descendant(of: top, matching: find.text(entry.text)).hitTestable(),
        findsOneWidget,
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('frame keys are window-local and leave an editor alone', (
    tester,
  ) async {
    await pumpM1(tester, size: const Size(960, 720));
    expect(find.byType(MapScreen), findsOneWidget);
    await press(tester, LogicalKeyboardKey.digit2);
    expect(find.byType(ScannerScreen), findsOneWidget);
    await press(tester, LogicalKeyboardKey.digit4);
    expect(find.byType(QuestsScreen), findsOneWidget);
    await press(tester, LogicalKeyboardKey.digit3);
    expect(find.byType(QuestsScreen), findsOneWidget);

    void setViewFocus(ViewFocusState state) =>
        tester.binding.handleViewFocusChanged(
          ViewFocusEvent(
            viewId: tester.view.viewId,
            state: state,
            direction: ViewFocusDirection.undefined,
          ),
        );
    setViewFocus(ViewFocusState.unfocused);
    await press(tester, LogicalKeyboardKey.digit1);
    expect(find.byType(QuestsScreen), findsOneWidget);
    setViewFocus(ViewFocusState.focused);
    await tester.tap(find.widgetWithText(TextField, 'Search items…'));
    await tester.pump();
    await press(tester, LogicalKeyboardKey.digit1);
    expect(find.byType(QuestsScreen), findsOneWidget);
    await press(tester, LogicalKeyboardKey.tab);
    await press(tester, LogicalKeyboardKey.digit1);
    expect(find.byType(MapScreen), findsOneWidget);
    await press(tester, LogicalKeyboardKey.comma);
    expect(find.byType(SettingsPage), findsOneWidget);
    await press(tester, LogicalKeyboardKey.keyI);
    await press(tester, LogicalKeyboardKey.digit2);
    expect(find.byType(SettingsPage), findsNothing);
    expect(find.byType(ScannerScreen), findsOneWidget);
    expect(key('inspector-scrim'), findsNothing);
  });

  testWidgets('Quests view controls are in the top bar and follow Ctrl F', (
    tester,
  ) async {
    await pumpM1(tester, size: const Size(960, 720));
    final semantics = tester.ensureSemantics();
    await tester.tap(key('nav-quests'));
    await tester.pumpAndSettle();
    final top = key('shell-top-bar');
    final tree = find.descendant(of: top, matching: key('quest-view-tree'));
    final progress = find.descendant(
      of: top,
      matching: key('quest-view-progress'),
    );
    expect(tree.hitTestable(), findsOneWidget);
    await tester.tap(progress);
    await tester.pumpAndSettle();
    expect(key('quest-progress'), findsOneWidget);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await press(tester, LogicalKeyboardKey.keyF);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    final selected = tester.getSemantics(tree);
    expect(selected.flagsCollection.isSelected, Tristate.isTrue);
    expect(key('quest-progress'), findsNothing);
    semantics.dispose();
  });

  testWidgets(
    'the interim Markers tab survives inspector close and area switch',
    (tester) async {
      await pumpM1(tester, size: const Size(1081, 720));
      final inspector = key('shell-inspector');
      final markers = find.descendant(
        of: inspector,
        matching: key('map-tab-markers'),
      );
      await tester.tap(markers);
      await tester.pumpAndSettle();
      expect(find.text('Find markers'), findsOneWidget);
      await tester.tap(key('inspector-toggle'));
      await tester.pumpAndSettle();
      await tester.tap(key('nav-scanner'));
      await tester.pumpAndSettle();
      await tester.tap(key('nav-map'));
      await tester.pumpAndSettle();
      await tester.tap(key('inspector-toggle'));
      await tester.pumpAndSettle();
      expect(find.text('Find markers'), findsOneWidget);
    },
  );

  testWidgets(
    'one rail traversal stop, reserved slots and focus after Settings',
    (tester) async {
      await pumpM1(tester, size: const Size(960, 720));
      await tester.tap(key('nav-map'));
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.byType(MapScreen), findsOneWidget);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.byType(QuestsScreen), findsOneWidget);
      await press(tester, LogicalKeyboardKey.end);
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.byType(SettingsPage), findsOneWidget);
      await press(tester, LogicalKeyboardKey.escape);
      expect(find.byType(QuestsScreen), findsOneWidget);
      final focused = FocusManager.instance.primaryFocus!;
      expect(focused.debugLabel, 'Settings');
      await press(tester, LogicalKeyboardKey.tab);
      expect(FocusManager.instance.primaryFocus, isNot(same(focused)));
      expect(
        FocusManager.instance.primaryFocus?.context
            ?.findAncestorWidgetOfExactType<Scrollable>()
            ?.axisDirection,
        isNot(AxisDirection.down),
      );
    },
  );

  for (final (width, scale) in [(640.0, 1.0), (1081.0, 1.5), (320.0, 1.5)]) {
    testWidgets('header retains usable actions at $width and $scale', (
      tester,
    ) async {
      await tester.runAsync(loadRealFonts);
      await pumpM1(tester, size: Size(width, 720), scale: scale);
      await tester.tap(key('nav-quests'));
      await tester.pumpAndSettle();
      final top = key('shell-top-bar');
      final clock = key('raid-timer-strip');
      final inspector = key('inspector-toggle');
      final mode = key('top-game-mode');
      for (final control in [clock, inspector, mode]) {
        expect(control.hitTestable(), findsOneWidget);
      }
      if (width == 320) {
        expect(key('shell-top-stacked'), findsOneWidget);
        expect(tester.getRect(top).height, greaterThan(2 * 44));
        expect(
          tester.getRect(mode).top,
          greaterThan(tester.getRect(inspector).bottom),
        );
        await tester.tap(key('top-search-opener'));
        await tester.pumpAndSettle();
        expect(
          find.widgetWithText(TextField, 'Search items…').hitTestable(),
          findsOneWidget,
        );
        await press(tester, LogicalKeyboardKey.escape);
      }
      await tester.tap(clock);
      await tester.pumpAndSettle();
      expect(
        Focus.of(tester.element(key('settings-title-raidTimers')))
            .hasPrimaryFocus,
        isTrue,
      );
    });
  }

  for (final (action, layer) in [
    ('nav-stats', find.text('PvP stats')),
    ('nav-import', find.byType(AlertDialog)),
    ('top-game-mode', find.byType(PopupMenuItem<GameMode>)),
  ]) {
    testWidgets('$action owns shortcuts until it closes', (tester) async {
      await pumpM1(tester, size: const Size(960, 720));
      await tester.tap(key(action));
      await tester.pumpAndSettle();
      expect(layer, findsWidgets);
      await press(tester, LogicalKeyboardKey.digit2);
      await press(tester, LogicalKeyboardKey.keyI);
      expect(layer, findsWidgets);
      expect(find.byType(MapScreen), findsOneWidget);
      expect(key('inspector-scrim'), findsNothing);
      await press(tester, LogicalKeyboardKey.escape);
      expect(layer, findsNothing);
      expect(find.byType(MapScreen), findsOneWidget);
    });
  }

  testWidgets('Escape closes search and then the overlay only', (tester) async {
    final h = await pumpM1(tester, size: const Size(960, 720));
    await tester.tap(key('inspector-toggle'));
    await tester.pumpAndSettle();
    final scrim = key('inspector-scrim');
    final results = key('top-search-results');
    expect(scrim, findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Search items…'),
      'Synthetic',
    );
    await tester.pumpAndSettle();
    expect(results, findsOneWidget);
    await press(tester, LogicalKeyboardKey.escape);
    expect(results, findsNothing);
    expect(scrim, findsOneWidget);
    await press(tester, LogicalKeyboardKey.escape);
    expect(scrim, findsNothing);
    expect(h.services.selection.selectedId, isNull);
  });

  for (final (area, source, answer) in [
    ('map', MapScreen, MapScreen),
    ('scanner', ScannerScreen, ScannerScreen),
    ('quests', QuestsScreen, ScannerScreen),
  ]) {
    for (final fromSettings in [false, true]) {
      testWidgets(
        'confirmed item pick from $area opens $answer (Settings: $fromSettings)',
        (tester) async {
          final h = await pumpM1(tester, size: const Size(960, 720));
          final item = h.services.catalog.snapshot!.items.values.first;
          await tester.tap(key('nav-$area'));
          await tester.pumpAndSettle();
          if (fromSettings) {
            await tester.tap(key('nav-settings'));
            await tester.pumpAndSettle();
          }
          final field = find.widgetWithText(TextField, 'Search items…');
          await tester.enterText(field, item.name);
          await tester.pumpAndSettle();
          expect(h.services.selection.selectedId, isNull);
          expect(
            find.byType(fromSettings ? SettingsPage : source),
            findsOneWidget,
          );
          final result = find.descendant(
            of: key('top-search-results'),
            matching: find.text(item.name),
          );
          await tester.runAsync(() => tester.tap(result.first));
          await tester.pumpAndSettle();
          expect(h.services.selection.selectedId, item.id);
          expect(find.byType(answer), findsOneWidget);
        },
      );
    }
  }
}
