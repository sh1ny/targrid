import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:targrid/application/app_services.dart';
import 'package:targrid/application/catalog_controller.dart';
import 'package:targrid/application/scan_coordinator.dart';
import 'package:targrid/application/scan_epoch.dart';
import 'package:targrid/application/scan_result.dart';
import 'package:targrid/application/screenshot_intake.dart';
import 'package:targrid/application/screenshot_report.dart';
import 'package:targrid/application/screenshot_scanner.dart';
import 'package:targrid/application/settings_controller.dart';
import 'package:targrid/data/capture/capture_snapshot.dart';
import 'package:targrid/data/capture/input_trigger_source.dart';
import 'package:targrid/data/catalog_client.dart';
import 'package:targrid/data/database.dart';
import 'package:targrid/data/scan_timing_log.dart';
import 'package:targrid/data/vision/inspection_evidence.dart';
import 'package:targrid/data/vision/inspection_geometry.dart';
import 'package:targrid/data/vision/marker_template.dart';
import 'package:targrid/data/vision/scan_image.dart';
import 'package:targrid/data/vision/vision_image.dart';
import 'package:targrid/data/vision/vision_job.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/catalog_store.dart';
import 'package:targrid/domain/map_session.dart';
import 'package:targrid/domain/settings.dart';
import 'package:targrid/domain/title_matching.dart';

import '../../application/support/fake_scan_ports.dart';
import '../../application/support/screenshot_report_driver.dart';

/// The item the Scanner panel tests accept, with a catalog name.
const scanItemId = '5449016a4bdc2d6f028b456f';

/// Name of [scanItemId] in [scanSnapshot].
const scanItemName = 'Salewa First Aid Kit';

/// A second catalog item, used as the best rejected candidate.
const scanOtherId = 'item-x';

/// Name of [scanOtherId] in [scanSnapshot].
const scanOtherName = 'Rejected Candidate Item';

/// A tiny catalog with the two items the panel tests mention.
CatalogSnapshot scanSnapshot([GameMode mode = GameMode.pvp]) => CatalogSnapshot(
  mode: mode,
  revision: 'r1',
  observedAt: DateTime.utc(2026, 1, 1),
  items: {
    scanItemId: CatalogItem(
      id: scanItemId,
      name: scanItemName,
      normalizedName: 'salewa-first-aid-kit',
    ),
    scanOtherId: CatalogItem(
      id: scanOtherId,
      name: scanOtherName,
      normalizedName: 'rejected-candidate-item',
    ),
  },
  traders: const {},
  requirements: const [],
);

class _Store implements CatalogStore {
  _Store(this.snapshot);

  final CatalogSnapshot snapshot;

  @override
  Future<CatalogSnapshot?> loadCatalog(GameMode mode) async =>
      mode == snapshot.mode ? snapshot : null;

  @override
  Future<CatalogSources> loadCatalogSources(GameMode mode) async => const {};

  @override
  Future<void> commitCatalog(
    CatalogSnapshot snapshot, {
    CatalogSources sources = const {},
  }) async {}
}

/// A 4 by 4 gray crop, one byte per pixel.
Uint8List grayCrop() => Uint8List.fromList(List<int>.filled(16, 7));

/// An evidence entry with a tiny synthetic crop.
InspectionEvidence scanEvidence({
  String text = scanItemName,
  double score = 0.93,
  int base = 0,
  bool withCrop = true,
  InspectionFirReading fir = const InspectionFirReading(
    reason: InspectionFirReason.cornerUnreadable,
  ),
}) => InspectionEvidence(
  fir: fir,
  markerScore: score,
  markerX: 10 + base,
  markerY: 20,
  titleRect: const TitleRegion(x: 1, y: 2, width: 30, height: 8),
  titleStatus: InspectionTitleStatus.read,
  text: text,
  crop: withCrop ? grayCrop() : Uint8List(0),
  cropWidth: withCrop ? 4 : 0,
  cropHeight: withCrop ? 4 : 0,
  cropDownscaled: false,
  qpcMarker: base + 1,
  qpcTitle: base + 2,
  qpcPreprocess: base + 3,
  qpcOcr: base + 4,
);

/// A recognition holding [evidence].
InspectionRecognised scanRecognised(
  InspectionFrameKind kind,
  List<InspectionEvidence> evidence,
) => InspectionRecognised(
  kind: kind,
  scale: 1,
  bestMarkerScore: evidence.isEmpty ? 0.2 : evidence.first.markerScore,
  evidence: evidence,
);

/// An accepted outcome for [id].
OutcomeAccepted<InspectionEvidence> scanAccepted(
  InspectionEvidence evidence, {
  String id = scanItemId,
}) => OutcomeAccepted<InspectionEvidence>(
  TitleAccepted(
    bestId: id,
    normalisedTitle: 'salewa first aid kit',
    bestScore: 0.97,
    runnerUpId: scanOtherId,
    runnerUpScore: 0.31,
    margin: 0.66,
    confirmedBy: null,
    mode: GameMode.pvp,
    revision: 'r1',
  ),
  evidence,
);

/// A `belowSimilarity` rejection whose best candidate is [bestId] at [score].
OutcomeRejected<InspectionEvidence> scanBelowSimilarity(
  InspectionEvidence evidence, {
  String bestId = scanOtherId,
  double score = 0.41,
}) => OutcomeRejected<InspectionEvidence>(
  OutcomeRejectReason.belowSimilarity,
  evidence: evidence,
  match: TitleRejected(
    reason: TitleRejectReason.belowSimilarity,
    normalisedTitle: 'rejected candidate',
    bestId: bestId,
    bestScore: score,
    runnerUpId: scanItemId,
    runnerUpScore: 0.2,
    margin: score - 0.2,
    mode: GameMode.pvp,
    revision: 'r1',
  ),
  targetedBestMarkerScore: evidence.markerScore,
);

/// A timing log sink that can be told to fail.
final class FailingSink implements ScanTimingFileSink {
  /// Whether appends throw.
  bool failing = false;

  @override
  Future<int> length() async => 0;

  @override
  Future<void> append(List<int> bytes) async {
    if (failing) throw StateError('scan-timings.jsonl is not writable');
  }

  @override
  Future<void> rotate() async {}
}

/// Hand-written owned-image fakes for [AppServices] and [ScreenshotScanner]
/// tests. Never opens native capture or platform hooks.
final class ScreenshotScanPorts {
  /// Every event the fakes recorded, in order.
  final ScanEventLog events = [];

  /// Every owned-image vision service created.
  final List<FakeScanVision> visions = [];

  final Completer<FakeScanVision> _firstVision = Completer<FakeScanVision>();

  /// Optional override returned by [loader].
  InspectionTemplatesResult? markerOverride;

  /// Optional gate awaited by [loader].
  Future<InspectionTemplatesResult>? markerGate;

  /// Optional override for image decoding; defaults to returning a tiny 1x1
  /// owned image for any non-empty byte payload.
  ScanImageDecoder? decodeOverride;

  int _decodedTag = 1;

  /// Loads tiny synthetic marker and FIR templates.
  Future<InspectionTemplatesResult> loader() async {
    events.add('template');
    if (markerGate case final gate?) return await gate;
    if (markerOverride case final override?) return override;
    return InspectionTemplatesLoaded([
      VisionTemplate(
        markerTemplateName,
        VisionImage(Uint8List(1), width: 1, height: 1, stride: 1, channels: 1),
      ),
      VisionTemplate(
        firTemplateName,
        VisionImage(Uint8List(1), width: 1, height: 1, stride: 1, channels: 1),
      ),
    ]);
  }

  /// Creates an owned-image [FakeScanVision].
  ScreenshotVisionPort visionFactory(List<VisionTemplate> templates) {
    final created = FakeScanVision(events);
    visions.add(created);
    if (!_firstVision.isCompleted) _firstVision.complete(created);
    return created;
  }

  /// Decodes synthetic bytes into a tiny owned image unless [decodeOverride]
  /// is set.
  Future<ScanImageDecodeResult> decode(Uint8List bytes) async {
    if (decodeOverride case final override?) return override(bytes);
    if (bytes.isEmpty) {
      return const ScanImageDecodeFailed('Empty synthetic screenshot.');
    }
    return ScanImageDecoded(tinyVisionImage(_decodedTag++));
  }

  /// The most recently created fake vision service.
  FakeScanVision get vision => visions.last;

  /// Completes once at least one owned-image vision service has been created.
  Future<FakeScanVision> get waitVision =>
      visions.isNotEmpty ? Future.value(visions.last) : _firstVision.future;

  /// Delivers [result] for owned-image vision call [n].
  Future<void> visionDeliver(int n, InspectionRecognition result) async {
    final v = await waitVision;
    final call = await v.imageCalls.at(n);
    call.deliver(result);
  }

  /// Answers owned-image vision call [n] with a deadline failure.
  Future<void> visionTimeout(int n) async {
    final v = await waitVision;
    (await v.imageCalls.at(n))
        .answer(const VisionDeadlineExceeded<InspectionRecognition>(5));
  }
}

/// Hand-written capture, vision and platform fakes retained for isolated
/// dormant [ScanCoordinator] tests only.
final class ScanFakePorts {
  /// Every event the fakes recorded, in order.
  final ScanEventLog events = [];

  /// The frame registry.
  final FakeScanFrames frames = FakeScanFrames();

  /// Every capture service created.
  final List<FakeScanCapture> captures = [];

  /// Every vision service created.
  final List<FakeScanVision> visions = [];

  /// The platform, once opened.
  FakeScanPlatform? platform;

  /// The marker template loader.
  Future<InspectionTemplatesResult> markerLoader(
    String directory,
  ) async => InspectionTemplatesLoaded([
    VisionTemplate(
      markerTemplateName,
      VisionImage(Uint8List(1), width: 1, height: 1, stride: 1, channels: 1),
    ),
    VisionTemplate(
      firTemplateName,
      VisionImage(Uint8List(1), width: 1, height: 1, stride: 1, channels: 1),
    ),
  ]);

  /// What the marker loader answers instead, when set.
  InspectionTemplatesResult? markerOverride;

  /// When set, the loader waits for it before answering.
  Future<InspectionTemplatesResult>? markerGate;

  /// The capture factory.
  ScanCaptureFactory get captureFactory => () {
    final created = FakeScanCapture(events);
    captures.add(created);
    return created;
  };

  /// The vision factory.
  ScanVisionFactory get visionFactory => (_, _) {
    final created = FakeScanVision(events);
    visions.add(created);
    return created;
  };

  /// The platform factory.
  ScanPlatformFactory get platformFactory => () {
    final created = FakeScanPlatform(events);
    created.trigger.heldKeys.addAll(heldKeys);
    return platform = created;
  };

  /// Keys another application holds from the moment the platform opens.
  final Set<ScanHotkey> heldKeys = {};

  /// The waiter to hand to the coordinator: it never waits.
  ScanWaiter get waiter => immediateScanWaiter;

  /// The loader to hand to the coordinator, honouring [markerOverride].
  ScanTemplatesLoader get loader =>
      (directory) async =>
          await markerGate ?? markerOverride ?? await markerLoader(directory);

  FakeScanCapture get capture => captures.last;
  FakeScanVision get vision => visions.last;
  FakeScanClock get clock => platform!.clock;

  /// Emits a trigger at [qpc], a mouse release unless [source] says otherwise.
  void fire(int qpc, {TriggerSource source = TriggerSource.mouse}) =>
      platform!.trigger.emit(
        ScanTrigger(
          TriggerEvent(
            x: 10,
            y: 20,
            hwnd: 1,
            pid: 2,
            tid: 3,
            qpc: qpc,
            source: source,
          ),
          0,
        ),
      );

  /// Answers capture call [n] with a frame, with the clock at [at].
  Future<void> captureOk(int n, {int? at}) async {
    final call = await capture.calls.at(n);
    if (at != null) clock.now = at;
    call.succeed(frames.frame());
  }

  /// Delivers [result] for vision call [n], finishing at [at].
  Future<void> visionDeliver(
    int n,
    InspectionRecognition result, {
    int at = 0,
  }) async {
    final call = await vision.calls.at(n);
    clock.now = at;
    call.deliver(result, finished: at);
  }

  /// Answers vision call [n] with a deadline failure.
  Future<void> visionTimeout(int n) async =>
      (await vision.calls.at(n))
          .answer(const VisionDeadlineExceeded<InspectionRecognition>(5));
}

/// Standalone UI rig driving a real [ScreenshotScanner] over a temp screenshot
/// folder, real [CatalogController], [FailingSink]-backed [ScanTimingLog], and
/// controlled clock.
final class ScanUiRig {
  ScanUiRig._({
    required this.db,
    required this.settings,
    required this.catalog,
    required this.screenshotsDir,
    required this.clock,
    required this.intake,
    required this.timingLog,
    required this.sink,
    required this.ports,
    required this.scanner,
    required this.statusNotifier,
    required this.matcher,
  });

  /// Creates the rig and baselines the temp screenshot directory.
  static Future<ScanUiRig> create({
    DateTime? initialUtc,
    bool Function(ScreenshotReport report)? onReport,
    CatalogSnapshot? snapshot,
  }) async {
    final db = BlackgridDatabase(NativeDatabase.memory());
    final screenshotsDir = Directory.systemTemp.createTempSync(
      'targrid-scan-ui-rig-',
    );
    await db.saveSettings(
      AppSettings(screenshotDirectory: screenshotsDir.path),
    );
    final settings = SettingsController(db);
    await settings.load();
    final catalog = CatalogController(
      store: _Store(snapshot ?? scanSnapshot()),
      client: CatalogClient(
        client: MockClient((_) async => http.Response('', 500)),
      ),
    );
    await catalog.setMode(GameMode.pvp);
    final clock = ControlledScanClock(
      utc: initialUtc ?? DateTime.utc(2026, 12, 23, 16, 0, 1),
      elapsedMicros: 100000,
      epoch: const ScanEpoch(1, 1),
    );
    final sink = FailingSink();
    final timingLog = ScanTimingLog(_unusedDirectory, sink: sink);
    final ports = ScreenshotScanPorts();
    final matcher = FakeScanMatcher();
    final intake = ScreenshotIntake(settings: settings, clock: () => clock.utc);
    final scanner = ScreenshotScanner(
      intake: intake,
      runContext: clock.runContext,
      readCatalogSnapshot: () => catalog.snapshot,
      readGameMode: () => catalog.mode,
      timingLog: timingLog,
      templateLoader: ports.loader,
      visionFactory: ports.visionFactory,
      decode: ports.decode,
      match: matcher.call,
      onReport: onReport,
      resolveItemName: (id) => catalog.snapshot?.items[id]?.name,
    );
    scanner.start();
    await intake.initialize();
    await intake.ready;
    final statusNotifier = ValueNotifier<ScreenshotInputReport>(intake.status);
    return ScanUiRig._(
      db: db,
      settings: settings,
      catalog: catalog,
      screenshotsDir: screenshotsDir,
      clock: clock,
      intake: intake,
      timingLog: timingLog,
      sink: sink,
      ports: ports,
      scanner: scanner,
      statusNotifier: statusNotifier,
      matcher: matcher,
    );
  }

  final BlackgridDatabase db;
  final SettingsController settings;
  final CatalogController catalog;
  final Directory screenshotsDir;
  final ControlledScanClock clock;
  final ScreenshotIntake intake;
  final ScanTimingLog timingLog;
  final FailingSink sink;
  final ScreenshotScanPorts ports;
  final ScreenshotScanner scanner;
  final ValueNotifier<ScreenshotInputReport> statusNotifier;
  final FakeScanMatcher matcher;
  int _fileIndex = 0;

  static final _unusedDirectory = Directory.systemTemp;

  /// Writes a tiny synthetic screenshot file into [screenshotsDir] and starts
  /// one deterministic rescan.
  Future<File> writeScreenshot({
    String? name,
    DateTime? modifiedAtUtc,
    List<int> bytes = const [1, 2, 3, 4],
  }) async {
    final fileName = name ?? 'shot_${++_fileIndex}.png';
    final file = File('${screenshotsDir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    final mtime = (modifiedAtUtc ?? clock.utc).toUtc();
    await file.setLastModified(mtime);
    return file;
  }

  /// Completes when [timingLog] reports an unavailable status.
  Future<void> failTimingLog() {
    sink.failing = true;
    final done = Completer<void>();
    void listen() {
      if (timingLog.status.value is ScanTimingUnavailable &&
          !done.isCompleted) {
        done.complete();
      }
    }

    timingLog.status.addListener(listen);
    timingLog.append({'v': 1});
    return done.future.whenComplete(
      () => timingLog.status.removeListener(listen),
    );
  }

  Future<void> dispose() async {
    await scanner.close();
    scanner.dispose();
    await timingLog.close();
    await intake.close();
    statusNotifier.dispose();
    settings.dispose();
    catalog.dispose();
    await db.close();
    if (screenshotsDir.existsSync()) {
      screenshotsDir.deleteSync(recursive: true);
    }
  }
}

/// Completes with the latest report once [scanner] has published a completion
/// with [arrivalId] (visible in [ScreenshotScanner.recentSummaries] or
/// [ScreenshotScanner.latestReport]).
Future<ScreenshotReport?> screenshotReportPublished(
  ScreenshotScanner scanner,
  int arrivalId,
) {
  bool ready() =>
      scanner.recentSummaries.any((s) => s.arrivalId == arrivalId) ||
      (scanner.latestReport?.receipt.arrivalId ?? 0) >= arrivalId;
  if (ready()) return Future.value(scanner.latestReport);
  final done = Completer<ScreenshotReport?>();
  void listen() {
    if (ready() && !done.isCompleted) {
      done.complete(scanner.latestReport);
    }
  }

  scanner.addListener(listen);
  return done.future.whenComplete(() => scanner.removeListener(listen));
}

/// Configures [services] with a temp screenshot folder if needed, writes a
/// synthetic screenshot file, triggers a rescan, delivers [recognition] (or a
/// recognised [text]) to the fake owned-image vision port, and returns the
/// published [ScreenshotReport].
Future<ScreenshotReport> publishScreenshotScan(
  AppServices services,
  ScreenshotScanPorts ports,
  Directory screenshotDir, {
  String? text,
  InspectionRecognition? recognition,
  int index = 0,
  DateTime? modifiedAtUtc,
  String? fileName,
}) async {
  if (services.settings.settings.screenshotDirectory != screenshotDir.path) {
    await services.settings.setMapInputs(
      screenshotDirectory: screenshotDir.path,
    );
    await services.screenshotIntake.ready;
  }
  final shot = File(
    '${screenshotDir.path}/${fileName ?? 'scan_${index + 1}.png'}',
  );
  await shot.writeAsBytes(const [1, 2, 3, 4], flush: true);
  final mtime = (modifiedAtUtc ?? services.clock()).toUtc();
  await shot.setLastModified(mtime);
  final rescan = services.screenshotIntake.rescan();
  final answer =
      recognition ??
      scanRecognised(InspectionFrameKind.fullClient, [
        scanEvidence(text: text ?? scanItemName),
      ]);
  await ports.visionDeliver(index, answer);
  await rescan;
  final report = await screenshotReportPublished(services.scanner, index + 1);
  return report!;
}
