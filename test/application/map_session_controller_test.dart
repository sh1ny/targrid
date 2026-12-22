import 'dart:async';
import 'dart:io';

import 'package:targrid/application/map_session_controller.dart';
import 'package:targrid/application/screenshot_intake.dart';
import 'package:targrid/application/settings_controller.dart';
import 'package:targrid/data/database.dart';
import 'package:targrid/data/game_paths.dart';
import 'package:targrid/data/screenshot_directory_watcher.dart';
import 'package:targrid/data/session_log_reader.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/map_coordinates.dart';
import 'package:targrid/domain/map_session.dart';
import 'package:targrid/domain/raid_panel_text_parser.dart';
import 'package:targrid/domain/settings.dart';
import 'package:targrid/maps/prepared_map.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

class _GatedDatabase extends BlackgridDatabase {
  _GatedDatabase() : super(NativeDatabase.memory());

  ({Completer<void> entered, Completer<bool> result})? modeSave;

  @override
  Future<AppSettings> saveSettings(
    AppSettings settings, {
    bool? updateConsent,
  }) async {
    if (modeSave case final gate?) {
      modeSave = null;
      gate.entered.complete();
      if (!await gate.result.future) throw StateError('fixture save refusal');
    }
    return super.saveSettings(settings, updateConsent: updateConsent);
  }
}

String _modeLine(String mode, String time) =>
    '2026-10-07 $time|1.0|Info|application|Session mode: $mode\n';

void main() {
  late Directory root;
  late Directory screenshots;
  late _GatedDatabase database;
  late SettingsController settings;
  late SessionLogReader logs;
  late ScreenshotDirectoryWatcher watcher;
  late ScreenshotIntake intake;
  late MapSessionController session;
  ({Completer<void> entered, Completer<void> release})? applicationSnapshot;
  final now = DateTime(2026, 10, 7);

  setUp(() async {
    applicationSnapshot = null;
    root = await Directory.systemTemp.createTemp('blackgrid-map-session-');
    screenshots = await Directory(
      '${root.path}${Platform.pathSeparator}screenshots',
    ).create();
    database = _GatedDatabase();
    settings = SettingsController(database);
    await settings.load();
    await settings.setMode(GameMode.pvp);
    await settings.setMapInputs(
      gameLogDirectory: root.path,
      screenshotDirectory: screenshots.path,
    );
    logs = SessionLogReader(
      pollInterval: const Duration(days: 1),
      chunkBytes: 7,
      snapshotStat: (file) async {
        if (applicationSnapshot case final gate?
            when file.path.endsWith('application.log')) {
          applicationSnapshot = null;
          gate.entered.complete();
          await gate.release.future;
        }
        return file.stat();
      },
    );
    watcher = ScreenshotDirectoryWatcher(
      stabilityDelay: Duration.zero,
      pollInterval: const Duration(days: 1),
    );
    intake = ScreenshotIntake(settings: settings, watcher: watcher);
    session = MapSessionController(
      settings: settings,
      logReader: logs,
      screenshotIntake: intake,
      clock: () => now,
      recognize: (_) async => RaidPanelEvidence(
        state: RaidPanelState.recognized,
        extractNames: ['Fixture exit'],
      ),
    );
  });
  tearDown(() async {
    await session.close();
    await intake.close();
    settings.dispose();
    await database.close();
    await root.delete(recursive: true);
  });

  Future<File> log(
    String scene, {
    String mode = 'Pve',
    String folder = 'log_2026.10.07_0-52-00',
  }) async {
    final directory = await Directory(
      '${root.path}${Platform.pathSeparator}$folder',
    ).create();
    return File(
      '${directory.path}${Platform.pathSeparator}application.log',
    ).writeAsString(
      '${mode.isEmpty ? '' : 'Session mode: $mode\n'}application|scene preset path:maps/$scene.bundle\n',
      flush: true,
    );
  }

  Future<File> screenshot(int value, {String? name}) async {
    final filename = name ?? '2026-10-07[00-52]_$value, 0, 2_0, 0, 0, 1_0.png';
    // Finalize metadata outside the watched directory before publishing evidence.
    final staged = await File(
      '${root.path}${Platform.pathSeparator}$filename.stage',
    ).writeAsBytes([value], flush: true);
    await staged.setLastModified(now.add(Duration(minutes: value)));
    return staged.rename(
      '${screenshots.path}${Platform.pathSeparator}$filename',
    );
  }

  test('manual Seasonal survives old PvP and yields to a same-mode append', () async {
    final application = await log('woods', mode: '');
    const pvp =
        '2026-10-06 23:59:00.000|1.0|Info|application|Session mode: Regular\n';
    await application.writeAsString(pvp, mode: FileMode.append, flush: true);
    await session.initialize();
    expect(session.effectiveMode, GameMode.pvp);

    expect(await session.chooseMode(GameMode.seasonal), isTrue);
    expect(session.effectiveMode, GameMode.seasonal);

    await application.writeAsString(pvp, mode: FileMode.append, flush: true);
    await logs.rescan();
    expect(session.effectiveMode, GameMode.pvp);
    expect((await database.readSettings()).settings.mode, GameMode.seasonal);
  });

  test(
    'a previously unread line already present at the pick is not an append',
    () async {
      final application = await log('woods', mode: 'Regular');
      await session.initialize();
      final gate = (entered: Completer<void>(), release: Completer<void>());
      applicationSnapshot = gate;
      final scanning = logs.rescan();
      await gate.entered.future;
      try {
        await application.writeAsString(
          _modeLine('Pve', '00:00:00.000'),
          mode: FileMode.append,
          flush: true,
        );
        expect(await session.chooseMode(GameMode.seasonal), isTrue);
      } finally {
        gate.release.complete();
        await scanning;
      }
      expect(session.state.detectedMode, GameMode.pve);
      expect(session.effectiveMode, GameMode.seasonal);
    },
  );

  test(
    'replacement log cannot use the previous application bookmark',
    () async {
      final application = await log('woods', mode: 'Regular');
      await session.initialize();
      expect(await session.chooseMode(GameMode.seasonal), isTrue);
      final oldSize = await application.length();
      final oldEpoch = session.state.sessionEpoch;

      final replacement = await log(
        'woods',
        mode: '',
        folder: 'log_2026.10.07_1-00-00',
      );
      await replacement.writeAsString(
        '${'x' * oldSize}\n${_modeLine('Pve', '00:00:00.000')}',
        flush: true,
      );
      await logs.rescan();

      expect(session.state.sessionEpoch, greaterThan(oldEpoch));
      expect(session.state.detectedMode, GameMode.pve);
      expect(session.effectiveMode, GameMode.seasonal);
    },
  );

  test('historical ties and unread older rows do not override the choice on replay', () async {
    final application = await log('woods', mode: '');
    await application.writeAsString(
      _modeLine('Pve', '00:00:00.000'),
      mode: FileMode.append,
      flush: true,
    );
    await settings.setMode(GameMode.seasonal, pickedAt: now.toUtc());
    await session.initialize();
    expect(session.effectiveMode, GameMode.seasonal);
    await logs.bind(root.path);
    await logs.rescan();
    expect(session.effectiveMode, GameMode.seasonal);
    expect(session.state.modeFromLog, isFalse);
  });

  test('startup learns a later report without persisting it and log loss is not news', () async {
    final application = await log('woods', mode: '');
    await application.writeAsString(
      _modeLine('Pve', '00:00:01.000'),
      mode: FileMode.append,
      flush: true,
    );
    await settings.setMode(GameMode.seasonal, pickedAt: now.toUtc());
    await session.initialize();
    expect(session.effectiveMode, GameMode.pve);
    expect((await database.readSettings()).settings.mode, GameMode.seasonal);
    await logs.bind('');
    expect(session.effectiveMode, GameMode.pve);
    await application.delete();
    await session.close();
    session = MapSessionController(settings: settings, clock: () => now);
    await session.initialize();
    expect(session.effectiveMode, GameMode.seasonal);
  });

  test('an append while saving takes effect in file order despite reversed timestamps', () async {
    final application = await log('woods', mode: 'Regular');
    await session.initialize();
    final gate = (entered: Completer<void>(), result: Completer<bool>());
    database.modeSave = gate;
    final saving = session.chooseMode(GameMode.seasonal);
    await gate.entered.future;
    try {
      await application.writeAsString(
        _modeLine('Pve', '00:00:00.001') + _modeLine('Regular', '00:00:00.000'),
        mode: FileMode.append,
        flush: true,
      );
      await logs.rescan();
    } finally {
      gate.result.complete(true);
    }
    expect(await saving, isTrue);
    expect(session.effectiveMode, GameMode.pvp);
    expect(session.state.modeFromLog, isTrue);
    expect((await database.readSettings()).settings.mode, GameMode.seasonal);
  });

  test('failed save preserves the first pick’s append proof', () async {
    final application = await log('woods', mode: 'Regular');
    await session.initialize();
    expect(await session.chooseMode(GameMode.seasonal), isTrue);
    final gate = (entered: Completer<void>(), result: Completer<bool>());
    database.modeSave = gate;
    final saving = session.chooseMode(GameMode.pve);
    await gate.entered.future;
    gate.result.complete(false);
    expect(await saving, isFalse);
    expect(session.effectiveMode, GameMode.seasonal);
    await application.writeAsString(
      _modeLine('Regular', '00:00:00.000'),
      mode: FileMode.append,
      flush: true,
    );
    await logs.rescan();
    expect(session.effectiveMode, GameMode.pvp);
  });

  test('detected mode outranks fallback, manual follow-off and filter saves preserve authority', () async {
    await log('laboratory');
    await session.initialize();
    expect(session.effectiveMapId, 'thelab');
    expect(session.effectiveMode, GameMode.pve);
    await settings.setMap('woods');
    expect(session.effectiveMapId, 'woods');
    expect(settings.settings.followGameLogs, isFalse);
    expect((await database.readSettings()).settings.followGameLogs, isFalse);
    expect(session.state.mapDisagreement, isTrue);
    await settings.setMarker('PmcExtracts', false);
    expect(session.effectiveMapId, 'woods');
    await settings.setMapInputs(followGameLogs: true);
    expect(session.effectiveMapId, 'thelab');
    expect(settings.settings.selectedMap, 'woods');
    await settings.setMarker('PmcExtracts', true);
    expect(session.effectiveMapId, 'thelab');
    await settings.setMode(GameMode.seasonal);
    expect(session.effectiveMode, GameMode.pve);
    final epoch = session.state.sessionEpoch;
    await log('woods', mode: '', folder: 'log_2026.10.07_1-00-00');
    await logs.rescan();
    expect(session.effectiveMapId, 'woods');
    expect(session.effectiveMode, GameMode.pve);
    expect(session.state.sessionEpoch, greaterThan(epoch));
  });

  test(
    'a saved replacement resolves before the previous first scan returns',
    () async {
      await log('woods');
      final gate = (entered: Completer<void>(), release: Completer<void>());
      applicationSnapshot = gate;
      final initializing = session.initialize();
      try {
        await gate.entered.future;
        final previous = session.logFolder;
        final replacement = await Directory.fromUri(
          root.uri.resolve('replacement/'),
        ).create();
        expect(
          await settings.setMapInputs(gameLogDirectory: replacement.path),
          isTrue,
        );
        expect(session.logFolder.path, replacement.path);
        expect(session.logFolder.revision, greaterThan(previous.revision));
        expect(gate.release.isCompleted, isFalse);
      } finally {
        gate.release.complete();
        await initializing;
      }
    },
  );

  test('empty input settings bind auto-detected game folders', () async {
    await session.close();
    await intake.close();
    final install = await Directory('${root.path}${Platform.pathSeparator}EFT')
        .create();
    await Directory('${install.path}${Platform.pathSeparator}Logs').create();
    await Directory(
      '${install.path}${Platform.pathSeparator}Logs${Platform.pathSeparator}log_2026.10.07_10-25-14_1.2.0.0.47888',
    ).create();
    await File(
      '${install.path}${Platform.pathSeparator}Logs${Platform.pathSeparator}log_2026.10.07_10-25-14_1.2.0.0.47888${Platform.pathSeparator}application_000.log',
    ).writeAsString(
      'application|scene preset path:maps/laboratory.bundle\n',
      flush: true,
    );
    await settings.setMapInputs(gameLogDirectory: '', screenshotDirectory: '');
    logs = SessionLogReader(pollInterval: const Duration(days: 1));
    watcher = ScreenshotDirectoryWatcher(pollInterval: const Duration(days: 1));
    final discovery = GamePathDiscovery(
      readRegistry: (key, value) async =>
          value == 'InstallLocation' ? install.path : null,
      environment: {'USERPROFILE': root.path},
    );
    intake = ScreenshotIntake(
      settings: settings,
      watcher: watcher,
      discovery: discovery,
    );
    session = MapSessionController(
      settings: settings,
      logReader: logs,
      screenshotIntake: intake,
      clock: () => now,
      discovery: discovery,
    );
    await session.initialize();
    expect(
      session.state.logDirectory,
      '${install.path}${Platform.pathSeparator}Logs',
    );
    expect(session.state.logDirectoryDetected, isTrue);
    expect(session.state.detectedMapId, 'thelab');
    expect(
      session.state.screenshot.directory,
      '${root.path}\\Documents\\Escape from Tarkov\\Screenshots',
    );
    expect(session.state.screenshotDirectoryDetected, isTrue);
    expect(session.state.screenshot.status, MapInputStatus.missing);
  });

  test(
    'failed folder resolution ends the previous binding and its report',
    () async {
      await session.close();
      await intake.close();
      final file = File(
        '${screenshots.path}${Platform.pathSeparator}before.png',
      );
      await file.writeAsBytes([1]);
      final discovery = GamePathDiscovery(
        readRegistry: (_, _) =>
            throw const FileSystemException('synthetic discovery failure'),
        environment: const {},
      );
      intake = ScreenshotIntake(
        settings: settings,
        watcher: ScreenshotDirectoryWatcher(
          stabilityDelay: Duration.zero,
          pollInterval: const Duration(days: 1),
        ),
        discovery: discovery,
      );
      session = MapSessionController(
        settings: settings,
        logReader: SessionLogReader(pollInterval: const Duration(days: 1)),
        screenshotIntake: intake,
        discovery: discovery,
      );
      await session.initialize();
      expect(await session.readLatest(), isA<ReadLatestApplied>());
      await settings.setMapInputs(screenshotDirectory: '');
      await _until(
        session,
        () => session.state.screenshot.status == MapInputStatus.error,
      );
      expect(session.state.screenshot.directory, isEmpty);
      expect(session.state.screenshot.failure, ScreenshotInputFailure.folder);
      expect(session.state.screenshot.lastReadAt, isNull);
      expect(
        await session.readLatest(),
        isA<ReadLatestUnavailable>().having(
          (r) => r.reason,
          'reason',
          ScreenshotReadFailure.noFolder,
        ),
      );
      expect(
        session.state.screenshotMessage,
        contains('synthetic discovery failure'),
      );
    },
  );

  test('cleanup resolves a relative folder to an absolute path', () async {
    final relative = 'test${Platform.pathSeparator}fixtures';
    expect(await settings.setMapInputs(screenshotDirectory: relative), isTrue);

    final folder = await intake.resolveCleanupFolder();

    expect(
      folder,
      '${Directory.current.path}${Platform.pathSeparator}$relative',
    );
    expect(Directory(folder).isAbsolute, isTrue);
  });

  test('cleanup resolves the saved default before watcher rebind', () async {
    await session.close();
    await intake.close();
    final discoveryStarted = Completer<void>();
    final documents = Completer<String?>();
    final discovery = GamePathDiscovery(
      readRegistry: (_, _) {
        if (!discoveryStarted.isCompleted) discoveryStarted.complete();
        return documents.future;
      },
      environment: const {},
    );
    intake = ScreenshotIntake(settings: settings, discovery: discovery);
    session = MapSessionController(
      settings: settings,
      screenshotIntake: intake,
      discovery: discovery,
    );
    await session.initialize();
    expect(await settings.setMapInputs(screenshotDirectory: ''), isTrue);
    try {
      await discoveryStarted.future.timeout(const Duration(seconds: 5));
      expect(session.state.screenshot.directory, isEmpty);

      final resolution = intake.resolveCleanupFolder();
      documents.complete(root.path);

      expect(
        await resolution,
        Directory('${root.path}\\Escape from Tarkov\\Screenshots')
            .absolute
            .path,
      );
    } finally {
      if (!documents.isCompleted) documents.complete(null);
    }
  });

  test('cleanup discards discovery after a saved folder change', () async {
    await session.close();
    await intake.close();
    final discoveryStarted = Completer<void>();
    final documents = Completer<String?>();
    final discovery = GamePathDiscovery(
      readRegistry: (_, _) {
        discoveryStarted.complete();
        return documents.future;
      },
      environment: const {},
    );
    intake = ScreenshotIntake(settings: settings, discovery: discovery);
    session = MapSessionController(
      settings: settings,
      screenshotIntake: intake,
      discovery: discovery,
    );
    expect(await settings.setMapInputs(screenshotDirectory: ''), isTrue);
    final resolution = intake.resolveCleanupFolder();
    try {
      await discoveryStarted.future.timeout(const Duration(seconds: 5));
      expect(
        await settings.setMapInputs(screenshotDirectory: screenshots.path),
        isTrue,
      );
      expect(await intake.resolveCleanupFolder(), screenshots.path);
      // Returning to the original setting does not revive this lookup.
      expect(await settings.setMapInputs(screenshotDirectory: ''), isTrue);
    } finally {
      documents.complete(root.path);
    }

    expect(await resolution, isEmpty);
  });

  test('cleanup returns no folder when default discovery fails', () async {
    await session.close();
    await intake.close();
    final discovery = GamePathDiscovery(
      readRegistry: (_, _) async => throw StateError('Registry unavailable'),
      environment: const {},
    );
    intake = ScreenshotIntake(settings: settings, discovery: discovery);
    session = MapSessionController(
      settings: settings,
      screenshotIntake: intake,
      discovery: discovery,
    );
    expect(await settings.setMapInputs(screenshotDirectory: ''), isTrue);

    expect(await intake.resolveCleanupFolder(), isEmpty);
  });

  test('watched screenshots apply to the selected map without an agreeing log session', () async {
    await settings.setMap('woods');
    await session.initialize();
    session.updateMapContext(_map('woods'), 1);
    await screenshot(1);
    await watcher.rescan();
    await _until(
      session,
      () => session.state.raidHighlightIds.contains('woods-exit'),
    );
    expect(session.state.playerSample!.metadata.position.x, 1);
    expect(session.state.assumedAssociation, isTrue);
  });

  test('missing push log leaves Logs status and screenshot labels unchanged', () async {
    await log('woods');
    // The backend log exists and is empty; only the notifications log is absent.
    await File(
      '${root.path}${Platform.pathSeparator}log_2026.10.07_0-52-00${Platform.pathSeparator}backend.log',
    ).writeAsString('', flush: true);
    await settings.setMapInputs(followGameLogs: true);
    await session.initialize();
    session.updateMapContext(_map('woods'), 1);
    await screenshot(1);
    await watcher.rescan();
    await _until(
      session,
      () => session.state.raidHighlightIds.contains('woods-exit'),
    );
    final state = session.state;
    expect(state.logStatus, MapInputStatus.watching);
    expect(state.logMessage, isNull);
    expect(state.detectedMapId, 'woods');
    expect(state.assumedAssociation, isFalse);
    expect(state.playerSample!.assumedAssociation, isFalse);
    expect(state.screenshotMessage, isNull);
    expect(state.raidLogsMessage, contains('notifications log'));
  });

  test('raid logs change keeps evidence with an unsupported scene', () async {
    final application = await log('nowhere');
    await settings.setMap('woods');
    await session.initialize();
    session.updateMapContext(_map('woods'), 1);
    expect(session.state.logStatus, MapInputStatus.unavailable);
    await screenshot(1);
    await session.readLatest();
    await _until(
      session,
      () => session.state.raidHighlightIds.contains('woods-exit'),
    );
    expect(session.state.playerSample, isNotNull);
    final epoch = session.state.sessionEpoch;
    expect(session.state.raidLogsMessage, isNotNull);

    // The push log appearing changes only the raid-logs line.
    await File(
      '${application.parent.path}${Platform.pathSeparator}push-notifications.log',
    ).writeAsString('', flush: true);
    await logs.rescan();

    expect(session.state.raidLogsMessage, contains('backend'));
    expect(session.state.logStatus, MapInputStatus.unavailable);
    expect(session.state.sessionEpoch, epoch);
    expect(session.state.playerSample, isNotNull);
    expect(session.state.raidEvidence, isNotNull);
    expect(session.state.raidHighlightIds, {'woods-exit'});
  });

  test(
    'disagreement blocks watched evidence; Read Latest remains visibly assumed',
    () async {
      await log('laboratory');
      await settings.setMap('woods');
      await session.initialize();
      session.updateMapContext(_map('woods'), 1);
      final first = await screenshot(1);
      await watcher.rescan();
      expect(session.state.mapDisagreement, isTrue);
      expect(session.state.playerSample, isNull);
      expect(session.state.raidEvidence, isNull);
      expect(session.state.raidHighlightIds, isEmpty);
      expect(session.state.savedScreenshotPath, isNull);
      expect(session.state.processingScreenshot, isFalse);
      expect(session.state.pendingScreenshotPath, isNull);
      expect(session.state.assumedAssociation, isFalse);
      expect(
        session.state.screenshotMessage,
        contains('watched screenshots are ignored'),
      );
      await session.readLatest();
      expect(session.state.playerSample!.metadata.position.x, 1);
      expect(session.state.assumedAssociation, isTrue);
      expect(session.state.raidHighlightIds, {'woods-exit'});
      expect(session.state.savedScreenshotPath, first.path);
      await settings.setMapInputs(followGameLogs: true);
      session.updateMapContext(_map('thelab'), 2);
      await watcher.rescan();
      expect(session.state.playerSample, isNull);
      expect(session.state.raidHighlightIds, isEmpty);
      await screenshot(2);
      await watcher.rescan();
      await _until(
        session,
        () => session.state.raidHighlightIds.contains('thelab-exit'),
      );
      expect(session.state.assumedAssociation, isFalse);
      expect(session.state.playerSample!.metadata.position.height, 0);
      final sample = session.state.playerSample;
      await log('not_supported');
      await logs.rescan();
      expect(session.state.detectedMapId, isNull);
      expect(session.state.playerSample, isNull);
      expect(session.state.raidHighlightIds, isEmpty);
      expect(
        sample!.ageAt(now.add(const Duration(minutes: 5))),
        const Duration(minutes: 3),
      );
    },
  );

  test('Read Latest old manual source preserves timestamp and absent metadata remains assumed', () async {
    final old = await screenshot(1, name: 'old.png');
    await old.setLastModified(now.subtract(const Duration(days: 1)));
    await session.initialize();
    session.updateMapContext(_map('shoreline'), 1);
    await session.readLatest();
    expect(session.state.playerSample, isNull);
    expect(session.state.assumedAssociation, isTrue);
    expect(
      session.state.savedScreenshotModifiedAt,
      now.subtract(const Duration(days: 1)),
    );
    expect(session.state.raidHighlightIds, {'shoreline-exit'});
  });

  test('marker context replacement refreshes exit matching and preserves player state', () async {
    await session.initialize();
    final map = _map('shoreline');
    session.updateMapContext(map, 1);
    await screenshot(1);
    await session.readLatest();
    final sample = session.state.playerSample!;
    expect(session.state.raidHighlightIds, {'shoreline-exit'});

    final refreshed = PreparedMarker(
      id: 'refreshed-exit',
      category: 'extracts',
      filterKey: 'SharedExtracts',
      name: 'Refreshed exit',
      position: GamePoint(1, 2),
      details: const {
        'aliases': ['Fixture exit'],
      },
      source: const {},
      outline: const [],
    );
    session.updateMapContext(map, 2, activeMarkers: [refreshed]);

    expect(session.state.playerSample, same(sample));
    expect(session.state.raidHighlightIds, {'refreshed-exit'});
    expect(session.state.raidEvidence?.state, RaidPanelState.recognized);
  });
  test('same-ID exit rename clears stale highlight and rematches saved OCR after restoration', () async {
    await session.initialize();
    final map = _map('shoreline');
    session.updateMapContext(map, 1);
    await screenshot(1);
    await session.readLatest();
    final sample = session.state.playerSample!;
    expect(session.state.raidEvidence?.state, RaidPanelState.recognized);
    expect(session.state.raidHighlightIds, {'shoreline-exit'});

    session.updateMapContext(
      map,
      2,
      activeMarkers: [_exitMarker('shoreline-exit', 'Renamed exit')],
    );

    expect(session.state.playerSample, same(sample));
    expect(session.state.raidEvidence?.state, RaidPanelState.unreadable);
    expect(session.state.raidEvidence?.extractNames, ['Fixture exit']);
    expect(session.state.raidHighlightIds, isEmpty);

    session.updateMapContext(
      map,
      3,
      activeMarkers: [_exitMarker('restored-exit', 'Fixture exit')],
    );

    expect(session.state.playerSample, same(sample));
    expect(session.state.raidEvidence?.state, RaidPanelState.recognized);
    expect(session.state.raidEvidence?.extractNames, ['Fixture exit']);
    expect(session.state.raidHighlightIds, {'restored-exit'});
  });

  test(
    'ambiguous saved OCR rematches when the current exits become unambiguous',
    () async {
      await session.initialize();
      final map = _map('shoreline');
      session.updateMapContext(map, 1);
      await screenshot(1);
      await session.readLatest();
      final sample = session.state.playerSample!;
      expect(session.state.raidEvidence?.state, RaidPanelState.recognized);

      session.updateMapContext(
        map,
        2,
        activeMarkers: [
          _exitMarker('fixture-a', 'Fixture exit A'),
          _exitMarker('fixture-b', 'Fixture exit B'),
        ],
      );

      expect(session.state.playerSample, same(sample));
      expect(session.state.raidEvidence?.state, RaidPanelState.ambiguous);
      expect(session.state.raidEvidence?.extractNames, ['Fixture exit']);
      expect(session.state.raidHighlightIds, isEmpty);

      session.updateMapContext(
        map,
        3,
        activeMarkers: [_exitMarker('fixture-a', 'Fixture exit A')],
      );

      expect(session.state.playerSample, same(sample));
      expect(session.state.raidEvidence?.state, RaidPanelState.recognized);
      expect(session.state.raidEvidence?.extractNames, ['Fixture exit']);
      expect(session.state.raidHighlightIds, {'fixture-a'});
    },
  );

  test('one active plus replaceable pending jobs fence older OCR and await shutdown drain', () async {
    await session.close();
    await intake.close();
    logs = SessionLogReader(pollInterval: const Duration(days: 1));
    watcher = ScreenshotDirectoryWatcher(
      stabilityDelay: Duration.zero,
      pollInterval: const Duration(days: 1),
    );
    intake = ScreenshotIntake(settings: settings, watcher: watcher);
    final active = Completer<RaidPanelEvidence>();
    final started = Completer<void>();
    final processed = <int>[];
    session = MapSessionController(
      settings: settings,
      logReader: logs,
      screenshotIntake: intake,
      clock: () => now,
      recognize: (bytes) {
        processed.add(bytes.single);
        if (bytes.single == 1) {
          started.complete();
          return active.future;
        }
        return Future.value(RaidPanelEvidence(state: RaidPanelState.empty));
      },
    );
    await session.initialize();
    final map = _map('shoreline');
    session.updateMapContext(map, 1);
    await screenshot(1);
    final first = session.readLatest();
    await started.future;
    final secondFile = await screenshot(2);
    final second = session.readLatest();
    await _until(
      session,
      () => session.state.pendingScreenshotPath == secondFile.path,
    );
    final thirdFile = await screenshot(3);
    final third = session.readLatest();
    await _until(
      session,
      () => session.state.pendingScreenshotPath == thirdFile.path,
    );
    // Repeated same content context (pan/zoom consumer notifications) cannot fence OCR.
    session.updateMapContext(map, 1);
    active.complete(
      RaidPanelEvidence(
        state: RaidPanelState.recognized,
        extractNames: ['Fixture exit'],
      ),
    );
    await Future.wait([first, second, third]);
    expect(processed, [1, 3]);
    expect(session.state.playerSample!.metadata.position.x, 3);
    expect(session.state.raidEvidence!.state, RaidPanelState.empty);
    expect(session.state.raidHighlightIds, isEmpty);

    // A second owner proves close waits for in-flight recognition before disposal.
    await session.close();
    await intake.close();
    final drain = Completer<RaidPanelEvidence>();
    final drainingStarted = Completer<void>();
    intake = ScreenshotIntake(
      settings: settings,
      watcher: ScreenshotDirectoryWatcher(stabilityDelay: Duration.zero),
    );
    session = MapSessionController(
      settings: settings,
      clock: () => now,
      screenshotIntake: intake,
      recognize: (_) {
        drainingStarted.complete();
        return drain.future;
      },
    );
    await session.initialize();
    session.updateMapContext(map, 1);
    final pending = session.readLatest();
    await drainingStarted.future;
    var closed = false;
    final closing = session.close().then((_) {
      closed = true;
    });
    await Future<void>.delayed(Duration.zero);
    expect(closed, isFalse);
    drain.complete(
      RaidPanelEvidence(
        state: RaidPanelState.recognized,
        extractNames: ['Fixture exit'],
      ),
    );
    await Future.wait([closing, pending]);
    expect(closed, isTrue);
  });

  for (final change in ['map', 'content', 'session', 'directory']) {
    test('late recognition after $change changes cannot publish', () async {
      await session.close();
      await intake.close();
      final result = Completer<RaidPanelEvidence>();
      final started = Completer<void>();
      logs = SessionLogReader(pollInterval: const Duration(days: 1));
      await log('shoreline');
      intake = ScreenshotIntake(
        settings: settings,
        watcher: ScreenshotDirectoryWatcher(stabilityDelay: Duration.zero),
      );
      session = MapSessionController(
        settings: settings,
        clock: () => now,
        logReader: logs,
        screenshotIntake: intake,
        recognize: (_) {
          started.complete();
          return result.future;
        },
      );
      await session.initialize();
      final map = _map('shoreline');
      session.updateMapContext(map, 1);
      await screenshot(1);
      final read = session.readLatest();
      await started.future;
      final sampleBeforeContextChange = session.state.playerSample!;
      switch (change) {
        case 'map':
          await settings.setMap('woods');
        case 'content':
          session.updateMapContext(map, 2);
        case 'session':
          await log('shoreline', mode: '', folder: 'log_2026.10.07_1-00-00');
          await logs.rescan();
        case 'directory':
          await settings.setMapInputs(screenshotDirectory: '');
      }
      result.complete(
        RaidPanelEvidence(
          state: RaidPanelState.recognized,
          extractNames: ['Fixture exit'],
        ),
      );
      await read;
      if (change == 'content') {
        expect(session.state.playerSample, same(sampleBeforeContextChange));
      } else {
        expect(session.state.playerSample, isNull);
      }
      expect(session.state.raidEvidence, isNull);
      expect(session.state.raidHighlightIds, isEmpty);
      expect(session.state.readingLatest, isFalse);
    });
  }

  test(
    'transient log errors stay visible without clearing same-context evidence',
    () async {
      await session.close();
      await intake.close();
      final result = Completer<RaidPanelEvidence>();
      final started = Completer<void>();
      logs = SessionLogReader(pollInterval: const Duration(days: 1));
      final file = await log('shoreline');
      intake = ScreenshotIntake(
        settings: settings,
        watcher: ScreenshotDirectoryWatcher(stabilityDelay: Duration.zero),
      );
      session = MapSessionController(
        settings: settings,
        clock: () => now,
        logReader: logs,
        screenshotIntake: intake,
        recognize: (_) {
          started.complete();
          return result.future;
        },
      );
      await session.initialize();
      session.updateMapContext(_map('shoreline'), 1);
      expect(session.state.logStatus, MapInputStatus.watching);
      final epoch = session.state.sessionEpoch;
      await screenshot(1);
      final read = session.readLatest();
      await started.future;
      // A rejected record mid-recognition must not fence the in-flight job.
      await file.writeAsBytes([0xff, 10], mode: FileMode.append, flush: true);
      await logs.rescan();
      expect(session.state.logStatus, MapInputStatus.error);
      expect(session.state.logMessage, contains('Malformed'));
      result.complete(
        RaidPanelEvidence(
          state: RaidPanelState.recognized,
          extractNames: ['Fixture exit'],
        ),
      );
      await read;
      expect(session.state.sessionEpoch, epoch);
      expect(session.state.playerSample!.metadata.position.x, 1);
      expect(session.state.raidHighlightIds, {'shoreline-exit'});

      await file.writeAsString('clean\n', mode: FileMode.append, flush: true);
      await logs.rescan();
      expect(session.state.logStatus, MapInputStatus.watching);
      expect(session.state.playerSample!.metadata.position.x, 1);
      expect(session.state.raidEvidence!.state, RaidPanelState.recognized);
      expect(session.state.raidHighlightIds, {'shoreline-exit'});

      // A missing input still invalidates.
      await file.delete();
      await logs.rescan();
      expect(session.state.logStatus, MapInputStatus.missing);
      expect(session.state.playerSample, isNull);
      expect(session.state.raidHighlightIds, isEmpty);
    },
  );

  test(
    'partial, missing and unmatched evidence retain IDs; only empty clears',
    () async {
      await session.close();
      await intake.close();
      final outcomes = [
        RaidPanelEvidence(
          state: RaidPanelState.recognized,
          extractNames: ['Fixture exit'],
        ),
        RaidPanelEvidence(state: RaidPanelState.partial),
        RaidPanelEvidence(state: RaidPanelState.missing),
        RaidPanelEvidence(
          state: RaidPanelState.recognized,
          extractNames: ['Unknown exit'],
        ),
        RaidPanelEvidence(state: RaidPanelState.empty),
      ];
      intake = ScreenshotIntake(
        settings: settings,
        watcher: ScreenshotDirectoryWatcher(stabilityDelay: Duration.zero),
      );
      session = MapSessionController(
        settings: settings,
        clock: () => now,
        screenshotIntake: intake,
        recognize: (_) async => outcomes.removeAt(0),
      );
      await session.initialize();
      session.updateMapContext(_map('shoreline'), 1);
      await screenshot(1);
      for (final expected in [
        RaidPanelState.recognized,
        RaidPanelState.partial,
        RaidPanelState.missing,
        RaidPanelState.unreadable,
      ]) {
        await session.readLatest();
        expect(session.state.raidEvidence!.state, expected);
        expect(session.state.raidHighlightIds, {'shoreline-exit'});
      }
      await session.readLatest();
      expect(session.state.raidEvidence!.state, RaidPanelState.empty);
      expect(session.state.raidHighlightIds, isEmpty);
    },
  );

  Future<_ScriptedWatcher> scripted() async {
    await session.close();
    await intake.close();
    final scripted = _ScriptedWatcher();
    watcher = scripted;
    intake = ScreenshotIntake(settings: settings, watcher: scripted);
    session = MapSessionController(
      settings: settings,
      logReader: SessionLogReader(pollInterval: const Duration(days: 1)),
      screenshotIntake: intake,
      clock: () => now,
      recognize: (_) async => RaidPanelEvidence(
        state: RaidPanelState.recognized,
        extractNames: ['Fixture exit'],
      ),
    );
    await session.initialize();
    session.updateMapContext(_map('shoreline'), 1);
    return scripted;
  }

  test(
    'map-controls: Read latest outcome reports each watcher result',
    () async {
      await screenshot(1);
      await session.initialize();
      session.updateMapContext(_map('shoreline'), 1);
      expect(await session.readLatest(), isA<ReadLatestApplied>());
      expect(session.state.savedScreenshotPath, isNotNull);

      final script = await scripted();
      for (final (result, expected) in <(ScreenshotRead, Type)>[
        (const ScreenshotEmpty(), ReadLatestNoScreenshot),
        for (final reason in ScreenshotReadFailure.values)
          (ScreenshotUnavailable(reason), ReadLatestUnavailable),
        (const ScreenshotDiscarded(), ReadLatestSuperseded),
      ]) {
        final read = session.readLatest();
        await script.called;
        script.answer(result);
        final actual = await read;
        expect(actual.runtimeType, expected, reason: '$result');
        if (result case ScreenshotUnavailable(:final reason)) {
          expect((actual as ReadLatestUnavailable).reason, reason);
        }
        expect(session.state.readingLatest, isFalse);
      }
    },
  );

  test('map-controls: Superseded read', () async {
    final script = await scripted();
    final results = <ScreenshotRead>[
      ScreenshotFound(
        SavedScreenshot(
          path: 'a.png',
          modifiedAt: now,
          bytes: Uint8List.fromList([1]),
          contentId: 'a',
        ),
      ),
      const ScreenshotEmpty(),
      const ScreenshotUnavailable(ScreenshotReadFailure.unreadable),
      const ScreenshotDiscarded(),
    ];
    var content = 1;
    for (final result in results) {
      // A later explicit read moves the order.
      final first = session.readLatest();
      await script.called;
      final second = session.readLatest();
      await script.called;
      script.answer(const ScreenshotEmpty(), call: 1);
      script.answer(result, call: 0);
      expect(await first, isA<ReadLatestSuperseded>(), reason: 'order $result');
      expect(await second, isA<ReadLatestNoScreenshot>());

      // A context change moves the context.
      final moved = session.readLatest();
      await script.called;
      session.updateMapContext(_map('shoreline'), ++content);
      script.answer(result);
      expect(
        await moved,
        isA<ReadLatestSuperseded>(),
        reason: 'context $result',
      );
      expect(session.state.readingLatest, isFalse);
    }

    // A watched screenshot advances the order without changing the context.
    final raced = session.readLatest();
    await script.called;
    script.emit(
      SavedScreenshot(
        path: 'watched.png',
        modifiedAt: now.add(const Duration(minutes: 1)),
        bytes: Uint8List.fromList([1]),
        contentId: 'w',
      ),
    );
    script.answer(const ScreenshotUnavailable(ScreenshotReadFailure.notReady));
    expect(await raced, isA<ReadLatestSuperseded>(), reason: 'watched');

    // Closing supersedes whatever the watcher returned.
    for (final result in results) {
      final fresh = await scripted();
      final read = session.readLatest();
      await fresh.called;
      final closing = session.close();
      fresh.answer(result);
      expect(await read, isA<ReadLatestSuperseded>(), reason: 'closed $result');
      await closing;
    }
    expect(await session.readLatest(), isA<ReadLatestSuperseded>());
  });

  test('map-controls: Raid match time follows the panel highlights', () async {
    await session.close();
    await intake.close();
    final panels = [
      RaidPanelEvidence(
        state: RaidPanelState.recognized,
        extractNames: ['Fixture exit'],
      ),
      RaidPanelEvidence(state: RaidPanelState.partial),
      RaidPanelEvidence(state: RaidPanelState.empty),
    ];
    intake = ScreenshotIntake(
      settings: settings,
      watcher: ScreenshotDirectoryWatcher(stabilityDelay: Duration.zero),
    );
    session = MapSessionController(
      settings: settings,
      clock: () => now,
      screenshotIntake: intake,
      recognize: (_) async => panels.removeAt(0),
    );
    await session.initialize();
    final map = _map('shoreline');
    session.updateMapContext(map, 1);
    expect(session.raidMatchedAt, isNull);

    // The value is the screenshot's time, not the clock's.
    await screenshot(1);
    await session.readLatest();
    final first = now.add(const Duration(minutes: 1));
    expect(session.state.raidHighlightIds, {'shoreline-exit'});
    expect(session.raidMatchedAt, first);

    // The re-match on a marker change reads no new screenshot.
    session.updateMapContext(
      map,
      2,
      activeMarkers: [_exitMarker('refreshed-exit', 'Fixture exit')],
    );
    expect(session.state.raidHighlightIds, {'refreshed-exit'});
    expect(session.raidMatchedAt, first);

    // A later screenshot with no panel keeps the earlier match and its time.
    await screenshot(2);
    await session.readLatest();
    expect(session.state.raidEvidence!.state, RaidPanelState.partial);
    expect(session.raidMatchedAt, first);

    // An empty panel replaces the match, and its time.
    await screenshot(3);
    await session.readLatest();
    expect(session.state.raidHighlightIds, isEmpty);
    expect(session.raidMatchedAt, now.add(const Duration(minutes: 3)));

    // Invalidation clears it.
    await settings.setMap('woods');
    expect(session.raidMatchedAt, isNull);
  });

  test('M1 Map alone reduces a scan', () async {
    await session.close();
    await intake.close();
    final recognized = <int>[];
    final recorded = <String>[];
    watcher = ScreenshotDirectoryWatcher(
      stabilityDelay: Duration.zero,
      pollInterval: const Duration(days: 1),
    );
    intake = ScreenshotIntake(settings: settings, watcher: watcher);
    intake.arrivals.listen((arrival) => recorded.add(arrival.path));
    session = MapSessionController(
      settings: settings,
      logReader: SessionLogReader(pollInterval: const Duration(days: 1)),
      screenshotIntake: intake,
      clock: () => now,
      recognize: (bytes) async {
        recognized.add(bytes.single);
        return RaidPanelEvidence(
          state: RaidPanelState.recognized,
          extractNames: ['Fixture exit'],
        );
      },
    );
    await IOOverrides.runZoned(() async {
      await session.initialize();
      session.updateMapContext(_map('shoreline'), 1);

      final a = await screenshot(1, name: 'a.png');
      final b = await screenshot(2, name: 'b.png');
      await intake.rescan();
      await _until(session, () => session.state.savedScreenshotPath == b.path);
      expect(recognized, [2]);

      // Rename B to C and add older D on separate passes.
      final c = await b.rename(
        '${screenshots.path}${Platform.pathSeparator}c.png',
      );
      await c.setLastModified(now.add(const Duration(minutes: 3)));
      await intake.rescan();
      final d = await screenshot(4, name: 'd.png');
      await d.setLastModified(now.add(const Duration(seconds: 30)));
      await intake.rescan();

      expect(recognized, [2]);
      expect(recorded, [a.path, b.path, c.path, d.path]);

      // Rewriting the renamed copy with new bytes applies in Map.
      await c.writeAsBytes([5], flush: true);
      await c.setLastModified(now.add(const Duration(minutes: 4)));
      await intake.rescan();
      await _until(session, () => session.state.savedScreenshotPath == c.path);
      expect(recognized, [2, 5]);
    }, createDirectory: (path) => _SilentWatchDirectory(path));

    // Repeat with a baseline maximum and equal-time lower path to check floor.
    await session.close();
    await intake.close();
    final baselineDir = await Directory(
      '${root.path}${Platform.pathSeparator}baseline-floor',
    ).create();
    final floorTime = now.add(const Duration(minutes: 10));
    final baselineZ = await File(
      '${baselineDir.path}${Platform.pathSeparator}z.png',
    ).writeAsBytes([10]);
    await baselineZ.setLastModified(floorTime);
    await settings.setMapInputs(screenshotDirectory: baselineDir.path);
    recognized.clear();
    recorded.clear();
    watcher = ScreenshotDirectoryWatcher(
      stabilityDelay: Duration.zero,
      pollInterval: const Duration(days: 1),
    );
    intake = ScreenshotIntake(settings: settings, watcher: watcher);
    intake.arrivals.listen((arrival) => recorded.add(arrival.path));
    session = MapSessionController(
      settings: settings,
      logReader: SessionLogReader(pollInterval: const Duration(days: 1)),
      screenshotIntake: intake,
      clock: () => now,
      recognize: (bytes) async {
        recognized.add(bytes.single);
        return RaidPanelEvidence(
          state: RaidPanelState.recognized,
          extractNames: ['Fixture exit'],
        );
      },
    );
    await IOOverrides.runZoned(() async {
      await session.initialize();
      session.updateMapContext(_map('shoreline'), 1);

      final lowerTied = await File(
        '${baselineDir.path}${Platform.pathSeparator}a.png',
      ).writeAsBytes([11]);
      await lowerTied.setLastModified(floorTime);
      final older = await File(
        '${baselineDir.path}${Platform.pathSeparator}old.png',
      ).writeAsBytes([12]);
      await older.setLastModified(
        floorTime.subtract(const Duration(minutes: 1)),
      );
      await intake.rescan();

      expect(recorded, [older.path, lowerTied.path]);
      expect(recognized, isEmpty);
      expect(await session.readLatest(), isA<ReadLatestApplied>());
      expect(session.state.savedScreenshotPath, baselineZ.path);
    }, createDirectory: (path) => _SilentWatchDirectory(path));
  });

  test('M2 manual evidence does not consume an arrival', () async {
    await session.close();
    await intake.close();
    final recognized = <int>[];
    final recorded = <String>[];
    watcher = ScreenshotDirectoryWatcher(
      stabilityDelay: Duration.zero,
      pollInterval: const Duration(days: 1),
    );
    intake = ScreenshotIntake(settings: settings, watcher: watcher);
    intake.arrivals.listen((arrival) => recorded.add(arrival.path));
    session = MapSessionController(
      settings: settings,
      logReader: SessionLogReader(pollInterval: const Duration(days: 1)),
      screenshotIntake: intake,
      clock: () => now,
      recognize: (bytes) async {
        recognized.add(bytes.single);
        return RaidPanelEvidence(
          state: RaidPanelState.recognized,
          extractNames: ['Fixture exit'],
        );
      },
    );
    await IOOverrides.runZoned(() async {
      await session.initialize();
      session.updateMapContext(_map('shoreline'), 1);

      final z = await screenshot(9, name: 'z.png');
      expect(await session.readLatest(), isA<ReadLatestApplied>());
      await intake.rescan();

      expect(recognized, [9]);
      expect(recorded, [z.path]);
    }, createDirectory: (path) => _SilentWatchDirectory(path));
  });

  test('rebind during arrivals delivery does not pass old digest to Map', () async {
    await session.close();
    await intake.close();
    final secondDir = await Directory(
      '${root.path}${Platform.pathSeparator}second-shots',
    ).create();
    final syncSettings = _SyncSettings(screenshots.path);
    addTearDown(syncSettings.dispose);
    final recognized = <int>[];
    watcher = ScreenshotDirectoryWatcher(
      stabilityDelay: Duration.zero,
      pollInterval: const Duration(days: 1),
    );
    intake = ScreenshotIntake(settings: syncSettings, watcher: watcher);
    intake.arrivals.listen((arrival) {
      if (arrival.path.startsWith(screenshots.path)) {
        // Trigger a synchronous settings change to the second folder during
        // delivery; the old arrival must not pollute Map's new binding digests.
        syncSettings.setScreenshotDirectory(secondDir.path);
      }
    });
    session = MapSessionController(
      settings: syncSettings,
      logReader: SessionLogReader(pollInterval: const Duration(days: 1)),
      screenshotIntake: intake,
      clock: () => now,
      recognize: (bytes) async {
        recognized.add(bytes.single);
        return RaidPanelEvidence(
          state: RaidPanelState.recognized,
          extractNames: ['Fixture exit'],
        );
      },
    );
    await IOOverrides.runZoned(() async {
      await session.initialize();
      session.updateMapContext(_map('shoreline'), 1);

      await screenshot(42, name: 'old.png');
      await intake.rescan();
      await intake.ready;
      expect(recognized, isEmpty);

      final sameInNew = await File(
        '${secondDir.path}${Platform.pathSeparator}fresh.png',
      ).writeAsBytes([42]);
      await sameInNew.setLastModified(now.add(const Duration(minutes: 5)));
      await intake.rescan();
      await _until(
        session,
        () => session.state.savedScreenshotPath == sameInNew.path,
      );
      expect(recognized, [42]);
    }, createDirectory: (path) => _SilentWatchDirectory(path));
  });
}

class _SyncSettings extends ChangeNotifier implements SettingsController {
  _SyncSettings(String screenshotDirectory)
    : _settings = AppSettings(
        mode: GameMode.pvp,
        screenshotDirectory: screenshotDirectory,
      );

  AppSettings _settings;

  @override
  AppSettings get settings => _settings;

  void setScreenshotDirectory(String path) {
    _settings = _settings.copyWith(screenshotDirectory: path);
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Real directory wrapper whose [watch] stays open without emitting events so
/// scans run only on explicit [rescan] calls.
class _SilentWatchDirectory implements Directory {
  _SilentWatchDirectory(String path)
    : _real = Zone.root.run(() => Directory(path));
  final Directory _real;
  final _watch = StreamController<FileSystemEvent>.broadcast();

  @override
  String get path => _real.path;

  @override
  Directory get absolute => _real.absolute;

  @override
  bool get isAbsolute => _real.isAbsolute;

  @override
  Future<bool> exists() => _real.exists();

  @override
  Stream<FileSystemEntity> list({
    bool recursive = false,
    bool followLinks = true,
  }) => _real.list(recursive: recursive, followLinks: followLinks);

  @override
  Stream<FileSystemEvent> watch({
    int events = FileSystemEvent.all,
    bool recursive = false,
  }) => _watch.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ScriptedWatcher extends ScreenshotDirectoryWatcher {
  final List<Completer<ScreenshotRead>> _reads = [];
  Completer<void> _called = Completer<void>();
  final StreamController<SavedScreenshot> _emitted =
      StreamController<SavedScreenshot>.broadcast(sync: true);
  final StreamController<ScreenshotWatchEvent> _watchEvents =
      StreamController<ScreenshotWatchEvent>.broadcast(sync: true);

  /// Completes when the next read starts.
  Future<void> get called => _called.future;

  @override
  Stream<SavedScreenshot> get screenshots => _emitted.stream;

  @override
  Stream<ScreenshotWatchEvent> get events => _watchEvents.stream;

  @override
  Future<ScreenshotRead> readLatest() {
    final read = Completer<ScreenshotRead>();
    _reads.add(read);
    _called.complete();
    _called = Completer<void>();
    return read.future;
  }

  /// Answers the newest unanswered read, or read number [call] since reset.
  void answer(ScreenshotRead result, {int? call}) {
    final read = call == null
        ? _reads.lastWhere((read) => !read.isCompleted)
        : _reads[call];
    read.complete(result);
    if (_reads.every((read) => read.isCompleted)) _reads.clear();
  }

  void emit(SavedScreenshot saved) {
    _emitted.add(saved);
    _watchEvents.add(ScreenshotWatchArrival(saved));
    _watchEvents.add(const ScreenshotWatchScanEnded());
  }
}

Future<void> _until(
  MapSessionController session,
  bool Function() condition,
) async {
  if (condition()) return;
  final completer = Completer<void>();
  void changed() {
    if (condition() && !completer.isCompleted) completer.complete();
  }

  session.addListener(changed);
  try {
    await completer.future.timeout(const Duration(seconds: 5));
  } finally {
    session.removeListener(changed);
  }
}

PreparedMarker _exitMarker(String id, String name) => PreparedMarker(
  id: id,
  category: 'extracts',
  filterKey: 'SharedExtracts',
  name: name,
  position: GamePoint(1, 2),
  details: const {},
  source: const {},
  outline: const [],
);

PreparedMap _map(String id) => PreparedMap.fromJson({
  'id': id,
  'name': id,
  'kind': 'raster',
  'geometry': {
    'bounds': [
      [0, 0],
      [256, 256],
    ],
    'rotation': 0,
    'affine': [1, 0, 1, 256],
    'projection': 'native-pixels',
    'nativeZoom': 0,
    'pinFrame': id == 'thelab' ? 'labs-native-normalized' : 'legacy-normalized',
    'coordinateRevision': id == 'thelab' ? 1 : 0,
  },
  'artworkFrame': {
    'width': 256,
    'height': 256,
    'nativeTilePixels': 256,
    'tileStride': 256,
    'tileImageExtent': 256,
  },
  'displayCrop': {'left': 0, 'top': 0, 'right': 256, 'bottom': 256},
  'floors': [
    {
      'id': 'ground',
      'base': true,
      'manual': true,
      'exclusive': false,
      'attachedIds': <String>[],
      'extents': [],
      'artwork': {
        'tiles': [
          {'x': 0, 'y': 0, 'empty': false, 'path': 'base.png'},
        ],
      },
    },
  ],
  'markers': [
    {
      'id': '$id-exit',
      'name': 'Fixture exit',
      'category': 'extracts',
      'position': {'x': 1, 'z': 2},
      'details': <String, dynamic>{},
      'source': <String, dynamic>{},
    },
  ],
  'labels': <Object>[],
  'attribution': {'author': 'Synthetic saved-evidence behavior fixture'},
}, assetRoot: 'fixture/');
