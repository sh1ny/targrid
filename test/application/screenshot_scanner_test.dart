@Timeout(Duration(minutes: 2))
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:targrid/application/recognition_matcher.dart';
import 'package:targrid/application/scan_epoch.dart';
import 'package:targrid/application/scan_result.dart';
import 'package:targrid/application/screenshot_intake.dart';
import 'package:targrid/application/screenshot_report.dart';
import 'package:targrid/application/screenshot_scanner.dart';
import 'package:targrid/application/settings_controller.dart';
import 'package:targrid/data/scan_timing_log.dart';
import 'package:targrid/data/screenshot_directory_watcher.dart';
import 'package:targrid/data/vision/inspection_evidence.dart';
import 'package:targrid/data/vision/inspection_geometry.dart';
import 'package:targrid/data/vision/inspection_recognition.dart';
import 'package:targrid/data/vision/marker_template.dart';
import 'package:targrid/data/vision/scan_image.dart';
import 'package:targrid/data/vision/vision_image.dart';
import 'package:targrid/data/vision/vision_job.dart';
import 'package:targrid/data/vision/vision_service.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/settings.dart';
import 'package:targrid/domain/title_matching.dart';

import '../data/vision/support/holdable_vision_native.dart';
import 'support/fake_scan_ports.dart';
import 'support/screenshot_report_driver.dart';

/// Top-level job that echoes the first pixel's BGR channels in evidence text
/// so the test proves pixel order crossed into the worker isolate without
/// touching capture frames.
final class _PixelEchoJob
    implements VisionJob<InspectionRequest, InspectionRecognition> {
  const _PixelEchoJob();

  @override
  InspectionRecognition run(
    VisionJobContext context,
    VisionJobInput input,
    InspectionRequest params,
  ) => input.withImage((image) {
    final b = image.bytes[0];
    final g = image.bytes[1];
    final r = image.bytes[2];
    return InspectionRecognised(
      kind: params.kind,
      scale: 1,
      bestMarkerScore: 0.95,
      evidence: [
        InspectionEvidence(
          markerScore: 0.95,
          markerX: 0,
          markerY: 0,
          titleRect: const TitleRegion(x: 0, y: 0, width: 1, height: 1),
          titleStatus: InspectionTitleStatus.read,
          fir: const InspectionFirReading(
            reason: InspectionFirReason.cornerUnreadable,
          ),
          text:
              '$b,$g,$r:${image.width}x${image.height}:${params.screenshotPolicy}',
          crop: Uint8List(0),
          cropWidth: 0,
          cropHeight: 0,
          cropDownscaled: false,
          qpcMarker: 1,
          qpcTitle: 2,
          qpcPreprocess: 3,
          qpcOcr: 4,
        ),
      ],
    );
  });
}

VisionJob<InspectionRequest, InspectionRecognition> _pixelEchoJobFactory() =>
    const _PixelEchoJob();

class _FakeSettings extends ChangeNotifier implements SettingsController {
  _FakeSettings(this._screenshotDirectory);

  final String _screenshotDirectory;

  @override
  AppSettings get settings =>
      AppSettings(screenshotDirectory: _screenshotDirectory);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MemoryTimingSink implements ScanTimingFileSink {
  final List<String> lines = <String>[];

  @override
  Future<int> length() async => 0;

  @override
  Future<void> append(List<int> bytes) async {
    lines.add(utf8.decode(bytes));
  }

  @override
  Future<void> rotate() async {}
}

CatalogSnapshot _snapshot(
  String revision,
  Map<String, String> items, {
  GameMode mode = GameMode.pvp,
}) => CatalogSnapshot(
  mode: mode,
  revision: revision,
  observedAt: DateTime.utc(2026, 12, 24),
  items: {
    for (final MapEntry(:key, :value) in items.entries)
      key: CatalogItem(
        id: key,
        name: value,
        shortName: value,
        normalizedName: value.toLowerCase(),
      ),
  },
  traders: const {},
  requirements: const [],
);

Future<void> _dropFile(
  Directory stage,
  Directory folder,
  String name,
  List<int> bytes,
  DateTime modified,
) async {
  final tmp = File('${stage.path}${Platform.pathSeparator}.st_$name');
  await tmp.writeAsBytes(bytes, flush: true);
  await tmp.setLastModified(modified);
  tmp.renameSync('${folder.path}${Platform.pathSeparator}$name');
}

void main() {
  group('ScreenshotScanner', () {
    late Directory tempRoot;
    late Directory stageDir;

    setUp(() async {
      tempRoot = await Directory.systemTemp.createTemp('targrid_scanner_');
      stageDir = await Directory(
        '${tempRoot.path}${Platform.pathSeparator}stage',
      ).create();
    });

    tearDown(() async {
      if (await tempRoot.exists()) {
        await tempRoot.delete(recursive: true);
      }
    });

    test(
      'matching takes one current index and keeps missing-index evidence',
      () async {
        final folder = await Directory(
          '${tempRoot.path}${Platform.pathSeparator}r1',
        ).create();
        final settings = _FakeSettings(folder.path);
        final clock = ControlledScanClock(
          utc: DateTime.utc(2026, 12, 24, 11, 0, 0),
          elapsedMicros: 1000,
          epoch: const ScanEpoch(1, 1),
        );
        final watcher = ScreenshotDirectoryWatcher(
          stabilityDelay: Duration.zero,
          pollInterval: const Duration(hours: 1),
          clock: clock.readUtc,
        );
        final intake = ScreenshotIntake(
          settings: settings,
          watcher: watcher,
          clock: clock.readUtc,
        );

        CatalogSnapshot? currentSnapshot = _snapshot('rev-old', {
          'item-old': 'Alpha Medkit',
        });
        GameMode? overrideMode;
        final vision = FakeScanVision(<String>[], name: 'r1');
        final reports = <ScreenshotReport>[];
        Completer<void>? reportArrived;
        Future<void> waitForReports(int count) async {
          while (reports.length < count) {
            reportArrived = Completer<void>();
            await reportArrived!.future;
          }
        }

        var indexBuilds = 0;
        var matchCalls = 0;
        var failNextBuild = false;
        Completer<void>? buildEntered;
        Completer<void>? buildGate;
        var throwMatcher = false;

        final scanner = ScreenshotScanner(
          intake: intake,
          runContext: clock.runContext,
          readCatalogSnapshot: () => currentSnapshot,
          readGameMode: () =>
              overrideMode ?? currentSnapshot?.mode ?? GameMode.pvp,
          templateLoader: () async => const InspectionTemplatesLoaded([]),
          visionFactory: (_) => vision,
          decode: (bytes) async =>
              ScanImageDecoded(tinyVisionImage(bytes.first)),
          indexBuilder: (snap) async {
            indexBuilds++;
            final entered = buildEntered;
            if (entered != null && !entered.isCompleted) entered.complete();
            final gate = buildGate;
            if (gate != null) {
              await gate.future;
            }
            if (failNextBuild) {
              throw StateError('index build boom');
            }
            return TitleMatchIndex.build(snap);
          },
          match: (idx, {targeted, fullClient, required mode}) async {
            matchCalls++;
            if (throwMatcher) {
              throw StateError('matcher boom');
            }
            return matchScreenshotRecognitionOffUi(
              idx,
              targeted: targeted,
              fullClient: fullClient,
              mode: mode,
            );
          },
          onReport: (r) {
            reports.add(r);
            final waiter = reportArrived;
            if (waiter != null && !waiter.isCompleted) waiter.complete();
            return r.end is ScanAccepted;
          },
        );
        scanner.start();
        await intake.initialize();

        final crop = Uint8List.fromList([7, 8, 9, 10]);

        // 1. Hold vision reply while snapshot replaces rev-old -> rev-new.
        // Matching entry must use rev-new, never rev-old.
        await _dropFile(stageDir, folder, 's1.png', [
          1,
        ], clock.utc.subtract(const Duration(milliseconds: 20)));
        final scan1 = intake.rescan();
        final c1 = await vision.imageCalls.at(0);
        final revNew = _snapshot('rev-new', {'item-new': 'Alpha Medkit'});
        currentSnapshot = revNew;
        buildEntered = Completer<void>();
        buildGate = Completer<void>();
        c1.deliver(
          syntheticRecognised(
            evidence: [syntheticEvidence(text: 'Alpha Medkit', crop: crop)],
          ),
        );
        await buildEntered.future;
        await pumpEventQueue();
        expect(matchCalls, 0, reason: 'matching waits for index build');
        // Replace snapshot and mode while rev-new's index build is blocked;
        // s1 must still finish with rev-new and the entry mode (never mix).
        final revThird = _snapshot('rev-third', {
          'item-3': 'Beta Medkit',
        }, mode: GameMode.pve);
        currentSnapshot = revThird;
        overrideMode = GameMode.pve;
        buildGate.complete();
        buildGate = null;
        buildEntered = null;
        await scan1;
        await waitForReports(1);

        expect(reports, hasLength(1));
        expect(reports[0].catalogMode, GameMode.pvp);
        expect(reports[0].catalogRevision, 'rev-new');
        expect(reports[0].end, isA<ScanAccepted>());
        expect((reports[0].end as ScanAccepted).itemId, 'item-new');
        expect(indexBuilds, 1);
        expect(matchCalls, 1);

        // 2. Index build fails on rev-third: report is catalogUnavailable and
        // retains single-entry OCR/crop evidence with no accepted ID. Reusing
        // the same failed snapshot does not retry the build.
        overrideMode = null;
        failNextBuild = true;
        await _dropFile(stageDir, folder, 's2.png', [
          2,
        ], clock.utc.subtract(const Duration(milliseconds: 10)));
        final scan2 = intake.rescan();
        final c2 = await vision.imageCalls.at(1);
        c2.deliver(
          syntheticRecognised(
            evidence: [syntheticEvidence(text: 'Beta Medkit', crop: crop)],
          ),
        );
        await scan2;
        await waitForReports(2);

        expect(reports, hasLength(2));
        expect(reports[1].end, isA<ScanRejected>());
        final r2End = reports[1].end as ScanRejected;
        expect(r2End.reason, ScanRejectReason.catalogUnavailable);
        expect(r2End.outcome, isNull);
        expect(r2End.displayEvidence, isNotNull);
        expect(r2End.displayEvidence!.text, 'Beta Medkit');
        expect(r2End.displayEvidence!.crop, orderedEquals(crop));
        expect(indexBuilds, 2);

        await _dropFile(stageDir, folder, 's2b.png', [
          22,
        ], clock.utc.subtract(const Duration(milliseconds: 8)));
        final scan2b = intake.rescan();
        final c2b = await vision.imageCalls.at(2);
        c2b.deliver(
          syntheticRecognised(
            evidence: [syntheticEvidence(text: 'Beta Medkit', crop: crop)],
          ),
        );
        await scan2b;
        await waitForReports(3);

        expect(reports, hasLength(3));
        expect(
          (reports[2].end as ScanRejected).reason,
          ScanRejectReason.catalogUnavailable,
        );
        expect(indexBuilds, 2, reason: 'no retry without a snapshot change');

        // 3. No catalog snapshot at all: also catalogUnavailable with evidence.
        currentSnapshot = null;
        await _dropFile(stageDir, folder, 's3.png', [
          3,
        ], clock.utc.subtract(const Duration(milliseconds: 5)));
        final scan3 = intake.rescan();
        final c3 = await vision.imageCalls.at(3);
        c3.deliver(
          syntheticRecognised(
            evidence: [syntheticEvidence(text: 'Gamma Medkit', crop: crop)],
          ),
        );
        await scan3;
        await waitForReports(4);

        expect(reports, hasLength(4));
        final r3End = reports[3].end as ScanRejected;
        expect(r3End.reason, ScanRejectReason.catalogUnavailable);
        expect(r3End.displayEvidence?.text, 'Gamma Medkit');

        // 4. Replacement snapshot succeeds with its new provenance, and a
        // subsequent matcher throw yields matcherFailed (distinct from
        // catalogUnavailable).
        failNextBuild = false;
        currentSnapshot = _snapshot('rev-fourth', {
          'item-4': 'Delta Medkit',
        }, mode: GameMode.pve);
        await _dropFile(stageDir, folder, 's4a.png', [
          41,
        ], clock.utc.subtract(const Duration(milliseconds: 2)));
        final scan4a = intake.rescan();
        final c4a = await vision.imageCalls.at(4);
        c4a.deliver(
          syntheticRecognised(
            evidence: [syntheticEvidence(text: 'Delta Medkit', crop: crop)],
          ),
        );
        await scan4a;
        await waitForReports(5);

        expect(reports, hasLength(5));
        expect(reports[4].end, isA<ScanAccepted>());
        expect((reports[4].end as ScanAccepted).itemId, 'item-4');
        expect(reports[4].catalogMode, GameMode.pve);
        expect(reports[4].catalogRevision, 'rev-fourth');
        expect(indexBuilds, 3);

        throwMatcher = true;
        await _dropFile(stageDir, folder, 's4.png', [4], clock.utc);
        final scan4 = intake.rescan();
        final c4 = await vision.imageCalls.at(5);
        c4.deliver(
          syntheticRecognised(
            evidence: [syntheticEvidence(text: 'Delta Medkit', crop: crop)],
          ),
        );
        await scan4;
        await waitForReports(6);

        expect(reports, hasLength(6));
        final r4End = reports[5].end as ScanRejected;
        expect(r4End.reason, ScanRejectReason.matcherFailed);
        expect(r4End.outcome?.evidence?.text, 'Delta Medkit');

        // 5. Captured readGameMode differing from snapshot.mode rejects with
        // catalogModeMismatch while preserving the index's mode as provenance.
        throwMatcher = false;
        overrideMode = GameMode.pvp;
        await _dropFile(stageDir, folder, 's5.png', [
          5,
        ], clock.utc.add(const Duration(seconds: 1)));
        final scan5 = intake.rescan();
        final c5 = await vision.imageCalls.at(6);
        c5.deliver(
          syntheticRecognised(
            evidence: [syntheticEvidence(text: 'Delta Medkit', crop: crop)],
          ),
        );
        await scan5;
        await waitForReports(7);

        expect(reports, hasLength(7));
        expect(reports[6].catalogMode, GameMode.pve);
        final r5End = reports[6].end as ScanRejected;
        expect(r5End.reason, ScanRejectReason.catalogModeMismatch);

        await scanner.close();
        await intake.close();
      },
    );

    test('serial startup loss and close settle once without replay', () async {
      // 1. Decode failure first never starts templates or vision; then healthy
      // A starts vision once, logs strict v4 lines, and worker exit makes
      // subsequent files unavailable without respawning.
      {
        final folder = await Directory(
          '${tempRoot.path}${Platform.pathSeparator}a3_flow',
        ).create();
        final settings = _FakeSettings(folder.path);
        final clock = ControlledScanClock(
          utc: DateTime.utc(2026, 12, 24, 12, 0, 0),
          elapsedMicros: 5000,
          epoch: const ScanEpoch(2, 3),
        );
        final watcher = ScreenshotDirectoryWatcher(
          stabilityDelay: Duration.zero,
          pollInterval: const Duration(hours: 1),
          clock: clock.readUtc,
        );
        final intake = ScreenshotIntake(
          settings: settings,
          watcher: watcher,
          clock: clock.readUtc,
        );

        final timingSink = _MemoryTimingSink();
        final timingLog = ScanTimingLog(tempRoot, sink: timingSink);
        final snap = _snapshot('rev-a3', {'kit': 'Field Medkit'});
        var templateLoads = 0;
        var visionCreations = 0;
        final visionReady = Completer<FakeScanVision>();
        var publishedCount = 0;
        Completer<void>? nextPublish;
        Future<void> waitPublished(int target) async {
          while (publishedCount < target) {
            nextPublish = Completer<void>();
            await nextPublish!.future;
          }
        }

        final scanner = ScreenshotScanner(
          intake: intake,
          runContext: clock.runContext,
          readCatalogSnapshot: () => snap,
          readGameMode: () => GameMode.pvp,
          timingLog: timingLog,
          templateLoader: () async {
            templateLoads++;
            return const InspectionTemplatesLoaded([]);
          },
          visionFactory: (_) {
            visionCreations++;
            final created = FakeScanVision(<String>[], name: 'a3');
            if (!visionReady.isCompleted) visionReady.complete(created);
            return created;
          },
          decode: (bytes) async => bytes.first == 0
              ? const ScanImageDecodeFailed('corrupt')
              : ScanImageDecoded(tinyVisionImage(bytes.first)),
          onReport: (r) {
            publishedCount++;
            final w = nextPublish;
            if (w != null && !w.isCompleted) w.complete();
            return r.end is ScanAccepted;
          },
          resolveItemName: (id) => snap.items[id]?.name,
        );
        scanner.start();
        await intake.initialize();

        // Decode failure does not start templates or vision.
        await _dropFile(stageDir, folder, '00_bad.png', [
          0,
        ], clock.utc.subtract(const Duration(milliseconds: 50)));
        await intake.rescan();
        await waitPublished(1);
        expect(templateLoads, 0);
        expect(visionCreations, 0);
        expect(scanner.latestReport?.end, isA<ScanFailed>());
        expect(
          (scanner.latestReport!.end as ScanFailed).failure.code,
          ScanFailureCode.imageDecodeFailed,
        );

        // Healthy A starts vision once.
        await _dropFile(stageDir, folder, '01_a.png', [
          1,
        ], clock.utc.subtract(const Duration(milliseconds: 40)));
        final sA = intake.rescan();
        final vision = await visionReady.future;
        final cA = await vision.imageCalls.at(0);
        cA.deliver(
          syntheticRecognised(
            evidence: [syntheticEvidence(text: 'Field Medkit')],
          ),
        );
        await sA;
        await waitPublished(2);
        expect(templateLoads, 1);
        expect(visionCreations, 1);
        expect(scanner.lastAcceptedReport?.end, isA<ScanAccepted>());

        // Worker exits -> next file reports visionUnavailable without respawn.
        vision.crash(
          const ScanFailure(ScanFailureCode.visionUnavailable, 'worker exited'),
        );
        await _dropFile(stageDir, folder, '02_b.png', [
          2,
        ], clock.utc.subtract(const Duration(milliseconds: 30)));
        await intake.rescan();
        await waitPublished(3);
        expect(templateLoads, 1);
        expect(visionCreations, 1);
        expect(scanner.latestReport?.end, isA<ScanFailed>());
        expect(
          (scanner.latestReport!.end as ScanFailed).failure.code,
          ScanFailureCode.visionUnavailable,
        );

        await scanner.close();
        await timingLog.close();
        await intake.close();

        // Exactly 3 strict v4 lines logged.
        expect(timingSink.lines, hasLength(3));
        for (final line in timingSink.lines) {
          final map = jsonDecode(line) as Map<String, Object?>;
          expect(map.keys.toSet(), {'v', 'utc', 'end', 'futureSave', 'ms'});
          expect(map['v'], 4);
        }
      }

      // 2. Template failure preserves specific code and never retries.
      {
        final folder = await Directory(
          '${tempRoot.path}${Platform.pathSeparator}a3_tpl',
        ).create();
        final settings = _FakeSettings(folder.path);
        final clock = ControlledScanClock(
          utc: DateTime.utc(2026, 12, 24, 12, 10, 0),
          elapsedMicros: 1000,
        );
        final watcher = ScreenshotDirectoryWatcher(
          stabilityDelay: Duration.zero,
          pollInterval: const Duration(hours: 1),
          clock: clock.readUtc,
        );
        final intake = ScreenshotIntake(
          settings: settings,
          watcher: watcher,
          clock: clock.readUtc,
        );
        var templateLoads = 0;
        var tplReports = 0;
        Completer<void>? tplWait;
        Future<void> waitTpl(int target) async {
          while (tplReports < target) {
            tplWait = Completer<void>();
            await tplWait!.future;
          }
        }

        final scanner = ScreenshotScanner(
          intake: intake,
          runContext: clock.runContext,
          readCatalogSnapshot: () => null,
          readGameMode: () => GameMode.pvp,
          templateLoader: () async {
            templateLoads++;
            return const InspectionTemplatesInvalid('marker', 'bad hash');
          },
          decode: (bytes) async =>
              ScanImageDecoded(tinyVisionImage(bytes.first)),
          onReport: (_) {
            tplReports++;
            final w = tplWait;
            if (w != null && !w.isCompleted) w.complete();
            return false;
          },
        );
        scanner.start();
        await intake.initialize();

        await _dropFile(stageDir, folder, 't1.png', [1], clock.utc);
        await intake.rescan();
        await waitTpl(1);
        expect(
          (scanner.latestReport?.end as ScanFailed).failure.code,
          ScanFailureCode.markerTemplateInvalid,
        );
        await _dropFile(stageDir, folder, 't2.png', [
          2,
        ], clock.utc.add(const Duration(seconds: 1)));
        await intake.rescan();
        await waitTpl(2);
        expect(templateLoads, 1);

        await scanner.close();
        await intake.close();
      }

      // 3. Close during template load publishes no late result and releases hold.
      {
        final folder = await Directory(
          '${tempRoot.path}${Platform.pathSeparator}a3_close',
        ).create();
        final settings = _FakeSettings(folder.path);
        final clock = ControlledScanClock(
          utc: DateTime.utc(2026, 12, 24, 12, 20, 0),
          elapsedMicros: 1000,
        );
        final watcher = ScreenshotDirectoryWatcher(
          stabilityDelay: Duration.zero,
          pollInterval: const Duration(hours: 1),
          clock: clock.readUtc,
        );
        final intake = ScreenshotIntake(
          settings: settings,
          watcher: watcher,
          clock: clock.readUtc,
        );
        final loadEntered = Completer<void>();
        final releaseLoad = Completer<InspectionTemplatesResult>();
        var published = 0;
        var visionCreated = false;
        final scanner = ScreenshotScanner(
          intake: intake,
          runContext: clock.runContext,
          readCatalogSnapshot: () => null,
          readGameMode: () => GameMode.pvp,
          templateLoader: () {
            loadEntered.complete();
            return releaseLoad.future;
          },
          visionFactory: (_) {
            visionCreated = true;
            return FakeScanVision(<String>[], name: 'never');
          },
          decode: (bytes) async =>
              ScanImageDecoded(tinyVisionImage(bytes.first)),
          onReport: (_) {
            published++;
            return false;
          },
        );
        scanner.start();
        await intake.initialize();

        await _dropFile(stageDir, folder, 'c1.png', [1], clock.utc);
        final scanFuture = intake.rescan();
        await loadEntered.future;

        final closeFuture = scanner.close();
        releaseLoad.complete(const InspectionTemplatesLoaded([]));
        await closeFuture;
        await scanFuture;

        expect(published, 0);
        expect(visionCreated, isFalse);
        expect(scanner.latestReport, isNull);
        final cleanup = intake.beginCleanupBatch(['c1.png']);
        expect(cleanup.submit, ['c1.png']);
        cleanup.release();

        await intake.close();
      }

      // 4. Healthy A/B/C burst: starts once, delivers serially in order,
      // retains recent summaries, and logs three strict v4 lines.
      {
        final folder = await Directory(
          '${tempRoot.path}${Platform.pathSeparator}a3_burst',
        ).create();
        final settings = _FakeSettings(folder.path);
        final clock = ControlledScanClock(
          utc: DateTime.utc(2026, 12, 24, 12, 30, 0),
          elapsedMicros: 1000,
          epoch: const ScanEpoch(3, 4),
        );
        final watcher = ScreenshotDirectoryWatcher(
          stabilityDelay: Duration.zero,
          pollInterval: const Duration(hours: 1),
          clock: clock.readUtc,
        );
        final intake = ScreenshotIntake(
          settings: settings,
          watcher: watcher,
          clock: clock.readUtc,
        );
        final timingSink = _MemoryTimingSink();
        final timingLog = ScanTimingLog(tempRoot, sink: timingSink);
        final snap = _snapshot('rev-burst', {
          'item-a': 'Alpha Injector',
          'item-b': 'Bravo Injector',
          'item-c': 'Charlie Injector',
        });
        var templateLoads = 0;
        var visionCreations = 0;
        final visionReady = Completer<FakeScanVision>();
        final published = <ScreenshotReport>[];
        Completer<void>? pubWait;
        Future<void> waitPublished(int target) async {
          while (published.length < target) {
            pubWait = Completer<void>();
            await pubWait!.future;
          }
        }

        final scanner = ScreenshotScanner(
          intake: intake,
          runContext: clock.runContext,
          readCatalogSnapshot: () => snap,
          readGameMode: () => GameMode.pvp,
          timingLog: timingLog,
          templateLoader: () async {
            templateLoads++;
            return const InspectionTemplatesLoaded([]);
          },
          visionFactory: (_) {
            visionCreations++;
            final created = FakeScanVision(<String>[], name: 'burst');
            if (!visionReady.isCompleted) visionReady.complete(created);
            return created;
          },
          decode: (bytes) async =>
              ScanImageDecoded(tinyVisionImage(bytes.first)),
          onReport: (r) {
            published.add(r);
            final w = pubWait;
            if (w != null && !w.isCompleted) w.complete();
            return r.end is ScanAccepted;
          },
          resolveItemName: (id) => snap.items[id]?.name,
        );
        final checkingChanges = <bool>[];
        var lastChecking = scanner.isChecking;
        scanner.addListener(() {
          if (scanner.isChecking != lastChecking) {
            lastChecking = scanner.isChecking;
            checkingChanges.add(lastChecking);
          }
        });
        scanner.start();
        await intake.initialize();

        for (final (name, tag, offsetMs) in [
          ('a.png', 1, 30),
          ('b.png', 2, 20),
          ('c.png', 3, 10),
        ]) {
          final tmp = File(
            '${stageDir.path}${Platform.pathSeparator}.st_$name',
          );
          await tmp.writeAsBytes([tag], flush: true);
          await tmp.setLastModified(
            clock.utc.subtract(Duration(milliseconds: offsetMs)),
          );
        }
        // Rename all three synchronously so the watcher always sees the full
        // burst on its first scan rather than splitting across I/O turns.
        for (final name in ['a.png', 'b.png', 'c.png']) {
          File('${stageDir.path}${Platform.pathSeparator}.st_$name')
              .renameSync('${folder.path}${Platform.pathSeparator}$name');
        }
        final scanFuture = intake.rescan();
        final vision = await visionReady.future;

        final c0 = await vision.imageCalls.at(0);
        expect(vision.imageCalls.length, 1);
        c0.deliver(
          syntheticRecognised(
            evidence: [syntheticEvidence(text: 'Alpha Injector')],
          ),
        );
        final c1 = await vision.imageCalls.at(1);
        c1.deliver(
          syntheticRecognised(
            evidence: [syntheticEvidence(text: 'Bravo Injector')],
          ),
        );
        final c2 = await vision.imageCalls.at(2);
        c2.deliver(
          syntheticRecognised(
            evidence: [syntheticEvidence(text: 'Charlie Injector')],
          ),
        );
        await scanFuture;
        await waitPublished(3);

        expect(templateLoads, 1);
        expect(visionCreations, 1);
        expect(published.map((r) => (r.end as ScanAccepted).itemId).toList(), [
          'item-a',
          'item-b',
          'item-c',
        ]);
        expect(
          (scanner.lastAcceptedReport?.end as ScanAccepted).itemId,
          'item-c',
        );
        expect(scanner.recentSummaries.map((s) => s.itemId).toList(), [
          'item-c',
          'item-b',
          'item-a',
        ]);
        expect(checkingChanges, [true, false]);

        await scanner.close();
        await timingLog.close();
        await intake.close();
        expect(timingSink.lines, hasLength(3));
      }

      // 5. Vision start failure preserves specific code, closes the failed
      // port, and never retries on subsequent files.
      {
        final folder = await Directory(
          '${tempRoot.path}${Platform.pathSeparator}a3_start_fail',
        ).create();
        final settings = _FakeSettings(folder.path);
        final clock = ControlledScanClock(
          utc: DateTime.utc(2026, 12, 24, 12, 40, 0),
          elapsedMicros: 1000,
        );
        final watcher = ScreenshotDirectoryWatcher(
          stabilityDelay: Duration.zero,
          pollInterval: const Duration(hours: 1),
          clock: clock.readUtc,
        );
        final intake = ScreenshotIntake(
          settings: settings,
          watcher: watcher,
          clock: clock.readUtc,
        );
        var templateLoads = 0;
        var visionCreations = 0;
        late FakeScanVision failedVision;
        final reports = <ScreenshotReport>[];
        Completer<void>? repWait;
        Future<void> waitReports(int target) async {
          while (reports.length < target) {
            repWait = Completer<void>();
            await repWait!.future;
          }
        }

        final scanner = ScreenshotScanner(
          intake: intake,
          runContext: clock.runContext,
          readCatalogSnapshot: () => null,
          readGameMode: () => GameMode.pvp,
          templateLoader: () async {
            templateLoads++;
            return const InspectionTemplatesLoaded([]);
          },
          visionFactory: (_) {
            visionCreations++;
            failedVision = FakeScanVision(<String>[], name: 'start-fail')
              ..startResult = const ScanFailure(
                ScanFailureCode.visionRuntimeUnavailable,
                'runtime missing',
              );
            return failedVision;
          },
          decode: (bytes) async =>
              ScanImageDecoded(tinyVisionImage(bytes.first)),
          onReport: (r) {
            reports.add(r);
            final w = repWait;
            if (w != null && !w.isCompleted) w.complete();
            return false;
          },
        );
        scanner.start();
        await intake.initialize();

        await _dropFile(stageDir, folder, 'f1.png', [1], clock.utc);
        await intake.rescan();
        await waitReports(1);
        expect(
          (reports[0].end as ScanFailed).failure.code,
          ScanFailureCode.visionRuntimeUnavailable,
        );
        expect(failedVision.closeCalls, 1);

        await _dropFile(stageDir, folder, 'f2.png', [
          2,
        ], clock.utc.add(const Duration(seconds: 1)));
        await intake.rescan();
        await waitReports(2);
        expect(
          (reports[1].end as ScanFailed).failure.code,
          ScanFailureCode.visionRuntimeUnavailable,
        );
        expect(templateLoads, 1);
        expect(visionCreations, 1);

        await scanner.close();
        await intake.close();
      }

      // 6. Late deadline reply settles once with visionTimeout, ignores any
      // late delivery on the timed-out call, and still processes the next file.
      {
        final folder = await Directory(
          '${tempRoot.path}${Platform.pathSeparator}a3_deadline',
        ).create();
        final settings = _FakeSettings(folder.path);
        final clock = ControlledScanClock(
          utc: DateTime.utc(2026, 12, 24, 12, 50, 0),
          elapsedMicros: 1000,
        );
        final watcher = ScreenshotDirectoryWatcher(
          stabilityDelay: Duration.zero,
          pollInterval: const Duration(hours: 1),
          clock: clock.readUtc,
        );
        final intake = ScreenshotIntake(
          settings: settings,
          watcher: watcher,
          clock: clock.readUtc,
        );
        final timingSink = _MemoryTimingSink();
        final timingLog = ScanTimingLog(tempRoot, sink: timingSink);
        final snap = _snapshot('rev-dl', {'kit': 'Field Medkit'});
        final visionReady = Completer<FakeScanVision>();
        final reports = <ScreenshotReport>[];
        Completer<void>? repWait;
        Future<void> waitReports(int target) async {
          while (reports.length < target) {
            repWait = Completer<void>();
            await repWait!.future;
          }
        }

        final scanner = ScreenshotScanner(
          intake: intake,
          runContext: clock.runContext,
          readCatalogSnapshot: () => snap,
          readGameMode: () => GameMode.pvp,
          timingLog: timingLog,
          templateLoader: () async => const InspectionTemplatesLoaded([]),
          visionFactory: (_) {
            final created = FakeScanVision(<String>[], name: 'deadline');
            if (!visionReady.isCompleted) visionReady.complete(created);
            return created;
          },
          decode: (bytes) async =>
              ScanImageDecoded(tinyVisionImage(bytes.first)),
          onReport: (r) {
            reports.add(r);
            final w = repWait;
            if (w != null && !w.isCompleted) w.complete();
            return r.end is ScanAccepted;
          },
        );
        scanner.start();
        await intake.initialize();

        await _dropFile(stageDir, folder, 'd1.png', [
          1,
        ], clock.utc.subtract(const Duration(milliseconds: 20)));
        final scan1 = intake.rescan();
        final vision = await visionReady.future;
        final c1 = await vision.imageCalls.at(0);
        c1.answer(const VisionDeadlineExceeded<InspectionRecognition>(0));
        // A late reply after deadline must not publish a second result.
        c1.deliver(
          syntheticRecognised(
            evidence: [syntheticEvidence(text: 'Field Medkit')],
          ),
        );
        await scan1;
        await waitReports(1);

        expect(reports, hasLength(1));
        expect(reports[0].end, isA<ScanFailed>());
        expect(
          (reports[0].end as ScanFailed).failure.code,
          ScanFailureCode.visionTimeout,
        );

        await _dropFile(stageDir, folder, 'd2.png', [
          2,
        ], clock.utc.subtract(const Duration(milliseconds: 10)));
        final scan2 = intake.rescan();
        final c2 = await vision.imageCalls.at(1);
        c2.deliver(
          syntheticRecognised(
            evidence: [syntheticEvidence(text: 'Field Medkit')],
          ),
        );
        await scan2;
        await waitReports(2);

        expect(reports, hasLength(2));
        expect(reports[1].end, isA<ScanAccepted>());

        await scanner.close();
        await timingLog.close();
        await intake.close();
        expect(timingSink.lines, hasLength(2));
      }

      // 7. Close during vision start initiates service close without deadlock,
      // publishes no late report or log line, and releases the hold.
      {
        final folder = await Directory(
          '${tempRoot.path}${Platform.pathSeparator}a3_close_start',
        ).create();
        final settings = _FakeSettings(folder.path);
        final clock = ControlledScanClock(
          utc: DateTime.utc(2026, 12, 24, 13, 0, 0),
          elapsedMicros: 1000,
        );
        final watcher = ScreenshotDirectoryWatcher(
          stabilityDelay: Duration.zero,
          pollInterval: const Duration(hours: 1),
          clock: clock.readUtc,
        );
        final intake = ScreenshotIntake(
          settings: settings,
          watcher: watcher,
          clock: clock.readUtc,
        );
        final timingSink = _MemoryTimingSink();
        final timingLog = ScanTimingLog(tempRoot, sink: timingSink);
        final vision = FakeScanVision(<String>[], name: 'close-start')
          ..startGate = Completer<ScanFailure?>();
        var published = 0;
        final scanner = ScreenshotScanner(
          intake: intake,
          runContext: clock.runContext,
          readCatalogSnapshot: () => null,
          readGameMode: () => GameMode.pvp,
          timingLog: timingLog,
          templateLoader: () async => const InspectionTemplatesLoaded([]),
          visionFactory: (_) => vision,
          decode: (bytes) async =>
              ScanImageDecoded(tinyVisionImage(bytes.first)),
          onReport: (_) {
            published++;
            return false;
          },
        );
        scanner.start();
        await intake.initialize();

        await _dropFile(stageDir, folder, 'cs1.png', [1], clock.utc);
        final scanFuture = intake.rescan();
        await vision.startEntered.future;

        await scanner.close();
        await scanFuture;
        await timingLog.close();

        expect(vision.closeCalls, greaterThanOrEqualTo(1));
        expect(published, 0);
        expect(timingSink.lines, isEmpty);
        expect(scanner.latestReport, isNull);
        final cleanup = intake.beginCleanupBatch(['cs1.png']);
        expect(cleanup.submit, ['cs1.png']);
        cleanup.release();

        await intake.close();
      }

      // 8. Close during in-flight submit closes the worker, publishes no late
      // report or log line, and releases the hold.
      {
        final folder = await Directory(
          '${tempRoot.path}${Platform.pathSeparator}a3_close_submit',
        ).create();
        final settings = _FakeSettings(folder.path);
        final clock = ControlledScanClock(
          utc: DateTime.utc(2026, 12, 24, 13, 10, 0),
          elapsedMicros: 1000,
        );
        final watcher = ScreenshotDirectoryWatcher(
          stabilityDelay: Duration.zero,
          pollInterval: const Duration(hours: 1),
          clock: clock.readUtc,
        );
        final intake = ScreenshotIntake(
          settings: settings,
          watcher: watcher,
          clock: clock.readUtc,
        );
        final timingSink = _MemoryTimingSink();
        final timingLog = ScanTimingLog(tempRoot, sink: timingSink);
        final visionReady = Completer<FakeScanVision>();
        var published = 0;
        final scanner = ScreenshotScanner(
          intake: intake,
          runContext: clock.runContext,
          readCatalogSnapshot: () => null,
          readGameMode: () => GameMode.pvp,
          timingLog: timingLog,
          templateLoader: () async => const InspectionTemplatesLoaded([]),
          visionFactory: (_) {
            final created = FakeScanVision(<String>[], name: 'close-submit');
            if (!visionReady.isCompleted) visionReady.complete(created);
            return created;
          },
          decode: (bytes) async =>
              ScanImageDecoded(tinyVisionImage(bytes.first)),
          onReport: (_) {
            published++;
            return false;
          },
        );
        scanner.start();
        await intake.initialize();

        await _dropFile(stageDir, folder, 'sub1.png', [1], clock.utc);
        final scanFuture = intake.rescan();
        final vision = await visionReady.future;
        await vision.imageCalls.at(0);

        await scanner.close();
        await scanFuture;
        await timingLog.close();

        expect(vision.closeCalls, greaterThanOrEqualTo(1));
        expect(published, 0);
        expect(timingSink.lines, isEmpty);
        expect(scanner.latestReport, isNull);
        final cleanup = intake.beginCleanupBatch(['sub1.png']);
        expect(cleanup.submit, ['sub1.png']);
        cleanup.release();

        await intake.close();
      }
    });

    test(
      'orders main evidence by saved time and caps recent summaries at 10',
      () async {
        final folder = await Directory(
          '${tempRoot.path}${Platform.pathSeparator}order_and_cap',
        ).create();
        final settings = _FakeSettings(folder.path);
        final baseTime = DateTime.utc(2026, 12, 24, 14, 0, 0);
        final clock = ControlledScanClock(
          utc: baseTime.add(const Duration(minutes: 1)),
          elapsedMicros: 1000,
          epoch: const ScanEpoch(1, 1),
        );
        final watcher = ScreenshotDirectoryWatcher(
          stabilityDelay: Duration.zero,
          pollInterval: const Duration(hours: 1),
          clock: clock.readUtc,
        );
        final intake = ScreenshotIntake(
          settings: settings,
          watcher: watcher,
          clock: clock.readUtc,
        );
        final snap = _snapshot('rev-order', {
          for (var i = 1; i <= 12; i++) 'item-$i': 'Order Item $i',
        });
        final visionReady = Completer<FakeScanVision>();
        final delivered = <ScreenshotReport>[];
        Completer<void>? repWait;
        Future<void> waitDelivered(int target) async {
          while (delivered.length < target) {
            repWait = Completer<void>();
            await repWait!.future;
          }
        }

        final scanner = ScreenshotScanner(
          intake: intake,
          runContext: clock.runContext,
          readCatalogSnapshot: () => snap,
          readGameMode: () => GameMode.pvp,
          templateLoader: () async => const InspectionTemplatesLoaded([]),
          visionFactory: (_) {
            final created = FakeScanVision(<String>[], name: 'order');
            if (!visionReady.isCompleted) visionReady.complete(created);
            return created;
          },
          decode: (bytes) async =>
              ScanImageDecoded(tinyVisionImage(bytes.first)),
          onReport: (r) {
            delivered.add(r);
            final w = repWait;
            if (w != null && !w.isCompleted) w.complete();
            return r.end is ScanAccepted;
          },
          resolveItemName: (id) => snap.items[id]?.name,
        );
        scanner.start();
        await intake.initialize();

        final crop = Uint8List.fromList([1, 2, 3, 4]);

        Future<void> deliverOne(
          String fileName,
          int byteVal,
          DateTime mtime,
          int callIndex,
          String ocrText,
        ) async {
          await _dropFile(stageDir, folder, fileName, [byteVal], mtime);
          final scan = intake.rescan();
          final vision = await visionReady.future;
          final call = await vision.imageCalls.at(callIndex);
          call.deliver(
            syntheticRecognised(
              evidence: [syntheticEvidence(text: ocrText, crop: crop)],
            ),
          );
          await scan;
          await waitDelivered(callIndex + 1);
        }

        final tNewer = baseTime.add(const Duration(seconds: 20));
        final tOlder = baseTime.add(const Duration(seconds: 10));

        // 1. Newer save arrives first -> sets latestReport and lastAcceptedReport.
        await deliverOne('01_newer.png', 1, tNewer, 0, 'Order Item 1');
        expect((scanner.latestReport?.end as ScanAccepted).itemId, 'item-1');
        expect(
          (scanner.lastAcceptedReport?.end as ScanAccepted).itemId,
          'item-1',
        );
        expect(
          (scanner.latestReport?.end as ScanAccepted).outcome.evidence.crop,
          orderedEquals(crop),
        );

        // 2. Older save arrives later -> delivered and summarized, but does not
        // overwrite latestReport or lastAcceptedReport.
        await deliverOne('02_older.png', 2, tOlder, 1, 'Order Item 2');
        expect(delivered, hasLength(2));
        expect((delivered[1].end as ScanAccepted).itemId, 'item-2');
        expect((scanner.latestReport?.end as ScanAccepted).itemId, 'item-1');
        expect(
          (scanner.lastAcceptedReport?.end as ScanAccepted).itemId,
          'item-1',
        );
        expect(scanner.recentSummaries.first.itemId, 'item-2');

        // 3. Equal saved time with higher arrivalId -> replaces main evidence.
        await deliverOne('03_tie.png', 3, tNewer, 2, 'Order Item 3');
        expect((scanner.latestReport?.end as ScanAccepted).itemId, 'item-3');
        expect(
          (scanner.lastAcceptedReport?.end as ScanAccepted).itemId,
          'item-3',
        );

        // 4. Deliver 8 more (11 total) -> recentSummaries caps at 10.
        for (var i = 4; i <= 11; i++) {
          await deliverOne(
            '${i.toString().padLeft(2, '0')}_seq.png',
            i,
            tNewer.add(Duration(seconds: i)),
            i - 1,
            'Order Item $i',
          );
        }
        expect(delivered, hasLength(11));
        expect(
          scanner.recentSummaries,
          hasLength(ScreenshotScanner.maxRecentSummaries),
        );
        expect(scanner.recentSummaries.first.itemId, 'item-11');
        expect(scanner.recentSummaries.last.itemId, 'item-2');

        final lastAcceptedBeforeRefusal = scanner.lastAcceptedReport!;
        expect(
          (lastAcceptedBeforeRefusal.end as ScanAccepted).outcome.evidence.crop,
          orderedEquals(crop),
        );

        // 5. Newer rejection replaces latestReport and leads recentSummaries
        // while keeping lastAcceptedReport and its retained crop.
        await _dropFile(stageDir, folder, '12_reject.png', [
          12,
        ], tNewer.add(const Duration(seconds: 12)));
        final rejectScan = intake.rescan();
        final vision = await visionReady.future;
        (await vision.imageCalls.at(11))
            .deliver(syntheticRecognised(evidence: const []));
        await rejectScan;
        await waitDelivered(12);
        expect(scanner.latestReport?.end, isA<ScanRejected>());
        expect(scanner.lastAcceptedReport, same(lastAcceptedBeforeRefusal));
        expect(
          (scanner.lastAcceptedReport!.end as ScanAccepted)
              .outcome
              .evidence
              .crop,
          orderedEquals(crop),
        );
        expect(scanner.recentSummaries.first.end, 'rejected');
        expect(scanner.recentSummaries[1].itemId, 'item-11');

        // 6. Newer failure replaces latestReport and leads recentSummaries
        // while still keeping lastAcceptedReport and its retained crop.
        await _dropFile(stageDir, folder, '13_fail.png', [
          13,
        ], tNewer.add(const Duration(seconds: 13)));
        final failScan = intake.rescan();
        (await vision.imageCalls.at(12))
            .answer(const VisionDeadlineExceeded<InspectionRecognition>(0));
        await failScan;
        await waitDelivered(13);
        expect(scanner.latestReport?.end, isA<ScanFailed>());
        expect(scanner.lastAcceptedReport, same(lastAcceptedBeforeRefusal));
        expect(
          (scanner.lastAcceptedReport!.end as ScanAccepted)
              .outcome
              .evidence
              .crop,
          orderedEquals(crop),
        );
        expect(scanner.recentSummaries.first.end, 'failed');
        expect(scanner.recentSummaries[1].end, 'rejected');
        expect(
          scanner.recentSummaries,
          hasLength(ScreenshotScanner.maxRecentSummaries),
        );

        await scanner.close();
        await intake.close();
      },
    );

    test(
      'claims newest pair before feed callback and logs throwing callback',
      () async {
        final folder = await Directory(
          '${tempRoot.path}${Platform.pathSeparator}throwing_cb',
        ).create();
        final settings = _FakeSettings(folder.path);
        final clock = ControlledScanClock(
          utc: DateTime.utc(2026, 12, 24, 15, 0, 10),
          elapsedMicros: 1000,
          epoch: const ScanEpoch(1, 1),
        );
        final watcher = ScreenshotDirectoryWatcher(
          stabilityDelay: Duration.zero,
          pollInterval: const Duration(hours: 1),
          clock: clock.readUtc,
        );
        final intake = ScreenshotIntake(
          settings: settings,
          watcher: watcher,
          clock: clock.readUtc,
        );
        final snap = _snapshot('rev-throw', {
          'item-1': 'First Item',
          'item-2': 'Second Item',
        });
        final visionReady = Completer<FakeScanVision>();
        final logged = <String>[];
        final origDebugPrint = debugPrint;
        debugPrint = (message, {wrapWidth}) => logged.add(message ?? '');
        addTearDown(() => debugPrint = origDebugPrint);

        var throwNext = false;
        int? latestIdDuringCallback;
        var expectedArrivalId = 0;
        Completer<void>? published;
        late ScreenshotScanner scanner;
        scanner = ScreenshotScanner(
          intake: intake,
          runContext: clock.runContext,
          readCatalogSnapshot: () => snap,
          readGameMode: () => GameMode.pvp,
          templateLoader: () async => const InspectionTemplatesLoaded([]),
          visionFactory: (_) {
            final created = FakeScanVision(<String>[], name: 'throw');
            if (!visionReady.isCompleted) visionReady.complete(created);
            return created;
          },
          decode: (bytes) async =>
              ScanImageDecoded(tinyVisionImage(bytes.first)),
          onReport: (report) {
            latestIdDuringCallback = scanner.latestReport?.receipt.arrivalId;
            if (throwNext) {
              throw StateError('synthetic feed error');
            }
            return true;
          },
        );
        scanner.addListener(() {
          final c = published;
          if (c != null &&
              !c.isCompleted &&
              scanner.latestReport?.receipt.arrivalId == expectedArrivalId &&
              scanner.recentSummaries.any(
                (s) => s.arrivalId == expectedArrivalId,
              )) {
            c.complete();
          }
        });
        scanner.start();
        await intake.initialize();
        await intake.ready;

        Future<void> deliverOne(
          String name,
          int tag,
          DateTime mtime,
          int callIndex,
          String text,
        ) async {
          expectedArrivalId++;
          published = Completer<void>();
          await _dropFile(stageDir, folder, name, [tag, 0, 0, 0], mtime);
          final scanFuture = intake.rescan();
          final v = await visionReady.future;
          (await v.imageCalls.at(callIndex)).deliver(
            syntheticRecognised(evidence: [syntheticEvidence(text: text)]),
          );
          await scanFuture;
          await published!.future;
        }

        // First screenshot succeeds normally.
        await deliverOne(
          '01.png',
          1,
          DateTime.utc(2026, 12, 24, 15, 0, 1),
          0,
          'First Item',
        );
        expect(latestIdDuringCallback, 1);
        expect((scanner.latestReport?.end as ScanAccepted).itemId, 'item-1');

        // Second newer screenshot throws in onReport: newest pair was already
        // claimed before the callback, error is logged, and latestReport is
        // updated to the newer screenshot (not left at the older one).
        throwNext = true;
        await deliverOne(
          '02.png',
          2,
          DateTime.utc(2026, 12, 24, 15, 0, 2),
          1,
          'Second Item',
        );
        expect(latestIdDuringCallback, 2);
        expect((scanner.latestReport?.end as ScanAccepted).itemId, 'item-2');
        expect(scanner.latestReport?.timing?.totalMs, isNull);
        expect(
          logged.any((line) => line.contains('synthetic feed error')),
          isTrue,
        );

        await scanner.close();
        await intake.close();
      },
    );
  });

  group('owned image vision port', () {
    test('owned port delivers independently of native frames', () async {
      final visionControl = VisionControlBlock();
      final runtimeDir = createFakeRuntimeDirectory();
      final service = VisionService<InspectionRequest, InspectionRecognition>(
        runtimeDirectory: runtimeDir.path,
        jobFactory: _pixelEchoJobFactory,
        opener: holdableVisionOpener(visionControl.address),
        clockFactory: fakeVisionClockFactory(visionControl.address),
      );
      final port = scanImageReader(service);
      try {
        expect(await port.start(), isNull);

        // BGRX: blue=10, green=20, red=30, alpha=255.
        final image = VisionImage(
          Uint8List.fromList([
            10,
            20,
            30,
            255,
            40,
            50,
            60,
            255,
            70,
            80,
            90,
            255,
            100,
            110,
            120,
            255,
          ]),
          width: 2,
          height: 2,
          stride: 8,
          channels: 4,
        );
        final answer = await port.submitImage(
          image,
          const InspectionRequest(
            kind: InspectionFrameKind.fullClient,
            clientWidth: 2,
            clientHeight: 2,
            screenshotPolicy: true,
          ),
        );
        expect(answer, isA<VisionDelivered<InspectionRecognition>>());
        final delivered =
            (answer as VisionDelivered<InspectionRecognition>).result;
        expect(delivered, isA<InspectionRecognised>());
        final recognised = delivered as InspectionRecognised;
        expect(recognised.evidence.single.text, '10,20,30:2x2:true');

        // Malformed descriptor is rejected immediately without reaching native.
        final badImage = VisionImage(
          Uint8List(4),
          width: 2,
          height: 2,
          stride: 8,
          channels: 4,
        );
        final badAnswer = await port.submitImage(
          badImage,
          const InspectionRequest(
            kind: InspectionFrameKind.fullClient,
            clientWidth: 2,
            clientHeight: 2,
            screenshotPolicy: true,
          ),
        );
        expect(badAnswer, isA<VisionInvalidInput<InspectionRecognition>>());
      } finally {
        await port.close();
        await port.workerExit;
        visionControl.free();
        if (await runtimeDir.exists()) {
          await runtimeDir.delete(recursive: true);
        }
      }
    });
  });
}
