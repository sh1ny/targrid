import 'package:targrid/ui/ember/ember_compact_controls.dart';

import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/domain/map_shortcuts.dart';
import 'package:targrid/domain/settings.dart';

import '../application/support/gated_database.dart';
import '../support/m1_widget_harness.dart';
import '../support/pump_async.dart';

Finder _key(String value) => find.byKey(Key(value));
final _fit = _key('shortcut-fitMap');

Future<void> _open(WidgetTester tester, String section) async {
  await tester.tap(_key('nav-settings'));
  await tester.pumpAndSettle();
  final link = _key('settings-nav-$section');
  expect(link, findsOneWidget);
  await tester.ensureVisible(link);
  await tester.tap(link);
  await tester.pumpAndSettle();
}

String? _value(WidgetTester tester) =>
    tester.widget<EmberPillSelect<String>>(_fit).value;

void _choose(WidgetTester tester, String key) =>
    tester.widget<EmberPillSelect<String>>(_fit).onChanged!(key);

void main() {
  testWidgets(
    'Only the edited control previews a pending key; commit and restart use the new key',
    (tester) async {
      final db = GatedDatabase(NativeDatabase.memory());
      final h = await pumpM1(tester, database: db);
      await _open(tester, 'shortcuts');
      expect(_value(tester), 'Home');
      final gate = db.saveGate = Completer<void>();
      try {
        _choose(tester, 'B');
        await pumpUntilComplete(tester, () => db.saveEntered.future);
        await tester.pump();
        expect(_value(tester), 'B');
        expect(
          h.services.settings.settings.mapShortcuts[MapShortcut.fitMap],
          'Home',
        );
      } finally {
        gate.complete();
      }
      await pumpUntilComplete(tester, () => h.services.settings.writesSettled);
      await tester.pump();
      final readback = (await tester.runAsync(db.readSettings))!.settings;
      expect(readback.mapShortcuts[MapShortcut.fitMap], 'B');
      expect(readback.mapShortcuts[MapShortcut.jumpToPlayer], 'C');
    },
  );

  testWidgets('Failed shortcut save keeps the old binding and its row error', (
    tester,
  ) async {
    final db = GatedDatabase(NativeDatabase.memory());
    final h = await pumpM1(tester, database: db);
    await _open(tester, 'shortcuts');
    await tester.runAsync(
      () => db.customStatement(
        "CREATE TRIGGER broken_shortcut BEFORE INSERT ON preferences "
        "BEGIN SELECT RAISE(ABORT, 'fixture write failure'); END",
      ),
    );
    _choose(tester, 'B');
    await pumpUntilComplete(tester, () => h.services.settings.writesSettled);
    await tester.pump();
    expect(_value(tester), 'Home');
    expect(
      find
          .text('Settings could not be saved. Your previous settings are kept.')
          .hitTestable(),
      findsWidgets,
    );
  });

  test('area keys cannot become new or restored Map bindings', () {
    const binding = MapShortcut.fitMap;
    const defaults = MapShortcuts.defaults();
    for (final (key, owner) in [
      ('1', 'Map'),
      ('2', 'Scanner'),
      ('3', 'Market'),
      ('4', 'Quests'),
      ('5', 'Hideout'),
      ('6', 'Loadout'),
    ]) {
      expect(defaults.conflict(binding, key, scanKey: 'F10'), owner);
      final restored = MapShortcuts.fromJson({
        binding.name: key,
      }, scanKey: 'F10');
      expect(restored[binding], binding.defaultKey, reason: 'key $key');
    }
  });

  testWidgets('T and 6 name their future actions but do not run them', (
    tester,
  ) async {
    final h = await pumpM1(tester);
    await _open(tester, 'shortcuts');
    for (final (key, action) in [('T', 'Raid clock'), ('6', 'Loadout')]) {
      _choose(tester, key);
      await pumpUntilComplete(tester, () => h.services.settings.writesSettled);
      await tester.pump();
      expect(find.text('$key is already used by $action.'), findsOneWidget);
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(_fit, findsNothing);
    final map = _key('native-map-viewport').hitTestable();
    for (final key in [LogicalKeyboardKey.keyT, LogicalKeyboardKey.digit6]) {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
      expect(map, findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
    }
  });

  testWidgets(
    'Both settings sections name the other owner and leave keys unchanged',
    (tester) async {
      final h = await pumpM1(tester);
      await _open(tester, 'shortcuts');
      for (final (key, action) in [
        ('C', 'Jump to player'),
        ('F9', 'Scan key'),
      ]) {
        _choose(tester, key);
        await pumpUntilComplete(
          tester,
          () => h.services.settings.writesSettled,
        );
        await tester.pump();
        expect(_value(tester), 'Home');
        expect(find.text('$key is already used by $action.'), findsOneWidget);
      }
      _choose(tester, 'F10');
      await pumpUntilComplete(tester, () => h.services.settings.writesSettled);
      await tester.pump();
      final liveScan = _key('settings-nav-liveScan');
      await tester.ensureVisible(liveScan);
      expect(
        h.services.settings.settings.mapShortcuts[MapShortcut.fitMap],
        'F10',
      );
      await tester.tap(liveScan);
      await tester.pumpAndSettle();
      final scanDropdown = _key('scan-hotkey-picker');
      await tester.ensureVisible(scanDropdown);
      await tester.tap(scanDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('F10').last);
      await tester.pumpAndSettle();
      expect(find.text('F10 is already used by Fit map.'), findsOneWidget);
      expect(
        tester.widget<EmberPillSelect<ScanHotkey>>(scanDropdown).value?.label,
        'F9',
      );
    },
  );
}
