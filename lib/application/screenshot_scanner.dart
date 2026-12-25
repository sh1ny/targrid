/// Application-scoped screenshot scanner owning the lazy vision reader,
/// off-isolate title index cache, saved-time evidence ordering, recent
/// completion summaries, and strict v4 timing log submission.
library;

import 'dart:async';
import 'dart:isolate';

import 'package:flutter/foundation.dart';

import '../data/scan_timing_log.dart';
import '../data/vision/inspection_recognition.dart';
import '../data/vision/marker_template.dart';
import '../data/vision/scan_image.dart';
import '../data/vision/vision_image.dart';
import '../data/vision/vision_job.dart';
import '../data/vision/vision_service.dart';
import '../domain/catalog.dart';
import '../domain/title_matching.dart';
import 'recognition_matcher.dart';
import 'scan_input.dart';
import 'scan_result.dart';
import 'screenshot_intake.dart';
import 'screenshot_report.dart';

/// Loads the inspection templates in one `Isolate.run`.
Future<InspectionTemplatesResult> loadInspectionTemplatesOffUi(
  String runtimeDirectory,
) => Isolate.run(() => loadInspectionTemplates(runtimeDirectory));

/// Maps a vision start failure to its [ScanFailure].
ScanFailure scanFailureFromVisionStart(VisionStartFailure failure) {
  final code = switch (failure) {
    VisionRuntimeStartFailure() => ScanFailureCode.visionRuntimeUnavailable,
    VisionInvalidTemplateStart() => ScanFailureCode.visionInvalidTemplate,
    VisionWorkerStartFailure() => ScanFailureCode.visionStartFailed,
  };
  return ScanFailure(code, failure.message);
}

/// Maps an inspection asset load to its failure, or null when it loaded.
ScanFailure? scanFailureFromInspectionTemplates(
  InspectionTemplatesResult result,
) => switch (result) {
  InspectionTemplatesLoaded() => null,
  InspectionTemplatesUnavailable(:final failure) => ScanFailure(
    ScanFailureCode.markerTemplateUnavailable,
    failure.message,
  ),
  InspectionTemplatesInvalid(:final message) => ScanFailure(
    ScanFailureCode.markerTemplateInvalid,
    message,
  ),
};

/// Wraps a [VisionService] as an owned-image-only [ScreenshotVisionPort].
ScreenshotVisionPort scanImageReader(
  VisionService<InspectionRequest, InspectionRecognition> service,
) => _OwnedVisionImageReader(service);

/// Opens the default owned-image-only [ScreenshotVisionPort] running the
/// inspection recognition job over [templates] with no capture frame registry.
ScreenshotVisionPort openDefaultScreenshotVision(
  List<VisionTemplate> templates,
  String runtimeDirectory,
) => _OwnedVisionImageReader(
  VisionService<InspectionRequest, InspectionRecognition>(
    runtimeDirectory: runtimeDirectory,
    jobFactory: inspectionRecognitionJobFactory,
    templates: templates,
  ),
);

final class _OwnedVisionImageReader implements ScreenshotVisionPort {
  _OwnedVisionImageReader(this._service);

  final VisionService<InspectionRequest, InspectionRecognition> _service;

  @override
  Future<ScanFailure?> start() async {
    final failure = await _service.start();
    return failure == null ? null : scanFailureFromVisionStart(failure);
  }

  @override
  Future<VisionAnswer<InspectionRecognition>> submitImage(
    VisionImage image,
    InspectionRequest request,
  ) => _service.submit(image, request);

  @override
  void invalidate() => _service.invalidate();

  @override
  Future<ScanFailure?> close() async => switch (await _service.close()) {
    VisionCloseResult.closed => null,
    VisionCloseResult.shutdownIncomplete => const ScanFailure(
      ScanFailureCode.shutdownIncomplete,
      'The vision worker did not stop within its drain.',
    ),
  };

  @override
  Future<void> get workerExit => _service.workerExit;

  @override
  ScanWorkerState get state => switch (_service.state) {
    VisionServiceState.idle => ScanWorkerState.idle,
    VisionServiceState.starting => ScanWorkerState.starting,
    VisionServiceState.ready => ScanWorkerState.ready,
    VisionServiceState.active => ScanWorkerState.active,
    VisionServiceState.overrun => ScanWorkerState.overrun,
    VisionServiceState.closing => ScanWorkerState.closing,
    VisionServiceState.closed => ScanWorkerState.closed,
    VisionServiceState.unavailable => ScanWorkerState.unavailable,
  };

  @override
  ScanFailure? get unavailableReason => switch (_service.unavailableReason) {
    null => null,
    final VisionStartFailure failure => scanFailureFromVisionStart(failure),
  };
}

/// Pixel-free summary of one completed screenshot scan for Diagnostics.
final class ScreenshotRecentSummary {
  /// Creates a recent completion summary.
  const ScreenshotRecentSummary({
    required this.arrivalId,
    required this.end,
    this.itemId,
    this.itemName,
    this.rejectReason,
    this.jobRejection,
    this.failureCode,
    this.totalMs,
  });

  /// Delivery identifier assigned at admission.
  final int arrivalId;

  /// End classification name (`accepted`, `rejected`, or `failed`).
  final String end;

  /// Accepted item ID, if accepted.
  final String? itemId;

  /// Resolved item name at completion, if accepted.
  final String? itemName;

  /// Rejection reason, if rejected.
  final ScanRejectReason? rejectReason;

  /// Specific recognition refusal, if rejected by the job.
  final InspectionRejection? jobRejection;

  /// Failure code, if failed.
  final ScanFailureCode? failureCode;

  /// Finalised save-to-answer total in milliseconds, or `null` if absent.
  final double? totalMs;
}

/// Compares two admission receipts by UTC modification time, then arrival ID.
///
/// Returns positive when [a] is strictly newer than [b], zero when equal, and
/// negative when [a] is older.
int compareScanReceipts(ScanReceipt a, ScanReceipt b) {
  final byTime = a.modifiedAtUtc.compareTo(b.modifiedAtUtc);
  return byTime != 0 ? byTime : a.arrivalId.compareTo(b.arrivalId);
}

final class _IndexEntry {
  _IndexEntry(this.snapshot, this.future);

  final CatalogSnapshot snapshot;
  final Future<TitleMatchIndex?> future;
}

/// App-scoped owner of automatic screenshot scanning.
///
/// Subscribes to [ScreenshotIntake] via [IntakeScanInput] with one-way
/// producer pacing, loads templates and starts the vision reader lazily on the
/// first decoded image, resolves the current catalog index at matching entry,
/// delivers each current report synchronously, orders main evidence by
/// `(modifiedAtUtc, arrivalId)`, retains at most [maxRecentSummaries]
/// pixel-free completion summaries, and appends strict v4 timing lines.
final class ScreenshotScanner extends ChangeNotifier {
  /// Creates a screenshot scanner bound to [intake], [runContext], and catalog
  /// readers.
  ScreenshotScanner({
    required ScreenshotIntake intake,
    required ScanRunContext runContext,
    required this._readCatalogSnapshot,
    required this._readGameMode,
    String runtimeDirectory = '',
    this._timingLog,
    Future<InspectionTemplatesResult> Function()? templateLoader,
    ScreenshotVisionPort Function(List<VisionTemplate> templates)?
    visionFactory,
    ScanImageDecoder decode = decodeScanImageOffUi,
    this._indexBuilder = buildTitleMatchIndexOffUi,
    this._match = matchScreenshotRecognitionOffUi,
    this._onReport,
    this._resolveItemName,
  }) : _intake = intake,
       _templateLoader =
           templateLoader ??
           (() => loadInspectionTemplatesOffUi(runtimeDirectory)),
       _visionFactory =
           visionFactory ??
           ((templates) =>
               openDefaultScreenshotVision(templates, runtimeDirectory)),
       _input = IntakeScanInput(
         intake: intake,
         runContext: runContext,
         decode: decode,
       );

  /// Maximum number of pixel-free completion summaries kept for Diagnostics.
  static const int maxRecentSummaries = 10;

  final ScreenshotIntake _intake;
  final CatalogSnapshot? Function() _readCatalogSnapshot;
  final GameMode Function() _readGameMode;
  final ScanTimingLog? _timingLog;
  final Future<InspectionTemplatesResult> Function() _templateLoader;
  final ScreenshotVisionPort Function(List<VisionTemplate> templates)
  _visionFactory;
  final Future<TitleMatchIndex> Function(CatalogSnapshot) _indexBuilder;
  final ScreenshotRecognitionMatcher _match;
  bool Function(ScreenshotReport report)? _onReport;
  final String? Function(String itemId)? _resolveItemName;
  final IntakeScanInput _input;

  bool _started = false;
  bool _closed = false;
  Future<void>? _closing;
  bool _readerInitAttempted = false;
  Future<void>? _readerStarting;
  ScreenshotVisionPort? _vision;
  ScanFailure? _startupFailure;
  _IndexEntry? _index;

  ScreenshotReport? _latestReport;
  ScreenshotReport? _lastAcceptedReport;
  ScanReceipt? _newestReceipt;
  final List<ScreenshotRecentSummary> _recentSummaries =
      <ScreenshotRecentSummary>[];
  bool _checking = false;

  /// The newest published report by `(modifiedAtUtc, arrivalId)`, or `null`.
  ScreenshotReport? get latestReport => _latestReport;

  /// The last published accepted report that was the newest report of any
  /// outcome by `(modifiedAtUtc, arrivalId)` when published, or `null`.
  ScreenshotReport? get lastAcceptedReport => _lastAcceptedReport;

  /// Up to [maxRecentSummaries] pixel-free completion summaries, most recently
  /// completed first.
  List<ScreenshotRecentSummary> get recentSummaries =>
      List<ScreenshotRecentSummary>.unmodifiable(_recentSummaries);

  /// Whether Scanner is currently checking or waiting on a paced screenshot
  /// batch.
  bool get isChecking => _checking;

  /// Attaches or replaces the synchronous report delivery callback.
  set onReport(bool Function(ScreenshotReport report)? callback) {
    _onReport = callback;
  }

  /// Attaches producer pacing and subscribes to [ScreenshotIntake] once.
  ///
  /// Must be called before `intake.initialize()`. Repeated calls are no-ops.
  void start() {
    if (_closed || _started) return;
    _started = true;
    _intake.attachScanConsumerPacing(() => _input.activeDrain);
    _input.isBusy.addListener(_syncChecking);
    _intake.hasPendingScanBatch.addListener(_syncChecking);
    unawaited(
      _input.start<ScreenshotReport>(
        consume: _consumeFrame,
        onResult: _onCurrentReport,
        onError: (frame, error, stackTrace) {
          debugPrint(
            'ScreenshotScanner error for arrival ${frame.arrivalId}: '
            '$error\n$stackTrace',
          );
        },
      ),
    );
  }

  void _syncChecking() {
    if (_closed) return;
    final next = _input.isBusy.value || _intake.hasPendingScanBatch.value;
    if (_checking != next) {
      _checking = next;
      notifyListeners();
    }
  }

  Future<void> _ensureReaderStarted() {
    if (_readerInitAttempted) {
      return _readerStarting ?? Future<void>.value();
    }
    _readerInitAttempted = true;
    final startFuture = _startReader();
    _readerStarting = startFuture;
    return startFuture;
  }

  Future<void> _startReader() async {
    try {
      InspectionTemplatesResult loaded;
      try {
        loaded = await _templateLoader();
      } on Object catch (error) {
        _startupFailure = ScanFailure(
          ScanFailureCode.markerTemplateUnavailable,
          'Template load failed: $error',
        );
        return;
      }
      if (_closed) return;
      final templateFailure = scanFailureFromInspectionTemplates(loaded);
      if (templateFailure != null) {
        _startupFailure = templateFailure;
        return;
      }
      final templates = (loaded as InspectionTemplatesLoaded).templates;
      ScreenshotVisionPort reader;
      try {
        reader = _visionFactory(templates);
      } on Object catch (error) {
        _startupFailure = ScanFailure(
          ScanFailureCode.visionStartFailed,
          'Vision worker failed to start: $error',
        );
        return;
      }
      _vision = reader;
      if (_closed) {
        unawaited(reader.close());
        return;
      }
      ScanFailure? startFailure;
      try {
        startFailure = await reader.start();
      } on Object catch (error) {
        startFailure = ScanFailure(
          ScanFailureCode.visionStartFailed,
          'Vision worker failed to start: $error',
        );
      }
      if (_closed) {
        unawaited(reader.close());
        return;
      }
      if (startFailure != null) {
        _startupFailure = startFailure;
        _vision = null;
        await reader.close();
      }
    } finally {
      _readerStarting = null;
    }
  }

  Future<ScreenshotCatalogEntry> _resolveCatalogAtMatchingEntry() async {
    final snapshot = _readCatalogSnapshot();
    final mode = _readGameMode();
    if (snapshot == null) {
      _index = null;
      return (index: null, mode: mode);
    }
    if (!identical(_index?.snapshot, snapshot)) {
      _index = _IndexEntry(snapshot, _buildIndex(snapshot));
    }
    final entry = _index!;
    final built = await entry.future;
    return (index: built, mode: mode);
  }

  Future<TitleMatchIndex?> _buildIndex(CatalogSnapshot snapshot) async {
    try {
      return await _indexBuilder(snapshot);
    } on Object {
      return null;
    }
  }

  Future<ScreenshotReport> _consumeFrame(ScanFrame frame) async {
    if (frame is ScanImageFrame) {
      await _ensureReaderStarted();
      if (_closed) {
        return ScreenshotReport(
          receipt: frame.receipt,
          end: const ScanFailed(
            ScanFailure(
              ScanFailureCode.visionClosed,
              'Screenshot scanner is closed.',
            ),
          ),
        );
      }
    }
    final outcome = await processScreenshotFrame(
      frame,
      vision: _vision,
      startupFailure: _startupFailure,
      resolveCatalog: _resolveCatalogAtMatchingEntry,
      match: _match,
    );
    return screenshotReportFromOutcome(outcome);
  }

  void _onCurrentReport(ScanFrame frame, ScreenshotReport report) {
    if (_closed) return;
    final previousNewest = _newestReceipt;
    final isNewest =
        previousNewest == null ||
        compareScanReceipts(report.receipt, previousNewest) > 0;
    if (isNewest) {
      // Claim the saved-time pair before calling the feed so a throwing
      // callback or re-entrant read never leaves an older report as newest.
      _newestReceipt = report.receipt;
      _latestReport = report;
    }

    var decided = false;
    if (_onReport case final callback?) {
      try {
        decided = callback(report);
      } on Object catch (error, stackTrace) {
        debugPrint(
          'ScreenshotScanner report callback error for arrival '
          '${report.receipt.arrivalId}: $error\n$stackTrace',
        );
      }
    }
    if (_closed) return;

    final nowElapsed = frame.runContext.elapsedMicros();
    final finalised = report.finaliseTiming(
      publishedElapsedMicros: nowElapsed,
      decidedElapsedMicros: decided ? nowElapsed : null,
    );

    if (isNewest) {
      _latestReport = finalised;
      if (finalised.end is ScanAccepted) {
        _lastAcceptedReport = finalised;
      }
    }

    _recentSummaries.insert(0, _summarize(finalised));
    if (_recentSummaries.length > maxRecentSummaries) {
      _recentSummaries.removeRange(maxRecentSummaries, _recentSummaries.length);
    }

    final timing = finalised.timing;
    if (timing != null) {
      _timingLog?.append(
        timing.toLogMap(
          end: finalised.end,
          completedAtUtc: frame.runContext.utcNow(),
        ),
      );
    }

    notifyListeners();
  }

  ScreenshotRecentSummary _summarize(ScreenshotReport report) =>
      switch (report.end) {
        ScanAccepted(:final itemId) => ScreenshotRecentSummary(
          arrivalId: report.receipt.arrivalId,
          end: report.end.logName,
          itemId: itemId,
          itemName: _resolveItemName?.call(itemId),
          totalMs: report.timing?.totalMs,
        ),
        ScanRejected(:final reason) => ScreenshotRecentSummary(
          arrivalId: report.receipt.arrivalId,
          end: report.end.logName,
          rejectReason: reason,
          jobRejection: report.jobRejection,
          totalMs: report.timing?.totalMs,
        ),
        ScanFailed(:final failure) => ScreenshotRecentSummary(
          arrivalId: report.receipt.arrivalId,
          end: report.end.logName,
          failureCode: failure.code,
          totalMs: report.timing?.totalMs,
        ),
        ScanSuperseded() => ScreenshotRecentSummary(
          arrivalId: report.receipt.arrivalId,
          end: report.end.logName,
          totalMs: report.timing?.totalMs,
        ),
      };

  /// Stops admission synchronously, closes the input adapter, and closes any
  /// acquired vision service before returning.
  Future<void> close() => _closing ??= _close();

  Future<void> _close() async {
    _closed = true;
    _onReport = null;
    _checking = false;
    if (_started) {
      _input.isBusy.removeListener(_syncChecking);
      _intake.hasPendingScanBatch.removeListener(_syncChecking);
      _intake.attachScanConsumerPacing(null);
    }
    // Initiate vision close immediately so a start/submit waiting on the
    // worker settles without deadlocking shutdown.
    final readerAtClose = _vision;
    final readerCloseFuture = readerAtClose?.close();
    await _input.close();
    final starting = _readerStarting;
    if (starting != null) {
      await starting.catchError((Object _) {});
    }
    if (readerCloseFuture != null) {
      await readerCloseFuture.catchError((Object _) => null);
    }
    final lateReader = _vision;
    _vision = null;
    if (lateReader != null && !identical(lateReader, readerAtClose)) {
      await lateReader.close().catchError((Object _) => null);
    }
  }

  @override
  void dispose() {
    if (!_closed) {
      unawaited(close());
    }
    super.dispose();
  }
}
