@Timeout(Duration(seconds: 15))
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:targrid/application/scan_epoch.dart';
import 'package:targrid/application/scan_input.dart';
import 'package:targrid/application/scan_result.dart';
import 'package:targrid/data/vision/inspection_evidence.dart';
import 'package:targrid/data/vision/inspection_geometry.dart';
import 'package:targrid/data/vision/scan_image.dart';
import 'package:targrid/data/vision/vision_image.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/title_matching.dart';

import '../../application/support/fake_scan_ports.dart';
import '../../qualification/support/scan_input.dart';

/// Builds a tiny asymmetric RGB image with distinct contrasting corners:
/// - top-left: pure red (255, 0, 0)
/// - top-right: pure green (0, 255, 0)
/// - bottom-left: pure blue (0, 0, 255)
/// - bottom-right: bright yellow (255, 255, 0)
img.Image _asymmetricCornersImage({int width = 12, int height = 8}) {
  final image = img.Image(width: width, height: height, numChannels: 3);
  final halfW = width ~/ 2;
  final halfH = height ~/ 2;
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      if (y < halfH && x < halfW) {
        image.setPixelRgb(x, y, 255, 0, 0);
      } else if (y < halfH && x >= halfW) {
        image.setPixelRgb(x, y, 0, 255, 0);
      } else if (y >= halfH && x < halfW) {
        image.setPixelRgb(x, y, 0, 0, 255);
      } else {
        image.setPixelRgb(x, y, 255, 255, 0);
      }
    }
  }
  return image;
}

/// Constructs a valid PNG IHDR chunk claiming [width] x [height] without
/// allocating a full pixel buffer, to prove header bounds are checked before
/// allocation.
Uint8List _overLimitPngHeader(int width, int height) {
  final base = img.encodePng(img.Image(width: 2, height: 2));
  final copy = Uint8List.fromList(base);
  final view = ByteData.sublistView(copy);
  // PNG signature is 8 bytes; IHDR length (4) + "IHDR" (4) = offset 16.
  view.setUint32(16, width, Endian.big);
  view.setUint32(20, height, Endian.big);
  return copy;
}

List<int> _bgrAt(VisionImage image, int x, int y) {
  final offset = y * image.stride + x * image.channels;
  return [
    image.bytes[offset],
    image.bytes[offset + 1],
    image.bytes[offset + 2],
    image.bytes[offset + 3],
  ];
}

void main() {
  group('decodeScanImageOffUi', () {
    test('preserves corners and refuses bad frames', () async {
      final source = _asymmetricCornersImage(width: 12, height: 8);
      final pngBytes = Uint8List.fromList(img.encodePng(source));
      final jpgBytes = Uint8List.fromList(img.encodeJpg(source, quality: 95));

      // PNG: exact BGRX order, dimensions, stride, independent storage.
      final pngResult = await decodeScanImageOffUi(pngBytes);
      expect(pngResult, isA<ScanImageDecoded>());
      final pngImage = (pngResult as ScanImageDecoded).image;
      expect(pngImage.width, 12);
      expect(pngImage.height, 8);
      expect(pngImage.channels, 4);
      expect(pngImage.stride, 12 * 4);
      expect(pngImage.validate(), isNull);
      // Red (255, 0, 0) -> BGRX [0, 0, 255, 255]
      expect(_bgrAt(pngImage, 0, 0), [0, 0, 255, 255]);
      // Green (0, 255, 0) -> BGRX [0, 255, 0, 255]
      expect(_bgrAt(pngImage, 11, 0), [0, 255, 0, 255]);
      // Blue (0, 0, 255) -> BGRX [255, 0, 0, 255]
      expect(_bgrAt(pngImage, 0, 7), [255, 0, 0, 255]);
      // Yellow (255, 255, 0) -> BGRX [0, 255, 255, 255]
      expect(_bgrAt(pngImage, 11, 7), [0, 255, 255, 255]);

      // Mutating the decoded buffer does not affect a second decode of the same bytes.
      pngImage.bytes[0] = 123;
      final pngResult2 = await decodeScanImageOffUi(pngBytes);
      expect(_bgrAt((pngResult2 as ScanImageDecoded).image, 0, 0), [
        0,
        0,
        255,
        255,
      ]);

      // JPEG: BGRX order within JPEG tolerance.
      final jpgResult = await decodeScanImageOffUi(jpgBytes);
      expect(jpgResult, isA<ScanImageDecoded>());
      final jpgImage = (jpgResult as ScanImageDecoded).image;
      expect(jpgImage.width, 12);
      expect(jpgImage.height, 8);
      expect(jpgImage.channels, 4);
      expect(jpgImage.stride, 12 * 4);
      expect(jpgImage.validate(), isNull);
      final tl = _bgrAt(jpgImage, 1, 1);
      expect(tl[2], greaterThan(200)); // Red channel in BGRX
      expect(tl[0], lessThan(40)); // Blue channel
      expect(tl[3], 255);
      final bl = _bgrAt(jpgImage, 1, 6);
      expect(bl[0], greaterThan(200)); // Blue channel in BGRX
      expect(bl[2], lessThan(40)); // Red channel

      // Corrupt, empty, and over-limit headers all fail decoding.
      for (final bad in [
        Uint8List(0),
        Uint8List.fromList([0, 1, 2, 3, 4, 5]),
        _overLimitPngHeader(visionMaxSide + 1, 10),
        _overLimitPngHeader(6000, 5000), // 30M > visionMaxPixels (24M)
      ]) {
        final failed = await decodeScanImageOffUi(bad);
        expect(failed, isA<ScanImageDecodeFailed>());
      }

      // Invalid image preceding a valid image through the real adapter +
      // FakeScanVision: first returns imageDecodeFailed with zero vision calls,
      // second submits once and succeeds, and both holds release once.
      final tempDir = await Directory.systemTemp.createTemp(
        'targrid_scan_image_invalid_',
      );
      try {
        final badFile = File('${tempDir.path}${Platform.pathSeparator}bad.png');
        final goodFile = File(
          '${tempDir.path}${Platform.pathSeparator}good.png',
        );
        await badFile.writeAsBytes([0, 1, 2, 3, 4, 5], flush: true);
        await goodFile.writeAsBytes(pngBytes, flush: true);

        final fixedTime = DateTime.utc(2026, 12, 22, 12, 0, 0);
        final catalog = CatalogSnapshot(
          mode: GameMode.pvp,
          revision: 'r1',
          observedAt: fixedTime,
          items: {
            'kit': CatalogItem(
              id: 'kit',
              name: 'Salewa First Aid Kit',
              normalizedName: 'salewa-first-aid-kit',
            ),
          },
          traders: const {},
          requirements: const [],
        );
        final index = TitleMatchIndex.build(catalog);
        final vision = FakeScanVision(<String>[], name: 'invalid-seq');
        await vision.start();
        final retained = <String>[];
        final released = <String>[];
        final outcomes = <ScreenshotScanOutcome>[];
        final input = FixtureScanInput(
          entries: [
            FixtureScanEntry(path: badFile.path, modifiedAtUtc: fixedTime),
            FixtureScanEntry(path: goodFile.path, modifiedAtUtc: fixedTime),
          ],
          runContext: ScanRunContext(
            utcNow: () => fixedTime,
            elapsedMicros: () => 0,
            readEpoch: () => const ScanEpoch(0, 0),
          ),
          onRetain: retained.add,
          onRelease: released.add,
        );
        final run = input.start<ScreenshotScanOutcome>(
          consume: (frame) => processScreenshotFrame(
            frame,
            vision: vision,
            resolveCatalog: () => (index: index, mode: GameMode.pvp),
          ),
          onResult: (_, outcome) => outcomes.add(outcome),
          onError: (_, error, st) => Error.throwWithStackTrace(error, st),
        );
        final call = await vision.imageCalls.at(0);
        call.deliver(
          InspectionRecognised(
            kind: InspectionFrameKind.fullClient,
            scale: 1,
            bestMarkerScore: 0.95,
            evidence: [
              InspectionEvidence(
                markerScore: 0.95,
                markerX: 0,
                markerY: 0,
                titleRect: const TitleRegion(x: 2, y: 0, width: 6, height: 4),
                titleStatus: InspectionTitleStatus.read,
                fir: const InspectionFirReading(
                  reason: InspectionFirReason.cornerUnreadable,
                ),
                text: 'Salewa First Aid Kit',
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
          ),
        );
        await run;
        await input.close();
        await vision.close();

        expect(vision.imageCalls.length, 1);
        expect(outcomes, hasLength(2));
        expect(
          outcomes[0],
          isA<ScreenshotScanDecodeFailed>().having(
            (o) => o.code,
            'code',
            ScanFailureCode.imageDecodeFailed,
          ),
        );
        expect(
          outcomes[1],
          isA<ScreenshotScanAccepted>().having(
            (o) => o.itemId,
            'itemId',
            'kit',
          ),
        );
        expect(retained, [badFile.path, goodFile.path]);
        expect(released, [badFile.path, goodFile.path]);
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });
  });
}
