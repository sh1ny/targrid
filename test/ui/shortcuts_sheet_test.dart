import 'dart:async';
import 'dart:ui' show ViewFocusDirection, ViewFocusEvent, ViewFocusState;

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/map_shortcuts.dart';

import '../application/support/gated_database.dart';
import '../support/map_widget_harness.dart';
import '../support/pump_async.dart';

Finder _key(String label) => find.byKey(Key(label));
final _sheet = _key('shortcuts-sheet');
final _palette = _key('command-palette');
final _input = _key('palette-query');

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

Future<void> _chord(
  WidgetTester tester,
  LogicalKeyboardKey modifier,
  LogicalKeyboardKey key,
) async {
  await tester.sendKeyDownEvent(modifier);
  try {
    await _press(tester, key);
  } finally {
    await tester.sendKeyUpEvent(modifier);
  }
}

Future<void> _question(WidgetTester tester) =>
    _chord(tester, LogicalKeyboardKey.shiftLeft, LogicalKeyboardKey.slash);
Future<void> _search(WidgetTester tester) =>
    _chord(tester, LogicalKeyboardKey.controlLeft, LogicalKeyboardKey.keyK);

void main() {
  testWidgets(
    'Question mark needs window focus and a noneditor; Ctrl K opens from an editor',
    (tester) async {
      await pumpMapFixture(tester, size: const Size(960, 720));
      void windowFocus(ViewFocusState state) =>
          tester.binding.handleViewFocusChanged(
            ViewFocusEvent(
              viewId: tester.view.viewId,
              state: state,
              direction: ViewFocusDirection.undefined,
            ),
          );
      windowFocus(ViewFocusState.unfocused);
      await _question(tester);
      expect(_sheet, findsNothing);
      await _search(tester);
      expect(_palette, findsNothing);
      windowFocus(ViewFocusState.focused);
      await tester.tap(_key('nav-map'));
      await _question(tester);
      expect(_sheet, findsOneWidget);
      expect(Focus.of(tester.element(_key('shortcuts-list'))).hasFocus, isTrue);
      var previousY = 0.0;
      for (final (label, cap) in [
        ('Map', '1'),
        ('Scanner', '2'),
        ('Quests', '4'),
        ('Settings', ','),
      ]) {
        final row = _key('shortcut-sheet-$label');
        expect(
          find.descendant(of: row, matching: find.text(cap)),
          findsOneWidget,
        );
        final y = tester.getTopLeft(row).dy;
        expect(y, greaterThan(previousY));
        previousY = y;
      }
      expect(_key('nav-scanner').hitTestable(), findsNothing);
      await _press(tester, LogicalKeyboardKey.escape);

      await tester.tap(_key('nav-settings'));
      await tester.pumpAndSettle();
      final field = find.byKey(
        const ValueKey('commit-field-Run-through length (m:ss)'),
      );
      await tester.ensureVisible(field);
      await tester.showKeyboard(field);
      final opener = FocusManager.instance.primaryFocus;
      await _question(tester);
      expect(_sheet, findsNothing);
      await _search(tester);
      expect(_input, findsOneWidget);
      await _press(tester, LogicalKeyboardKey.escape);
      expect(FocusManager.instance.primaryFocus, same(opener));
    },
  );

  testWidgets(
    'All shortcuts preserves the original opener without reopening the palette',
    (tester) async {
      await pumpMapFixture(tester, size: const Size(960, 720));
      await tester.tap(_key('inspector-toggle'));
      await tester.pumpAndSettle();
      await tester.tap(_key('map-tab-markers'));
      await tester.pumpAndSettle();
      await tester.showKeyboard(find.widgetWithText(TextField, 'Find markers'));
      final opener = FocusManager.instance.primaryFocus;
      await _search(tester);
      expect(_palette, findsOneWidget);
      await tester.tap(_key('palette-all-shortcuts'));
      await tester.pumpAndSettle();
      expect(_sheet, findsOneWidget);
      expect(_palette, findsNothing);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.escape);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
      expect(_palette, findsNothing);
      expect(_key('inspector-scrim'), findsOneWidget);
      expect(FocusManager.instance.primaryFocus, same(opener));
    },
  );

  for (final (name, button, layer) in [
    (
      'mode',
      _key('top-game-mode'),
      find.byWidgetPredicate((widget) => widget is PopupMenuItem<GameMode>),
    ),
    ('Stats', _key('nav-stats'), find.text('PvP stats')),
    ('Import', _key('nav-import'), find.byType(AlertDialog)),
    ('Map picker', _key('map-picker'), _key('map-picker-item-shoreline')),
    (
      'pin editor',
      _key('pins-add'),
      find.widgetWithText(AlertDialog, 'Add pin'),
    ),
  ]) {
    testWidgets('Existing menu or dialog keeps both X22 keys ($name)', (
      tester,
    ) async {
      await pumpMapFixture(tester, size: const Size(960, 720));
      if (name == 'pin editor') {
        await tester.tap(_key('inspector-toggle'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Pins'));
        await tester.pumpAndSettle();
      }
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(layer, findsWidgets);
      await _search(tester);
      await _question(tester);
      expect(_palette, findsNothing);
      expect(_sheet, findsNothing);
      expect(layer, findsWidgets);
    });
  }

  testWidgets(
    'Sheet, Map help and dispatch use the committed key, not a held edit',
    (tester) async {
      final db = GatedDatabase(NativeDatabase.memory());
      final h = await pumpMapFixture(tester, database: db);
      final settings = h.services.settings;
      final gate = db.saveGate = Completer<void>();
      Future<String?>? edit;
      Finder cap(String label) => find.descendant(
        of: _key('shortcut-sheet-Fit map'),
        matching: find.text(label),
      );
      try {
        await tester.runAsync(() async {
          edit = settings.setMapShortcut(
            MapShortcut.fitMap,
            'F24',
            scanHolds: h.services.scanner.holdsScanKey,
          );
          await db.saveEntered.future;
        });
        await _question(tester);
        expect(cap('Home'), findsOneWidget);
        expect(cap('F24'), findsNothing);
      } finally {
        gate.complete();
      }
      await pumpUntilComplete(tester, () async => expect(await edit, isNull));
      await tester.pumpAndSettle();
      expect(cap('F24'), findsOneWidget);
      await _press(tester, LogicalKeyboardKey.escape);
      await tester.tap(_key('map-picker'));
      await tester.pumpAndSettle();
      await tester.tap(_key('map-picker-help'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('F24'),
        ),
        findsOneWidget,
      );
      await _press(tester, LogicalKeyboardKey.escape);
      final viewport = tester.getRect(_key('native-map-viewport'));
      await tester.tapAt(viewport.centerRight - const Offset(80, 50));
      await tester.pumpAndSettle();
      final maps = h.services.maps;
      final fitted = maps.transform.translationX;
      maps.panBy(40, 0);
      await _press(tester, LogicalKeyboardKey.home);
      expect(maps.transform.translationX, fitted + 40);
      await tester.sendKeyEvent(LogicalKeyboardKey.f24, platform: 'windows');
      await tester.pumpAndSettle();
      expect(maps.transform.translationX, fitted);
    },
  );

  for (final escape in [false, true]) {
    testWidgets(
      'Settings Back and Escape return to the rail over a covered Map ($escape)',
      (tester) async {
        await pumpMapFixture(tester, size: const Size(960, 720));
        await tester.tap(_key('inspector-toggle'));
        await tester.pumpAndSettle();
        final rail = _key('nav-settings');
        await tester.tap(rail);
        await tester.pumpAndSettle();
        final back = find.text('Back to Map');
        expect(back, findsOneWidget);
        if (escape) {
          await _press(tester, LogicalKeyboardKey.escape);
        } else {
          await tester.tap(back);
          await tester.pumpAndSettle();
        }
        expect(_key('inspector-scrim'), findsOneWidget);
        expect(back, findsNothing);
        expect(FocusManager.instance.primaryFocus?.debugLabel, 'Settings');
        expect(_key('native-map-viewport').hitTestable(), findsNothing);
      },
    );
  }
}
