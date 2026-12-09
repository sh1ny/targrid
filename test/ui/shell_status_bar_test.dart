import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/map_session.dart';
import 'package:targrid/ui/settings/settings_section.dart';

import '../support/m1_widget_harness.dart';
import '../support/map_widget_harness.dart';
import '../support/raid_timer_support.dart';
import '../support/real_fonts.dart';

Finder _key(String value) => find.byKey(Key(value));
Finder _status(String label) =>
    find.descendant(of: _key('shell-status-bar'), matching: find.text(label));

void main() {
  testWidgets('workspace-shell: Watching and reading screenshots', (
    tester,
  ) async {
    var now = DateTime.utc(2026, 12, 9);
    final directory = Directory.systemTemp.createTempSync('targrid-status-');
    addTearDown(() => directory.deleteSync(recursive: true));
    final h = await pumpM1(tester, clock: () => now);
    expect(_status('Not watching screenshots'), findsOneWidget);
    await tester.runAsync(() async {
      await h.services.settings.setMapInputs(
        screenshotDirectory: directory.path,
      );
      await h.services.mapSession.readLatest();
    });
    await tester.pumpAndSettle();
    expect(_status('Watching screenshots · none yet'), findsOneWidget);
    await tester.runAsync(() async {
      await File('${directory.path}${Platform.pathSeparator}a.png')
          .writeAsBytes([1]);
      await h.services.mapSession.readLatest();
    });
    now = now.add(const Duration(seconds: 12));
    await tester.pump(const Duration(seconds: 12));
    expect(_status('Screenshots · last 12 s ago'), findsOneWidget);
    expect(h.services.mapSession.state.playerSample, isNull);
  });

  testWidgets('workspace-shell: Settings targets', (tester) async {
    await pumpM1(tester);
    const targets = {
      'status-screenshots': SettingsSection.gameFiles,
      'status-logs': SettingsSection.gameFiles,
      'status-item-data': SettingsSection.itemData,
      'status-map-data': SettingsSection.itemData,
      'status-progress': SettingsSection.localProgress,
    };
    for (final entry in targets.entries) {
      await tester.tap(_key(entry.key));
      await tester.pumpAndSettle();
      final title = _key('settings-title-${entry.value.name}');
      expect(Focus.of(tester.element(title)).hasPrimaryFocus, isTrue);
    }
  });

  testWidgets('workspace-shell: Disabled, missing or not ready', (
    tester,
  ) async {
    final directory = Directory.systemTemp.createTempSync(
      'targrid-status-missing-',
    );
    final missing = Directory(
      '${directory.path}${Platform.pathSeparator}nested',
    );
    addTearDown(() => directory.deleteSync(recursive: true));
    final h = await pumpM1(tester);
    final session = h.services.mapSession;
    expect(_status('Not watching screenshots'), findsOneWidget);
    await tester.runAsync(() async {
      await h.services.settings.setMapInputs(screenshotDirectory: missing.path);
      await session.readLatest();
    });
    await tester.pumpAndSettle();
    expect(_status('Screenshot folder not found'), findsOneWidget);
    await tester.runAsync(() async {
      await missing.create();
      await File('${missing.path}${Platform.pathSeparator}incomplete.png')
          .create();
      await session.readLatest();
    });
    await tester.pumpAndSettle();
    expect(_status('Latest screenshot not ready'), findsOneWidget);
  });

  testWidgets('workspace-shell: Item data age is download age', (tester) async {
    var now = DateTime.utc(2026, 12, 9);
    final quoteAt = now.add(const Duration(minutes: 13));
    final h = await pumpM1(
      tester,
      clock: () => now,
      shapeWire: (wire) {
        wire['items']['data']['items']['item-a']['lastScanISO'] = quoteAt
            .toIso8601String();
      },
    );
    final item = h.services.catalog.snapshot!.items['item-a']!;
    expect(item.quoteAt, quoteAt);
    now = now.add(const Duration(minutes: 14));
    await tester.runAsync(() => h.services.selection.selectManual(item));
    await tester.pump(const Duration(minutes: 14));
    expect(_status('Item data 14 min old'), findsOneWidget);
    now = now.add(const Duration(days: 2));
    h.services.catalog.updateAge();
    await tester.pumpAndSettle();
    expect(_status('Item data out of date'), findsOneWidget);
  });

  testWidgets('status remeasures only when a displayed age changes', (
    tester,
  ) async {
    var now = DateTime.utc(2026, 12, 9);
    await pumpM1(tester, clock: () => now);
    Future<void> advance(Duration by) async {
      now = now.add(by);
      await tester.pump(by);
    }

    await advance(const Duration(seconds: 90));
    expect(_status('Item data 1 min old'), findsOneWidget);
    final control = _key('status-item-data');
    final before = tester.widget(control);
    await advance(const Duration(seconds: 2));
    expect(tester.widget(control), same(before));
    await advance(const Duration(seconds: 27));
    expect(tester.widget(control), same(before));
    await advance(const Duration(seconds: 1));
    expect(_status('Item data 2 min old'), findsOneWidget);
  });

  testWidgets('Logs follows its own folder state', (tester) async {
    final h = await pumpM1(
      tester,
      size: const Size(1920, 900),
      clock: () => timerNow,
    );
    final missing = Directory.systemTemp.createTempSync(
      'targrid-missing-logs-',
    );
    addTearDown(() => missing.deleteSync(recursive: true));
    await tester.runAsync(
      () => h.services.settings.setMapInputs(
        gameLogDirectory: '${missing.path}${Platform.pathSeparator}absent',
      ),
    );
    await pumpUntil(
      tester,
      () => h.services.mapSession.state.logStatus == MapInputStatus.missing,
    );
    expect(_status('Logs folder not found'), findsOneWidget);
    await useLogLines(tester, h, runningRaidLines);
    await pumpUntil(
      tester,
      () => h.services.mapSession.state.logStatus == MapInputStatus.watching,
    );
    expect(_status('Logs watching folder'), findsOneWidget);
    expect(_status('Not watching screenshots'), findsOneWidget);
  });

  testWidgets('Map data names its source without raw failures', (tester) async {
    final h = await pumpMapFixture(tester, size: const Size(1920, 900));
    final data = h.services.mapData;
    await tester.runAsync(
      () => data.selectMode(mode: GameMode.unknown, pack: h.services.maps.pack),
    );
    await tester.pumpAndSettle();
    expect(_status('Map data bundled'), findsOneWidget);
    await tester.runAsync(
      () => data.selectMode(
        mode: GameMode.pvp,
        pack: null,
        packFailure: StateError('internal pack details'),
      ),
    );
    await tester.pumpAndSettle();
    expect(_status('Map data unavailable'), findsOneWidget);
    expect(find.textContaining('internal pack details'), findsNothing);
  });

  for (final (width, scale) in [(1081.0, 1.5), (640.0, 1.0), (320.0, 1.5)]) {
    testWidgets('status actions stay reachable at $width and $scale', (
      tester,
    ) async {
      await tester.runAsync(loadRealFonts);
      await pumpM1(tester, size: Size(width, 720), scale: scale);
      final controls = [
        'screenshots',
        'logs',
        'live-scan',
        'item-data',
        'map-data',
        'progress',
      ];
      for (final id in controls) {
        await tester.ensureVisible(_key('status-$id'));
        await tester.pumpAndSettle();
        expect(_key('status-$id').hitTestable(), findsOneWidget);
      }
      final reached = <Key>{};
      for (var i = 0; i < 80 && reached.length != controls.length; ++i) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        final focus = FocusManager.instance.primaryFocus?.context;
        final key = focus?.findAncestorWidgetOfExactType<InkWell>()?.key;
        if (key != null && controls.any((id) => key == Key('status-$id'))) {
          reached.add(key);
        }
      }
      expect(reached, {for (final id in controls) Key('status-$id')});
    });
  }
}
