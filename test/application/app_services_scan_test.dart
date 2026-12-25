import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:targrid/application/app_services.dart';
import 'package:targrid/application/scan_result.dart';
import 'package:targrid/data/database.dart';
import 'package:targrid/data/vision/inspection_evidence.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/inspection_context.dart';
import 'package:targrid/domain/settings.dart';

import '../support/m1_harness.dart';
import '../ui/support/scan_ui_support.dart';
import 'support/history_wait.dart';

void main() {
  test(
    'saved-on and saved-off both start one file reader and no capture',
    () async {
      for (final savedOn in [true, false]) {
        final tempRoot = Directory.systemTemp.createTempSync(
          'targrid-a1-${savedOn ? 'on' : 'off'}-',
        );
        addTearDown(() async {
          if (tempRoot.existsSync()) tempRoot.deleteSync(recursive: true);
        });
        final shots = Directory('${tempRoot.path}/shots')..createSync();
        final logsDir = Directory('${tempRoot.path}/logs')..createSync();
        final framesRoot = Directory('${tempRoot.path}/scan-frames/old')
          ..createSync(recursive: true);
        final sentinelJsonl = File('${framesRoot.path}/frames.jsonl')
          ..writeAsStringSync('{"id":"partial",');
        final sentinelBytes = sentinelJsonl.readAsBytesSync();

        // Pre-seed a baseline screenshot before startup.
        final baseline = File('${shots.path}/baseline.png')
          ..writeAsBytesSync(const [9, 9, 9, 9], flush: true)
          ..setLastModifiedSync(DateTime.utc(2026, 12, 23, 15, 0, 0));
        expect(baseline.existsSync(), isTrue);

        final db = BlackgridDatabase(NativeDatabase.memory());
        final seed =
            AppSettings(
                mode: GameMode.pvp,
                screenshotDirectory: shots.path,
              ).toJson()
              ..['liveScan'] = savedOn
              ..['scanHotkey'] = 'F9'
              ..['recordScanFrames'] = true;
        await db.customStatement(
          'INSERT OR REPLACE INTO preferences (id, payload) VALUES (1, ?)',
          [jsonEncode(seed)],
        );
        await db.commitCatalog(
          CatalogSnapshot(
            mode: GameMode.pvp,
            revision: 'r1',
            observedAt: DateTime.utc(2026, 12, 23, 15, 0, 0),
            items: {
              'item-b': CatalogItem(
                id: 'item-b',
                name: 'Alternative component',
                normalizedName: 'alternative-component',
              ),
            },
            traders: const {},
            requirements: const [],
          ),
        );

        var now = DateTime.utc(2026, 12, 23, 16, 0, 1);
        var elapsed = 100000;
        final ports = ScreenshotScanPorts();
        final services = AppServices(
          database: db,
          client: MockClient((_) async => http.Response('', 503)),
          clock: () => now,
          scanElapsedMicros: () => elapsed,
          scanLogDirectory: logsDir,
          scanRuntimeDirectory: r'C:\fake\bundle',
          scanTemplatesLoader: ports.loader,
          scanVisionFactory: ports.visionFactory,
          scanImageDecoder: ports.decode,
        );
        addTearDown(() async {
          await services.dispose();
        });

        await services.initialize();
        await services.initialize(); // repeated initialize is a no-op
        await services.screenshotIntake.ready;

        // No vision worker or template load at startup, even with liveScan on.
        expect(ports.events, isEmpty);
        expect(ports.visions, isEmpty);

        // Explicit Read Latest does not trigger Scanner.
        await services.screenshotIntake.readLatest();
        expect(ports.visions, isEmpty);

        // First new screenshot starts exactly one owned-image reader.
        final shot1 = File('${shots.path}/shot1.png')
          ..writeAsBytesSync(const [1, 2, 3, 4], flush: true)
          ..setLastModifiedSync(DateTime.utc(2026, 12, 23, 16, 0, 0));
        expect(shot1.existsSync(), isTrue);
        final rescan1 = services.screenshotIntake.rescan();
        elapsed = 150000;
        await ports.visionDeliver(
          0,
          scanRecognised(InspectionFrameKind.fullClient, [
            scanEvidence(text: 'Alternative component'),
          ]),
        );
        await rescan1;
        await untilRow(
          services.history,
          (row) => row.itemId == 'item-b' && row.source == ActivitySource.scan,
        );

        expect(ports.visions, hasLength(1));
        expect(ports.vision.imageCalls.length, 1);
        expect(services.selection.selectedId, 'item-b');
        expect(services.history.rows, hasLength(1));
        expect(services.scanner.latestReport?.end, isA<ScanAccepted>());

        // Second usable screenshot reuses the same single vision worker.
        now = DateTime.utc(2026, 12, 23, 16, 0, 5);
        elapsed = 200000;
        final shot2 = File('${shots.path}/shot2.png')
          ..writeAsBytesSync(const [2, 3, 4, 5], flush: true)
          ..setLastModifiedSync(DateTime.utc(2026, 12, 23, 16, 0, 4));
        expect(shot2.existsSync(), isTrue);
        final rescan2 = services.screenshotIntake.rescan();
        await ports.visionDeliver(
          1,
          scanRecognised(InspectionFrameKind.fullClient, const []),
        );
        await rescan2;
        await screenshotReportPublished(services.scanner, 2);
        expect(ports.visions, hasLength(1));
        expect(ports.vision.imageCalls.length, 2);

        // Wait for timing log to flush and verify strict v4 lines.
        await services.scanTimingLog.idle;
        final timingFile = File('${logsDir.path}/scan-timings.jsonl');
        final lines = timingFile
            .readAsLinesSync()
            .where((l) => l.trim().isNotEmpty)
            .toList();
        expect(lines, hasLength(2));
        final firstLine = jsonDecode(lines[0]) as Map<String, Object?>;
        expect(firstLine.keys.toSet(), {'v', 'utc', 'end', 'futureSave', 'ms'});
        expect(firstLine['v'], 4);
        expect(firstLine['end'], 'accepted');

        // Old scan-frames sentinel is untouched.
        expect(sentinelJsonl.readAsBytesSync(), sentinelBytes);
      }
    },
  );

  test('session change through AppServices retires the scan', () async {
    final ports = ScreenshotScanPorts();
    final h = M1Harness(scanPorts: ports);
    addTearDown(h.dispose);
    await h.initialize();
    final shots = h.createTempDirectory('blackgrid-app-shots-');
    final logs = h.createTempDirectory('blackgrid-app-session-');

    await publishScreenshotScan(
      h.services,
      ports,
      shots,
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
    final ports = ScreenshotScanPorts();
    final first = M1Harness(scanPorts: ports);
    addTearDown(first.dispose);
    await first.initialize();
    final shots = first.createTempDirectory('blackgrid-app-latest-');
    await publishScreenshotScan(
      first.services,
      ports,
      shots,
      text: 'Alternative component',
    );
    await untilRow(
      first.services.history,
      (row) => row.itemId == 'item-b' && row.source == ActivitySource.scan,
    );
    expect(first.services.scans.hasAcceptedScan, isTrue);

    // A restart over the same database holds the scan row but no latest scan.
    final second = M1Harness(
      database: first.db,
      scanPorts: ScreenshotScanPorts(),
    );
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
}
