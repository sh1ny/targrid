import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:targrid/application/catalog_controller.dart';
import 'package:targrid/application/scan_coordinator.dart';
import 'package:targrid/application/settings_controller.dart';
import 'package:targrid/data/capture/capture_snapshot.dart';
import 'package:targrid/data/capture/input_trigger_source.dart';
import 'package:targrid/data/catalog_client.dart';
import 'package:targrid/data/scan_frame_recorder.dart';
import 'package:targrid/data/vision/inspection_evidence.dart';
import 'package:targrid/data/vision/inspection_geometry.dart';
import 'package:targrid/data/vision/marker_template.dart';
import 'package:targrid/data/vision/vision_image.dart';
import 'package:targrid/data/vision/vision_job.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/catalog_store.dart';
import 'package:targrid/domain/map_shortcuts.dart';
import 'package:targrid/domain/settings.dart';
import 'package:targrid/domain/title_matching.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fake_scan_ports.dart';
import 'support/gated_database.dart';

class _NoCatalogStore implements CatalogStore {
  @override
  Future<CatalogSnapshot?> loadCatalog(GameMode mode) async => null;

  @override
  Future<CatalogSources> loadCatalogSources(GameMode mode) async => const {};

  @override
  Future<void> commitCatalog(
    CatalogSnapshot snapshot, {
    CatalogSources sources = const {},
  }) async {}
}

final _marker = VisionTemplate(
  'inspectionMarker',
  VisionImage(Uint8List(1), width: 1, height: 1, stride: 1, channels: 1),
);

/// A coordinator over real settings, a gated database and fake services.
class _Rig {
  _Rig._(this.db, this.settings, this.catalog);

  static Future<_Rig> create({ScanHotkey? saved, String? fitKey}) async {
    final db = GatedDatabase(NativeDatabase.memory());
    if (saved != null || fitKey != null) {
      final json = AppSettings(scanHotkey: saved ?? ScanHotkey.f9).toJson();
      if (fitKey != null) json['mapShortcuts'] = {'fitMap': fitKey};
      await db.saveSettings(AppSettings.fromJson(json));
    }
    final settings = SettingsController(db);
    await settings.load();
    final catalog = CatalogController(
      store: _NoCatalogStore(),
      client: CatalogClient(
        client: MockClient((_) async => http.Response('', 500)),
      ),
    );
    return _Rig._(db, settings, catalog);
  }

  final GatedDatabase db;
  final SettingsController settings;
  final CatalogController catalog;

  final ScanEventLog events = [];
  final List<FakeScanVision> visions = [];
  final List<FakeScanCapture> captures = [];
  FakeScanPlatform? platform;
  int platformOpens = 0;

  /// Configures each vision service as it is created.
  void Function(FakeScanVision vision)? configureVision;

  /// Configures the trigger when the platform opens.
  void Function(FakeScanTrigger trigger)? configureTrigger;

  late final ScanCoordinator coordinator = ScanCoordinator(
    settings: settings,
    catalog: catalog,
    appendLogLine: (_) {},
    runtimeDirectory: r'C:\fake\bundle',
    closeTimeout: const Duration(seconds: 5),
    waiter: immediateScanWaiter,
    templatesLoader: (_) async => InspectionTemplatesLoaded([
      _marker,
      VisionTemplate(firTemplateName, _marker.image),
    ]),
    captureFactory: () {
      final capture = FakeScanCapture(events);
      captures.add(capture);
      return capture;
    },
    visionFactory: (marker, directory) {
      final vision = FakeScanVision(events);
      visions.add(vision);
      configureVision?.call(vision);
      return vision;
    },
    platformFactory: () {
      platformOpens++;
      final opened = FakeScanPlatform(events);
      configureTrigger?.call(opened.trigger);
      return platform = opened;
    },
  );

  FakeScanTrigger get trigger => platform!.trigger;

  Future<void> switchOn() async {
    await coordinator.setLiveScan(true);
    await coordinator.settled;
  }

  /// Completes when the coordinator reports [state].
  Future<void> whenState(LiveScanState state) {
    if (coordinator.status.state == state) return Future.value();
    final done = Completer<void>();
    void listener() {
      if (coordinator.status.state == state && !done.isCompleted) {
        done.complete();
      }
    }

    coordinator.addListener(listener);
    return done.future.whenComplete(() => coordinator.removeListener(listener));
  }

  /// Emits a mouse release at [qpc] over the fake trigger.
  void click(int qpc) => trigger.emit(
    ScanTrigger(
      TriggerEvent(
        x: 10,
        y: 20,
        hwnd: 1,
        pid: 2,
        tid: 3,
        qpc: qpc,
        source: TriggerSource.mouse,
      ),
      0,
    ),
  );

  Future<ScanHotkey> savedHotkey() async =>
      (await db.readSettings()).settings.scanHotkey;

  /// Makes the next preference saves fail, as a database error would.
  Future<void> failSaves() => db.customStatement(
    'CREATE TRIGGER preference_failure BEFORE INSERT ON preferences '
    "BEGIN SELECT RAISE(ABORT, 'synthetic failure'); END",
  );

  Future<void> dispose() async {
    await coordinator.dispose();
    settings.dispose();
    catalog.dispose();
    await db.close();
  }
}

void main() {
  _Rig? activeRig;
  late _Rig rig;

  Future<void> ready({ScanHotkey? saved}) async {
    rig = activeRig = await _Rig.create(saved: saved);
    await rig.switchOn();
    expect(rig.coordinator.status.state, LiveScanState.ready);
  }

  tearDown(() async {
    final current = activeRig;
    activeRig = null;
    await current?.dispose();
  });

  group('hotkey state', () {
    test('state: ready with a free key', () async {
      await ready();

      expect(
        rig.coordinator.hotkeyState,
        const ScanHotkeyRegistered(ScanHotkey.f9),
      );
      expect(rig.trigger.registered, ScanHotkey.f9);
      expect(rig.events, containsAllInOrder(['hook.start', 'hotkey.f9']));
      expect(rig.trigger.hotkeyCalls.items, [ScanHotkey.f9]);
    });

    test('state: binding off', () async {
      await ready(saved: ScanHotkey.off);

      expect(rig.coordinator.hotkeyState, const ScanHotkeyDisabled());
      expect(rig.trigger.hotkeyCalls.length, 0);
      expect(rig.trigger.registered, isNull);
    });

    test('state: live scan off', () async {
      rig = await _Rig.create();
      expect(rig.coordinator.hotkeyState, const ScanHotkeyInactive());

      // Starting: the vision start is held, so no hook exists yet.
      final gate = Completer<ScanFailure?>();
      final created = Completer<FakeScanVision>();
      rig.configureVision = (v) {
        v.startGate = gate;
        created.complete(v);
      };
      await rig.coordinator.setLiveScan(true);
      await (await created.future).startEntered.future;
      expect(rig.coordinator.status.state, LiveScanState.starting);
      expect(rig.coordinator.hotkeyState, const ScanHotkeyInactive());
      expect(rig.platformOpens, 0);

      // Unavailable: the held start fails.
      gate.complete(
        const ScanFailure(ScanFailureCode.visionStartFailed, 'no vision'),
      );
      await rig.coordinator.settled;
      expect(rig.coordinator.status.state, LiveScanState.unavailable);
      expect(rig.coordinator.hotkeyState, const ScanHotkeyInactive());
      expect(rig.platformOpens, 0, reason: 'no hook, so no hotkey call');
    });

    test('state: worker loss', () async {
      await ready();
      expect(rig.trigger.registered, ScanHotkey.f9);

      final lost = rig.whenState(LiveScanState.unavailable);
      rig.visions.single.crash(
        const ScanFailure(ScanFailureCode.visionUnavailable, 'worker died'),
      );
      await lost;
      await rig.coordinator.settled;

      expect(rig.trigger.registered, isNull);
      expect(rig.coordinator.hotkeyState, const ScanHotkeyInactive());
    });

    test('state: registration does not answer at activation', () async {
      rig = await _Rig.create();
      rig.configureTrigger = (t) => t.hotkeyResults.add(const HotkeyTimedOut());
      await rig.switchOn();

      expect(rig.coordinator.status.state, LiveScanState.ready);
      expect(
        rig.coordinator.hotkeyState,
        isA<ScanHotkeyUnavailable>()
            .having((s) => s.key, 'key', ScanHotkey.f9)
            .having((s) => s.reason, 'reason', contains('timed out')),
      );
    });
  });

  group('activation', () {
    test('activation: hotkey held by another application', () async {
      rig = await _Rig.create();
      rig.configureTrigger = (t) => t.heldKeys.add(ScanHotkey.f9);
      await rig.switchOn();

      expect(rig.coordinator.status.state, LiveScanState.ready);
      expect(
        rig.coordinator.hotkeyState,
        isA<ScanHotkeyUnavailable>()
            .having((s) => s.key, 'key', ScanHotkey.f9)
            .having((s) => s.reason, 'reason', contains('1409')),
      );
      expect(rig.trigger.registered, isNull);

      // Mouse releases over the target still start scans.
      rig.click(0);
      final call = await rig.captures.single.calls.at(0);
      expect(call.trigger.source, TriggerSource.mouse);
      expect(call.mode, CaptureMode.targeted);
    });
  });

  group('rebind', () {
    test('an app-owned key is refused before a native rebind', () async {
      rig = await _Rig.create(fitKey: 'F10');
      await rig.switchOn();

      expect(
        await rig.coordinator.setHotkey(ScanHotkey.f10),
        ScanRebindResult.refused,
      );
      expect(rig.trigger.hotkeyCalls.items, [ScanHotkey.f9]);
      expect(await rig.savedHotkey(), ScanHotkey.f9);
      expect(
        rig.coordinator.hotkeyError,
        allOf(contains('F10'), contains('Fit map')),
      );
    });

    Future<String?> fitToF10() => rig.settings.setMapShortcut(
      MapShortcut.fitMap,
      'F10',
      scanHolds: rig.coordinator.holdsScanKey,
    );

    test('a held app save wins against the later scan claim', () async {
      await ready();
      final gate = rig.db.saveGate = Completer<void>();
      final app = fitToF10();
      await rig.db.saveEntered.future;
      final scan = rig.coordinator.setHotkey(ScanHotkey.f10);
      gate.complete();
      expect(await app, isNull);
      expect(await scan, ScanRebindResult.refused);
      expect(rig.trigger.hotkeyCalls.items, [ScanHotkey.f9]);
      expect(await rig.savedHotkey(), ScanHotkey.f9);
    });

    test('two held Map edits cannot claim the same key', () async {
      await ready();
      final gate = rig.db.saveGate = Completer<void>();
      final fit = fitToF10();
      await rig.db.saveEntered.future;
      final floor = rig.settings.setMapShortcut(
        MapShortcut.floorDown,
        'F10',
        scanHolds: rig.coordinator.holdsScanKey,
      );
      gate.complete();
      expect(await fit, isNull);
      expect(await floor, 'F10 is already used by Fit map.');
      final saved = (await rig.db.readSettings()).settings.mapShortcuts;
      expect(saved[MapShortcut.fitMap], 'F10');
      expect(saved[MapShortcut.floorDown], 'Page Down');
    });

    for (final nativeAccepts in [true, false]) {
      test(
        'a later app claim waits for native acceptance: $nativeAccepts',
        () async {
          await ready();
          final gate = rig.trigger.hotkeyHold = Completer<void>();
          if (!nativeAccepts) rig.trigger.heldKeys.add(ScanHotkey.f10);
          final scan = rig.coordinator.setHotkey(ScanHotkey.f10);
          await rig.trigger.hotkeyCalls.at(1);
          final app = fitToF10();
          expect(
            rig.settings.settings.mapShortcuts[MapShortcut.fitMap],
            'Home',
          );
          gate.complete();
          expect(
            await scan,
            nativeAccepts ? ScanRebindResult.saved : ScanRebindResult.refused,
          );
          expect(await app, nativeAccepts ? contains('Scan key') : isNull);
          expect(
            rig.settings.settings.mapShortcuts[MapShortcut.fitMap],
            nativeAccepts ? 'Home' : 'F10',
          );
          expect(
            await rig.savedHotkey(),
            nativeAccepts ? ScanHotkey.f10 : ScanHotkey.f9,
          );
        },
      );
    }

    test('rebind: rebind while ready', () async {
      await ready();

      final result = await rig.coordinator.setHotkey(ScanHotkey.f10);

      expect(result, ScanRebindResult.saved);
      expect(rig.trigger.registered, ScanHotkey.f10);
      expect(rig.trigger.hotkeyCalls.items, [ScanHotkey.f9, ScanHotkey.f10]);
      expect(await rig.savedHotkey(), ScanHotkey.f10);
      expect(rig.settings.settings.scanHotkey, ScanHotkey.f10);
      expect(
        rig.coordinator.hotkeyState,
        const ScanHotkeyRegistered(ScanHotkey.f10),
      );
      expect(rig.coordinator.hotkeyError, isNull);
      expect(rig.coordinator.hotkeyRebinding, isFalse);
    });

    test('rebind: rebind to a held key', () async {
      await ready();
      rig.trigger.heldKeys.add(ScanHotkey.f10);

      final result = await rig.coordinator.setHotkey(ScanHotkey.f10);

      expect(result, ScanRebindResult.refused);
      expect(rig.trigger.registered, ScanHotkey.f9);
      expect(await rig.savedHotkey(), ScanHotkey.f9);
      expect(
        rig.coordinator.hotkeyState,
        const ScanHotkeyRegistered(ScanHotkey.f9),
      );
      expect(
        rig.coordinator.hotkeyError,
        allOf(contains('F10'), contains('1409')),
      );
      expect(rig.coordinator.hotkeyRebinding, isFalse);
    });

    test('rebind: save fails after registration', () async {
      await ready();
      await rig.failSaves();

      final result = await rig.coordinator.setHotkey(ScanHotkey.f10);

      expect(result, ScanRebindResult.notSaved);
      expect(rig.trigger.registered, ScanHotkey.f9);
      expect(rig.trigger.hotkeyCalls.items, [
        ScanHotkey.f9,
        ScanHotkey.f10,
        ScanHotkey.f9,
      ]);
      expect(
        rig.coordinator.hotkeyState,
        const ScanHotkeyRegistered(ScanHotkey.f9),
      );
      expect(rig.coordinator.hotkeyError, contains('not saved'));
    });

    test('rebind: save fails after leaving an unavailable key', () async {
      rig = await _Rig.create();
      rig.configureTrigger = (t) => t.heldKeys.add(ScanHotkey.f9);
      await rig.switchOn();
      final before = rig.coordinator.hotkeyState;
      expect(before, isA<ScanHotkeyUnavailable>());
      await rig.failSaves();

      final result = await rig.coordinator.setHotkey(ScanHotkey.f10);

      expect(result, ScanRebindResult.notSaved);
      expect(rig.trigger.registered, isNull);
      expect(rig.trigger.hotkeyCalls.items, [
        ScanHotkey.f9,
        ScanHotkey.f10,
        ScanHotkey.off,
      ]);
      expect(rig.coordinator.hotkeyState, before);
      expect(rig.coordinator.hotkeyError, contains('not saved'));
    });

    test('rebind: old key taken during a failed save', () async {
      await ready();
      final gate = rig.db.saveGate = Completer<void>();

      final rebind = rig.coordinator.setHotkey(ScanHotkey.f10);
      await rig.db.saveEntered.future;
      expect(rig.trigger.registered, ScanHotkey.f10);
      rig.trigger.heldKeys.add(ScanHotkey.f9);
      await rig.failSaves();
      gate.complete();

      expect(await rebind, ScanRebindResult.notSaved);
      expect(rig.trigger.registered, isNull);
      expect(rig.trigger.hotkeyCalls.items, [
        ScanHotkey.f9,
        ScanHotkey.f10,
        ScanHotkey.f9,
        ScanHotkey.off,
      ]);
      expect(
        rig.coordinator.hotkeyState,
        isA<ScanHotkeyUnavailable>()
            .having((s) => s.key, 'key', ScanHotkey.f9)
            .having((s) => s.reason, 'reason', contains('1409')),
      );
      expect(rig.coordinator.hotkeyError, contains('not saved'));
    });

    test('rebind: live scan switched off while a rebind saves', () async {
      await ready();
      final gate = rig.db.saveGate = Completer<void>();

      final rebind = rig.coordinator.setHotkey(ScanHotkey.f10);
      await rig.db.saveEntered.future;
      final off = rig.coordinator.setLiveScan(false);
      // Everything the switch-off can do before the rebind save lands.
      await pumpEventQueue();
      gate.complete();
      await Future.wait([rebind, off]);
      await rig.coordinator.settled;

      final saved = (await rig.db.readSettings()).settings;
      expect(saved.liveScan, isFalse, reason: 'the switch-off save waited');
      expect(saved.scanHotkey, ScanHotkey.f10);
      expect(rig.coordinator.error, isNull);
      expect(rig.coordinator.hotkeyError, isNull);
      expect(rig.trigger.registered, isNull);
      expect(rig.coordinator.hotkeyState, const ScanHotkeyInactive());
      expect(rig.coordinator.status.state, LiveScanState.off);
    });

    test('rebind: rebind and switch-on both waiting on one save', () async {
      await ready();
      final gate = rig.db.saveGate = Completer<void>();

      final off = rig.coordinator.setLiveScan(false);
      await rig.db.saveEntered.future;
      final rebind = rig.coordinator.setHotkey(ScanHotkey.f10);
      final on = rig.coordinator.setLiveScan(true);
      // Both now wait on the held switch-off save.
      await pumpEventQueue();
      gate.complete();
      await Future.wait([off, rebind, on]);
      await rig.coordinator.settled;

      expect(await rebind, ScanRebindResult.saved);
      final saved = (await rig.db.readSettings()).settings;
      expect(saved.scanHotkey, ScanHotkey.f10);
      expect(saved.liveScan, isTrue);
      expect(rig.coordinator.error, isNull);
      expect(rig.coordinator.hotkeyError, isNull);
      expect(rig.coordinator.status.state, LiveScanState.ready);
    });

    test('rebind: rebind while off', () async {
      rig = await _Rig.create();

      final result = await rig.coordinator.setHotkey(ScanHotkey.f10);

      expect(result, ScanRebindResult.saved);
      expect(await rig.savedHotkey(), ScanHotkey.f10);
      expect(rig.platformOpens, 0, reason: 'no hook, so no native call');
      expect(rig.coordinator.hotkeyState, const ScanHotkeyInactive());
      expect(rig.coordinator.hotkeyError, isNull);
    });

    test('rebind: rebind during another rebind', () async {
      await ready();
      final hold = rig.trigger.hotkeyHold = Completer<void>();

      final first = rig.coordinator.setHotkey(ScanHotkey.f10);
      await rig.trigger.hotkeyCalls.at(1);
      expect(rig.coordinator.hotkeyRebinding, isTrue);

      expect(
        await rig.coordinator.setHotkey(ScanHotkey.f11),
        ScanRebindResult.busy,
      );
      expect(rig.trigger.hotkeyCalls.length, 2, reason: 'no second request');

      hold.complete();
      expect(await first, ScanRebindResult.saved);
      expect(await rig.savedHotkey(), ScanHotkey.f10);
      expect(
        rig.coordinator.hotkeyState,
        const ScanHotkeyRegistered(ScanHotkey.f10),
      );
      expect(rig.coordinator.hotkeyError, isNull);
      expect(rig.coordinator.hotkeyRebinding, isFalse);
    });

    test('rebind: rebind out of an unavailable state', () async {
      rig = await _Rig.create();
      rig.configureTrigger = (t) => t.heldKeys.add(ScanHotkey.f9);
      await rig.switchOn();
      expect(rig.coordinator.hotkeyState, isA<ScanHotkeyUnavailable>());

      final result = await rig.coordinator.setHotkey(ScanHotkey.f10);

      expect(result, ScanRebindResult.saved);
      expect(rig.trigger.registered, ScanHotkey.f10);
      expect(await rig.savedHotkey(), ScanHotkey.f10);
      expect(
        rig.coordinator.hotkeyState,
        const ScanHotkeyRegistered(ScanHotkey.f10),
      );
    });
  });

  group('stop', () {
    test('stop: switching off during a rebind', () async {
      await ready();
      final hold = rig.trigger.hotkeyHold = Completer<void>();

      final rebind = rig.coordinator.setHotkey(ScanHotkey.f10);
      await rig.trigger.hotkeyCalls.at(1);

      await rig.coordinator.setLiveScan(false);
      await rig.coordinator.settled;
      expect(rig.trigger.registered, isNull);
      expect(rig.coordinator.hotkeyState, const ScanHotkeyInactive());

      // The input thread answers after the stop.
      hold.complete();
      expect(await rebind, ScanRebindResult.stopped);

      expect(rig.trigger.hotkeyCalls.length, 2, reason: 'no restore call');
      expect(rig.trigger.registered, isNull);
      expect(rig.coordinator.hotkeyState, const ScanHotkeyInactive());
      expect(
        await rig.savedHotkey(),
        ScanHotkey.f9,
        reason: 'the binding in force before the rebind stays saved',
      );
      expect(rig.coordinator.hotkeyError, isNull);
      expect(rig.coordinator.hotkeyRebinding, isFalse);
    });
  });

  group('owned image isolation', () {
    test('hotkey survives image submission', () async {
      final db = GatedDatabase(NativeDatabase.memory());
      await db.saveSettings(AppSettings(scanHotkey: ScanHotkey.f9));
      final settings = SettingsController(db);
      await settings.load();
      final catalog = CatalogController(
        store: _SingleItemCatalogStore(),
        client: CatalogClient(
          client: MockClient((_) async => http.Response('', 500)),
        ),
      );
      await catalog.setMode(GameMode.pvp);

      final events = <String>[];
      final frames = FakeScanFrames(events);
      final matcher = FakeScanMatcher();
      final builder = FakeIndexBuilder();
      final recorded = <RecordedScan>[];
      final tempDir = await Directory.systemTemp.createTemp(
        'targrid_hotkey_isolation_',
      );
      final recorder = ScanFrameRecorder(
        root: '${tempDir.path}/scan-frames',
        clock: () => DateTime.utc(2026, 12, 22, 10, 0, 0),
        writerFactory: ({
          required folder,
          required token,
          required onAnswer,
        }) async => _InMemoryScanWriter(folder, token, onAnswer, recorded),
      );
      late FakeScanVision liveVision;
      late FakeScanCapture liveCapture;
      late FakeScanPlatform livePlatform;

      final coordinator = ScanCoordinator(
        settings: settings,
        catalog: catalog,
        appendLogLine: (_) {},
        runtimeDirectory: r'C:\fake\bundle',
        closeTimeout: const Duration(seconds: 5),
        waiter: immediateScanWaiter,
        indexBuilder: builder.call,
        matcher: matcher.call,
        recorder: recorder,
        templatesLoader: (_) async => InspectionTemplatesLoaded([
          _marker,
          VisionTemplate(firTemplateName, _marker.image),
        ]),
        captureFactory: () => liveCapture = FakeScanCapture(events),
        visionFactory: (_, _) => liveVision = FakeScanVision(events),
        platformFactory: () => livePlatform = FakeScanPlatform(events),
      );

      final published = CallLog<ScanReport>();
      ScanReport? lastSeen;
      coordinator.addListener(() {
        final latest = coordinator.latest;
        if (latest != null && !identical(latest, lastSeen)) {
          lastSeen = latest;
          published.add(latest);
        }
      });

      try {
        await coordinator.setLiveScan(true);
        await coordinator.settled;
        await coordinator.setRecording(true);
        expect(recorder.status.value.state, ScanRecordingState.on);

        // Run an independent owned-image submission on a separate vision port
        // to verify no offline outcome escapes into the live coordinator.
        final offlineVision = FakeScanVision(events, name: 'offline');
        await offlineVision.start();
        final offlinePending = offlineVision.submitImage(
          VisionImage(
            Uint8List.fromList([1, 2, 3, 255]),
            width: 1,
            height: 1,
            stride: 4,
            channels: 4,
          ),
          const InspectionRequest(
            kind: InspectionFrameKind.fullClient,
            clientWidth: 1,
            clientHeight: 1,
            screenshotPolicy: true,
          ),
        );
        final offlineCall = await offlineVision.imageCalls.at(0);
        offlineCall.deliver(
          const InspectionRecognised(
            kind: InspectionFrameKind.fullClient,
            scale: 1,
            bestMarkerScore: 0.9,
            evidence: [],
          ),
        );
        await offlinePending;
        expect(coordinator.latest, isNull);
        expect(recorded, isEmpty);

        // Fire fake hotkey: targeted miss, then full-client hit, with recording.
        livePlatform.trigger.emit(
          const ScanTrigger(
            TriggerEvent(
              x: 960,
              y: 540,
              qpc: 1000,
              hwnd: 1,
              pid: 2,
              tid: 3,
              source: TriggerSource.hotkey,
            ),
            0,
          ),
        );

        final targetedCapture = await liveCapture.calls.at(0);
        expect(targetedCapture.mode, CaptureMode.targeted);
        targetedCapture.succeed(
          frames.frame(
            pixels: true,
            seed: 1,
            width: 8,
            height: 4,
            stride: 32,
            clientWidth: 1920,
            clientHeight: 1080,
          ),
        );
        final targetedVision = await liveVision.calls.at(0);
        expect(targetedVision.request.kind, InspectionFrameKind.targeted);
        expect(targetedVision.request.screenshotPolicy, isFalse);
        expect(targetedVision.request.clientWidth, 1920);
        expect(targetedVision.request.clientHeight, 1080);
        targetedVision.deliver(
          const InspectionRecognised(
            kind: InspectionFrameKind.targeted,
            scale: 1,
            bestMarkerScore: 0.3,
            evidence: [],
          ),
        );
        (await matcher.calls.at(0)).complete(
          const OutcomeRejected<InspectionEvidence>(
            OutcomeRejectReason.noMarker,
            targetedBestMarkerScore: 0.3,
          ),
        );

        final fullCapture = await liveCapture.calls.at(1);
        expect(fullCapture.mode, CaptureMode.fallback);
        fullCapture.succeed(
          frames.frame(
            pixels: true,
            seed: 2,
            width: 8,
            height: 4,
            stride: 32,
            clientWidth: 1920,
            clientHeight: 1080,
          ),
        );
        final fullVision = await liveVision.calls.at(1);
        expect(fullVision.request.kind, InspectionFrameKind.fullClient);
        expect(fullVision.request.screenshotPolicy, isFalse);
        expect(fullVision.request.clientWidth, 1920);
        expect(fullVision.request.clientHeight, 1080);
        final ev = InspectionEvidence(
          markerScore: 0.94,
          markerX: 20,
          markerY: 30,
          titleRect: const TitleRegion(x: 40, y: 30, width: 120, height: 24),
          titleStatus: InspectionTitleStatus.read,
          fir: const InspectionFirReading(
            reason: InspectionFirReason.cornerUnreadable,
          ),
          text: 'Salewa First Aid Kit',
          crop: Uint8List(0),
          cropWidth: 0,
          cropHeight: 0,
          cropDownscaled: false,
          qpcMarker: 1,
          qpcTitle: 2,
          qpcPreprocess: 3,
          qpcOcr: 4,
        );
        fullVision.deliver(
          InspectionRecognised(
            kind: InspectionFrameKind.fullClient,
            scale: 1,
            bestMarkerScore: 0.94,
            evidence: [ev],
          ),
        );

        final matchCall = await matcher.calls.at(1);
        matchCall.complete(
          OutcomeAccepted<InspectionEvidence>(
            TitleAccepted(
              bestId: 'kit',
              normalisedTitle: 'salewa first aid kit',
              bestScore: 0.98,
              runnerUpId: null,
              runnerUpScore: 0,
              margin: 0.98,
              confirmedBy: null,
              mode: GameMode.pvp,
              revision: 'r1',
            ),
            ev,
          ),
        );

        final report = await published.at(0);
        expect(report.end, isA<ScanAccepted>());
        expect((report.end as ScanAccepted).itemId, 'kit');
        expect(recorded, hasLength(1));
        expect(recorded.single.acceptedId, 'kit');
        expect(recorded.single.clientWidth, 1920);
        expect(recorded.single.clientHeight, 1080);
        await offlineVision.close();
      } finally {
        await coordinator.dispose();
        recorder.stop();
        await db.close();
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });
  });
}

class _SingleItemCatalogStore implements CatalogStore {
  @override
  Future<CatalogSnapshot?> loadCatalog(GameMode mode) async => CatalogSnapshot(
    mode: mode,
    revision: 'r1',
    observedAt: DateTime.utc(2026, 12, 22),
    items: {
      'kit': CatalogItem(
        id: 'kit',
        name: 'Salewa First Aid Kit',
        normalizedName: 'salewa-first-aid-kit',
      ),
    },
    traders: const {},
    requirements: const [],
  );

  @override
  Future<CatalogSources> loadCatalogSources(GameMode mode) async => const {};

  @override
  Future<void> commitCatalog(
    CatalogSnapshot snapshot, {
    CatalogSources sources = const {},
  }) async {}
}

final class _InMemoryScanWriter implements ScanFrameWriter {
  _InMemoryScanWriter(this.folder, this.token, this._onAnswer, this._recorded);

  final String folder;
  final int token;
  final void Function(ScanFrameWriterAnswer answer) _onAnswer;
  final List<RecordedScan> _recorded;

  @override
  void write(RecordedScan scan) {
    _recorded.add(scan);
    _onAnswer(ScanFrameAck(token, scan.id));
  }

  @override
  void kill() {}
}
