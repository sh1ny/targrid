import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../application/catalog_controller.dart';
import '../application/scan_result.dart';
import '../application/screenshot_report.dart';
import '../application/screenshot_scanner.dart';
import '../data/scan_timing_log.dart';
import '../data/vision/inspection_evidence.dart';
import '../domain/map_session.dart';
import '../domain/title_matching.dart';
import 'ember/ember_tokens.dart';
import 'ember/theme_access.dart';
import 'labels.dart';
import 'scanner_sections.dart';

/// The scan evidence for debugging, mounted only while Diagnostics is expanded.
///
/// Shows any timing log failure first, then the shown scan's end state, marker
/// score, title crop, OCR text, candidates, item ID and code; the note scan
/// when a later screenshot was not accepted; one set of save-to-answer stage
/// timings for the newest saved screenshot; and the ten most recent completed
/// screenshot results.
///
/// Listens to [scanner], [catalog], and [timingLog] only while mounted,
/// decodes the shown scan's crop once per arrival id, and disposes the decoded
/// image on replacement or unmount.
class ScanDiagnostics extends StatefulWidget {
  /// Creates the diagnostics over [scanner]; [catalog] supplies item names and
  /// [timingLog] supplies timing log failure status.
  const ScanDiagnostics({
    super.key,
    required this.scanner,
    required this.catalog,
    this.timingLog,
  });

  /// The screenshot scanner whose evidence and recent completions are shown.
  final ScreenshotScanner scanner;

  /// The catalog the item names come from.
  final CatalogController catalog;

  /// The timing log whose failure status is shown when unavailable.
  final ScanTimingLog? timingLog;

  @override
  State<ScanDiagnostics> createState() => _ScanDiagnosticsState();
}

class _ScanDiagnosticsState extends State<ScanDiagnostics> {
  /// The decoded title crop of the report [_imageFor], else null.
  ui.Image? _image;

  /// The arrival id of the report whose crop is decoded or being decoded.
  int? _imageFor;

  @override
  void initState() {
    super.initState();
    widget.scanner.addListener(_syncImage);
    _syncImage();
  }

  @override
  void didUpdateWidget(ScanDiagnostics oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scanner != widget.scanner) {
      oldWidget.scanner.removeListener(_syncImage);
      widget.scanner.addListener(_syncImage);
      _imageFor = null;
      _syncImage();
    }
  }

  @override
  void dispose() {
    widget.scanner.removeListener(_syncImage);
    _imageFor = null;
    _image?.dispose();
    _image = null;
    super.dispose();
  }

  /// Decodes the shown report's crop once per arrival id and disposes the
  /// image it replaces.
  void _syncImage() {
    final report = _shown(widget.scanner);
    final entry = report == null ? null : shownEvidence(report);
    final id = entry != null && _hasCrop(entry)
        ? report!.receipt.arrivalId
        : null;
    if (id == _imageFor) return;
    _imageFor = id;
    final old = _image;
    _image = null;
    if (old != null) {
      if (mounted) setState(() {});
      old.dispose();
    }
    if (id == null || entry == null) return;
    ui.decodeImageFromPixels(
      _grayToRgba(entry.crop),
      entry.cropWidth,
      entry.cropHeight,
      ui.PixelFormat.rgba8888,
      (image) {
        if (!mounted || _imageFor != id) {
          image.dispose();
          return;
        }
        setState(() => _image = image);
      },
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      widget.scanner,
      widget.catalog,
      ?widget.timingLog?.status,
    ]),
    builder: (context, _) {
      final scanner = widget.scanner;
      final latest = scanner.latestReport;
      final shown = _shown(scanner);
      final logError = switch (widget.timingLog?.status.value) {
        ScanTimingUnavailable(:final error) => error,
        ScanTimingAvailable() || null => null,
      };
      final recent = scanner.recentSummaries;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (logError != null) ...[
            Text(
              'Timing log unavailable: $logError',
              key: const Key('scan-log-status'),
            ),
            const SizedBox(height: 8),
          ],
          if (shown == null)
            const Text('No screenshot read yet', key: Key('scan-none'))
          else
            ..._evidenceRows(context, widget.catalog, shown, latest, _image),
          const SizedBox(height: 10),
          Text('Recent scans', style: Theme.of(context).textTheme.titleSmall),
          if (recent.isEmpty)
            const Text('No scans yet', key: Key('scan-recent-none'))
          else
            for (final summary in recent)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _recentRowText(widget.catalog, summary),
                      key: Key('scan-recent-${summary.arrivalId}'),
                    ),
                    Text(
                      _recentDetail(summary),
                      key: Key('scan-recent-detail-${summary.arrivalId}'),
                    ),
                  ],
                ),
              ),
        ],
      );
    },
  );
}

/// The subtitle of the scan evidence on every surface that shows it.
const String scanEvidenceSubtitle =
    'Latest screenshots · shows what was read, never a keep/sell call';

/// The reading phase, the accepted or latest screenshot's summary, and the
/// note for a later screenshot that was not accepted, with no frame around
/// them.
///
/// Shows no item ID, score, title crop, OCR text, code, or timing;
/// [ScanDiagnostics] keeps those. Rebuilds on screenshot folder status changes
/// so the empty instruction updates without navigation.
class ScanEvidenceBody extends StatelessWidget {
  /// Creates the body over [scanner], [catalog], and [screenshotStatus].
  const ScanEvidenceBody({
    super.key,
    required this.scanner,
    required this.catalog,
    required this.screenshotStatus,
  });

  /// The screenshot scanner whose checking state and reports are shown.
  final ScreenshotScanner scanner;

  /// The catalog the item names come from.
  final CatalogController catalog;

  /// The current screenshot folder status used for empty-state instructions.
  final ValueListenable<ScreenshotInputReport> screenshotStatus;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([scanner, catalog, screenshotStatus]),
    builder: (context, _) {
      final ember = context.ember;
      final latest = scanner.latestReport;
      final shown = _shown(scanner);
      final bodyStyle = EmberType.body.copyWith(color: ember.ink);
      final headlineStyle = EmberType.body.copyWith(
        color: ember.ink,
        fontWeight: FontWeight.w600,
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (scanner.isChecking) ...[
            Text(
              'Checking the screenshot…',
              key: const Key('scan-phase'),
              style: bodyStyle,
            ),
            if (shown != null) const SizedBox(height: 8),
          ],
          if (shown == null) ...[
            if (!scanner.isChecking) ...[
              Text('No scans yet', style: bodyStyle),
              Text(
                _emptyInstruction(screenshotStatus.value),
                key: const Key('scan-empty-instruction'),
                style: bodyStyle,
              ),
            ],
          ] else ...[
            if (latest != null &&
                latest.receipt.arrivalId != shown.receipt.arrivalId)
              ..._note(
                context,
                latest,
                headlineStyle: headlineStyle,
                bodyStyle: bodyStyle,
              ),
            ..._summary(
              shown,
              headlineStyle: headlineStyle,
              bodyStyle: bodyStyle,
            ),
          ],
        ],
      );
    },
  );

  static String _emptyInstruction(ScreenshotInputReport input) =>
      switch (input.status) {
        MapInputStatus.disabled =>
          'Choose your screenshot folder in Settings, under Game files.',
        MapInputStatus.missing =>
          "Targrid can't find your screenshot folder. "
              'Check it in Settings, under Game files.',
        MapInputStatus.error
            when input.failure == ScreenshotInputFailure.folder ||
                input.failure == null =>
          "Targrid can't open your screenshot folder. "
              'Check it in Settings, under Game files.',
        _ => "Open an item's inspect window in Tarkov, then take a screenshot.",
      };

  /// The open-view note for [report], a later screenshot that was not accepted.
  List<Widget> _note(
    BuildContext context,
    ScreenshotReport report, {
    required TextStyle headlineStyle,
    required TextStyle bodyStyle,
  }) {
    final outcome = _outcomeCopy(report);
    final ember = context.ember;
    return [
      Text(
        outcome.headline,
        key: const Key('scan-note-reason'),
        style: headlineStyle,
      ),
      if (outcome.showCandidate)
        _candidate(outcome.match, key: 'scan-note-best', style: bodyStyle),
      Text(outcome.nextStep, style: bodyStyle),
      Text(
        'The item below is from an earlier screenshot.',
        key: const Key('scan-earlier-item-note'),
        style: bodyStyle,
      ),
      const SizedBox(height: EmberSpace.sm),
      Divider(height: 1, thickness: 1, color: ember.hairline),
      const SizedBox(height: EmberSpace.sm),
    ];
  }

  /// The open-view summary of the shown [report].
  List<Widget> _summary(
    ScreenshotReport report, {
    required TextStyle headlineStyle,
    required TextStyle bodyStyle,
  }) => switch (report.end) {
    ScanAccepted(:final itemId) => [
      Text(_itemName(itemId), key: const Key('scan-item'), style: bodyStyle),
    ],
    ScanRejected() || ScanFailed() || ScanSuperseded() => () {
      final outcome = _outcomeCopy(report);
      return [
        Text(
          outcome.headline,
          key: const Key('scan-reason'),
          style: headlineStyle,
        ),
        if (outcome.showCandidate)
          _candidate(outcome.match, key: 'scan-candidate', style: bodyStyle),
        Text(outcome.nextStep, style: bodyStyle),
      ];
    }(),
  };

  /// The best candidate of [match] as `<name> (not accepted)`, else
  /// `No candidate`.
  Widget _candidate(
    TitleMatch? match, {
    required String key,
    required TextStyle style,
  }) => switch (match?.bestId) {
    final String id => Text(
      '${_itemName(id)} (not accepted)',
      key: Key(key),
      style: style,
    ),
    null => Text('No candidate', style: style),
  };

  String _itemName(String id) => _itemNameIn(catalog, id);
}

typedef _OutcomeCopy = ({
  String headline,
  String nextStep,
  bool showCandidate,
  TitleMatch? match,
});

_OutcomeCopy _outcomeCopy(ScreenshotReport report) {
  final jobRejection = report.jobRejection;
  if (jobRejection == InspectionRejection.scaleOutOfRange ||
      jobRejection == InspectionRejection.markerPeaksOverflow) {
    final short = inspectionRejectionLabel(jobRejection!);
    return (
      headline: 'Latest screenshot not recognised: $short',
      nextStep:
          'Take another screenshot. If this keeps happening, '
          'restart Targrid.',
      showCandidate: false,
      match: null,
    );
  }
  return switch (report.end) {
    ScanRejected(reason: ScanRejectReason.noMarker) => (
      headline: 'No item in the latest screenshot',
      nextStep: "Open an item's inspect window, then take a screenshot.",
      showCandidate: false,
      match: null,
    ),
    ScanRejected(reason: ScanRejectReason.multipleWindows) => (
      headline: 'More than one inspect window is open',
      nextStep: 'Close the others, then take another screenshot.',
      showCandidate: false,
      match: null,
    ),
    ScanRejected(reason: ScanRejectReason.incompleteName) => (
      headline: "The item's name is covered or cut off",
      nextStep: 'Show the whole name, then take another screenshot.',
      showCandidate: false,
      match: null,
    ),
    ScanFailed(failure: ScanFailure(code: ScanFailureCode.imageDecodeFailed)) =>
      (
        headline: "The latest screenshot couldn't be opened",
        nextStep: 'Take another screenshot.',
        showCandidate: false,
        match: null,
      ),
    ScanRejected(:final reason, :final outcome)
        when reason == ScanRejectReason.belowSimilarity ||
            reason == ScanRejectReason.ambiguous ||
            reason == ScanRejectReason.titleTooShort ||
            reason == ScanRejectReason.uiChrome =>
      (
        headline:
            'Latest screenshot not recognised: '
            '${scanRejectReasonLabel(reason)}',
        nextStep: 'Take another screenshot or pick the item by name.',
        showCandidate: true,
        match: outcome?.match,
      ),
    ScanRejected(:final reason)
        when reason == ScanRejectReason.emptyCatalog ||
            reason == ScanRejectReason.catalogUnavailable =>
      (
        headline:
            'Latest screenshot not recognised: '
            '${scanRejectReasonLabel(reason)}',
        nextStep:
            'Refresh item data in Settings, then take another screenshot.',
        showCandidate: false,
        match: null,
      ),
    ScanRejected(:final reason) => (
      headline:
          'Latest screenshot not recognised: '
          '${scanRejectReasonLabel(reason)}',
      nextStep:
          'Take another screenshot. If this keeps happening, '
          'restart Targrid.',
      showCandidate: false,
      match: null,
    ),
    ScanFailed(:final failure) => (
      headline:
          'Latest screenshot not recognised: '
          '${scanFailureCodeLabel(failure.code)}',
      nextStep:
          'Take another screenshot. If this keeps happening, '
          'restart Targrid.',
      showCandidate: false,
      match: null,
    ),
    ScanAccepted() || ScanSuperseded() => (
      headline: 'Latest screenshot not recognised: item reader error',
      nextStep:
          'Take another screenshot. If this keeps happening, '
          'restart Targrid.',
      showCandidate: false,
      match: null,
    ),
  };
}

/// The scan evidence as a flat section of the Scanner's main column.
///
/// Scrolls with the column and has no frame or scroll view of its own.
class ScanEvidenceSection extends StatelessWidget {
  /// Creates the section over [scanner], [catalog], and [screenshotStatus].
  const ScanEvidenceSection({
    super.key,
    required this.scanner,
    required this.catalog,
    required this.screenshotStatus,
  });

  /// The screenshot scanner whose checking state and reports are shown.
  final ScreenshotScanner scanner;

  /// The catalog the item names come from.
  final CatalogController catalog;

  /// The current screenshot folder status used for empty-state instructions.
  final ValueListenable<ScreenshotInputReport> screenshotStatus;

  @override
  Widget build(BuildContext context) => ScannerSection(
    title: 'Scan evidence',
    subtitle: scanEvidenceSubtitle,
    child: ScanEvidenceBody(
      scanner: scanner,
      catalog: catalog,
      screenshotStatus: screenshotStatus,
    ),
  );
}

/// The report whose evidence the panel shows: the last accepted scan, else
/// the newest published one.
ScreenshotReport? _shown(ScreenshotScanner scanner) =>
    scanner.lastAcceptedReport ?? scanner.latestReport;

/// The evidence entry the panel shows for [report].
InspectionEvidence? shownEvidence(ScreenshotReport report) =>
    switch (report.end) {
      ScanAccepted(:final outcome) => outcome.evidence,
      ScanRejected(:final displayEvidence) => displayEvidence,
      ScanFailed() || ScanSuperseded() => null,
    };

bool _hasCrop(InspectionEvidence entry) =>
    entry.cropWidth > 0 &&
    entry.cropHeight > 0 &&
    entry.crop.length == entry.cropWidth * entry.cropHeight;

Uint8List _grayToRgba(Uint8List gray) {
  final rgba = Uint8List(gray.length * 4);
  for (var i = 0; i < gray.length; i++) {
    final j = i * 4;
    rgba[j] = rgba[j + 1] = rgba[j + 2] = gray[i];
    rgba[j + 3] = 255;
  }
  return rgba;
}

String _endLabel(ScanEnd end) => switch (end) {
  ScanAccepted() => 'Accepted',
  ScanRejected() => 'Rejected',
  ScanFailed() => 'Failed',
  ScanSuperseded() => 'Superseded',
};

String _endWord(String logName) => switch (logName) {
  'accepted' => 'Accepted',
  'rejected' => 'Rejected',
  'failed' => 'Failed',
  'superseded' => 'Superseded',
  _ => logName,
};

String _score(double value) => value.toStringAsFixed(2);

String _ms(double value) => value == value.roundToDouble()
    ? '${value.round()} ms'
    : '${value.toStringAsFixed(1)} ms';

/// The evidence rows of Diagnostics: note scan details if a newer scan was not
/// accepted, shown scan evidence, and one set of save-to-answer timings for
/// the newest saved screenshot.
List<Widget> _evidenceRows(
  BuildContext context,
  CatalogController catalog,
  ScreenshotReport shown,
  ScreenshotReport? latest,
  ui.Image? image,
) => [
  if (latest != null && latest.receipt.arrivalId != shown.receipt.arrivalId)
    ..._noteDetails(context, latest),
  ..._shownDetails(context, catalog, shown, image),
  if (latest != null) ...[
    const SizedBox(height: 10),
    Text(
      'Timings • Scan #${latest.receipt.arrivalId}',
      key: const Key('scan-timings-label'),
      style: Theme.of(context).textTheme.titleSmall,
    ),
    ..._timings(latest),
  ],
];

/// Code, OCR text and marker score of the note scan [report].
List<Widget> _noteDetails(BuildContext context, ScreenshotReport report) {
  final entry = shownEvidence(report);
  final code = switch (report.end) {
    ScanRejected(:final reason) => report.jobRejection?.name ?? reason.logCode,
    ScanFailed(:final failure) => failure.code.logCode,
    ScanAccepted() || ScanSuperseded() => null,
  };
  return [
    Text(
      'Last scan • Scan #${report.receipt.arrivalId}',
      style: Theme.of(context).textTheme.titleSmall,
    ),
    if (code != null) Text('Code: $code', key: const Key('scan-note-code')),
    if (entry != null) ...[
      Text(
        'OCR text: ${entry.text.isEmpty ? '(empty)' : entry.text}',
        key: const Key('scan-note-text'),
      ),
      Text(
        'Marker score ${_score(entry.markerScore)}',
        key: const Key('scan-note-marker'),
      ),
    ] else if (report.bestMarkerScore case final double score)
      Text('Marker score ${_score(score)}', key: const Key('scan-note-marker')),
    const Divider(height: 24),
  ];
}

/// End state, marker score, crop, OCR text, candidates, item ID and code of
/// the shown [report].
List<Widget> _shownDetails(
  BuildContext context,
  CatalogController catalog,
  ScreenshotReport report,
  ui.Image? image,
) {
  final entry = shownEvidence(report);
  final match = switch (report.end) {
    ScanAccepted(:final outcome) => outcome.match,
    ScanRejected(:final outcome) => outcome?.match,
    ScanFailed() || ScanSuperseded() => null,
  };
  return [
    Text(
      'Scan #${report.receipt.arrivalId}',
      style: Theme.of(context).textTheme.titleSmall,
    ),
    Text(_endLabel(report.end), key: const Key('scan-end')),
    if (entry != null)
      ..._entry(entry, image)
    else if (report.bestMarkerScore case final double score)
      ..._noEntry(score),
    ..._candidates(catalog, match, accepted: report.end is ScanAccepted),
    ...switch (report.end) {
      ScanAccepted(:final itemId) => [
        Text('Item ID: $itemId', key: const Key('scan-item-id')),
      ],
      ScanRejected(:final reason) => [
        Text(
          'Code: ${report.jobRejection?.name ?? reason.logCode}',
          key: const Key('scan-reason-code'),
        ),
      ],
      ScanFailed(:final failure) => [
        Text(
          'Code: ${failure.code.logCode}',
          key: const Key('scan-reason-code'),
        ),
        Text(failure.message, key: const Key('scan-failure-message')),
      ],
      ScanSuperseded() => const <Widget>[],
    },
  ];
}

List<Widget> _candidates(
  CatalogController catalog,
  TitleMatch? match, {
  required bool accepted,
}) {
  final bestId = match?.bestId;
  if (match == null || bestId == null) return const [];
  return [
    Text(
      accepted
          ? 'Best: ${_itemLabel(catalog, bestId)} ${_score(match.bestScore)}'
          : 'Best candidate (not accepted): ${_itemLabel(catalog, bestId)} '
                '${_score(match.bestScore)}',
      key: const Key('scan-best'),
    ),
    if (match.runnerUpId case final String runnerUp)
      Text(
        'Runner-up: ${_itemLabel(catalog, runnerUp)} '
        '${_score(match.runnerUpScore)}',
        key: const Key('scan-runner-up'),
      ),
    Text('Margin ${_score(match.margin)}', key: const Key('scan-margin')),
  ];
}

List<Widget> _entry(InspectionEvidence entry, ui.Image? image) => [
  Text(
    'Marker score ${_score(entry.markerScore)}',
    key: const Key('scan-marker'),
  ),
  const SizedBox(height: 6),
  if (image != null)
    Align(
      alignment: Alignment.centerLeft,
      child: SizedBox(
        width: 200,
        child: AspectRatio(
          aspectRatio: image.width / image.height,
          child: RawImage(
            key: const Key('scan-crop-image'),
            image: image,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.none,
          ),
        ),
      ),
    )
  else
    Text(
      _hasCrop(entry) ? 'Decoding title crop…' : 'No title crop',
      key: const Key('scan-crop-placeholder'),
    ),
  const SizedBox(height: 6),
  Text(
    'OCR text: ${entry.text.isEmpty ? '(empty)' : entry.text}',
    key: const Key('scan-text'),
  ),
];

/// The evidence rows of a scan that produced no entry, such as `noMarker`.
List<Widget> _noEntry(double bestMarkerScore) => [
  Text(
    'Best marker score ${_score(bestMarkerScore)} (no entry)',
    key: const Key('scan-marker'),
  ),
  const SizedBox(height: 6),
  const Text('No title crop', key: Key('scan-crop-placeholder')),
  const SizedBox(height: 6),
  const Text('OCR text: (none)', key: Key('scan-text')),
];

List<Widget> _timings(ScreenshotReport report) {
  final timing = report.timing;
  final futureSave = timing?.futureSave ?? false;
  Text stage(String key, String label, double? value) => Text(
    value == null ? '$label absent' : '$label ${_ms(value)}',
    key: Key(key),
  );
  return [
    Text(
      futureSave
          ? "The file's saved time is later than its arrival, "
                'so no times are shown'
          : 'Counted from when the screenshot file was saved',
      key: const Key('scan-timing-intro'),
    ),
    stage('scan-timing-received', 'Received', timing?.receivedMs),
    stage('scan-timing-vision', 'Vision', timing?.visionMs),
    stage('scan-timing-matching', 'Matching', timing?.matchingMs),
    stage('scan-timing-total', 'Total', timing?.totalMs),
  ];
}

/// The plain recent row: the item name or plain reason.
String _recentRowText(
  CatalogController catalog,
  ScreenshotRecentSummary summary,
) {
  if (summary.itemId case final String itemId) {
    return summary.itemName ?? _itemNameIn(catalog, itemId);
  }
  if (summary.rejectReason case final ScanRejectReason reason) {
    return screenshotRejectShortLabel(
      reason,
      jobRejection: summary.jobRejection,
    );
  }
  if (summary.failureCode case final ScanFailureCode code) {
    return scanFailureCodeLabel(code);
  }
  return 'item reader error';
}

/// The Diagnostics recent row: the end state and the total.
String _recentDetail(ScreenshotRecentSummary summary) {
  final total = summary.totalMs == null ? 'no total' : _ms(summary.totalMs!);
  return '#${summary.arrivalId} ${_endWord(summary.end)} · $total';
}

String _itemNameIn(CatalogController catalog, String id) =>
    catalog.snapshot?.items[id]?.name ?? id;

String _itemLabel(CatalogController catalog, String id) {
  final name = catalog.snapshot?.items[id]?.name;
  return name == null ? id : '$name ($id)';
}
