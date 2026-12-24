/// Offline screenshot scan report, save-to-answer timing, and allowlisted v4
/// timing line encoding.
///
/// No live app entry point subscribes the Scanner to screenshots or writes v4
/// lines to the app log in this preparation; mouse and scan key remain the
/// sole live input.
library;

import 'dart:convert';

import '../data/vision/inspection_evidence.dart';
import '../domain/catalog.dart';
import 'scan_input.dart';
import 'scan_result.dart';

/// Save-to-answer stage timings for one screenshot report, in unrounded
/// milliseconds from the file's saved time.
///
/// Computed once from `receipt.receivedAtUtc - receipt.modifiedAtUtc` plus
/// monotonic elapsed microseconds since receipt. Never mixes trigger or
/// publication proxies into accepted decisions, and suppresses all four values
/// when the saved time is ahead of receipt.
final class ScreenshotTiming {
  /// Creates a timing snapshot.
  const ScreenshotTiming({
    required this.futureSave,
    this.receivedMs,
    this.visionMs,
    this.matchingMs,
    this.totalMs,
  });

  /// Creates a suppressed timing snapshot for a file saved ahead of receipt.
  const ScreenshotTiming.futureSave()
    : futureSave = true,
      receivedMs = null,
      visionMs = null,
      matchingMs = null,
      totalMs = null;

  /// Computes save-to-answer timings from admission [receipt], [stageStamps],
  /// [end], [publishedElapsedMicros], and optional [decidedElapsedMicros].
  ///
  /// For [ScanAccepted], [totalMs] is populated only when
  /// [decidedElapsedMicros] is provided (never substituting
  /// [publishedElapsedMicros]). For rejections and failures, [totalMs] uses
  /// [publishedElapsedMicros].
  factory ScreenshotTiming.fromStamps({
    required ScanReceipt receipt,
    required ScanEnd end,
    required ScreenshotStageStamps stageStamps,
    required int publishedElapsedMicros,
    int? decidedElapsedMicros,
  }) {
    final receiptDelayUs = receipt.receivedAtUtc
        .difference(receipt.modifiedAtUtc)
        .inMicroseconds;
    if (receiptDelayUs < 0) {
      return const ScreenshotTiming.futureSave();
    }

    double? stageMs(int? elapsedMicros) {
      if (elapsedMicros == null) return null;
      final deltaUs = elapsedMicros - receipt.receivedElapsedMicros;
      return (receiptDelayUs + deltaUs) / 1000;
    }

    final totalTick = end is ScanAccepted
        ? decidedElapsedMicros
        : publishedElapsedMicros;

    return ScreenshotTiming(
      futureSave: false,
      receivedMs: receiptDelayUs / 1000,
      visionMs: stageMs(stageStamps.visionElapsedMicros),
      matchingMs: stageMs(stageStamps.matchingElapsedMicros),
      totalMs: stageMs(totalTick),
    );
  }

  /// Whether the file's modification time was ahead of its receipt time.
  final bool futureSave;

  /// Milliseconds from file save to admission receipt, or `null` on future save.
  final double? receivedMs;

  /// Milliseconds from file save to the vision reply, or `null` if unreached or
  /// suppressed.
  final double? visionMs;

  /// Milliseconds from file save to matcher completion, or `null` if unreached
  /// or suppressed.
  final double? matchingMs;

  /// Milliseconds from file save to applied decision (for acceptance) or
  /// publication (for rejection/failure), or `null` if unreached or suppressed.
  final double? totalMs;

  static num _jsonNumber(double value) =>
      value == value.truncateToDouble() ? value.toInt() : value;

  /// Builds the allowlisted v4 timing map for [end] and [completedAtUtc].
  ///
  /// Contains only `v`, `utc`, `end`, `futureSave`, and `ms`. Never includes
  /// paths, item IDs, OCR text, candidates, error details, images, or trigger
  /// fields.
  Map<String, Object?> toLogMap({
    required ScanEnd end,
    required DateTime completedAtUtc,
  }) {
    final ms = <String, num>{};
    if (!futureSave) {
      if (receivedMs case final double value) {
        ms['received'] = _jsonNumber(value);
      }
      if (visionMs case final double value) {
        ms['vision'] = _jsonNumber(value);
      }
      if (matchingMs case final double value) {
        ms['matching'] = _jsonNumber(value);
      }
      if (totalMs case final double value) {
        ms['total'] = _jsonNumber(value);
      }
    }
    return {
      'v': 4,
      'utc': completedAtUtc.toUtc().toIso8601String(),
      'end': end.logName,
      'futureSave': futureSave,
      'ms': ms,
    };
  }

  /// Encodes the allowlisted v4 timing JSON line for [end] and
  /// [completedAtUtc].
  String toLogLine({required ScanEnd end, required DateTime completedAtUtc}) =>
      jsonEncode(toLogMap(end: end, completedAtUtc: completedAtUtc));

  @override
  bool operator ==(Object other) =>
      other is ScreenshotTiming &&
      other.futureSave == futureSave &&
      other.receivedMs == receivedMs &&
      other.visionMs == visionMs &&
      other.matchingMs == matchingMs &&
      other.totalMs == totalMs;

  @override
  int get hashCode =>
      Object.hash(futureSave, receivedMs, visionMs, matchingMs, totalMs);
}

/// Offline report for one admitted screenshot delivery.
///
/// Retains the admission [receipt], the final [end] (including winning
/// evidence or ranked refusal), the catalog [catalogMode] and
/// [catalogRevision] used when matching ran, any recognition [jobRejection]
/// and [bestMarkerScore], and the processing [stageStamps] and finalised
/// [timing]. Retains neither the full image frame nor the raw worker answer.
final class ScreenshotReport {
  /// Creates an offline screenshot report.
  const ScreenshotReport({
    required this.receipt,
    required this.end,
    this.catalogMode,
    this.catalogRevision,
    this.jobRejection,
    this.bestMarkerScore,
    this.stageStamps = const ScreenshotStageStamps(),
    this.timing,
  });

  /// Immutable admission receipt captured before queueing or decoding.
  final ScanReceipt receipt;

  /// Outcome of processing this screenshot.
  final ScanEnd end;

  /// Game mode of the catalog index used during matching, or `null` when no
  /// catalog index was used.
  final GameMode? catalogMode;

  /// Revision of the catalog index used during matching, or `null` when no
  /// catalog index was used.
  final String? catalogRevision;

  /// Exact recognition refusal when recognition rejected the frame before
  /// matching, or `null` otherwise.
  final InspectionRejection? jobRejection;

  /// Best marker score reported by recognition, when available.
  final double? bestMarkerScore;

  /// Monotonic stage timestamps captured during processing.
  final ScreenshotStageStamps stageStamps;

  /// Finalised save-to-answer timing, populated once inside the current-result
  /// callback via [finaliseTiming].
  final ScreenshotTiming? timing;

  /// Returns a copy of this report with [timing] finalised from
  /// [publishedElapsedMicros] and, for an applied acceptance,
  /// [decidedElapsedMicros].
  ScreenshotReport finaliseTiming({
    required int publishedElapsedMicros,
    int? decidedElapsedMicros,
  }) => ScreenshotReport(
    receipt: receipt,
    end: end,
    catalogMode: catalogMode,
    catalogRevision: catalogRevision,
    jobRejection: jobRejection,
    bestMarkerScore: bestMarkerScore,
    stageStamps: stageStamps,
    timing: ScreenshotTiming.fromStamps(
      receipt: receipt,
      end: end,
      stageStamps: stageStamps,
      publishedElapsedMicros: publishedElapsedMicros,
      decidedElapsedMicros: decidedElapsedMicros,
    ),
  );

  /// Encodes the allowlisted v4 timing JSON line for [completedAtUtc], or
  /// returns `null` if [timing] has not been finalised.
  String? toTimingLogLine({required DateTime completedAtUtc}) =>
      timing?.toLogLine(end: end, completedAtUtc: completedAtUtc);
}

/// Converts a raw [ScreenshotScanOutcome] into an offline [ScreenshotReport].
///
/// Drops the raw worker answer and keeps only the receipt, [ScanEnd],
/// snapshotted catalog provenance, recognition refusal metadata, and stage
/// stamps.
ScreenshotReport screenshotReportFromOutcome(
  ScreenshotScanOutcome outcome,
) => switch (outcome) {
  ScreenshotScanAccepted(
    :final receipt,
    :final stageStamps,
    :final itemId,
    :final outcome,
    :final recognition,
    :final catalogMode,
    :final catalogRevision,
  ) =>
    ScreenshotReport(
      receipt: receipt,
      end: ScanAccepted(itemId: itemId, outcome: outcome),
      catalogMode: catalogMode,
      catalogRevision: catalogRevision,
      bestMarkerScore: recognition.bestMarkerScore,
      stageStamps: stageStamps,
    ),
  ScreenshotScanMatchRejected(
    :final receipt,
    :final stageStamps,
    :final outcome,
    :final recognition,
    :final catalogMode,
    :final catalogRevision,
  ) =>
    ScreenshotReport(
      receipt: receipt,
      end: ScanRejected(
        reason: ScanRejectReason.fromOutcome(outcome.reason),
        outcome: outcome,
      ),
      catalogMode: catalogMode,
      catalogRevision: catalogRevision,
      bestMarkerScore: recognition.bestMarkerScore,
      stageStamps: stageStamps,
    ),
  ScreenshotScanCatalogUnavailable(
    :final receipt,
    :final stageStamps,
    :final recognition,
  ) =>
    ScreenshotReport(
      receipt: receipt,
      end: ScanRejected(
        reason: ScanRejectReason.catalogUnavailable,
        evidence: recognition.evidence.length == 1
            ? recognition.evidence.single
            : null,
      ),
      bestMarkerScore: recognition.bestMarkerScore,
      stageStamps: stageStamps,
    ),
  ScreenshotScanJobRejected(
    :final receipt,
    :final stageStamps,
    :final reason,
    :final recognition,
  ) =>
    ScreenshotReport(
      receipt: receipt,
      end: ScanRejected(
        reason: switch (reason) {
          InspectionRejection.multipleWindows =>
            ScanRejectReason.multipleWindows,
          InspectionRejection.incompleteName => ScanRejectReason.incompleteName,
          InspectionRejection.scaleOutOfRange ||
          InspectionRejection.markerPeaksOverflow => ScanRejectReason.noMarker,
        },
      ),
      jobRejection: reason,
      bestMarkerScore: recognition.bestMarkerScore,
      stageStamps: stageStamps,
    ),
  ScreenshotScanDecodeFailed(
    :final receipt,
    :final stageStamps,
    :final code,
    :final reason,
  ) =>
    ScreenshotReport(
      receipt: receipt,
      end: ScanFailed(ScanFailure(code, reason)),
      stageStamps: stageStamps,
    ),
  ScreenshotScanWorkerFailed(
    :final receipt,
    :final stageStamps,
    :final failure,
  ) =>
    ScreenshotReport(
      receipt: receipt,
      end: ScanFailed(failure),
      stageStamps: stageStamps,
    ),
};
