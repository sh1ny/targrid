import 'dart:async';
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
  testWidgets('polling keeps the screenshot state next step', (tester) async {
    final directory = Directory.systemTemp.createTempSync(
      'targrid-status-poll-',
    );
    final h = await pumpM1(tester);
    final wrapped = _PollingDirectory(directory);
    addTearDown(() => directory.deleteSync(recursive: true));
    await tester.runAsync(
      () => IOOverrides.runZoned(
        () async {
          await h.services.settings.setMapInputs(
            screenshotDirectory: directory.path,
          );
          await h.services.mapSession.readLatest();
        },
        createDirectory: (path) => path == directory.path
            ? wrapped
            : Zone.root.run(() => Directory(path)),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      _status('Watching screenshots · none yet · polling'),
      findsOneWidget,
    );
    final hint = _screenshotTooltip(tester);
    expect(hint, contains('Save a screenshot to the watched folder.'));
    expect(hint, contains('checks the folder periodically'));
    await tester.tap(_key('status-screenshots'));
    await tester.pumpAndSettle();
    expect(_key('settings-title-gameFiles'), findsOneWidget);
  });

  testWidgets('polling leaves folder and file errors actionable', (
    tester,
  ) async {
    final root = Directory.systemTemp.createTempSync('targrid-status-input-');
    final path = '${root.path}${Platform.pathSeparator}screenshots';
    final h = await pumpM1(tester);
    addTearDown(() => root.deleteSync(recursive: true));
    await tester.runAsync(() async {
      await h.services.settings.setMapInputs(screenshotDirectory: path);
      await h.services.mapSession.readLatest();
    });
    await tester.pumpAndSettle();
    expect(h.services.mapSession.state.screenshot.polling, isTrue);
    expect(_status('Screenshot folder not found'), findsOneWidget);
    expect(
      _screenshotTooltip(tester),
      contains('Check the screenshot folder in Game files.'),
    );
    expect(_screenshotTooltip(tester), isNot(contains(path)));

    final directory = await tester.runAsync(() => Directory(path).create());
    final fakeFile = File('$path${Platform.pathSeparator}fixture.png');
    await tester.runAsync(() => fakeFile.writeAsBytes([1]));
    final wrapped = _PollingDirectory(
      directory!,
      file: _UnreadableScreenshot(fakeFile),
    );
    await tester.runAsync(
      () => IOOverrides.runZoned(
        h.services.mapSession.readLatest,
        createDirectory: (value) => value == directory.path
            ? wrapped
            : Zone.root.run(() => Directory(value)),
      ),
    );
    await tester.pumpAndSettle();
    expect(_status("Last screenshot couldn't be read"), findsOneWidget);
    expect(
      _screenshotTooltip(tester),
      contains('Save a new screenshot or try reading the latest one again.'),
    );
    expect(_screenshotTooltip(tester), isNot(contains('private/fixture')));
  });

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

  testWidgets('five actions shrink in order and keep the screenshot hint', (
    tester,
  ) async {
    await tester.runAsync(loadRealFonts);
    final h = await pumpM1(tester, size: const Size(1240, 720));
    expect(_key('status-live-scan'), findsNothing);
    expect(_key('live-scan-state-dot'), findsNothing);

    const controls = [
      'screenshots',
      'logs',
      'item-data',
      'map-data',
      'progress',
    ];
    for (final id in controls) {
      expect(_key('status-$id'), findsOneWidget);
    }

    // Wide: Screenshots shows full text and opens Game files.
    expect(_status('Not watching screenshots'), findsOneWidget);
    expect(_screenshotTooltip(tester), contains('Game files'));

    // Missing folder shows warning dot, full tooltip, and button semantics even
    // when shrunk to dot-only at narrow width.
    final missingDir = Directory(
      '${Directory.systemTemp.path}/targrid-u6-missing-dir-does-not-exist',
    );
    await tester.runAsync(
      () => h.services.settings.setMapInputs(
        screenshotDirectory: missingDir.path,
      ),
    );
    await tester.runAsync(() => h.services.screenshotIntake.ready);
    await tester.pumpAndSettle();
    expect(_status('Screenshot folder not found'), findsOneWidget);

    double widthOf(String id) => tester.getSize(_key('status-$id')).width;
    bool hasText(String id) => find
        .descendant(of: _key('status-$id'), matching: find.byType(Text))
        .evaluate()
        .isNotEmpty;

    final fullShots = widthOf('screenshots');
    final fullLogs = widthOf('logs');
    final fullMap = widthOf('map-data');
    final fullProgress = widthOf('progress');
    expect(hasText('screenshots'), isTrue);

    // Step width down and record the first width at which each action shrinks
    // or drops its text, proving the exact order: Logs -> Map data -> Progress
    // -> Screenshots dot-only.
    double? logsShrankAt;
    double? mapShrankAt;
    double? progressShrankAt;
    double? shotsDotOnlyAt;
    for (var w = 640.0; w >= 320.0; w -= 20.0) {
      tester.view.physicalSize = Size(w, 720);
      await tester.pump();
      if (logsShrankAt == null && widthOf('logs') < fullLogs - 1) {
        logsShrankAt = w;
        expect(widthOf('map-data'), closeTo(fullMap, 1));
        expect(widthOf('progress'), closeTo(fullProgress, 1));
        expect(widthOf('screenshots'), closeTo(fullShots, 1));
        expect(hasText('screenshots'), isTrue);
      }
      if (mapShrankAt == null && widthOf('map-data') < fullMap - 1) {
        mapShrankAt = w;
        expect(logsShrankAt, isNotNull);
        expect(widthOf('progress'), closeTo(fullProgress, 1));
        expect(hasText('screenshots'), isTrue);
      }
      if (progressShrankAt == null && widthOf('progress') < fullProgress - 1) {
        progressShrankAt = w;
        expect(mapShrankAt, isNotNull);
        expect(hasText('screenshots'), isTrue);
      }
      if (shotsDotOnlyAt == null && !hasText('screenshots')) {
        shotsDotOnlyAt = w;
        expect(progressShrankAt, isNotNull);
        break;
      }
    }
    expect(logsShrankAt, isNotNull);
    expect(mapShrankAt, isNotNull);
    expect(progressShrankAt, isNotNull);
    expect(shotsDotOnlyAt, isNotNull);
    expect(logsShrankAt!, greaterThanOrEqualTo(mapShrankAt!));
    expect(mapShrankAt, greaterThanOrEqualTo(progressShrankAt!));
    expect(progressShrankAt, greaterThanOrEqualTo(shotsDotOnlyAt!));

    // At the dot-only width, Screenshots hides its Text while keeping its dot,
    // full tooltip, button semantics, and accessible label + hint.
    expect(hasText('screenshots'), isFalse);
    expect(widthOf('screenshots'), greaterThan(0));
    final semantics = tester.ensureSemantics();
    try {
      final data = tester
          .getSemantics(_key('status-screenshots'))
          .getSemanticsData();
      expect(data.label, contains('Screenshot folder not found'));
      expect(data.hint, contains('Game files'));
      expect(data.flagsCollection.isButton, isTrue);
      expect(
        _screenshotTooltip(tester),
        contains('Screenshot folder not found'),
      );
    } finally {
      semantics.dispose();
    }

    // Activating Screenshots opens Settings at Game files.
    await tester.tap(_key('status-screenshots'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings-title-gameFiles')), findsOneWidget);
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

String? _screenshotTooltip(WidgetTester tester) => tester
    .element(_key('status-screenshots'))
    .findAncestorWidgetOfExactType<Tooltip>()
    ?.message;

class _PollingDirectory implements Directory {
  _PollingDirectory(this.directory, {this.file});
  final Directory directory;
  final File? file;

  @override
  String get path => directory.path;

  @override
  Future<bool> exists() => directory.exists();

  @override
  Stream<FileSystemEntity> list({
    bool recursive = false,
    bool followLinks = true,
  }) => Stream.fromIterable([?file]);

  @override
  Stream<FileSystemEvent> watch({
    int events = FileSystemEvent.all,
    bool recursive = false,
  }) => throw const FileSystemException('synthetic watch unavailable');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnreadableScreenshot implements File {
  _UnreadableScreenshot(this.file);
  final File file;

  @override
  String get path => file.path;

  @override
  Future<FileStat> stat() => file.stat();

  @override
  Future<Uint8List> readAsBytes() async =>
      throw const FileSystemException('private/fixture');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
