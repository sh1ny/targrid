import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:targrid/application/settings_controller.dart';
import 'package:targrid/data/database.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/import_preview.dart';
import 'package:targrid/domain/settings.dart';

import 'support/gated_database.dart';

ImportPreview _preview() => ImportPreview(
  digest: 'settings-import',
  settings: ImportedPreferences(
    mode: GameMode.pve,
    selectedMap: 'woods',
    saveMarkerFilters: true,
    markerFilters: const {},
  ),
  pins: const [],
  winningActivity: const [],
  accounting: const [],
  exclusions: const [],
  sourcePaths: const [],
);

class _ReadbackDatabase extends GatedDatabase {
  _ReadbackDatabase() : super(NativeDatabase.memory());

  bool allowReadback = true;

  @override
  Future<StoredSettings> readSettings() {
    if (!allowReadback) throw StateError('settings read failed');
    return super.readSettings();
  }

  @override
  Future<void> commitImport(
    ImportPreview preview, {
    required bool replaceExisting,
  }) async {
    await super.commitImport(preview, replaceExisting: replaceExisting);
    allowReadback = false;
  }
}

void main() {
  test(
    'an import between edits keeps the imported mode and both local edits',
    () async {
      final db = GatedDatabase(NativeDatabase.memory());
      final settings = SettingsController(db);
      addTearDown(db.close);
      addTearDown(settings.dispose);
      await settings.load();
      final gate = db.saveGate = Completer<void>();
      final first = settings.setMapInputs(followGameLogs: false);
      await db.saveEntered.future;
      final imported = settings.commitImport(_preview(), replaceExisting: true);
      final second = settings.setThemeChoice(ThemeChoice.light);
      db.saveGate = null;
      gate.complete();

      expect(await first, isTrue);
      expect(await imported, isTrue);
      expect(await second, isTrue);
      final stored = (await db.readSettings()).settings;
      expect(stored.mode, GameMode.pve);
      expect(stored.selectedMap, 'woods');
      expect(stored.followGameLogs, isFalse);
      expect(stored.themeMode, ThemeChoice.light);
    },
  );

  test(
    'failed import readback does not let cooldowns or edits replace the import',
    () async {
      final db = _ReadbackDatabase();
      final settings = SettingsController(db);
      addTearDown(db.close);
      addTearDown(settings.dispose);
      await settings.load();
      expect(
        await settings.commitImport(_preview(), replaceExisting: true),
        isFalse,
      );
      final start = DateTime.utc(2026, 11, 1);
      await settings.recordScavCooldownStart(GameMode.pvp, start);
      expect(await settings.setThemeChoice(ThemeChoice.dark), isFalse);
      expect(db.saved.map((value) => value.mode), [GameMode.pve]);

      db.allowReadback = true;
      expect(await settings.setThemeChoice(ThemeChoice.light), isTrue);
      final stored = (await db.readSettings()).settings;
      expect(stored.mode, GameMode.pve);
      expect(stored.themeMode, ThemeChoice.light);
      expect(stored.raidTimers.scavCooldownStarts[GameMode.pvp], start);
    },
  );

  test('closing drains queued edits and refuses new edits', () async {
    final db = GatedDatabase(NativeDatabase.memory());
    final settings = SettingsController(db);
    addTearDown(db.close);
    addTearDown(settings.dispose);
    await settings.load();
    final gate = db.saveGate = Completer<void>();
    final first = settings.setMode(GameMode.pvp);
    await db.saveEntered.future;
    final second = settings.setMode(GameMode.pve);
    final closing = settings.closeWrites();
    final refused = settings.setMode(GameMode.seasonal);
    db.saveGate = null;
    gate.complete();

    await closing;
    expect((await db.readSettings()).settings.mode, GameMode.pve);
    expect(await first, isTrue);
    expect(await second, isTrue);
    expect(await refused, isFalse);
    expect(db.saved.map((value) => value.mode), [GameMode.pvp, GameMode.pve]);
  });
}
