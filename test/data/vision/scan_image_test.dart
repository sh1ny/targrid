@Timeout(Duration(seconds: 15))
library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:targrid/data/vision/scan_image.dart';
import 'package:targrid/data/vision/vision_image.dart';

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

      // Corrupt bytes -> ScanImageDecodeFailed, zero vision calls.
      var visionCalls = 0;
      for (final bad in [
        Uint8List(0),
        Uint8List.fromList([0, 1, 2, 3, 4, 5]),
        _overLimitPngHeader(visionMaxSide + 1, 10),
        _overLimitPngHeader(6000, 5000), // 30M > visionMaxPixels (24M)
      ]) {
        final failed = await decodeScanImageOffUi(bad);
        expect(failed, isA<ScanImageDecodeFailed>());
        if (failed is ScanImageDecoded) {
          visionCalls++;
        }
      }
      expect(visionCalls, 0);
    });
  });
}
