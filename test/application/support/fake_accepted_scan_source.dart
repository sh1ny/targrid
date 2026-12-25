import 'dart:typed_data';

import 'package:targrid/application/scan_epoch.dart';
import 'package:targrid/application/scan_input.dart';
import 'package:targrid/application/scan_result.dart';
import 'package:targrid/application/screenshot_report.dart';
import 'package:targrid/data/vision/inspection_evidence.dart';
import 'package:targrid/data/vision/inspection_geometry.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/title_matching.dart';

/// An epoch reader the test moves by hand.
final class FakeScanEpochReader {
  /// Creates a reader that starts at [value].
  FakeScanEpochReader([this.value = const ScanEpoch(0, 0)]);

  /// What the reader returns now.
  ScanEpoch value;

  /// The reader to hand to the feed.
  ScanEpoch call() => value;
}

/// An accepted [ScreenshotReport] for [itemId], stamped with [epoch], [mode],
/// and [modifiedAtUtc].
ScreenshotReport acceptedScreenshotReport({
  required int id,
  required String itemId,
  required ScanEpoch epoch,
  DateTime? modifiedAtUtc,
  DateTime? receivedAtUtc,
  GameMode? mode = GameMode.pvp,
  String? revision = 'r1',
  InspectionFirReading fir = const InspectionFirReading(
    reason: InspectionFirReason.cornerUnreadable,
  ),
  bool withCrop = false,
}) {
  final saved = (modifiedAtUtc ?? DateTime.utc(2026, 1, 1, 0, 0, id)).toUtc();
  final received =
      (receivedAtUtc ?? saved.add(const Duration(milliseconds: 50))).toUtc();
  final evidence = InspectionEvidence(
    markerScore: 0.95,
    markerX: 1,
    markerY: 2,
    titleRect: const TitleRegion(x: 1, y: 2, width: 3, height: 4),
    titleStatus: InspectionTitleStatus.read,
    text: itemId,
    fir: fir,
    crop: withCrop ? Uint8List.fromList([1]) : Uint8List(0),
    cropWidth: withCrop ? 1 : 0,
    cropHeight: withCrop ? 1 : 0,
    cropDownscaled: false,
    qpcMarker: 1,
    qpcTitle: 2,
    qpcPreprocess: 3,
    qpcOcr: 4,
  );
  return ScreenshotReport(
    receipt: ScanReceipt(
      arrivalId: id,
      modifiedAtUtc: saved,
      receivedAtUtc: received,
      receivedElapsedMicros: 1000,
      epoch: epoch,
    ),
    end: ScanAccepted(
      itemId: itemId,
      outcome: OutcomeAccepted<InspectionEvidence>(
        TitleAccepted(
          bestId: itemId,
          normalisedTitle: itemId,
          bestScore: 0.97,
          runnerUpId: null,
          runnerUpScore: 0,
          margin: 0.97,
          confirmedBy: null,
          mode: mode ?? GameMode.pvp,
          revision: revision ?? 'r1',
        ),
        evidence,
      ),
    ),
    catalogMode: mode,
    catalogRevision: revision,
    bestMarkerScore: evidence.markerScore,
  );
}

/// A rejected [ScreenshotReport] with [text] as its OCR text and [candidates]
/// as its match's ranked candidates.
ScreenshotReport rejectedScreenshotReport({
  required int id,
  required ScanEpoch epoch,
  DateTime? modifiedAtUtc,
  DateTime? receivedAtUtc,
  ScanRejectReason reason = ScanRejectReason.ambiguous,
  InspectionRejection? jobRejection,
  String? text = 'ANA M1 OD GREEN',
  List<TitleCandidate>? candidates = const [],
  GameMode? mode = GameMode.pvp,
  String? revision = 'r1',
}) {
  final saved = (modifiedAtUtc ?? DateTime.utc(2026, 1, 1, 0, 0, id)).toUtc();
  final received =
      (receivedAtUtc ?? saved.add(const Duration(milliseconds: 50))).toUtc();
  final evidence = text == null
      ? null
      : InspectionEvidence(
          markerScore: 0.9,
          markerX: 1,
          markerY: 2,
          titleRect: const TitleRegion(x: 1, y: 2, width: 3, height: 4),
          titleStatus: InspectionTitleStatus.read,
          text: text,
          fir: const InspectionFirReading(
            reason: InspectionFirReason.cornerUnreadable,
          ),
          crop: Uint8List(0),
          cropWidth: 0,
          cropHeight: 0,
          cropDownscaled: false,
          qpcMarker: 1,
          qpcTitle: 2,
          qpcPreprocess: 3,
          qpcOcr: 4,
        );
  final match = candidates == null
      ? null
      : TitleRejected(
          reason: reason == ScanRejectReason.belowSimilarity
              ? TitleRejectReason.belowSimilarity
              : TitleRejectReason.ambiguous,
          normalisedTitle: text?.toLowerCase() ?? '',
          bestId: candidates.firstOrNull?.id,
          bestScore: candidates.firstOrNull?.score ?? 0,
          mode: mode ?? GameMode.pvp,
          revision: revision ?? 'r1',
          candidates: candidates,
        );
  final outcome = evidence == null && match == null
      ? null
      : OutcomeRejected<InspectionEvidence>(
          switch (reason) {
            ScanRejectReason.belowSimilarity =>
              OutcomeRejectReason.belowSimilarity,
            ScanRejectReason.noMarker => OutcomeRejectReason.noMarker,
            ScanRejectReason.matcherFailed => OutcomeRejectReason.matcherFailed,
            ScanRejectReason.emptyCatalog => OutcomeRejectReason.emptyCatalog,
            ScanRejectReason.titleTooShort => OutcomeRejectReason.titleTooShort,
            ScanRejectReason.uiChrome => OutcomeRejectReason.uiChrome,
            ScanRejectReason.catalogModeMismatch =>
              OutcomeRejectReason.catalogModeMismatch,
            _ => OutcomeRejectReason.ambiguous,
          },
          evidence: evidence,
          match: match,
        );
  return ScreenshotReport(
    receipt: ScanReceipt(
      arrivalId: id,
      modifiedAtUtc: saved,
      receivedAtUtc: received,
      receivedElapsedMicros: 1000,
      epoch: epoch,
    ),
    end: ScanRejected(reason: reason, outcome: outcome),
    catalogMode: mode,
    catalogRevision: revision,
    jobRejection: jobRejection,
    bestMarkerScore: evidence?.markerScore,
  );
}

/// A failed [ScreenshotReport] with [code] (defaults to `visionTimeout`).
ScreenshotReport failedScreenshotReport({
  required int id,
  required ScanEpoch epoch,
  DateTime? modifiedAtUtc,
  DateTime? receivedAtUtc,
  ScanFailureCode code = ScanFailureCode.visionTimeout,
  String message = 'timed out',
}) {
  final saved = (modifiedAtUtc ?? DateTime.utc(2026, 1, 1, 0, 0, id)).toUtc();
  final received =
      (receivedAtUtc ?? saved.add(const Duration(milliseconds: 50))).toUtc();
  return ScreenshotReport(
    receipt: ScanReceipt(
      arrivalId: id,
      modifiedAtUtc: saved,
      receivedAtUtc: received,
      receivedElapsedMicros: 1000,
      epoch: epoch,
    ),
    end: ScanFailed(ScanFailure(code, message)),
  );
}
