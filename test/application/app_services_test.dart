import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:targrid/application/app_services.dart';
import 'package:targrid/application/audio_port.dart';
import 'package:targrid/application/recycle_port.dart';
import 'package:targrid/application/screenshot_intake.dart';
import 'package:targrid/data/database.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/local_progress.dart';
import 'package:targrid/domain/local_progress_store.dart';
import 'package:targrid/domain/local_stats.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../fixtures/m1/catalog/fixture.dart';
import '../support/fake_audio_port.dart';
import '../support/fake_recycle_port.dart';
import 'support/gated_database.dart';

Future<void> _whenMapSession(
  AppServices services,
  bool Function() predicate,
) async {
  if (predicate()) return;
  final complete = Completer<void>();
  void changed() {
    if (predicate() && !complete.isCompleted) complete.complete();
  }

  services.mapSession.addListener(changed);
  try {
    changed();
    await complete.future.timeout(const Duration(seconds: 5));
  } finally {
    services.mapSession.removeListener(changed);
  }
}

class _HistoryDatabase extends BlackgridDatabase {
  _HistoryDatabase() : super(NativeDatabase.memory());

  final raidRecorded = Completer<void>();
  final saleRecorded = Completer<void>();

  @override
  Future<void> recordRaid(RaidStatRow row) async {
    await super.recordRaid(row);
    raidRecorded.complete();
  }

  @override
  Future<void> recordSale(FleaSaleRow row) async {
    await super.recordSale(row);
    saleRecorded.complete();
  }
}

/// A database whose stored-catalog reads can be held per mode.
class _DelayedCatalogDatabase extends BlackgridDatabase {
  _DelayedCatalogDatabase() : super(NativeDatabase.memory());

  /// Whether stored-catalog reads wait for the test.
  bool hold = false;
  final reads = <GameMode, Completer<CatalogSnapshot?>>{};
  final _entered = <GameMode, Completer<void>>{};

  /// Completes when a held read for [mode] starts waiting.
  Future<void> entered(GameMode mode) =>
      (_entered[mode] ??= Completer<void>()).future;

  @override
  Future<CatalogSnapshot?> loadCatalog(GameMode mode) {
    if (!hold) return super.loadCatalog(mode);
    final gate = reads[mode] = Completer<CatalogSnapshot?>();
    final signal = _entered[mode] ??= Completer<void>();
    if (!signal.isCompleted) signal.complete();
    return gate.future;
  }
}

class _DisposalRecyclePort implements RecyclePort {
  final fake = FakeRecyclePort();
  void Function()? onCancel;
  bool cancelledWithSourcesAlive = false;
  List<FakeRecycleCall> get calls => fake.calls;
  int get cancellations => fake.cancellations;
  Future<FakeRecycleCall> waitForCall(int index) => fake.waitForCall(index);

  @override
  Future<RecycleReply> recycle(String folder, List<String> names) =>
      fake.recycle(folder, names);

  @override
  Future<void> cancel() async {
    onCancel?.call();
    cancelledWithSourcesAlive = onCancel != null;
    await fake.cancel();
  }
}

void main() {
  // Install Flutter's Listenable error handler, as app startup does.
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'release checks start only after the Settings writer commits consent',
    () async {
      final db = GatedDatabase(NativeDatabase.memory());
      final requested = Completer<void>();
      final released = Completer<void>();
      final services = AppServices(
        database: db,
        client: MockClient((_) async => http.Response('', 503)),
        releaseAppVersion: '0.12.0+500',
        clock: () => DateTime.utc(2026, 12, 11),
        checkLatestRelease: (cancelled) async {
          requested.complete();
          await cancelled;
          released.complete();
          return 'v0.13.0';
        },
      );
      addTearDown(services.dispose);
      await services.initialize();
      expect(requested.isCompleted, isFalse);
      db.saveGate = Completer<void>();
      final edit = services.settings.setCheckForUpdates(true);
      await db.saveEntered.future;
      expect(requested.isCompleted, isFalse);
      db.saveGate!.completeError(StateError('fixture write refusal'));
      expect(await edit, isFalse);
      expect(services.settings.settings.checkForUpdates, isFalse);
      expect(requested.isCompleted, isFalse);
      db.saveGate = null;
      expect(await services.settings.setCheckForUpdates(true), isTrue);
      await requested.future;
      await services.dispose();
      await released.future;
    },
  );

  test('screenshot cleanup skips recent startup replay, handles live endings and cancels before its sources close', () async {
    final root = await Directory.systemTemp.createTemp(
      'blackgrid-cleanup-services-',
    );
    final logs = await Directory('${root.path}/logs/log_2026.11.22_14-00-00')
        .create(recursive: true);
    final shots = await Directory('${root.path}/shots').create();
    const name =
        '2026-11-22[14-05]_-120.5, 2.1, 33.4_0, 0.70711, 0, 0.70711_12.34.png';
    final shot = await File('${shots.path}/$name').writeAsBytes([1, 2, 3]);
    await shot.setLastModified(DateTime(2026, 11, 22, 14, 29));
    String line(String channel, String message, String time) =>
        '2026-11-22 $time|0.16.9.0.40000|Info|$channel|$message\n';
    await File('${logs.path}/application_000.log').writeAsString(
      line('application', 'Matching with group id: 1', '14:00:00.000') +
          line('application', 'GameStarted: 1', '14:00:10.000'),
    );
    final backend = File('${logs.path}/backend_000.log');
    const exit =
        'WebSocketSharp - binary message received: type=Notification, trackingId=t1, payloadType=userMatchOver, payloadLength=393';
    await backend.writeAsString(line('backend', exit, '14:29:30.000'));
    var now = DateTime(2026, 11, 22, 14, 29, 31);
    final port = _DisposalRecyclePort();
    final services = AppServices(
      database: BlackgridDatabase(NativeDatabase.memory()),
      client: MockClient((_) async => http.Response('', 503)),
      clock: () => now,
      recyclePort: port,
    );
    var disposed = false;
    addTearDown(() async {
      if (!disposed) await services.dispose();
      for (final call in port.calls) {
        if (!call.completion.isCompleted) call.complete();
      }
      await root.delete(recursive: true);
    });
    await services.settings.save(
      (current) => current.copyWith(
        gameLogDirectory: '${root.path}/logs',
        screenshotDirectory: shots.path,
        cleanUpRaidScreenshots: true,
      ),
    );
    await services.initialize();
    expect(services.screenshotCleanup.lastResult, isNull);
    expect(port.calls, isEmpty);
    await shot.setLastModified(DateTime(2026, 11, 22, 14, 29, 59));
    // Wait for the watcher's read of the touched file to finish before the
    // raid ends, so its in-process read hold does not exclude cleanup.
    await services.screenshotIntake.rescan();
    now = DateTime(2026, 11, 22, 14, 30, 1);
    await File('${logs.path}/application_000.log').writeAsString(
      line('application', 'Matching with group id: 2', '14:29:35.000') +
          line('application', 'GameStarted: 2', '14:29:40.000'),
      mode: FileMode.append,
    );
    await backend.writeAsString(
      line('backend', exit, '14:30:00.000'),
      mode: FileMode.append,
    );
    final call = await port.waitForCall(0).timeout(const Duration(seconds: 5));
    expect(
      call.folder,
      Platform.isWindows ? shots.path.replaceAll('/', r'\') : shots.path,
    );
    expect(call.names, [name]);
    port.onCancel = () {
      void listener() {}
      services.mapSession.addListener(listener);
      services.mapSession.removeListener(listener);
      services.raidLifecycle.addListener(listener);
      services.raidLifecycle.removeListener(listener);
    };
    await services.dispose();
    disposed = true;
    expect(port.cancellations, 1);
    expect(port.cancelledWithSourcesAlive, isTrue);
    expect(
      () => services.screenshotCleanup.addListener(() {}),
      throwsA(isA<FlutterError>()),
    );
    call.complete();
  });

  test('AppServices wires screenshot read holds to exclude retained files from cleanup', () async {
    final root = await Directory.systemTemp.createTemp(
      'blackgrid-cleanup-hold-',
    );
    final logs = await Directory('${root.path}/logs/log_2026.11.22_14-00-00')
        .create(recursive: true);
    final shots = await Directory('${root.path}/shots').create();
    const name =
        '2026-11-22[14-05]_-120.5, 2.1, 33.4_0, 0.70711, 0, 0.70711_12.34.png';
    String line(String channel, String message, String time) =>
        '2026-11-22 $time|0.16.9.0.40000|Info|$channel|$message\n';
    await File('${logs.path}/application_000.log').writeAsString(
      line('application', 'Matching with group id: 1', '14:00:00.000'),
    );
    final backend = File('${logs.path}/backend_000.log');
    const exit =
        'WebSocketSharp - binary message received: type=Notification, trackingId=t1, payloadType=userMatchOver, payloadLength=393';
    await backend.writeAsString('');
    var now = DateTime(2026, 11, 22, 14, 29, 31);
    final port = _DisposalRecyclePort();
    final services = AppServices(
      database: BlackgridDatabase(NativeDatabase.memory()),
      client: MockClient((_) async => http.Response('', 503)),
      clock: () => now,
      recyclePort: port,
    );
    addTearDown(() async {
      await services.dispose();
      for (final call in port.calls) {
        if (!call.completion.isCompleted) call.complete();
      }
      await root.delete(recursive: true);
    });
    await services.settings.save(
      (current) => current.copyWith(
        gameLogDirectory: '${root.path}/logs',
        screenshotDirectory: shots.path,
        cleanUpRaidScreenshots: true,
      ),
    );
    await services.initialize();

    final retained = Completer<ScreenshotReadHold>();
    final sub = services.screenshotIntake.arrivals.listen((arrival) {
      if (arrival.path.endsWith(name) && !retained.isCompleted) {
        retained.complete(arrival.retain());
      }
    });
    addTearDown(sub.cancel);

    final shot = await File('${shots.path}/$name').writeAsBytes([1, 2, 3]);
    await shot.setLastModified(DateTime(2026, 11, 22, 14, 29, 50));
    await services.screenshotIntake.rescan();
    final hold = await retained.future.timeout(const Duration(seconds: 5));

    final cleaned = Completer<void>();
    void onCleanup() {
      if (services.screenshotCleanup.lastResult != null &&
          !cleaned.isCompleted) {
        cleaned.complete();
      }
    }

    services.screenshotCleanup.addListener(onCleanup);
    addTearDown(() => services.screenshotCleanup.removeListener(onCleanup));

    now = DateTime(2026, 11, 22, 14, 30, 1);
    await File('${logs.path}/application_000.log').writeAsString(
      line('application', 'Matching with group id: 2', '14:29:35.000') +
          line('application', 'GameStarted: 2', '14:29:40.000'),
      mode: FileMode.append,
    );
    await backend.writeAsString(
      line('backend', exit, '14:30:00.000'),
      mode: FileMode.append,
    );
    await cleaned.future.timeout(const Duration(seconds: 5));
    expect(port.calls, isEmpty);
    expect(services.screenshotCleanup.lastResult!.notMoved, 1);
    expect(services.screenshotCleanup.lastResult!.moved, 0);
    hold.release();
  });

  /// Services in PvP with the fixture catalog, whose `task-a` has the counter
  /// objective `find-a`, and the manual projection attached.
  Future<AppServices> questServices() async {
    final services = AppServices(
      database: BlackgridDatabase(NativeDatabase.memory()),
      clock: () => fixtureNow,
      client: MockClient((request) async => http.Response('', 503)),
    );
    addTearDown(services.dispose);
    await services.settings.setMode(GameMode.pvp);
    await services.mapSession.initialize();
    await services.localProgress.ready;
    await services.database.commitCatalog(fixtureCatalog());
    await services.catalog.setMode(GameMode.pvp);
    services.manualProgress.attach();
    addTearDown(services.manualProgress.detach);
    return services;
  }

  /// Completes once [ready] holds for the manual projection.
  Future<void> whenProjected(
    AppServices services,
    bool Function() ready,
  ) async {
    if (ready()) return;
    final done = Completer<void>();
    void check() {
      if (ready() && !done.isCompleted) done.complete();
    }

    services.manualProgress.addListener(check);
    try {
      await done.future.timeout(const Duration(seconds: 5));
    } finally {
      services.manualProgress.removeListener(check);
    }
  }

  test('quest progress and the marker filter work offline', () async {
    final services = await questServices();

    await services.manualProgress.setTaskState(
      'task-a',
      ProgressTaskStatus.started,
    );
    await services.manualProgress.setObjectiveComplete('find-a', true);
    await services.localProgress.settled;
    await whenProjected(
      services,
      () =>
          services.manualProgress.questMarkerFilter?.doneObjectiveIds.contains(
            'find-a',
          ) ??
          false,
    );

    final filter = services.manualProgress.questMarkerFilter!;
    expect(filter.startedTaskIds, {'task-a'});
    expect(filter.doneObjectiveIds, {'find-a'});
    final task = services.manualProgress
        .questChecklist(
          objectivesByTask: const {
            'task-a': {'find-a'},
          },
        )
        .tasks
        .single;
    expect(task.id, 'task-a');
    expect(
      task.objectives.firstWhere((objective) => objective.id == 'find-a').done,
      isTrue,
    );
  });

  test('conflicting displayed mode does not redirect task, raid or sale history', () async {
    final root = await Directory.systemTemp.createTemp(
      'blackgrid-task-progress-',
    );
    final folder = await Directory(
      '${root.path}/log_2026.10.31_22-00-00_1.3.0.0.48484',
    ).create();
    await File('${folder.path}/application_000.log').writeAsString(
      '2026-10-31 22:00:10.000|1.3.0.0.48484|Info|application|Session mode: Pve\n'
      '2026-10-31 22:00:30.000|1.3.0.0.48484|Info|application|PrepareSelectedProfileLocally ProfileId:aaaa AccountId:1\n'
      '2026-10-31 22:02:00.000|1.3.0.0.48484|Info|application|Matching with group id: 1\n'
      '2026-10-31 22:02:30.000|1.3.0.0.48484|Info|application|scene preset path:maps/woods.bundle\n'
      '2026-10-31 22:03:00.000|1.3.0.0.48484|Info|application|GameStarted: 7\n',
    );
    await File('${folder.path}/push-notifications_000.log').writeAsString(
      '2026-10-31 22:01:00.000|1.3.0.0.48484|Info|push-notifications|'
      'Got notification | ChatMessageReceived\n'
      '${const JsonEncoder.withIndent('  ').convert({
        'type': 'new_message',
        'message': {'type': 10, 'templateId': 'first-task description'},
      })}\n'
      '2026-10-31 22:04:00.000|1.3.0.0.48484|Info|push-notifications|'
      'Got notification | ChatMessageReceived\n'
      '${const JsonEncoder.withIndent('  ').convert({
        'type': 'new_message',
        'message': {
          'type': 4,
          'systemData': {'soldItem': 'fixture-item', 'itemCount': 2},
        },
      })}\n',
    );
    final database = _HistoryDatabase();
    final services = AppServices(
      database: database,
      client: MockClient((request) async => http.Response('', 503)),
    );
    var disposed = false;
    addTearDown(() async {
      if (!disposed) await services.dispose();
      await root.delete(recursive: true);
    });
    await services.settings.setMapInputs(gameLogDirectory: root.path);
    await services.settings.setMode(
      GameMode.seasonal,
      pickedAt: DateTime(2026, 11, 1).toUtc(),
    );
    await services.initialize();
    await services.localProgress.settled;
    await Future.wait([
      database.raidRecorded.future,
      database.saleRecorded.future,
    ]);

    expect(services.catalog.mode, GameMode.seasonal);
    expect(services.localProgress.wipes, isNot(contains(GameMode.seasonal)));
    final pve = await database.readTotals(GameMode.pve);
    expect(pve.raidTotal, 1);
    expect(pve.sales, 1);
    expect((await database.readTotals(GameMode.seasonal)).isEmpty, isTrue);
    final wipe = services.localProgress.wipes[GameMode.pve]!;
    final history = await database.readProgressHistory(wipe.scope);
    expect(history, isA<ProgressSuccess<ProgressHistoryPage>>());
    final events =
        (history as ProgressSuccess<ProgressHistoryPage>).value.events;
    expect(events, hasLength(1));
    expect(events.single.target.id, 'first-task');
    expect(
      events.single.value,
      const ProgressTaskState(ProgressTaskStatus.started),
    );

    await services.dispose();
    disposed = true;
    expect(
      () => services.localProgress.addListener(() {}),
      throwsA(isA<FlutterError>()),
    );
  });
  test('a finished raid in the logs starts the active mode cooldown', () async {
    final root = await Directory.systemTemp.createTemp('blackgrid-timers-');
    final folder = await Directory(
      '${root.path}/log_2026.10.31_22-00-00_1.3.0.0.48484',
    ).create();
    String line(String log, String message, String time) =>
        '2026-10-31 $time|1.3.0.0.48484|Info|$log|$message\n';
    await File('${folder.path}/application_000.log').writeAsString(
      line('application', 'Session mode: Pve', '22:00:10.000') +
          line(
            'application',
            'PrepareSelectedProfileLocally ProfileId:aaaa AccountId:1',
            '22:00:30.000',
          ) +
          line('application', 'Matching with group id: 1', '22:02:00.000') +
          line('application', 'GameStarted: 7', '22:03:00.000'),
    );
    await File('${folder.path}/backend_000.log').writeAsString(
      line(
        'backend',
        'WebSocketSharp - binary message received: type=Notification, '
            'trackingId=t1, payloadType=userMatchOver, payloadLength=393',
        '22:09:04.000',
      ),
    );
    final services = AppServices(
      database: BlackgridDatabase(NativeDatabase.memory()),
      client: MockClient((request) async => http.Response('', 503)),
    );
    addTearDown(() async {
      await services.dispose();
      await root.delete(recursive: true);
    });
    await services.settings.setMapInputs(gameLogDirectory: root.path);
    await services.initialize();

    expect(services.catalog.mode, GameMode.pve);
    expect(
      services.settings.effectiveScavCooldownStarts[GameMode.pve],
      DateTime(2026, 10, 31, 22, 9, 4),
    );
  });
  test(
    'the alerts controller hears the first log replay and is disposed',
    () async {
      final root = await Directory.systemTemp.createTemp('blackgrid-alerts-');
      final folder = await Directory(
        '${root.path}/log_2026.10.31_22-00-00_1.3.0.0.48484',
      ).create();
      String line(String message, String time) =>
          '2026-10-31 $time|1.3.0.0.48484|Info|application|$message\n';
      await File('${folder.path}/application_000.log').writeAsString(
        line('Session mode: Pve', '22:00:10.000') +
            line(
              'PrepareSelectedProfileLocally ProfileId:aaaa AccountId:1',
              '22:00:30.000',
            ) +
            line('Matching with group id: 1', '22:01:00.000') +
            line('MatchingCompleted: 1', '22:02:29.000') +
            line(
              'TRACE-NetworkGameCreate profileStatus: Location: bigmap',
              '22:02:30.000',
            ),
      );
      final audio = FakeAudioPort()..autoComplete = const AudioOk();
      final services = AppServices(
        database: BlackgridDatabase(NativeDatabase.memory()),
        client: MockClient((request) async => http.Response('', 503)),
        // Two seconds after the match was found: only that line is fresh.
        clock: () => DateTime(2026, 10, 31, 22, 2, 32),
        audioPort: audio,
      );
      var disposed = false;
      addTearDown(() async {
        if (!disposed) await services.dispose();
        await root.delete(recursive: true);
      });
      await services.settings.setMapInputs(gameLogDirectory: root.path);
      await services.initialize();
      await pumpEventQueue();

      // Built before the first bind: the replay reached the controller.
      expect(audio.playCalls.map((call) => call.args['text']), ['Match found']);

      await services.dispose();
      disposed = true;
      await pumpEventQueue();
      expect(audio.calls.last.method, 'stop');
      expect(
        () => services.alerts.addListener(() {}),
        throwsA(isA<FlutterError>()),
      );
    },
  );
  test('the local stats controller is built and disposed with the services', () async {
    final services = AppServices(
      database: BlackgridDatabase(NativeDatabase.memory()),
      client: MockClient((request) async => http.Response('', 503)),
    );
    // Built: a live controller accepts listeners and follows the catalog mode.
    services.localStats.addListener(() {});
    expect(
      services.localStats.modeKnown,
      services.catalog.mode != GameMode.unknown,
    );

    await services.dispose();

    // Disposed: a disposed ChangeNotifier refuses new listeners.
    expect(
      () => services.localStats.addListener(() {}),
      throwsA(isA<FlutterError>()),
    );
  });
  test(
    'saved log context outranks fallback without overwriting manual settings',
    () async {
      final root = await Directory.systemTemp.createTemp('blackgrid-m5-app-');
      final first = await Directory('${root.path}/first/log_2026.10.07_0-52-00')
          .create(recursive: true);
      await File('${first.path}/2026.10.07 application.log').writeAsString(
        'Session mode: Pve\r\n'
        'application|scene preset path:maps/laboratory.bundle\r\n',
      );
      // Records every request. Catalog datasets are answered, so the automatic
      // refresh runs.
      final wire = wireFixture();
      final requests = <http.Request>[];
      final services = AppServices(
        database: BlackgridDatabase(NativeDatabase.memory()),
        clock: () => fixtureNow,
        client: MockClient((request) async {
          requests.add(request);
          final key = request.url.pathSegments.last;
          return wire.containsKey(key)
              ? http.Response(jsonEncode(wire[key]), 200)
              : http.Response('{}', 404);
        }),
      );
      addTearDown(() async {
        await services.dispose();
        await root.delete(recursive: true);
      });
      await services.settings.save(
        (current) => current.copyWith(
          mode: GameMode.pvp,
          selectedMap: 'woods',
          gameLogDirectory: '${root.path}/first',
        ),
      );
      await services.initialize();
      expect(services.maps.selectedMapId, 'thelab');
      expect(services.catalog.mode, GameMode.pve);
      expect(services.progress.mode, GameMode.pve);
      expect(services.settings.settings.selectedMap, 'woods');
      expect(services.settings.settings.mode, GameMode.pvp);

      await services.settings.setMarker('PmcExtracts', false);
      expect(services.maps.selectedMapId, 'thelab');
      await services.settings.setMap('shoreline');
      expect(services.maps.selectedMapId, 'shoreline');
      expect(services.settings.settings.followGameLogs, isFalse);
      expect(services.catalog.mode, GameMode.pve);

      await services.settings.setMapInputs(followGameLogs: true);
      expect(services.maps.selectedMapId, 'thelab');
      expect(services.settings.settings.selectedMap, 'shoreline');
      expect(await services.setMode(GameMode.seasonal), isTrue);
      expect(services.catalog.mode, GameMode.seasonal);
      expect(services.settings.settings.mode, GameMode.seasonal);

      final second = await Directory(
        '${root.path}/second/log_2026.10.07_1-00-00',
      ).create(recursive: true);
      await File('${second.path}/2026.10.07 application.log')
          .writeAsString('application|scene preset path:maps/woods.bundle\n');
      final rebound = _whenMapSession(
        services,
        () => services.mapSession.state.detectedMapId == 'woods',
      );
      await services.settings.setMapInputs(
        gameLogDirectory: '${root.path}/second',
      );
      await rebound;
      expect(services.maps.selectedMapId, 'woods');
      expect(services.catalog.mode, GameMode.seasonal);
      expect(services.progress.mode, GameMode.seasonal);
      expect(services.settings.settings.selectedMap, 'shoreline');
      expect(services.scans.hasAcceptedScan, isFalse);
      // Which catalog routes were fetched depends on whether the cached load
      // or the log read finishes first, so only the hosts are asserted.
      await services.automaticRefreshes;
      expect(requests, isNotEmpty);
      expect(requests.map((r) => r.url.host), everyElement('json.tarkov.dev'));
    },
  );
  test('second mode change during a save is applied', () async {
    final database = GatedDatabase(NativeDatabase.memory());
    final services = AppServices(
      database: database,
      client: MockClient((r) async => http.Response('', 503)),
    );
    addTearDown(services.dispose);
    await services.initialize();
    final gate = database.saveGate = Completer<void>();
    final first = services.setMode(GameMode.pve);
    await database.saveEntered.future;
    final second = services.setMode(GameMode.pvp);
    final duringSave = services.catalog.mode;
    database.saveGate = null;
    gate.complete();
    await first;
    expect(await second, isTrue);
    expect(duringSave, GameMode.unknown);
    expect(database.saved.map((value) => value.mode), [
      GameMode.pve,
      GameMode.pvp,
    ]);
    expect((await database.readSettings()).settings.mode, GameMode.pvp);
    expect(services.catalog.mode, GameMode.pvp);
    expect(services.progress.mode, GameMode.pvp);
  });
  test('failed first settings save does not discard the next edit', () async {
    final database = GatedDatabase(NativeDatabase.memory());
    final services = AppServices(
      database: database,
      client: MockClient((r) async => http.Response('', 503)),
    );
    addTearDown(services.dispose);
    await services.initialize();
    final gate = database.saveGate = Completer<void>();
    final first = services.settings.setMapInputs(gameLogDirectory: r'C:\logs');
    await database.saveEntered.future;
    final second = services.settings.setMapInputs(
      screenshotDirectory: r'C:\shots',
    );
    database.saveGate = null;
    gate.completeError(StateError('settings write failed'));
    expect(await first, isFalse);
    expect(await second, isTrue);
    final value = (await database.readSettings()).settings;
    expect(value.gameLogDirectory, isEmpty);
    expect(value.screenshotDirectory, r'C:\shots');
  });
  test(
    'review 1 obsolete catalog read cannot restore catalog activity mode',
    () async {
      final database = _DelayedCatalogDatabase();
      final services = AppServices(
        database: database,
        client: MockClient((r) async => http.Response('', 503)),
      );
      addTearDown(services.dispose);
      await services.initialize();
      database.hold = true;
      final first = services.setMode(GameMode.pve);
      await database.entered(GameMode.pve);
      final second = services.setMode(GameMode.pvp);
      await database.entered(GameMode.pvp);
      database.reads[GameMode.pvp]!.complete(null);
      await second;
      database.reads[GameMode.pve]!.complete(null);
      await first;
      expect(services.settings.settings.mode, GameMode.pvp);
      expect(services.progress.mode, GameMode.pvp);
      expect(services.catalog.mode, GameMode.pvp);
      expect(services.selection.inspectionMode, GameMode.pvp);
    },
  );
}
