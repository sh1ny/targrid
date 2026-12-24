/// Reusable headless driver for offline screenshot report tests.
library;

import 'dart:typed_data';

import 'package:targrid/application/scan_epoch.dart';
import 'package:targrid/application/scan_input.dart';
import 'package:targrid/data/vision/inspection_evidence.dart';
import 'package:targrid/data/vision/inspection_geometry.dart';
import 'package:targrid/data/vision/vision_image.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/title_matching.dart';

/// Builds a tiny 1x1 BGRX [VisionImage] tagged with [tag].
VisionImage tinyVisionImage(int tag) => VisionImage(
  Uint8List.fromList([tag, tag + 1, tag + 2, 255]),
  width: 1,
  height: 1,
  stride: 4,
  channels: 4,
);

/// Builds synthetic [InspectionEvidence] for an invented title.
InspectionEvidence syntheticEvidence({
  required String text,
  double markerScore = 0.95,
  InspectionFirReading fir = const InspectionFirReading(
    reason: InspectionFirReason.iconAbsent,
    score: 0.12,
  ),
  Uint8List? crop,
  int cropWidth = 8,
  int cropHeight = 4,
}) => InspectionEvidence(
  markerScore: markerScore,
  markerX: 12,
  markerY: 16,
  titleRect: const TitleRegion(x: 24, y: 16, width: 120, height: 18),
  titleStatus: InspectionTitleStatus.read,
  fir: fir,
  text: text,
  crop: crop ?? Uint8List.fromList([10, 20, 30, 40]),
  cropWidth: cropWidth,
  cropHeight: cropHeight,
  cropDownscaled: false,
  qpcMarker: 1,
  qpcTitle: 2,
  qpcPreprocess: 3,
  qpcOcr: 4,
);

/// Builds a synthetic full-client [InspectionRecognised] answer.
InspectionRecognised syntheticRecognised({
  required List<InspectionEvidence> evidence,
  double bestMarkerScore = 0.95,
}) => InspectionRecognised(
  kind: InspectionFrameKind.fullClient,
  scale: 1,
  bestMarkerScore: bestMarkerScore,
  evidence: evidence,
);

/// Builds a small [TitleMatchIndex] from invented `(id, name)` entries.
TitleMatchIndex syntheticTitleIndex(
  Map<String, String> items, {
  GameMode mode = GameMode.pvp,
  String revision = 'rev-1',
}) => TitleMatchIndex.build(
  CatalogSnapshot(
    mode: mode,
    revision: revision,
    observedAt: DateTime.utc(2026, 12, 23),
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
  ),
);

/// Controlled clock and epoch source for deterministic offline driver runs.
final class ControlledScanClock {
  /// Creates a clock starting at [utc], [elapsedMicros], and [epoch].
  ControlledScanClock({
    required this.utc,
    this.elapsedMicros = 0,
    this.epoch = const ScanEpoch(0, 0),
  });

  /// Current wall-clock UTC reading.
  DateTime utc;

  /// Current monotonic elapsed microseconds reading.
  int elapsedMicros;

  /// Current scan epoch reading.
  ScanEpoch epoch;

  DateTime readUtc() => utc;

  int readElapsedMicros() => elapsedMicros;

  ScanEpoch readEpoch() => epoch;

  /// The [ScanRunContext] wired to this controlled clock.
  ScanRunContext get runContext => ScanRunContext(
    utcNow: readUtc,
    elapsedMicros: readElapsedMicros,
    readEpoch: readEpoch,
  );
}
