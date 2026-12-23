import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:targrid/application/app_services.dart';
import 'package:targrid/application/scan_coordinator.dart';
import 'package:targrid/application/scan_result.dart';
import 'package:targrid/data/capture/capture_snapshot.dart';
import 'package:targrid/data/capture/input_trigger_source.dart';
import 'package:targrid/data/database.dart';
import 'package:targrid/data/vision/inspection_evidence.dart';
import 'package:targrid/data/vision/inspection_geometry.dart';
import 'package:targrid/data/vision/marker_template.dart';
import 'package:targrid/data/vision/vision_image.dart';
import 'package:targrid/data/vision/vision_job.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/inspection_context.dart';
import 'package:targrid/domain/settings.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:targrid/application/screenshot_intake.dart';

import '../support/m1_harness.dart';
import '../ui/support/scan_ui_support.dart';
import 'support/fake_scan_ports.dart';
import 'support/history_wait.dart';

final _marker = VisionTemplate(
  'inspectionMarker',
  VisionImage(Uint8List(1), width: 1, height: 1, stride: 1, channels: 1),
);

/// An [AppServices] over an in-memory database whose scan factories only
/// record what they were asked to build.
class _Rig {
  _Rig({this.liveScanSaved = false}) {
    database = BlackgridDatabase(NativeDatabase.memory());
    logs = Directory.systemTemp.createTempSync('blackgrid-app-scan-');
    services = AppServices(
      database: database,
      client: MockClient((_) async => http.Response('', 503)),
      scanLogDirectory: logs,
      scanRuntimeDirectory: runtimeDirectory,
      scanTemplatesLoader: (directory) async {
        events.add('template');
        return InspectionTemplatesLoaded([
          _marker,
          VisionTemplate(firTemplateName, _marker.image),
        ]);
      },
      scanCaptureFactory: () {
        events.add('capture.create');
        return FakeScanCapture(events);
      },
      scanVisionFactory: (marker, directory) {
        events.add('vision.create');
        visionDirectories.add(directory);
        return FakeScanVision(events);
      },
      scanPlatformFactory: () {
        events.add('platform.open');
        return FakeScanPlatform(events);
      },
    );
  }

  static const runtimeDirectory = r'C:\fake\bundle';

  late final BlackgridDatabase database;
  late final Directory logs;
  late final AppServices services;
  final bool liveScanSaved;
  final ScanEventLog events = [];
  final List<String> visionDirectories = [];

  Future<void> start() async {
    if (liveScanSaved) {
      await services.settings.save(
        (current) => current.copyWith(liveScan: true),
      );
    }
    await services.initialize();
    await services.scanner.settled;
  }

  Future<void> dispose() async {
    await services.dispose();
    await logs.delete(recursive: true);
  }
}

void main() {
  test(
    'launch with live scan off starts no worker, hook or vision runtime',
    () async {
      final rig = _Rig();
      addTearDown(rig.dispose);
      await rig.start();
      expect(rig.events, isEmpty);
      expect(rig.visionDirectories, isEmpty);
      expect(rig.services.scanner.status.state, LiveScanState.off);
      expect(rig.events.where((e) => e.startsWith('hotkey.')), isEmpty);
      expect(rig.services.scanner.hotkeyState, const ScanHotkeyInactive());
    },
  );

  test(
    'launch with live scan saved on starts exactly one vision service',
    () async {
      final rig = _Rig(liveScanSaved: true);
      addTearDown(rig.dispose);
      await rig.start();
      expect(rig.events.where((e) => e == 'vision.create'), hasLength(1));
      expect(rig.events.where((e) => e == 'platform.open'), hasLength(1));
      expect(rig.services.scanner.status.state, LiveScanState.ready);
      // Re-initialising (for example after an import) starts nothing more.
      await rig.services.initialize();
      await rig.services.scanner.settled;
      expect(rig.events.where((e) => e == 'vision.create'), hasLength(1));
    },
  );

  test(
    'live scan on opens the runtime only through the vision service opener',
    () async {
      final rig = _Rig(liveScanSaved: true);
      addTearDown(rig.dispose);
      await rig.start();
      // The vision factory is the one entry that would load the runtime, and
      // it receives the bundle runtime directory.
      expect(rig.visionDirectories, [_Rig.runtimeDirectory]);
      expect(rig.services.scanner.runtimeDirectory, _Rig.runtimeDirectory);
    },
  );

  test('accepted scan through AppServices selects and records once', () async {
    final ports = ScanFakePorts();
    final h = M1Harness(scanPorts: ports);
    addTearDown(h.dispose);
    await h.initialize();

    final report = await publishTargetedScan(
      h.services.scanner,
      ports,
      text: 'Alternative component',
    );
    expect((report.end as ScanAccepted).itemId, 'item-b');
    await untilRow(
      h.services.history,
      (row) => row.itemId == 'item-b' && row.source == ActivitySource.scan,
    );

    final selection = h.services.selection;
    expect(selection.selectedId, 'item-b');
    expect(selection.scan?.reportId, report.id);
    expect(h.services.history.rows, hasLength(1));
    final recorded = h.services.history.rows.single;

    // A phase change notifies the scanner without a new accepted scan.
    await h.services.scanner.setLiveScan(false);
    await h.services.scanner.settled;

    expect(selection.scan?.reportId, report.id);
    expect(h.services.history.rows.single.observedAt, recorded.observedAt);
    expect(h.services.history.rows, hasLength(1));
  });

  test('session change through AppServices retires the scan', () async {
    final ports = ScanFakePorts();
    final h = M1Harness(scanPorts: ports);
    addTearDown(h.dispose);
    await h.initialize();
    final logs = Directory.systemTemp.createTempSync('blackgrid-app-session-');
    addTearDown(() => logs.delete(recursive: true));

    await publishTargetedScan(
      h.services.scanner,
      ports,
      text: 'Alternative component',
    );
    await untilRow(
      h.services.history,
      (row) => row.itemId == 'item-b' && row.source == ActivitySource.scan,
    );
    final selection = h.services.selection;
    selection.setFir(FirState.yes);
    expect(h.services.scans.hasAcceptedScan, isTrue);
    final session = h.services.mapSession.state.sessionEpoch;

    // A new game-log directory is a new session in the same mode.
    await h.services.settings.setMapInputs(gameLogDirectory: logs.path);

    expect(h.services.mapSession.state.sessionEpoch, greaterThan(session));
    expect(h.services.catalog.mode, GameMode.pvp);
    expect(selection.scan, isNull);
    expect(selection.scanRetired, isTrue);
    expect(selection.fir, FirState.unknown);
    expect(h.services.history.rows, hasLength(1));
    expect(h.services.scans.hasAcceptedScan, isFalse);
    expect(h.services.scans.latest, isNull);
  });

  test('latest scan starts empty with scan history present', () async {
    final ports = ScanFakePorts();
    final first = M1Harness(scanPorts: ports);
    addTearDown(first.dispose);
    await first.initialize();
    await publishTargetedScan(
      first.services.scanner,
      ports,
      text: 'Alternative component',
    );
    await untilRow(
      first.services.history,
      (row) => row.itemId == 'item-b' && row.source == ActivitySource.scan,
    );
    expect(first.services.scans.hasAcceptedScan, isTrue);

    // A restart over the same database holds the scan row but no latest scan.
    final second = M1Harness(database: first.db, scanPorts: ScanFakePorts());
    addTearDown(second.dispose);
    await second.initialize();

    expect(
      second.services.history.rows.any(
        (row) => row.itemId == 'item-b' && row.source == ActivitySource.scan,
      ),
      isTrue,
    );
    expect(second.services.scans.latest, isNull);
    expect(second.services.scans.hasAcceptedScan, isFalse);
  });

  test('only live triggers select items', () async {
    final tempRoot = Directory.systemTemp.createTempSync('targrid-r4-live-');
    addTearDown(() => tempRoot.deleteSync(recursive: true));
    final shots = Directory('${tempRoot.path}${Platform.pathSeparator}shots')
      ..createSync();

    final ports = ScanFakePorts();
    final h = M1Harness(scanPorts: ports);
    addTearDown(h.dispose);
    await h.initialize();
    await h.services.settings.save(
      (current) =>
          current.copyWith(liveScan: true, screenshotDirectory: shots.path),
    );
    await h.services.screenshotIntake.ready;
    await h.services.scanner.setLiveScan(true);
    await h.services.scanner.settled;

    // Subscribe before writing the screenshot so we prove an arrival occurred.
    var arrivalCount = 0;
    final sub = h.services.screenshotIntake.events.listen((event) {
      if (event is ScreenshotIntakeArrival) arrivalCount++;
    });
    addTearDown(sub.cancel);

    // Write a valid PNG with an already-stable timestamp and reconcile.
    const shotName =
        '2026-12-23[10-00]_0.0,0.0,0.0_0.0,0.0,0.0,1.0_0.0 (0).png';
    final png = img.Image(width: 4, height: 4);
    final shot = File('${shots.path}${Platform.pathSeparator}$shotName')
      ..writeAsBytesSync(img.encodePng(png), flush: true)
      ..setLastModifiedSync(
        DateTime.now().subtract(const Duration(seconds: 5)),
      );
    expect(shot.existsSync(), isTrue);
    await h.services.screenshotIntake.rescan();

    expect(arrivalCount, 1);
    final batch = h.services.screenshotIntake.beginCleanupBatch([shotName]);
    expect(batch.submit, [shotName]);
    batch.release();
    expect(h.services.selection.selectedId, isNull);
    expect(h.services.history.rows, isEmpty);
    expect(ports.vision.calls.length, 0);

    // Now drive a live trigger.
    final report = await publishTargetedScan(
      h.services.scanner,
      ports,
      text: 'Alternative component',
    );
    expect((report.end as ScanAccepted).itemId, 'item-b');
    await untilRow(
      h.services.history,
      (row) => row.itemId == 'item-b' && row.source == ActivitySource.scan,
    );

    expect(h.services.selection.selectedId, 'item-b');
    expect(h.services.history.rows, hasLength(1));
  });

  test('new scans leave previous sessions and v3 lines alone', () async {
    final tempRoot = Directory.systemTemp.createTempSync('targrid-r4-restart-');
    addTearDown(() => tempRoot.deleteSync(recursive: true));
    final logsDir = Directory('${tempRoot.path}${Platform.pathSeparator}logs')
      ..createSync();
    final framesRoot = Directory(
      '${tempRoot.path}${Platform.pathSeparator}scan-frames',
    );
    final oldSession = Directory(
      '${framesRoot.path}${Platform.pathSeparator}old',
    )..createSync(recursive: true);
    final oldJsonl = File(
      '${oldSession.path}${Platform.pathSeparator}frames.jsonl',
    )..writeAsStringSync('{"id":"partial","incomplete":');
    final oldImage = File(
      '${oldSession.path}${Platform.pathSeparator}frame.png',
    )..writeAsBytesSync(<int>[5, 6, 7, 8]);
    final oldJsonlBytes = oldJsonl.readAsBytesSync();
    final oldImageBytes = oldImage.readAsBytesSync();

    List<String> childNames(Directory dir) =>
        dir
            .listSync()
            .map((e) => e.uri.pathSegments.where((s) => s.isNotEmpty).last)
            .toList()
          ..sort();

    const priorV3Line =
        '{"v":3,"utc":"2026-12-20T10:00:00.000Z","trigger":"mouse","recording":true,"end":"accepted","item":"item-a","pass":"targeted","droppedTriggers":0,"supersededTriggers":0,"ms":{"trigger":0}}';
    final timingFile = File(
      '${logsDir.path}${Platform.pathSeparator}scan-timings.jsonl',
    )..writeAsStringSync('$priorV3Line\n');

    Future<void> runFallbackScan(Directory targetLogs) async {
      final db = BlackgridDatabase(NativeDatabase.memory());
      await db.saveSettings(
        AppSettings(
          mode: GameMode.pvp,
          liveScan: true,
          scanHotkey: ScanHotkey.f9,
        ),
      );
      await db.commitCatalog(
        CatalogSnapshot(
          mode: GameMode.pvp,
          revision: 'r1',
          observedAt: DateTime.utc(2026, 12, 20),
          items: {
            'item-a': CatalogItem(
              id: 'item-a',
              name: 'Synthetic component',
              normalizedName: 'synthetic-component',
            ),
          },
          traders: const {},
          requirements: const [],
        ),
      );
      final ports = ScanFakePorts();
      final services = AppServices(
        database: db,
        client: MockClient((_) async => http.Response('', 503)),
        scanLogDirectory: targetLogs,
        scanRuntimeDirectory: _Rig.runtimeDirectory,
        scanTemplatesLoader: ports.markerLoader,
        scanCaptureFactory: ports.captureFactory,
        scanVisionFactory: ports.visionFactory,
        scanPlatformFactory: ports.platformFactory,
        scanSettleDelay: Duration.zero,
        scanFallbackDelay: Duration.zero,
      );
      try {
        await services.initialize();
        await services.scanner.settled;
        final published = Completer<void>();
        void onScan() {
          if (services.scanner.latest != null && !published.isCompleted) {
            published.complete();
          }
        }

        services.scanner.addListener(onScan);

        ports.platform!.trigger.emit(
          const ScanTrigger(
            TriggerEvent(
              x: 10,
              y: 20,
              qpc: 1000,
              hwnd: 1,
              pid: 2,
              tid: 3,
              source: TriggerSource.hotkey,
            ),
            0,
          ),
        );
        (await ports.capture.calls.at(0)).succeed(ports.frames.frame());
        (await ports.vision.calls.at(0)).deliver(
          const InspectionRecognised(
            kind: InspectionFrameKind.targeted,
            scale: 1,
            bestMarkerScore: 0.2,
            evidence: [],
          ),
        );
        (await ports.capture.calls.at(1)).succeed(ports.frames.frame());
        (await ports.vision.calls.at(1)).deliver(
          InspectionRecognised(
            kind: InspectionFrameKind.fullClient,
            scale: 1,
            bestMarkerScore: 0.9,
            evidence: [
              InspectionEvidence(
                fir: const InspectionFirReading(
                  reason: InspectionFirReason.cornerUnreadable,
                ),
                markerScore: 0.9,
                markerX: 1,
                markerY: 2,
                titleRect: const TitleRegion(x: 1, y: 2, width: 10, height: 4),
                titleStatus: InspectionTitleStatus.read,
                text: 'Unknown',
                crop: Uint8List(0),
                cropWidth: 0,
                cropHeight: 0,
                cropDownscaled: false,
                qpcMarker: 1001,
                qpcTitle: 1002,
                qpcPreprocess: 1003,
                qpcOcr: 1004,
              ),
            ],
          ),
        );
        await published.future;
        services.scanner.removeListener(onScan);
      } finally {
        await services.dispose();
        await db.close();
      }
    }

    expect(childNames(tempRoot), ['logs', 'scan-frames']);
    await runFallbackScan(logsDir);

    final lines = timingFile
        .readAsLinesSync()
        .where((line) => line.trim().isNotEmpty)
        .toList();
    expect(lines, hasLength(2));
    expect(lines[0], priorV3Line);
    final appended = jsonDecode(lines[1]) as Map<String, Object?>;
    expect(appended['v'], 3);
    expect(appended['recording'], false);
    expect(childNames(tempRoot), ['logs', 'scan-frames']);
    expect(childNames(framesRoot), ['old']);
    expect(oldJsonl.readAsBytesSync(), oldJsonlBytes);
    expect(oldImage.readAsBytesSync(), oldImageBytes);

    // Without a seeded scan-frames folder, scanning creates none.
    final freshRoot = Directory.systemTemp.createTempSync('targrid-r4-fresh-');
    addTearDown(() => freshRoot.deleteSync(recursive: true));
    final freshLogs = Directory(
      '${freshRoot.path}${Platform.pathSeparator}logs',
    )..createSync();
    expect(childNames(freshRoot), ['logs']);
    await runFallbackScan(freshLogs);
    expect(childNames(freshRoot), ['logs']);
  });
}
