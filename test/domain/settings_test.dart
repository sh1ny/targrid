import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/import_preview.dart';
import 'package:targrid/domain/settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('mode picks round-trip without changing fallback import behavior', () {
    final time = DateTime.utc(2026, 12, 16, 8, 0, 0, 42);
    final settings = AppSettings(mode: GameMode.seasonal, modePickedAt: time);
    final loaded = AppSettings.fromJson(
      settings.copyWith(themeMode: ThemeChoice.light).toJson(),
    );
    expect(loaded.mode, GameMode.seasonal);
    expect(loaded.modePickedAt, time);
    final imported = ImportedPreferences(
      mode: GameMode.pve,
      selectedMap: 'woods',
      saveMarkerFilters: false,
      markerFilters: const {},
    ).applyTo(loaded);
    expect(imported.mode, GameMode.pve);
    expect(imported.modePickedAt, isNull);
    expect(imported.themeMode, ThemeChoice.light);
  });

  test('malformed mode time leaves the mode fallback and other settings', () {
    final prefs = AppSettings(
      mode: GameMode.pve,
      selectedMap: 'woods',
    ).toJson();
    for (final bad in [
      4,
      true,
      '2026-02-31T12:00:00.000Z',
      '2026-12-16T08:00:00.000',
    ]) {
      final restored = AppSettings.fromJson({...prefs, 'modePickedAt': bad});
      expect(restored.mode, GameMode.pve);
      expect(restored.modePickedAt, isNull);
      expect(restored.selectedMap, 'woods');
    }
  });

  group('AppSettings.showAllQuests', () {
    test('defaults to false and round-trips through JSON', () {
      expect(AppSettings().showAllQuests, isFalse);
      final json = AppSettings().copyWith(showAllQuests: true).toJson();
      expect(json['showAllQuests'], isTrue);
      expect(AppSettings.fromJson(json).showAllQuests, isTrue);
      expect(
        AppSettings.fromJson(AppSettings().toJson()).showAllQuests,
        isFalse,
      );
    });

    test('an older settings JSON without it decodes as false', () {
      final older = AppSettings(mode: GameMode.pve).toJson()
        ..remove('showAllQuests');
      final read = AppSettings.fromJson(older);
      expect(read.showAllQuests, isFalse);
      expect(read.mode, GameMode.pve);
    });
  });

  group('AppSettings.themeMode', () {
    test('round-trips all three choices', () {
      expect(AppSettings().themeMode, ThemeChoice.system);
      for (final choice in ThemeChoice.values) {
        final json = AppSettings().copyWith(themeMode: choice).toJson();
        expect(json['themeMode'], choice.name);
        expect(AppSettings.fromJson(json).themeMode, choice);
      }
    });

    test('bad themeMode reads as system and keeps other settings', () {
      final base = AppSettings(
        selectedMap: 'customs',
        followGameLogs: false,
        themeMode: ThemeChoice.dark,
      ).toJson();
      for (final bad in <Object?>[null, 7, 'sepia', true]) {
        final withBad = {...base, 'themeMode': bad};
        final read = AppSettings.fromJson(withBad);
        expect(read.themeMode, ThemeChoice.system, reason: '$bad');
        expect(read.selectedMap, 'customs');
        expect(read.followGameLogs, isFalse);
      }
      final missing = {...base}..remove('themeMode');
      final read = AppSettings.fromJson(missing);
      expect(read.themeMode, ThemeChoice.system);
      expect(read.selectedMap, 'customs');
    });

    test('ImportPreview.applyTo keeps the stored choice', () {
      final stored = AppSettings(themeMode: ThemeChoice.light);
      final applied = ImportedPreferences(
        mode: GameMode.seasonal,
        selectedMap: 'customs',
        saveMarkerFilters: false,
        markerFilters: const {},
      ).applyTo(stored);
      expect(applied.themeMode, ThemeChoice.light);
      expect(applied.selectedMap, 'customs');
    });
  });

  group('AppSettings.trackerEnabled retired', () {
    test('a settings.json holding trackerEnabled still loads', () {
      final json = AppSettings(selectedMap: 'customs').toJson()
        ..['trackerEnabled'] = true;
      final loaded = AppSettings.fromJson(json);
      expect(loaded.selectedMap, 'customs');
      expect(loaded.toJson().containsKey('trackerEnabled'), isFalse);
    });

    test('toJson no longer writes trackerEnabled', () {
      expect(AppSettings().toJson().containsKey('trackerEnabled'), isFalse);
    });
  });

  group('AppSettings.mapShortcuts', () {
    test(
      'Old preferences restore six shortcut defaults and keep other settings',
      () {
        final json = AppSettings(selectedMap: 'woods').toJson()
          ..remove('mapShortcuts');
        final restored = AppSettings.fromJson(json);
        expect(restored.selectedMap, 'woods');
        expect(restored.toJson()['mapShortcuts'], {
          'jumpToPlayer': 'C',
          'fitMap': 'Home',
          'floorUp': 'Page Up',
          'floorDown': 'Page Down',
          'toggleAutoFloor': 'A',
          'focusFloorRail': 'F',
        });
      },
    );

    test('obsolete keys never reserve actions or survive saves', () {
      for (final (badLive, badKey) in const <(Object?, Object?)>[
        (true, 'F9'),
        ('yes', 9),
        (42, ['Ctrl+Q']),
        (null, 'F25'),
      ]) {
        final json =
            AppSettings(selectedMap: 'woods', followGameLogs: false).toJson()
              ..['liveScan'] = badLive
              ..['scanHotkey'] = badKey
              ..['mapShortcuts'] = {
                'jumpToPlayer': 'F9',
                'fitMap': 'Q',
                'floorUp': 'Q',
                'floorDown': 'A',
                'toggleAutoFloor': 'T',
                'focusFloorRail': 9,
              };
        final restored = AppSettings.fromJson(json);
        expect(restored.selectedMap, 'woods');
        expect(restored.followGameLogs, isFalse);
        expect(restored.toJson().containsKey('liveScan'), isFalse);
        expect(restored.toJson().containsKey('scanHotkey'), isFalse);
        // F9 is free (not reserved by obsolete scanHotkey), duplicate Q and
        // reserved T fall back without corrupting valid actions.
        expect(restored.toJson()['mapShortcuts'], {
          'jumpToPlayer': 'F9',
          'fitMap': 'Q',
          'floorUp': 'Page Up',
          'floorDown': 'Page Down',
          'toggleAutoFloor': 'A',
          'focusFloorRail': 'F',
        });
        final edited = restored.copyWith(selectedMap: 'customs').toJson();
        expect(edited.containsKey('liveScan'), isFalse);
        expect(edited.containsKey('scanHotkey'), isFalse);
        expect(edited['selectedMap'], 'customs');
      }
    });

    test('valid saved swaps and vacated keys survive import and restart', () {
      final json = AppSettings().toJson()
        ..['mapShortcuts'] = {
          'jumpToPlayer': 'A',
          'toggleAutoFloor': 'C',
          'fitMap': 'F10',
        };
      final imported = ImportedPreferences(
        mode: GameMode.pve,
        selectedMap: 'woods',
        saveMarkerFilters: false,
        markerFilters: const {},
      ).applyTo(AppSettings.fromJson(json));
      final restored = AppSettings.fromJson(imported.toJson());
      expect(restored.selectedMap, 'woods');
      expect(restored.toJson()['mapShortcuts'], containsPair('fitMap', 'F10'));
      expect(
        restored.toJson()['mapShortcuts'],
        containsPair('jumpToPlayer', 'A'),
      );
      expect(
        restored.toJson()['mapShortcuts'],
        containsPair('toggleAutoFloor', 'C'),
      );
    });
  });

  group('dormant ScanHotkey enum', () {
    test('retains virtual-key codes for dormant trigger tests', () {
      expect(ScanHotkey.values, hasLength(25));
      expect(ScanHotkey.off.vk, 0);
      expect(ScanHotkey.off.label, 'Off');
      expect(ScanHotkey.f1.vk, 0x70);
      expect(ScanHotkey.f9.vk, 0x78);
      expect(ScanHotkey.f24.vk, 0x87);
      expect(ScanHotkey.f24.label, 'F24');
    });
  });
}
