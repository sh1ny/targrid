/// Offline screenshot scan report and conversion from raw processing outcomes.
///
/// No live app entry point subscribes the Scanner to screenshots in this
/// preparation; mouse and scan key remain the sole live input.
library;

import '../data/vision/inspection_evidence.dart';
import '../domain/catalog.dart';
import 'scan_input.dart';
import 'scan_result.dart';

/// Offline report for one admitted screenshot delivery.
///
/// Retains the admission [receipt], the final [end] (including winning
/// evidence or ranked refusal), the catalog [catalogMode] and
/// [catalogRevision] used when matching ran, and any recognition
/// [jobRejection] and [bestMarkerScore]. Retains neither the full image frame
/// nor the raw worker answer.
final class ScreenshotReport {
  /// Creates an offline screenshot report.
  const ScreenshotReport({
    required this.receipt,
    required this.end,
    this.catalogMode,
    this.catalogRevision,
    this.jobRejection,
    this.bestMarkerScore,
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
}

/// Converts a raw [ScreenshotScanOutcome] into an offline [ScreenshotReport].
///
/// Drops the raw worker answer and keeps only the receipt, [ScanEnd],
/// snapshotted catalog provenance, and recognition refusal metadata.
ScreenshotReport screenshotReportFromOutcome(
  ScreenshotScanOutcome outcome,
) => switch (outcome) {
  ScreenshotScanAccepted(
    :final receipt,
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
    ),
  ScreenshotScanMatchRejected(
    :final receipt,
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
    ),
  ScreenshotScanCatalogUnavailable(:final receipt, :final recognition) =>
    ScreenshotReport(
      receipt: receipt,
      end: const ScanRejected(reason: ScanRejectReason.catalogUnavailable),
      bestMarkerScore: recognition.bestMarkerScore,
    ),
  ScreenshotScanJobRejected(
    :final receipt,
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
    ),
  ScreenshotScanDecodeFailed(:final receipt, :final code, :final reason) =>
    ScreenshotReport(
      receipt: receipt,
      end: ScanFailed(ScanFailure(code, reason)),
    ),
  ScreenshotScanWorkerFailed(:final receipt, :final failure) =>
    ScreenshotReport(receipt: receipt, end: ScanFailed(failure)),
};
