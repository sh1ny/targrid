/// Decodes encoded PNG and JPEG screenshots into owned BGRX [VisionImage]s
/// off the UI isolate.
library;

import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'vision_image.dart';

/// Runs [computation] off the calling isolate and returns its result.
typedef ScanImageOffUiRunner = Future<R> Function<R>(
  FutureOr<R> Function() computation,
);

Future<R> _isolateRun<R>(FutureOr<R> Function() computation) =>
    Isolate.run<R>(computation);

/// The outcome of decoding an encoded screenshot into a [VisionImage].
sealed class ScanImageDecodeResult {
  const ScanImageDecodeResult();
}

/// The encoded image decoded into a validated, tightly packed 4-channel BGRX
/// [VisionImage] at native resolution.
final class ScanImageDecoded extends ScanImageDecodeResult {
  /// Creates a decoded image result.
  const ScanImageDecoded(this.image);

  /// The decoded, caller-owned BGRX image.
  final VisionImage image;
}

/// The encoded image could not be decoded or failed vision dimension bounds.
final class ScanImageDecodeFailed extends ScanImageDecodeResult {
  /// Creates a decode failure with a diagnostic [reason].
  const ScanImageDecodeFailed(this.reason);

  /// Why decoding or validation failed.
  final String reason;
}

/// Decodes encoded screenshot [bytes] asynchronously into a [VisionImage].
typedef ScanImageDecoder = Future<ScanImageDecodeResult> Function(
  Uint8List bytes,
);

/// Decodes PNG or JPEG [bytes] synchronously into a validated BGRX
/// [VisionImage], checking header dimensions against [visionMaxSide] and
/// [visionMaxPixels] before allocating pixels.
ScanImageDecodeResult decodeScanImage(Uint8List bytes) {
  if (bytes.isEmpty) {
    return const ScanImageDecodeFailed('Image buffer is empty.');
  }
  final img.Decoder decoder;
  final pngDecoder = img.PngDecoder();
  final jpegDecoder = img.JpegDecoder();
  if (pngDecoder.isValidFile(bytes)) {
    decoder = pngDecoder;
  } else if (jpegDecoder.isValidFile(bytes)) {
    decoder = jpegDecoder;
  } else {
    return const ScanImageDecodeFailed(
      'Unsupported or corrupt image format; expected PNG or JPEG.',
    );
  }

  final img.DecodeInfo? info;
  try {
    info = decoder.startDecode(bytes);
  } on Object catch (error) {
    return ScanImageDecodeFailed('Failed to read image header: $error');
  }
  if (info == null) {
    return const ScanImageDecodeFailed('Could not read image header.');
  }

  final width = info.width;
  final height = info.height;
  if (width < 1 || width > visionMaxSide) {
    return ScanImageDecodeFailed(
      'Image width $width is outside 1..$visionMaxSide.',
    );
  }
  if (height < 1 || height > visionMaxSide) {
    return ScanImageDecodeFailed(
      'Image height $height is outside 1..$visionMaxSide.',
    );
  }
  if (width * height > visionMaxPixels) {
    return ScanImageDecodeFailed(
      'Image ${width}x$height exceeds $visionMaxPixels pixels.',
    );
  }

  final img.Image? decoded;
  try {
    decoded = decoder.decodeFrame(0);
  } on Object catch (error) {
    return ScanImageDecodeFailed('Failed to decode image frame: $error');
  }
  if (decoded == null) {
    return const ScanImageDecodeFailed('Could not decode image frame.');
  }
  if (decoded.width < 1 ||
      decoded.width > visionMaxSide ||
      decoded.height < 1 ||
      decoded.height > visionMaxSide ||
      decoded.width * decoded.height > visionMaxPixels) {
    return ScanImageDecodeFailed(
      'Decoded image ${decoded.width}x${decoded.height} exceeds vision limits.',
    );
  }

  final rgba = decoded.convert(numChannels: 4, format: img.Format.uint8);
  final out = Uint8List(rgba.width * rgba.height * 4);
  var at = 0;
  for (final p in rgba) {
    out[at++] = p.b.toInt();
    out[at++] = p.g.toInt();
    out[at++] = p.r.toInt();
    out[at++] = 255;
  }

  final visionImage = VisionImage(
    out,
    width: rgba.width,
    height: rgba.height,
    stride: rgba.width * 4,
    channels: 4,
  );
  final invalid = visionImage.validate();
  if (invalid != null) {
    return ScanImageDecodeFailed(invalid.reason);
  }
  return ScanImageDecoded(visionImage);
}

/// Decodes PNG or JPEG [bytes] off the UI isolate using [runner].
Future<ScanImageDecodeResult> decodeScanImageOffUi(
  Uint8List bytes, {
  ScanImageOffUiRunner runner = _isolateRun,
}) => runner<ScanImageDecodeResult>(() => decodeScanImage(bytes));
