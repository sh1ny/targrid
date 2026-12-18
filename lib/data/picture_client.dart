import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Largest icon body the client accepts, in bytes.
const itemIconMaxBytes = 256 * 1024;

/// Image formats the icon cache stores.
enum IconFormat {
  webp('webp'),
  png('png'),
  jpg('jpg');

  const IconFormat(this.extension);

  /// File extension, without a dot, used to name the cached file.
  final String extension;

  /// Detects the format from the leading bytes, or null when not an image.
  static IconFormat? sniff(List<int> b) => switch (b) {
    [0x52, 0x49, 0x46, 0x46, _, _, _, _, 0x57, 0x45, 0x42, 0x50, ...] =>
      IconFormat.webp,
    [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, ...] => IconFormat.png,
    [0xFF, 0xD8, 0xFF, ...] => IconFormat.jpg,
    _ => null,
  };

  /// Whether [b], already sniffed as [format], reaches the format's end.
  ///
  /// A cut-off body keeps its signature but loses its end: a WebP's RIFF
  /// size then exceeds the body, a PNG lacks its `IEND` chunk, and a JPEG
  /// lacks its end-of-image marker.
  static bool isComplete(IconFormat format, List<int> b) => switch (format) {
    webp =>
      b.length >= 8 &&
          (b[4] | b[5] << 8 | b[6] << 16 | b[7] << 24) + 8 <= b.length,
    png => _endsWith(b, const [0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82]),
    jpg => _endsWith(b, const [0xFF, 0xD9]),
  };

  static bool _endsWith(List<int> b, List<int> tail) {
    if (b.length < tail.length) return false;
    for (var i = 0; i < tail.length; i++) {
      if (b[b.length - tail.length + i] != tail[i]) return false;
    }
    return true;
  }
}

/// Most pixels a picture may have on either side.
const pictureMaxSide = 2048;

/// Most frames a picture may have.
const pictureMaxFrames = 64;

/// Most source pixels a picture may have, summed over all its frames.
///
/// At 4 bytes a pixel this is 16 MiB of decoded source pixels. It is not a
/// bound on process memory: decoder scratch space and scaling come on top.
const pictureMaxPixels = 4194304;

/// The source size and frame count an image header declares.
///
/// [read] is strict on purpose: the decode budget holds only if the size it
/// reads is the size the decoder allocates. So it rejects any header it
/// cannot read, any chunk or segment whose length runs past the body, and
/// any header whose records disagree, rather than leaving those to the
/// decoder:
///
/// * PNG: the size is `IHDR`, which must be the first chunk. Frames are the
///   `acTL` count, which must come before the first `IDAT`, be at least 1
///   and equal the number of `fcTL` records, each inside the canvas. An
///   `fcTL` before the first `IDAT` must cover the whole canvas.
/// * WebP: a simple file's size is its one `VP8 ` or `VP8L` image. An
///   extended file's size is its one `VP8X` canvas: a still one holds exactly
///   one image of the canvas size; an animated one holds `ANMF` frames,
///   each inside the canvas and holding one image of its own frame size.
/// * JPEG: the size is the first `SOF0`, `SOF1` or `SOF2` before `SOS`,
///   whose length must match its component count, followed by an `SOS`
///   whose length matches its own; any other frame type or a second frame
///   header is rejected.
///
/// Every field is read only after its chunk or segment is known to lie
/// inside the body, so a malformed file gives `null`, never an error.
final class PictureHeader {
  const PictureHeader(this.width, this.height, this.frames);

  /// The source width in pixels.
  final int width;

  /// The source height in pixels.
  final int height;

  /// The number of frames: 1 for a still picture.
  final int frames;

  /// Whether the picture fits the decode budget.
  ///
  /// Each limit is checked before the product, so the product cannot
  /// overflow.
  bool get withinBudget =>
      width >= 1 &&
      width <= pictureMaxSide &&
      height >= 1 &&
      height <= pictureMaxSide &&
      frames >= 1 &&
      frames <= pictureMaxFrames &&
      width * height * frames <= pictureMaxPixels;

  /// Reads the header of [b], already sniffed as [format] and complete.
  ///
  /// Returns `null` when the header is missing, truncated or contradictory,
  /// or declares a zero size.
  static PictureHeader? read(IconFormat format, List<int> b) {
    final header = switch (format) {
      IconFormat.png => _png(b),
      IconFormat.webp => _webp(b),
      IconFormat.jpg => _jpeg(b),
    };
    if (header == null || header.width < 1 || header.height < 1) return null;
    return header;
  }

  static int _be16(List<int> b, int at) => b[at] << 8 | b[at + 1];

  static int _be32(List<int> b, int at) =>
      b[at] << 24 | b[at + 1] << 16 | b[at + 2] << 8 | b[at + 3];

  static int _le16(List<int> b, int at) => b[at] | b[at + 1] << 8;

  static int _le24(List<int> b, int at) =>
      b[at] | b[at + 1] << 8 | b[at + 2] << 16;

  static int _le32(List<int> b, int at) => _le24(b, at) | b[at + 3] << 24;

  static bool _tag(List<int> b, int at, String tag) {
    for (var i = 0; i < 4; i++) {
      if (b[at + i] != tag.codeUnitAt(i)) return false;
    }
    return true;
  }

  static PictureHeader? _png(List<int> b) {
    int? width;
    int? height;
    int? declared;
    var controls = 0;
    var sawData = false;
    var at = 8;
    while (at + 12 <= b.length) {
      final length = _be32(b, at);
      final data = at + 8;
      final next = data + length + 4;
      if (next > b.length) return null;
      if (width == null || height == null) {
        if (!_tag(b, at + 4, 'IHDR') || length != 13) return null;
        width = _be32(b, data);
        height = _be32(b, data + 4);
      } else if (_tag(b, at + 4, 'IHDR')) {
        return null;
      } else if (_tag(b, at + 4, 'acTL')) {
        if (declared != null || sawData || length != 8) return null;
        declared = _be32(b, data);
        if (declared < 1) return null;
      } else if (_tag(b, at + 4, 'fcTL')) {
        if (declared == null || length != 26 || ++controls > declared) {
          return null;
        }
        final w = _be32(b, data + 4);
        final h = _be32(b, data + 8);
        final x = _be32(b, data + 12);
        final y = _be32(b, data + 16);
        if (w < 1 || h < 1 || x + w > width || y + h > height) return null;
        // A frame control before the first IDAT makes the default image the
        // first frame, which must be the whole canvas.
        if (!sawData && (w != width || h != height || x != 0 || y != 0)) {
          return null;
        }
      } else if (_tag(b, at + 4, 'IDAT')) {
        sawData = true;
      } else if (_tag(b, at + 4, 'IEND')) {
        if (!sawData || next != b.length) return null;
        if (declared != null && controls != declared) return null;
        return PictureHeader(width, height, declared ?? 1);
      }
      at = next;
    }
    return null;
  }

  /// The size of a `VP8 ` or `VP8L` image chunk's payload, or null.
  ///
  /// The caller has checked that [length] bytes from [data] are in [b].
  static (int, int)? _image(List<int> b, int at, int data, int length) {
    if (_tag(b, at, 'VP8 ')) {
      if (length < 10 ||
          b[data] & 1 != 0 ||
          b[data + 3] != 0x9D ||
          b[data + 4] != 0x01 ||
          b[data + 5] != 0x2A) {
        return null;
      }
      return (_le16(b, data + 6) & 0x3FFF, _le16(b, data + 8) & 0x3FFF);
    }
    if (_tag(b, at, 'VP8L')) {
      if (length < 5 || b[data] != 0x2F) return null;
      final bits = _le32(b, data + 1);
      if (bits >> 29 != 0) return null;
      return ((bits & 0x3FFF) + 1, (bits >> 14 & 0x3FFF) + 1);
    }
    return null;
  }

  static bool _isImage(List<int> b, int at) =>
      _tag(b, at, 'VP8 ') || _tag(b, at, 'VP8L');

  /// Walks the chunks in `[start, end)` and calls [visit] with each chunk's
  /// start, payload start and payload length. Returns false when a chunk
  /// runs past [end], or does not end exactly on it, or [visit] refuses.
  static bool _chunks(
    List<int> b,
    int start,
    int end,
    bool Function(int at, int data, int length) visit,
  ) {
    var at = start;
    while (at < end) {
      if (at + 8 > end) return false;
      final length = _le32(b, at + 4);
      final data = at + 8;
      if (data + length > end) return false;
      if (!visit(at, data, length)) return false;
      at = data + length + (length & 1);
    }
    return at == end;
  }

  static PictureHeader? _webp(List<int> b) {
    final end = _le32(b, 4) + 8;
    if (end > b.length || end < 20) return null;
    final first = _le32(b, 16);
    if (20 + first > end) return null;
    if (_isImage(b, 12)) {
      final size = _image(b, 12, 20, first);
      if (size == null) return null;
      if (!_chunks(b, 12, end, (at, _, _) => at == 12)) return null;
      return PictureHeader(size.$1, size.$2, 1);
    }
    if (!_tag(b, 12, 'VP8X') || first < 10) return null;
    final animated = b[20] & 0x02 != 0;
    final canvasW = _le24(b, 24) + 1;
    final canvasH = _le24(b, 27) + 1;
    var images = 0;
    var frames = 0;
    final walked = _chunks(b, 12, end, (at, data, length) {
      if (at == 12) return true;
      if (_tag(b, at, 'VP8X')) return false;
      if (_tag(b, at, 'ANMF')) {
        if (!animated || length < 16) return false;
        final x = _le24(b, data) * 2;
        final y = _le24(b, data + 3) * 2;
        final w = _le24(b, data + 6) + 1;
        final h = _le24(b, data + 9) + 1;
        if (x + w > canvasW || y + h > canvasH) return false;
        var inner = 0;
        final ok = _chunks(b, data + 16, data + length, (at, data, length) {
          if (!_isImage(b, at)) return true;
          final size = _image(b, at, data, length);
          inner++;
          return size != null && size.$1 == w && size.$2 == h;
        });
        frames++;
        return ok && inner == 1;
      }
      if (_isImage(b, at)) {
        final size = _image(b, at, data, length);
        images++;
        return size != null && size.$1 == canvasW && size.$2 == canvasH;
      }
      return true;
    });
    if (!walked) return null;
    if (animated) {
      return images == 0 && frames >= 1
          ? PictureHeader(canvasW, canvasH, frames)
          : null;
    }
    return images == 1 && frames == 0
        ? PictureHeader(canvasW, canvasH, 1)
        : null;
  }

  static PictureHeader? _jpeg(List<int> b) {
    PictureHeader? frame;
    var at = 2;
    while (at < b.length) {
      if (b[at] != 0xFF) return null;
      while (at < b.length && b[at] == 0xFF) {
        at++;
      }
      if (at >= b.length) return null;
      final marker = b[at++];
      if (marker == 0x01 || (marker >= 0xD0 && marker <= 0xD7)) continue;
      if (marker == 0xD8 || marker == 0xD9) return null;
      if (at + 2 > b.length) return null;
      final length = _be16(b, at);
      if (length < 2 || at + length > b.length) return null;
      final isFrame =
          marker >= 0xC0 &&
          marker <= 0xCF &&
          marker != 0xC4 &&
          marker != 0xC8 &&
          marker != 0xCC;
      if (isFrame) {
        if (frame != null || marker > 0xC2 || length < 8) return null;
        final components = b[at + 7];
        if (components < 1 || length != 8 + 3 * components) return null;
        frame = PictureHeader(_be16(b, at + 5), _be16(b, at + 3), 1);
      } else if (marker == 0xDA) {
        if (length < 3) return null;
        final components = b[at + 2];
        if (components < 1 || components > 4) return null;
        return length == 6 + 2 * components ? frame : null;
      }
      at += length;
    }
    return null;
  }
}

/// Why [bytes] cannot be stored or shown as a picture, or null when it can.
///
/// [IconFailureKind.notImage] covers an unknown signature, a truncated body
/// and a header [PictureHeader.read] refuses; [IconFailureKind.overBudget]
/// a readable header outside the decode budget. The picture cache applies
/// the same check to stored files before it shows them.
IconFailureKind? pictureProblem(List<int> bytes) {
  final format = IconFormat.sniff(bytes);
  if (format == null || !IconFormat.isComplete(format, bytes)) {
    return IconFailureKind.notImage;
  }
  final header = PictureHeader.read(format, bytes);
  if (header == null) return IconFailureKind.notImage;
  return header.withinBudget ? null : IconFailureKind.overBudget;
}

/// Why an icon request failed.
enum IconFailureKind {
  timeout,
  transport,
  status,
  redirect,
  oversize,
  notImage,

  /// The header claims more pixels or frames than the decode budget allows.
  overBudget,
}

/// Outcome of one [PictureClient.fetch] call.
sealed class PictureFetchResult {
  const PictureFetchResult();
}

/// A complete, signature-checked image body.
final class IconFetched extends PictureFetchResult {
  const IconFetched(this.bytes, this.format, {this.etag});
  final Uint8List bytes;
  final IconFormat format;

  /// The `ETag` response header, if the server sent one.
  final String? etag;
}

/// The server answered 304 to a request that sent `If-None-Match`.
///
/// A 304 to a request without it is [IconFailed] with
/// [IconFailureKind.status].
final class IconNotModified extends PictureFetchResult {
  const IconNotModified();
}

/// The request failed for [kind]; the caller applies its retry backoff.
final class IconFailed extends PictureFetchResult {
  const IconFailed(this.kind, {this.connectionFailure = false});
  final IconFailureKind kind;

  /// Whether transport failed or timed out before response headers arrived.
  final bool connectionFailure;
}

/// The caller's cancel signal fired. This is never a failure.
final class IconCancelled extends PictureFetchResult {
  const IconCancelled();
}

/// Downloads one catalog picture with a bounded, redirect-free GET.
class PictureClient {
  /// Creates a client with [timeout] for the entire GET.
  PictureClient({
    required this._client,
    this.timeout = const Duration(seconds: 15),
    this.userAgent = 'Targrid/0.1.0',
  });
  final http.Client _client;

  /// Time allowed for the whole request, headers and body.
  final Duration timeout;
  final String userAgent;

  /// Fetches [link] once. Never throws: every outcome is a result.
  ///
  /// Completing [cancel] aborts the request and yields [IconCancelled].
  /// A response body larger than [maxBytes] is rejected.
  Future<PictureFetchResult> fetch(
    Uri link, {
    String? etag,
    Future<void>? cancel,
    int maxBytes = itemIconMaxBytes,
  }) async {
    final abort = Completer<void>();
    var cancelled = false;
    var timedOut = false;
    var receivedHeaders = false;
    var finished = false;
    void abortNow() {
      if (!abort.isCompleted) abort.complete();
    }

    final timer = Timer(timeout, () {
      timedOut = true;
      abortNow();
    });
    unawaited(
      cancel?.then<void>((_) {
        if (finished) return;
        cancelled = true;
        abortNow();
      }, onError: (Object _) {}),
    );
    try {
      final request = http.AbortableRequest(
        'GET',
        link,
        abortTrigger: abort.future,
      )..followRedirects = false;
      request.headers.addAll({'User-Agent': userAgent, 'If-None-Match': ?etag});
      final response = await _client.send(request);
      if (cancelled) return const IconCancelled();
      if (timedOut) {
        return const IconFailed(
          IconFailureKind.timeout,
          connectionFailure: true,
        );
      }
      receivedHeaders = true;
      final result = await _read(
        response,
        maxBytes,
        abortNow,
        conditional: etag != null,
      );
      if (cancelled) return const IconCancelled();
      if (timedOut) return const IconFailed(IconFailureKind.timeout);
      return result;
    } on Object {
      if (cancelled) return const IconCancelled();
      return IconFailed(
        timedOut ? IconFailureKind.timeout : IconFailureKind.transport,
        connectionFailure: !receivedHeaders,
      );
    } finally {
      finished = true;
      timer.cancel();
      abortNow();
    }
  }

  Future<PictureFetchResult> _read(
    http.StreamedResponse response,
    int maxBytes,
    void Function() abortNow, {
    required bool conditional,
  }) async {
    final status = response.statusCode;
    // A 304 answers only a request that sent If-None-Match. Without one
    // there is no cached file it could confirm, so it is a failed request.
    if (status == 304) {
      return conditional
          ? const IconNotModified()
          : const IconFailed(IconFailureKind.status);
    }
    if (status >= 300 && status < 400) {
      abortNow();
      return const IconFailed(IconFailureKind.redirect);
    }
    if (status != 200) {
      abortNow();
      return const IconFailed(IconFailureKind.status);
    }
    if ((response.contentLength ?? 0) > maxBytes) {
      abortNow();
      return const IconFailed(IconFailureKind.oversize);
    }
    final body = BytesBuilder(copy: false);
    await for (final chunk in response.stream) {
      if (chunk.length > maxBytes - body.length) {
        abortNow();
        return const IconFailed(IconFailureKind.oversize);
      }
      body.add(chunk);
    }
    final bytes = body.takeBytes();
    final problem = pictureProblem(bytes);
    if (problem != null) return IconFailed(problem);
    final format = IconFormat.sniff(bytes)!;
    return IconFetched(bytes, format, etag: response.headers['etag']);
  }
}
