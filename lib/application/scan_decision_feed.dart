import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/vision/inspection_evidence.dart';
import '../domain/title_matching.dart';
import 'catalog_controller.dart';
import 'scan_correction.dart';
import 'scan_epoch.dart';
import 'scan_input.dart';
import 'scan_result.dart';
import 'screenshot_report.dart';
import 'screenshot_scanner.dart';
import 'selection_controller.dart';
import 'session_scan_state.dart';

/// Carries each winning screenshot scan from the scanner into the selection.
///
/// Consumes [ScreenshotReport] synchronously and guards every outcome by
/// `(modifiedAtUtc, arrivalId)` across the entire app run, including folder
/// rebinds and epoch changes. A scan is applied only when its receipt epoch
/// matches the current epoch, its matched mode matches the live catalog mode,
/// and its item exists in the current catalog snapshot.
class ScanDecisionFeed {
  /// Creates a feed targeting [selection], [catalog], and [scans].
  ///
  /// [epoch] reads the app's current mode-transition and session epoch.
  ScanDecisionFeed({
    required this.selection,
    required this.catalog,
    required this.scans,
    required this._epoch,
  });

  /// The selection an accepted scan is applied to.
  final SelectionController selection;

  /// The live catalog the fences check against.
  final CatalogController catalog;

  /// The session's latest accepted scan, which only this feed advances.
  final SessionScanState scans;

  final ScanEpoch Function() _epoch;

  ScanReceipt? _newestReceipt;
  bool _disposed = false;

  /// Consumes [report] synchronously and returns whether an accepted decision
  /// took effect on [selection].
  ///
  /// Only reports strictly newer than the newest seen `(modifiedAtUtc,
  /// arrivalId)` pair may alter selection, return history, or correction
  /// offers. The new pair is claimed before any notification.
  bool consume(ScreenshotReport report) {
    if (_disposed) return false;
    final previous = _newestReceipt;
    if (previous != null &&
        compareScanReceipts(report.receipt, previous) <= 0) {
      return false;
    }
    // Claim the new pair before any notification so a later or re-entrant
    // callback cannot act on an older screenshot.
    _newestReceipt = report.receipt;

    return switch (report.end) {
      ScanAccepted(:final itemId, :final outcome) => _applyAccepted(
        report,
        itemId: itemId,
        outcome: outcome,
      ),
      ScanRejected() => _offerRejected(report),
      ScanFailed() || ScanSuperseded() => false,
    };
  }

  bool _applyAccepted(
    ScreenshotReport report, {
    required String itemId,
    required OutcomeAccepted<InspectionEvidence> outcome,
  }) {
    // A newer accepted screenshot clears an older offer even when it is fenced
    // below, since it is never reconsidered.
    if (selection.correctionOffer != null) {
      selection.dismissCorrection();
    }
    final receipt = report.receipt;
    if (receipt.epoch != _epoch()) {
      debugPrint(
        'Scan ${receipt.arrivalId} fenced (epoch): it began in '
        '${receipt.epoch}, now ${_epoch()}.',
      );
      return false;
    }
    final mode = report.catalogMode;
    if (mode == null || mode != catalog.mode) {
      debugPrint(
        'Scan ${receipt.arrivalId} fenced (mode): matched in $mode, '
        'now ${catalog.mode}.',
      );
      return false;
    }
    final catalogRevision = report.catalogRevision;
    if (catalogRevision == null || catalog.snapshot?.items[itemId] == null) {
      debugPrint(
        'Scan ${receipt.arrivalId} fenced (catalog): $itemId is not in the '
        'current catalog.',
      );
      return false;
    }
    unawaited(
      selection.selectScan(
        reportId: receipt.arrivalId,
        itemId: itemId,
        mode: mode,
        catalogRevision: catalogRevision,
        epoch: receipt.epoch,
        detectedFir: outcome.evidence.fir,
      ),
    );
    // selectScan sets the scan before its first await, so it is readable here.
    // A scan the projection could not decide leaves none.
    final scan = selection.scan;
    if (scan != null && scan.reportId == receipt.arrivalId) {
      scans.advance(scan);
      return true;
    }
    return false;
  }

  bool _offerRejected(ScreenshotReport report) {
    final offer = correctionOfferFor(report);
    if (offer == null) return false;
    if (offer.epoch != _epoch()) {
      debugPrint(
        'Offer for scan ${report.receipt.arrivalId} fenced (epoch): it began '
        'in ${offer.epoch}, now ${_epoch()}.',
      );
      return false;
    }
    if (offer.mode != catalog.mode) {
      debugPrint(
        'Offer for scan ${report.receipt.arrivalId} fenced (mode): matched in '
        '${offer.mode}, now ${catalog.mode}.',
      );
      return false;
    }
    selection.offerCorrection(offer);
    return false;
  }

  /// Retires the scan on selection and clears the latest accepted scan after
  /// a mode transition or a session change.
  ///
  /// The newest seen `(modifiedAtUtc, arrivalId)` guard is retained for the
  /// application run so clearing cannot revive older files.
  void epochChanged() {
    selection.retireScan();
    scans.clear();
  }

  /// Detaches the feed so later calls to [consume] have no effect.
  void dispose() {
    _disposed = true;
  }
}
