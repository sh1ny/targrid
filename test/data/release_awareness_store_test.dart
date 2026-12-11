import 'dart:io';

import 'package:drift/native.dart';
import 'package:targrid/application/settings_controller.dart';
import 'package:targrid/data/database.dart';
import 'package:targrid/data/release_awareness_store.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/import_preview.dart';
import 'package:targrid/domain/settings.dart';
import 'package:test/test.dart';

void main() {
  late Directory directory;
  late File file;
  late BlackgridDatabase first;
  late SettingsController settings;
  final now = DateTime.utc(2026, 12, 11);
  const day = Duration(days: 1);

  setUp(() async {
    directory = Directory.systemTemp.createTempSync('release-awareness-');
    file = File('${directory.path}/targrid.sqlite');
    first = BlackgridDatabase(NativeDatabase(file));
    settings = SettingsController(first);
    await settings.load();
  });

  tearDown(() async {
    await settings.closeWrites();
    settings.dispose();
    await first.close();
    await directory.delete(recursive: true);
  });

  test(
    'Two SQLite connections and a restart share the same daily reservation',
    () async {
      expect(await settings.setCheckForUpdates(true), isTrue);
      final left = SqliteReleaseAwarenessStore(first);
      final second = BlackgridDatabase(NativeDatabase(file));
      final right = SqliteReleaseAwarenessStore(second);
      await right.read();
      final reservations = await Future.wait([
        left.reserve(now),
        right.reserve(now),
      ]);
      expect(reservations.where((result) => result.claimed), hasLength(1));
      expect(
        reservations.map((result) => result.nextAt),
        everyElement(now.add(day)),
      );
      await second.close();
      final restarted = BlackgridDatabase(NativeDatabase(file));
      addTearDown(restarted.close);
      final store = SqliteReleaseAwarenessStore(restarted);
      expect(
        (await store.reserve(now.add(const Duration(hours: 23)))).claimed,
        isFalse,
      );
      expect((await store.reserve(now.add(day))).claimed, isTrue);
    },
  );

  test(
    'A far-future reservation rebases without admitting a request',
    () async {
      await settings.setCheckForUpdates(true);
      final store = SqliteReleaseAwarenessStore(first);
      expect(
        (await store.reserve(now.add(const Duration(days: 2)))).claimed,
        isTrue,
      );
      final rebased = await store.reserve(now);
      expect(rebased.claimed, isFalse);
      expect(rebased.nextAt, now.add(day));
      expect((await store.reserve(now.add(day))).claimed, isTrue);
    },
  );

  test('A stale theme edit cannot restore withdrawn consent', () async {
    await settings.setCheckForUpdates(true);
    final second = BlackgridDatabase(NativeDatabase(file));
    final stale = SettingsController(second);
    addTearDown(() async {
      await stale.closeWrites();
      stale.dispose();
      await second.close();
    });
    await stale.load();
    expect(stale.settings.checkForUpdates, isTrue);
    final store = SqliteReleaseAwarenessStore(first);
    expect((await store.reserve(now)).claimed, isTrue);
    expect(await store.saveVerifiedTag(now, 'v1.2.3'), isTrue);
    await settings.setCheckForUpdates(false);
    expect(await stale.setThemeChoice(ThemeChoice.dark), isTrue);
    expect(stale.settings.checkForUpdates, isFalse);
    await stale.commitImport(
      ImportPreview(
        digest: 'update-consent-fixture',
        settings: ImportedPreferences(
          mode: GameMode.pve,
          selectedMap: stale.settings.selectedMap,
          saveMarkerFilters: false,
          markerFilters: {},
        ),
        pins: [],
        winningActivity: [],
        accounting: [],
        exclusions: [],
        sourcePaths: [],
      ),
      replaceExisting: true,
    );
    expect(stale.settings.checkForUpdates, isFalse);
    expect((await first.readSettings()).settings.themeMode, ThemeChoice.dark);
    expect((await store.read()).verifiedTag, 'v1.2.3');
    expect((await store.reserve(now.add(day))).claimed, isFalse);
    await settings.setCheckForUpdates(true);
    expect((await store.reserve(now)).claimed, isFalse);
  });

  test(
    'A verification from an old slot cannot replace the current result',
    () async {
      await settings.setCheckForUpdates(true);
      final store = SqliteReleaseAwarenessStore(first);
      await store.reserve(now);
      await store.reserve(now.add(day));
      expect(await store.saveVerifiedTag(now.add(day), 'v1.2.4'), isTrue);
      expect(await store.saveVerifiedTag(now, 'v1.2.3'), isFalse);
      expect((await store.read()).verifiedTag, 'v1.2.4');
    },
  );
}
