/// The inspection recognition job: finds inspection markers in a captured
/// frame and reads each one's title, inside the vision worker.
///
/// Parameters and results are small sendable value types. Nothing a result
/// holds refers to a frame, a lent view or native memory.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import '../../domain/title_matching.dart' show recognitionGates;
import 'inspection_evidence.dart';
import 'inspection_geometry.dart';
import 'inspection_title_crop.dart';
import 'marker_template.dart' show markerTemplateName, firTemplateName;
import 'vision_job.dart';
import 'vision_primitives.dart'
    show TemplatePeak, visionInterArea, visionInterCubic;
import 'vision_runtime.dart';

export 'inspection_evidence.dart';

/// Most correlation peaks the native scan may list before it reports overflow.
const int _peakCap = 4096;

/// Most inspections read from one frame, after suppression.
const int _maxPeaks = 8;

/// Native status of `BGV_ERR_OVERFLOW`.
const int _nativeOverflow = -6;

/// Most scaled marker templates the job keeps.
const int _templateCacheSize = 4;

/// Inverted binary threshold applied to the title crop.
const int _titleThreshold = 120;

/// Top-level factory for [InspectionRecognitionJob]; the worker builds its job
/// once from a function like this.
VisionJob<InspectionRequest, InspectionRecognition>
inspectionRecognitionJobFactory() => InspectionRecognitionJob();

/// Finds inspection markers and reads their titles.
///
/// The job lives as long as its worker and keeps up to four scaled templates
/// per asset, evicting the oldest first.
final class InspectionRecognitionJob
    implements VisionJob<InspectionRequest, InspectionRecognition> {
  /// Creates a job. [cropByteLimit] caps the crop copy of each evidence entry;
  /// only tests lower it.
  InspectionRecognitionJob({this.cropByteLimit = inspectionCropByteLimit});

  /// The most bytes an evidence crop may hold.
  final int cropByteLimit;

  /// Scaled templates by side, in insertion order.
  final Map<int, VisionImage> _templates = {};

  /// Scaled check templates, independent of the marker cache.
  final Map<int, VisionImage?> _firTemplates = {};

  VisionImage? _verifiedFirTemplate;

  @override
  InspectionRecognition run(
    VisionJobContext context,
    VisionJobInput input,
    InspectionRequest params,
  ) => input.withImage((frame) => _recognise(context, frame, params));

  InspectionRecognition _recognise(
    VisionJobContext context,
    VisionImage frame,
    InspectionRequest request,
  ) {
    final marker = context.templates[markerTemplateName];
    if (marker == null) {
      throw StateError('Vision template "$markerTemplateName" is missing.');
    }
    final firTemplate = context.templates[firTemplateName];
    if (firTemplate == null) {
      throw StateError('Vision template "$firTemplateName" is missing.');
    }
    if (!identical(_verifiedFirTemplate, firTemplate.image)) {
      if (!_hasVariance(firTemplate.image)) {
        throw StateError(
          'Vision template "$firTemplateName" is constant or invalid.',
        );
      }
      _firTemplates.clear();
      _verifiedFirTemplate = firTemplate.image;
    }
    final scale = processingScale(request.clientWidth, request.clientHeight);
    final side = scaledTemplateSize(scale);
    if (side < 2 || side > frame.width || side > frame.height) {
      return InspectionRejected(
        kind: request.kind,
        scale: scale,
        reason: InspectionRejection.scaleOutOfRange,
      );
    }

    final gray = _value(context.toGray(frame, rgbOrder: false));
    final template = _scaledTemplate(context, marker.image, side);

    // Both frame kinds share one search; only the result keeps the kind.
    final peaks = context.matchTemplatePeaks(
      gray,
      template,
      recognitionGates.markerScore,
      _peakCap,
    );
    if (peaks case VisionFailed(
      failure: VisionNativeFailure(status: _nativeOverflow),
    )) {
      return InspectionRejected(
        kind: request.kind,
        scale: scale,
        reason: InspectionRejection.markerPeaksOverflow,
      );
    }
    final listed = _value(peaks);
    // With no peak the best match is asked once, so the result still reports
    // the best score observed.
    final best = listed.isEmpty
        ? _value(context.matchTemplate(gray, template)).score
        : listed.map((p) => p.score).reduce(math.max);
    final qpcMarker = context.qpcNow();

    if (request.screenshotPolicy) {
      return _recogniseScreenshot(
        context,
        frame,
        gray,
        firTemplate.image,
        request,
        listed: listed,
        side: side,
        scale: scale,
        best: best,
        qpcMarker: qpcMarker,
      );
    }

    final found = suppressPeaks(
      [
        for (final TemplatePeak p in listed)
          PeakCandidate(x: p.x, y: p.y, score: p.score),
      ],
      side,
      side,
      maxPeaks: _maxPeaks,
    );

    return InspectionRecognised(
      kind: request.kind,
      scale: scale,
      bestMarkerScore: best,
      evidence: List.unmodifiable([
        for (final peak in found)
          _readTitle(
            context,
            frame,
            gray,
            firTemplate.image,
            peak,
            side: side,
            scale: scale,
            qpcMarker: qpcMarker,
          ),
      ]),
    );
  }

  InspectionRecognition _recogniseScreenshot(
    VisionJobContext context,
    VisionImage frame,
    VisionImage gray,
    VisionImage firTemplate,
    InspectionRequest request, {
    required List<TemplatePeak> listed,
    required int side,
    required double scale,
    required double best,
    required int qpcMarker,
  }) {
    if (listed.isEmpty) {
      return InspectionRecognised(
        kind: request.kind,
        scale: scale,
        bestMarkerScore: best,
        evidence: const [],
      );
    }
    // Check every distinct peak until ambiguity is established (C6), rather
    // than truncating to the live 8-peak cap before structural checks.
    final distinct = suppressPeaks(
      [
        for (final TemplatePeak p in listed)
          PeakCandidate(x: p.x, y: p.y, score: p.score),
      ],
      side,
      side,
      maxPeaks: listed.length,
    );
    final inspectStarts = <PeakCandidate>[];
    for (final peak in distinct) {
      if (_isInspectHeaderStart(frame, peak, scale)) {
        inspectStarts.add(peak);
        if (inspectStarts.length >= 2) {
          return InspectionRejected(
            kind: request.kind,
            scale: scale,
            reason: InspectionRejection.multipleWindows,
            bestMarkerScore: best,
          );
        }
      }
    }
    if (inspectStarts.isEmpty) {
      return InspectionRecognised(
        kind: request.kind,
        scale: scale,
        bestMarkerScore: best,
        evidence: const [],
      );
    }
    final peak = inspectStarts.single;
    final plan = planTitleRegion(
      markerX: peak.x,
      markerY: peak.y,
      scaledWidth: side,
      scaledHeight: side,
      scale: scale,
      frameWidth: frame.width,
      frameHeight: frame.height,
    );
    final closeButton = plan.needsProbe
        ? _value(
            context.findInRangeRow(
              frame,
              plan.probeRow,
              plan.probeStartX,
              closeButtonBgrLo,
              closeButtonBgrHi,
            ),
          )
        : null;
    final occluderRight = closeButton != null
        ? math.min(frame.width, closeButton + (12 * scale).round())
        : frame.width;
    for (final other in distinct) {
      if (identical(other, peak)) continue;
      if (_isOccludedInspectHeaderStart(
        frame,
        other,
        peak,
        occluderRight,
        scale,
      )) {
        return InspectionRejected(
          kind: request.kind,
          scale: scale,
          reason: InspectionRejection.multipleWindows,
          bestMarkerScore: best,
        );
      }
    }
    if (!plan.needsProbe) {
      return InspectionRejected(
        kind: request.kind,
        scale: scale,
        reason: InspectionRejection.incompleteName,
        bestMarkerScore: best,
      );
    }
    if (!_isTitleStripIntact(frame, peak, plan, closeButton, scale)) {
      return InspectionRejected(
        kind: request.kind,
        scale: scale,
        reason: InspectionRejection.incompleteName,
        bestMarkerScore: best,
      );
    }
    final evidence = _readTitle(
      context,
      frame,
      gray,
      firTemplate,
      peak,
      side: side,
      scale: scale,
      qpcMarker: qpcMarker,
      hasPreprobedCloseButton: true,
      preprobedCloseButton: closeButton,
    );
    return InspectionRecognised(
      kind: request.kind,
      scale: scale,
      bestMarkerScore: best,
      evidence: List.unmodifiable([evidence]),
    );
  }

  /// The marker scaled to [side] pixels, from the cache when present.
  VisionImage _scaledTemplate(
    VisionJobContext context,
    VisionImage marker,
    int side,
  ) {
    final cached = _templates[side];
    if (cached != null) return cached;
    final scaled = _rescale(context, marker, side, side);
    _templates[side] = scaled;
    if (_templates.length > _templateCacheSize) {
      _templates.remove(_templates.keys.first);
    }
    return scaled;
  }

  // Caches unusable resized templates too, without ever submitting them to NCC.
  VisionImage? _scaledFirTemplate(
    VisionJobContext context,
    VisionImage image,
    int side,
  ) {
    if (_firTemplates.containsKey(side)) return _firTemplates[side];
    final scaled = _rescale(context, image, side, side);
    final usable = _hasVariance(scaled) ? scaled : null;
    _firTemplates[side] = usable;
    if (_firTemplates.length > _templateCacheSize) {
      _firTemplates.remove(_firTemplates.keys.first);
    }
    return usable;
  }

  InspectionEvidence _readTitle(
    VisionJobContext context,
    VisionImage frame,
    VisionImage gray,
    VisionImage firTemplate,
    PeakCandidate peak, {
    required int side,
    required double scale,
    required int qpcMarker,
    bool hasPreprobedCloseButton = false,
    int? preprobedCloseButton,
  }) {
    final fir = readInspectionFir(
      frame: frame,
      gray: gray,
      markerX: peak.x,
      markerY: peak.y,
      scale: scale,
      match: (region, firSide) {
        final scaled = _scaledFirTemplate(context, firTemplate, firSide);
        if (scaled == null) return null;
        return _value(context.matchTemplate(_grayRegion(gray, region), scaled));
      },
    );
    final plan = planTitleRegion(
      markerX: peak.x,
      markerY: peak.y,
      scaledWidth: side,
      scaledHeight: side,
      scale: scale,
      frameWidth: frame.width,
      frameHeight: frame.height,
    );
    InspectionEvidence empty(TitleRegion region, int qpc) => InspectionEvidence(
      markerScore: peak.score,
      markerX: peak.x,
      markerY: peak.y,
      titleRect: region,
      titleStatus: InspectionTitleStatus.emptyTitleRegion,
      fir: fir,
      text: '',
      crop: Uint8List(0),
      cropWidth: 0,
      cropHeight: 0,
      cropDownscaled: false,
      qpcMarker: qpcMarker,
      qpcTitle: qpc,
      qpcPreprocess: qpc,
      qpcOcr: qpc,
    );
    if (!plan.needsProbe) return empty(plan.unprobed, context.qpcNow());

    final closeButton = hasPreprobedCloseButton
        ? preprobedCloseButton
        : _value(
            context.findInRangeRow(
              frame,
              plan.probeRow,
              plan.probeStartX,
              closeButtonBgrLo,
              closeButtonBgrHi,
            ),
          );
    final region = plan.narrow(closeButton);
    final qpcTitle = context.qpcNow();
    if (region.isEmpty) return empty(region, qpcTitle);

    final crop = _copyRegion(frame, region);
    final factor = 2 / scale;
    final enlarged = _rescale(
      context,
      crop,
      math.max(1, (crop.width * factor).truncate()),
      math.max(1, (crop.height * factor).truncate()),
    );
    final binary = _value(
      context.thresholdBinaryInv(
        _value(context.toGray(enlarged, rgbOrder: false)),
        _titleThreshold,
        255,
      ),
    );
    final bounded = boundTitleMargin(binary);
    final qpcPreprocess = context.qpcNow();
    // A title without foreground is not sent to OCR, which can invent text
    // on a blank image; its white crop is still kept as evidence.
    final (title, text) = switch (bounded) {
      TitleWithForeground(:final image) => (
        image,
        _value(context.recognise(image)).text.trim(),
      ),
      BlankTitle() => (binary, ''),
    };
    final qpcOcr = context.qpcNow();

    final preview = _preview(context, title);
    return InspectionEvidence(
      markerScore: peak.score,
      markerX: peak.x,
      markerY: peak.y,
      titleRect: region,
      titleStatus: InspectionTitleStatus.read,
      fir: fir,
      text: text,
      crop: preview.image.bytes.sublist(
        0,
        preview.image.width * preview.image.height,
      ),
      cropWidth: preview.image.width,
      cropHeight: preview.image.height,
      cropDownscaled: preview.downscaled,
      qpcMarker: qpcMarker,
      qpcTitle: qpcTitle,
      qpcPreprocess: qpcPreprocess,
      qpcOcr: qpcOcr,
    );
  }

  /// [image] itself when it fits [cropByteLimit], else an area-shrunk copy.
  ({VisionImage image, bool downscaled}) _preview(
    VisionJobContext context,
    VisionImage image,
  ) {
    final pixels = image.width * image.height;
    if (pixels <= cropByteLimit) return (image: image, downscaled: false);
    final shrink = math.sqrt(cropByteLimit / pixels);
    final small = _value(
      context.resize(
        image,
        math.max(1, (image.width * shrink).floor()),
        math.max(1, (image.height * shrink).floor()),
        interp: visionInterArea,
      ),
    );
    return (image: small, downscaled: true);
  }
}

/// [image] resized to [width] by [height]: area when shrinking, cubic when
/// enlarging, and untouched at the same size.
VisionImage _rescale(
  VisionJobContext context,
  VisionImage image,
  int width,
  int height,
) {
  if (width == image.width && height == image.height) return image;
  final shrinking = width < image.width || height < image.height;
  return _value(
    context.resize(
      image,
      width,
      height,
      interp: shrinking ? visionInterArea : visionInterCubic,
    ),
  );
}

// A bottom-touching subview may lack the trailing padding required by the
// descriptor contract. Copy only that bounded corner, never the whole frame.
VisionImage _grayRegion(VisionImage gray, TitleRegion region) {
  final offset = region.y * gray.stride + region.x;
  final length = gray.stride * region.height;
  if (offset + length > gray.bytes.length) return _copyRegion(gray, region);
  return VisionImage(
    Uint8List.sublistView(gray.bytes, offset, offset + length),
    width: region.width,
    height: region.height,
    stride: gray.stride,
    channels: 1,
  );
}

// Checks logical grayscale pixels, ignoring any row padding.
bool _hasVariance(VisionImage image) {
  if (image.channels != 1 || image.validate() != null) return false;
  final first = image.bytes[0];
  for (var y = 0; y < image.height; y++) {
    final offset = y * image.stride;
    for (var x = 0; x < image.width; x++) {
      if (image.bytes[offset + x] != first) return true;
    }
  }
  return false;
}

/// A tight copy of [region] of [frame], keeping the frame's channels.
VisionImage _copyRegion(VisionImage frame, TitleRegion region) {
  final channels = frame.channels;
  final rowBytes = region.width * channels;
  final bytes = Uint8List(rowBytes * region.height);
  for (var row = 0; row < region.height; row++) {
    final start = (region.y + row) * frame.stride + region.x * channels;
    bytes.setRange(row * rowBytes, (row + 1) * rowBytes, frame.bytes, start);
  }
  return VisionImage(
    bytes,
    width: region.width,
    height: region.height,
    stride: rowBytes,
    channels: channels,
  );
}

/// The value of [result], or a [VisionJobAbort] carrying its typed failure.
T _value<T>(VisionResult<T> result) => switch (result) {
  VisionOk(:final value) => value,
  VisionFailed(:final failure) => throw VisionJobAbort(failure),
};

/// Pixel luma and chroma sampled directly from [frame] at ([x], [y]).
(int luma, int chroma) _pixelLumaChroma(VisionImage frame, int x, int y) {
  final off = y * frame.stride + x * frame.channels;
  if (frame.channels == 1) {
    return (frame.bytes[off], 0);
  }
  final b = frame.bytes[off];
  final g = frame.bytes[off + 1];
  final r = frame.bytes[off + 2];
  final luma = (29 * b + 150 * g + 77 * r) >> 8;
  final hi = math.max(r, math.max(g, b));
  final lo = math.min(r, math.min(g, b));
  return (luma, hi - lo);
}

bool _isTitleBarSlate(
  VisionImage frame,
  int x,
  int y, {
  int minLuma = 14,
  int maxLuma = 38,
  int maxChroma = 16,
}) {
  final (luma, chroma) = _pixelLumaChroma(frame, x, y);
  return luma >= minLuma && luma <= maxLuma && chroma <= maxChroma;
}

/// Whether [peak] sits at the start of an inspect window header: a dark slate
/// title strip with a dark gap directly below it and a dark 3D preview region
/// beneath the secondary category/weight row.
///
/// Container grids, trader screens, flea listings, and lower-panel icons fail
/// this check without copying the frame. When a foreground window cascades
/// diagonally over the right side of a background inspect window, the left
/// column directly beneath the visible background marker still preserves the
/// dark gap and dark preview fragment so both starts are counted.
bool _isInspectHeaderStart(
  VisionImage frame,
  PeakCandidate peak,
  double scale,
) {
  final xStart = peak.x + (20 * scale).round();
  final xEnd = math.min(frame.width, peak.x + (52 * scale).round());
  final minWidth = math.max(8, (14 * scale).round());
  if (xStart < 0 || xEnd - xStart < minWidth) return false;

  bool hasSlateStrip(int rxStart, int rxEnd, int y) {
    final x1 = math.max(0, rxStart);
    final x2 = math.min(frame.width, rxEnd);
    if (y < 0 ||
        y >= frame.height ||
        x2 - x1 < math.max(4, (4 * scale).round())) {
      return false;
    }
    var match = 0;
    final width = x2 - x1;
    for (var x = x1; x < x2; x++) {
      if (_isTitleBarSlate(frame, x, y)) match++;
    }
    return match * 4 >= width * 3;
  }

  bool hasSecondaryRow(int rxStart, int rxEnd) {
    final x1 = math.max(0, rxStart);
    final x2 = math.min(frame.width, rxEnd);
    final y1 = math.max(0, peak.y + (28 * scale).round());
    final y2 = math.min(frame.height, peak.y + (36 * scale).round());
    if (x2 - x1 < math.max(6, (8 * scale).round()) || y2 <= y1) return false;
    var lit = 0;
    var total = 0;
    for (var y = y1; y < y2; y++) {
      for (var x = x1; x < x2; x++) {
        final (luma, _) = _pixelLumaChroma(frame, x, y);
        if (luma >= 20) lit++;
        total++;
      }
    }
    return total > 0 && lit * 5 >= total;
  }

  final yTop = peak.y + (2 * scale).round();
  final yNarrowBot = peak.y + (15 * scale).round();
  final yGapStart = peak.y + (22 * scale).round();
  final yGapEnd = math.min(frame.height, peak.y + (26 * scale).round());
  final narrowX1 = peak.x + (16 * scale).round();
  final narrowX2 = peak.x + (24 * scale).round();

  bool hasDarkPatch(
    int rxStart,
    int rxEnd,
    int ryStart,
    int ryEnd,
    int maxLuma,
    int num,
    int den,
  ) {
    final x1 = math.max(0, rxStart);
    final x2 = math.min(frame.width, rxEnd);
    final y1 = math.max(0, ryStart);
    final y2 = math.min(frame.height, ryEnd);
    if (x2 - x1 < math.max(4, (4 * scale).round()) || y2 <= y1) return false;
    var dark = 0;
    var total = 0;
    for (var y = y1; y < y2; y++) {
      for (var x = x1; x < x2; x++) {
        final (luma, _) = _pixelLumaChroma(frame, x, y);
        if (luma <= maxLuma) dark++;
        total++;
      }
    }
    return total > 0 && dark * den >= total * num;
  }

  final hasStrip =
      hasSlateStrip(xStart, xEnd, yTop) ||
      (hasSlateStrip(narrowX1, narrowX2, yTop) &&
          hasSlateStrip(narrowX1, narrowX2, yNarrowBot) &&
          hasDarkPatch(narrowX1, narrowX2, yGapStart, yGapEnd, 16, 3, 4) &&
          (hasSecondaryRow(peak.x, peak.x + (20 * scale).round()) ||
              hasSecondaryRow(xStart, xEnd)));
  if (!hasStrip) {
    return false;
  }

  // Dark gap immediately below the title bar (either right of the marker or
  // in the uncovered left column directly beneath the marker).
  final leftXStart = math.max(0, peak.x);
  final leftXEnd = math.min(frame.width, peak.x + (20 * scale).round());
  final hasGap =
      hasDarkPatch(xStart, xEnd, yGapStart, yGapEnd, 16, 3, 4) ||
      hasDarkPatch(leftXStart, leftXEnd, yGapStart, yGapEnd, 16, 3, 4);
  if (!hasGap) return false;

  // Dark 3D item preview region below the secondary row (either right of the
  // marker or in the uncovered left column beneath the marker).
  final yPrevStart = peak.y + (42 * scale).round();
  final yPrevEnd = math.min(frame.height, peak.y + (66 * scale).round());
  if (yPrevStart < 0 ||
      yPrevEnd - yPrevStart < math.max(4, (8 * scale).round())) {
    return false;
  }
  final pxStart = math.max(0, peak.x + (10 * scale).round());
  final pxEnd = math.min(frame.width, peak.x + (52 * scale).round());
  return hasDarkPatch(pxStart, pxEnd, yPrevStart, yPrevEnd, 20, 7, 10) ||
      hasDarkPatch(leftXStart, leftXEnd, yPrevStart, yPrevEnd, 20, 7, 10);
}

/// Whether [peak] is a second inspect header sitting directly above [occluder]
/// whose dark gap or dark 3D preview is covered by [occluder]'s window span.
bool _isOccludedInspectHeaderStart(
  VisionImage frame,
  PeakCandidate peak,
  PeakCandidate occluder,
  int occluderRight,
  double scale,
) {
  if (peak.y >= occluder.y) return false;

  final xStart = peak.x + (20 * scale).round();
  final xEnd = math.min(frame.width, peak.x + (52 * scale).round());
  final minWidth = math.max(8, (14 * scale).round());
  if (xStart < 0 || xEnd - xStart < minWidth) return false;

  // The foreground window must horizontally cover the background header's
  // gap/preview columns and start above the bottom of its preview band.
  final yGapStart = peak.y + (22 * scale).round();
  final yGapEnd = math.min(frame.height, peak.y + (26 * scale).round());
  final yPrevEnd = math.min(frame.height, peak.y + (66 * scale).round());
  if (occluder.y >= yPrevEnd) return false;
  if (occluder.x >= xEnd || occluderRight <= peak.x) return false;

  bool hasSlateStrip(int rxStart, int rxEnd, int y) {
    final x1 = math.max(0, rxStart);
    final x2 = math.min(frame.width, rxEnd);
    if (y < 0 ||
        y >= frame.height ||
        x2 - x1 < math.max(4, (4 * scale).round())) {
      return false;
    }
    var match = 0;
    final width = x2 - x1;
    for (var x = x1; x < x2; x++) {
      if (_isTitleBarSlate(frame, x, y)) match++;
    }
    return match * 4 >= width * 3;
  }

  final yTop = peak.y + (2 * scale).round();
  final yBot = peak.y + (15 * scale).round();
  if (!hasSlateStrip(xStart, xEnd, yTop)) return false;
  if (occluder.y > yBot && !hasSlateStrip(xStart, xEnd, yBot)) return false;

  // Whenever any portion of the dark gap above the foreground window is still
  // uncovered, verify it matches an inspect header rather than a container
  // grid.
  final uncoveredGapEnd = math.min(yGapEnd, occluder.y);
  if (uncoveredGapEnd > yGapStart) {
    bool hasDarkPatch(int rxStart, int rxEnd) {
      final x1 = math.max(0, rxStart);
      final x2 = math.min(frame.width, rxEnd);
      final y1 = math.max(0, yGapStart);
      final y2 = math.min(frame.height, uncoveredGapEnd);
      if (x2 - x1 < math.max(4, (4 * scale).round()) || y2 <= y1) return false;
      var dark = 0;
      var total = 0;
      for (var y = y1; y < y2; y++) {
        for (var x = x1; x < x2; x++) {
          final (luma, _) = _pixelLumaChroma(frame, x, y);
          if (luma <= 16) dark++;
          total++;
        }
      }
      return total > 0 && dark * 4 >= total * 3;
    }

    final leftXStart = math.max(0, peak.x);
    final leftXEnd = math.min(frame.width, peak.x + (20 * scale).round());
    return hasDarkPatch(xStart, xEnd) || hasDarkPatch(leftXStart, leftXEnd);
  }

  return true;
}

/// Whether the single inspect header at [peak] has an uninterrupted title
/// strip ending at its own in-frame [closeButtonX] with no clipped glyphs.
bool _isTitleStripIntact(
  VisionImage frame,
  PeakCandidate peak,
  TitleRegionPlan plan,
  int? closeButtonX,
  double scale,
) {
  if (closeButtonX == null || closeButtonX >= frame.width) return false;
  final region = plan.narrow(closeButtonX);
  if (region.isEmpty || region.x + region.width >= frame.width) return false;

  final yTop = peak.y + (2 * scale).round();
  final yBandStart = peak.y + (1 * scale).round();
  final yBandEnd = math.min(frame.height, peak.y + (16 * scale).round());
  if (yTop < 0 ||
      yBandStart < 0 ||
      yBandEnd <= yTop ||
      yBandEnd >= frame.height) {
    return false;
  }

  final scanEnd = math.min(
    frame.width,
    closeButtonX - math.max(2, (6 * scale).round()),
  );
  if (scanEnd <= plan.probeStartX) return false;

  // 1. Top margin continuity across the full strip up to the close button.
  final maxTopBreak = math.max(2, (2 * scale).round());
  var topBreakRun = 0;
  final bandHeight = yBandEnd - yBandStart;
  for (var x = plan.probeStartX; x < scanEnd; x++) {
    final topIsSlate = _isTitleBarSlate(
      frame,
      x,
      yTop,
      minLuma: 12,
      maxLuma: 42,
      maxChroma: 18,
    );
    if (topIsSlate) {
      topBreakRun = 0;
    } else {
      topBreakRun++;
      if (topBreakRun >= maxTopBreak) return false;

      // 2. Thin vertical border detection across the full title-bar height:
      // even a 1 px window border breaks the top slate padding (where normal
      // glyphs never reach) and spans the strip height.
      var nonSlateRows = 0;
      for (var y = yBandStart; y < yBandEnd; y++) {
        if (!_isTitleBarSlate(
          frame,
          x,
          y,
          minLuma: 12,
          maxLuma: 42,
          maxChroma: 18,
        )) {
          nonSlateRows++;
        }
      }
      if (nonSlateRows * 4 >= bandHeight * 3) {
        return false;
      }
    }
  }

  // 3. Cover starting below yTop (hiding glyphs without touching the top
  // margin): detect wide dark/colored/solid-bright horizontal runs inside the
  // narrowed title text band (stopping before the right-side window controls).
  final yTextStart = math.max(yTop + 1, peak.y + (4 * scale).round());
  final yTextEnd = math.min(frame.height, peak.y + (14 * scale).round());
  final textEnd = math.min(scanEnd, region.x + region.width);
  final maxDarkCoverRun = math.max(8, (12 * scale).round());
  final maxBrightCoverRun = math.max(36, (40 * scale).round());
  for (var y = yTextStart; y < yTextEnd; y++) {
    var darkOrColorRun = 0;
    var brightRun = 0;
    for (var x = plan.probeStartX; x < textEnd; x++) {
      final (luma, chroma) = _pixelLumaChroma(frame, x, y);
      if (luma <= 10 || chroma > 28) {
        darkOrColorRun++;
        if (darkOrColorRun >= maxDarkCoverRun) return false;
      } else {
        darkOrColorRun = 0;
      }
      if (luma >= 60) {
        brightRun++;
        if (brightRun >= maxBrightCoverRun) return false;
      } else {
        brightRun = 0;
      }
    }
  }

  // 4. Verify the close button belongs to this inspect window (dark gap
  // continues directly below the strip near the close control; a slate
  // container overlapping the title's right end has grid cells there instead).
  final yGapStart = peak.y + (21 * scale).round();
  final yGapEnd = math.min(frame.height, peak.y + (24 * scale).round());
  final closeGapStart = math.max(
    plan.probeStartX,
    closeButtonX - (36 * scale).round(),
  );
  final closeGapEnd = math.min(
    frame.width,
    closeButtonX - math.max(2, (6 * scale).round()),
  );
  if (yGapStart >= 0 &&
      yGapEnd > yGapStart &&
      closeGapEnd - closeGapStart >= math.max(6, (8 * scale).round())) {
    var dark = 0;
    var total = 0;
    for (var y = yGapStart; y < yGapEnd; y++) {
      for (var x = closeGapStart; x < closeGapEnd; x++) {
        final (luma, _) = _pixelLumaChroma(frame, x, y);
        if (luma <= 20) dark++;
        total++;
      }
    }
    if (total > 0 && dark * 4 < total * 3) return false;
  }

  // 5. Check for clipped glyph pixels touching the right edge of the narrowed
  // title region.
  final xEdge = region.x + region.width - 1;
  if (xEdge > region.x && xEdge + 1 < frame.width) {
    final yClipStart = math.max(0, region.y + (4 * scale).round());
    final yClipEnd = math.min(
      frame.height,
      region.y + region.height - (2 * scale).round(),
    );
    for (var y = yClipStart; y < yClipEnd; y++) {
      final (l1, _) = _pixelLumaChroma(frame, xEdge, y);
      final (l2, _) = _pixelLumaChroma(frame, xEdge + 1, y);
      if (l1 >= 120 && l2 >= 120) return false;
    }
  }
  return true;
}
