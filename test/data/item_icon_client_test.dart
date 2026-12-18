import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:targrid/data/picture_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../support/stalling_http_client.dart';

const _cap = 256 * 1024;

/// The four little-endian bytes of [n], as a RIFF size field.
List<int> _le32(int n) => [for (var i = 0; i < 4; i++) (n >> (8 * i)) & 0xFF];

List<int> _le24(int n) => [for (var i = 0; i < 3; i++) (n >> (8 * i)) & 0xFF];

List<int> _be32(int n) => [for (var i = 3; i >= 0; i--) (n >> (8 * i)) & 0xFF];

List<int> _be16(int n) => [(n >> 8) & 0xFF, n & 0xFF];

/// The four bytes of a 64 x 64 VP8L size field.
const _vp8l64 = 63 | 63 << 14;

/// A RIFF/WebP body of [length] bytes, a 64 x 64 lossless image whose size
/// fields match it. [length] is even and at least 26.
List<int> _webpOf(int length) => [
  ...'RIFF'.codeUnits,
  ..._le32(length - 8),
  ...'WEBP'.codeUnits,
  ...'VP8L'.codeUnits,
  ..._le32(length - 20),
  0x2F,
  ..._le32(_vp8l64),
  ...List.filled(length - 25, 9),
];

/// One RIFF chunk, padded to an even length.
List<int> _chunk(String fourcc, List<int> data) => [
  ...fourcc.codeUnits,
  ..._le32(data.length),
  ...data,
  if (data.length.isOdd) 0,
];

/// A WebP file holding [chunks].
List<int> _riff(List<int> chunks) => [
  ...'RIFF'.codeUnits,
  ..._le32(4 + chunks.length),
  ...'WEBP'.codeUnits,
  ...chunks,
];

/// A lossless image chunk of [w] x [h].
List<int> _vp8l(int w, int h) =>
    _chunk('VP8L', [0x2F, ..._le32((w - 1) | (h - 1) << 14), 1, 2, 3]);

/// A lossy key-frame chunk of [w] x [h].
List<int> _vp8(int w, int h) => _chunk('VP8 ', [
  0x10, 0, 0, 0x9D, 0x01, 0x2A, ..._le32(w | h << 16).take(4), 1, 2, //
]);

/// An extended WebP header chunk for a [w] x [h] canvas.
List<int> _vp8x(int w, int h, {bool animated = false}) => _chunk('VP8X', [
  animated ? 0x02 : 0,
  0,
  0,
  0,
  ..._le24(w - 1),
  ..._le24(h - 1),
]);

/// One animation frame of [w] x [h] at ([x], [y]) holding [image].
List<int> _anmf(int x, int y, int w, int h, List<int> image) => _chunk('ANMF', [
  ..._le24(x ~/ 2),
  ..._le24(y ~/ 2),
  ..._le24(w - 1),
  ..._le24(h - 1),
  ..._le24(100),
  0,
  ...image,
]);

/// An animated WebP with [frames] full-canvas frames of [w] x [h].
List<int> _animatedWebp(int w, int h, int frames) => _riff([
  ..._vp8x(w, h, animated: true),
  ..._chunk('ANIM', [0, 0, 0, 0, 0, 0]),
  for (var i = 0; i < frames; i++) ..._anmf(0, 0, w, h, _vp8l(w, h)),
]);

/// One PNG chunk. Only `IEND` gets its real CRC, which the completeness
/// check reads; the header reader does not check CRCs.
List<int> _pngChunk(String type, List<int> data) => [
  ..._be32(data.length),
  ...type.codeUnits,
  ...data,
  ...type == 'IEND' ? const [0xAE, 0x42, 0x60, 0x82] : const [0, 0, 0, 0],
];

List<int> _ihdr(int w, int h) =>
    _pngChunk('IHDR', [..._be32(w), ..._be32(h), 8, 6, 0, 0, 0]);

List<int> _fctl(int w, int h, {int x = 0, int y = 0}) => _pngChunk('fcTL', [
  ..._be32(0),
  ..._be32(w),
  ..._be32(h),
  ..._be32(x),
  ..._be32(y),
  0, 1, 0, 1, 0, 0, //
]);

/// A PNG file of [w] x [h] with [before] between `IHDR` and `IDAT`.
List<int> _pngOf(
  int w,
  int h, {
  List<int> before = const [],
  List<int>? head,
}) => [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
  ...head ?? _ihdr(w, h),
  ...before,
  ..._pngChunk('IDAT', [1, 2, 3]),
  ..._pngChunk('IEND', []),
];

/// An animated PNG of [w] x [h] declaring [frames] with [controls] frames.
List<int> _apng(int w, int h, int frames, {int? controls}) => _pngOf(
  w,
  h,
  before: [
    ..._pngChunk('acTL', [..._be32(frames), ..._be32(0)]),
    for (var i = 0; i < (controls ?? frames); i++) ..._fctl(w, h),
  ],
);

/// A baseline JPEG of [w] x [h] whose frame marker is [sof].
List<int> _jpegOf(
  int w,
  int h, {
  int sof = 0xC0,
  List<int> extra = const [],
}) => [
  0xFF, 0xD8, //
  0xFF, 0xE0, ..._be16(16), ...'JFIF'.codeUnits, 0, 1, 1, 0, 0, 1, 0, 1, 0, 0,
  ...extra,
  0xFF, sof, ..._be16(17), 8, ..._be16(h), ..._be16(w), 3, //
  1, 0x22, 0, 2, 0x11, 1, 3, 0x11, 1,
  0xFF, 0xDA, ..._be16(12), 3, 1, 0, 2, 0x11, 3, 0x11, 0, 0x3F, 0,
  1, 2, 3,
  0xFF, 0xD9,
];

final _webp = _webpOf(26);
final _png = _pngOf(64, 64);
final _jpeg = _jpegOf(64, 64);

final _link = Uri.https('assets.tarkov.dev', '/abc-icon.webp');

/// Records requests and whether each abort trigger fired.
class _RecordingClient extends http.BaseClient {
  _RecordingClient(this._respond);
  final http.StreamedResponse Function(http.BaseRequest) _respond;
  final requests = <http.BaseRequest>[];
  var aborts = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    if (request is http.Abortable) {
      unawaited(request.abortTrigger?.then((_) => aborts++));
    }
    return _respond(request);
  }
}

http.StreamedResponse _streamed(
  Stream<List<int>> body,
  int status, {
  Map<String, String> headers = const {},
  int? length,
}) => http.StreamedResponse(
  body,
  status,
  headers: headers,
  contentLength: length,
);

void main() {
  group('PictureClient', () {
    test('a 200 WebP, PNG and JPEG are IconFetched with the etag', () async {
      for (final (body, format) in [
        (_webp, IconFormat.webp),
        (_png, IconFormat.png),
        (_jpeg, IconFormat.jpg),
      ]) {
        final client = PictureClient(
          client: MockClient(
            (_) async => http.Response.bytes(
              body,
              200,
              headers: {'etag': '"v1"', 'content-type': 'binary/octet-stream'},
            ),
          ),
        );
        final result = await client.fetch(_link);
        switch (result) {
          case IconFetched(bytes: final got, :final etag, format: final f):
            expect(got, orderedEquals(body));
            expect(etag, '"v1"');
            expect(f, format);
          default:
            fail('expected IconFetched, got $result');
        }
      }
      expect(IconFormat.webp.extension, 'webp');
      expect(IconFormat.png.extension, 'png');
      expect(IconFormat.jpg.extension, 'jpg');
    });

    test('sends the Targrid User-Agent, GET, and If-None-Match', () async {
      final seen = _RecordingClient(
        (_) => _streamed(const Stream.empty(), 304),
      );
      final client = PictureClient(client: seen);
      final result = await client.fetch(_link, etag: '"v1"');
      expect(result, isA<IconNotModified>());
      final request = seen.requests.single;
      expect(request.method, 'GET');
      expect(request.headers['User-Agent'], 'Targrid/0.1.0');
      expect(request.headers['If-None-Match'], '"v1"');
    });

    test('sends a configured User-Agent without changing it', () async {
      final seen = _RecordingClient(
        (_) => _streamed(const Stream.empty(), 304),
      );
      await PictureClient(
        client: seen,
        userAgent: 'fixture/9.9.9',
      ).fetch(_link);
      expect(seen.requests.single.headers['User-Agent'], 'fixture/9.9.9');
    });

    test('a 304 to a GET without If-None-Match is a status failure', () async {
      final seen = _RecordingClient(
        (_) => _streamed(const Stream.empty(), 304),
      );
      final result = await PictureClient(client: seen).fetch(_link);
      expect(
        result,
        isA<IconFailed>()
            .having((f) => f.kind, 'kind', IconFailureKind.status)
            .having((f) => f.connectionFailure, 'connectionFailure', isFalse),
      );
      expect(seen.requests.single.headers, isNot(contains('If-None-Match')));
    });

    test('a 302 is IconFailed and not followed', () async {
      final seen = _RecordingClient(
        (_) => _streamed(
          const Stream.empty(),
          302,
          headers: {'location': 'https://elsewhere.example/icon.webp'},
        ),
      );
      final result = await PictureClient(client: seen).fetch(_link);
      expect(result, isA<IconFailed>());
      final failure = result as IconFailed;
      expect(failure.kind, IconFailureKind.redirect);
      expect(failure.connectionFailure, isFalse);
      expect(seen.requests, hasLength(1));
      expect(seen.requests.single.followRedirects, isFalse);
    });

    test('a non-200 status is IconFailed', () async {
      final client = PictureClient(
        client: MockClient((_) async => http.Response('', 404)),
      );
      final result = await client.fetch(_link);
      expect((result as IconFailed).kind, IconFailureKind.status);
    });

    test(
      'only transport errors before headers count as connection failures',
      () async {
        final error = http.ClientException('fixture disconnect');
        for (final (client, beforeHeaders) in [
          (MockClient((_) async => throw error), true),
          (_RecordingClient((_) => _streamed(Stream.error(error), 200)), false),
        ]) {
          final result =
              await PictureClient(client: client).fetch(_link) as IconFailed;
          expect(result.kind, IconFailureKind.transport);
          expect(result.connectionFailure, beforeHeaders);
        }
      },
    );

    group('a body over 256 KiB aborts as IconFailed', () {
      test('by Content-Length', () async {
        var pulled = false;
        final seen = _RecordingClient(
          (_) => _streamed(
            () async* {
              pulled = true;
              yield _webp;
            }(),
            200,
            length: _cap + 1,
          ),
        );
        final result = await PictureClient(client: seen).fetch(_link);
        expect((result as IconFailed).kind, IconFailureKind.oversize);
        expect(pulled, isFalse);
        expect(seen.aborts, 1);
      });

      test('by streaming with no Content-Length', () async {
        final seen = _RecordingClient(
          (_) => _streamed(
            Stream.fromIterable([
              [..._webp, ...List.filled(_cap - _webp.length, 0)],
              [0],
            ]),
            200,
          ),
        );
        final result = await PictureClient(client: seen).fetch(_link);
        expect((result as IconFailed).kind, IconFailureKind.oversize);
        expect(seen.aborts, 1);
      });

      test('by streaming with a lying Content-Length', () async {
        final seen = _RecordingClient(
          (_) => _streamed(
            Stream.fromIterable([
              [..._webp, ...List.filled(_cap, 0)],
            ]),
            200,
            length: 10,
          ),
        );
        final result = await PictureClient(client: seen).fetch(_link);
        expect((result as IconFailed).kind, IconFailureKind.oversize);
      });

      test('a body of exactly 256 KiB is accepted', () async {
        final bytes = _webpOf(_cap);
        final client = PictureClient(
          client: MockClient((_) async => http.Response.bytes(bytes, 200)),
        );
        expect(await client.fetch(_link), isA<IconFetched>());
      });
    });

    test('a 200 HTML body is IconFailed', () async {
      final client = PictureClient(
        client: MockClient(
          (_) async => http.Response(
            '<html></html>',
            200,
            headers: {'content-type': 'text/html'},
          ),
        ),
      );
      final result = await client.fetch(_link);
      expect((result as IconFailed).kind, IconFailureKind.notImage);
    });

    test('a truncated body is not an image', () async {
      for (final bytes in [
        _webpOf(40).sublist(0, 30),
        _png.sublist(0, _png.length - 4),
        _jpeg.sublist(0, _jpeg.length - 2),
      ]) {
        final client = PictureClient(
          client: MockClient((_) async => http.Response.bytes(bytes, 200)),
        );
        final result = await client.fetch(_link);
        expect((result as IconFailed).kind, IconFailureKind.notImage);
      }
    });

    test('an empty or truncated-signature 200 body is IconFailed', () async {
      for (final bytes in [
        <int>[],
        [0xFF, 0xD8],
        [...'RIFF'.codeUnits, 1, 2, 3, 4, ...'WAVE'.codeUnits],
      ]) {
        final client = PictureClient(
          client: MockClient((_) async => http.Response.bytes(bytes, 200)),
        );
        final result = await client.fetch(_link);
        expect((result as IconFailed).kind, IconFailureKind.notImage);
      }
    });

    group('a stalled request aborts at the injected timeout as IconFailed', () {
      for (final body in [false, true]) {
        test(
          body ? 'while streaming the body' : 'before the response',
          () => fakeAsync((clock) {
            final stalling = StallingHttpClient(
              stallPath: 'abc-icon.webp',
              body: body,
              responses: const {},
            );
            const timeout = Duration(seconds: 15);
            final client = PictureClient(client: stalling, timeout: timeout);
            PictureFetchResult? result;
            unawaited(client.fetch(_link).then((value) => result = value));
            clock.flushMicrotasks();
            clock.elapse(timeout);
            final failure = result as IconFailed;
            expect(failure.kind, IconFailureKind.timeout);
            expect(failure.connectionFailure, !body);
            expect(stalling.aborts, 1);
          }),
        );
      }
    });

    group('an external cancel', () {
      for (final body in [false, true]) {
        test(
          body
              ? 'while streaming is IconCancelled'
              : 'before the response is IconCancelled',
          () async {
            final stalling = StallingHttpClient(
              stallPath: 'abc-icon.webp',
              body: body,
              responses: const {},
            );
            final cancel = Completer<void>();
            final client = PictureClient(client: stalling);
            final pending = client.fetch(_link, cancel: cancel.future);
            cancel.complete();
            expect(await pending, isA<IconCancelled>());
            expect(stalling.aborts, 1);
          },
        );
      }

      test('that has already fired is IconCancelled', () async {
        final stalling = StallingHttpClient(
          stallPath: 'abc-icon.webp',
          body: false,
          responses: const {},
        );
        final result = await PictureClient(client: stalling)
            .fetch(_link, cancel: Future<void>.value());
        expect(result, isA<IconCancelled>());
      });
    });

    group('decode budget', () {
      Future<PictureFetchResult> fetchBody(List<int> body) => PictureClient(
        client: MockClient((_) async => http.Response.bytes(body, 200)),
      ).fetch(_link);

      Future<void> expectAll(
        Map<String, List<int>> bodies,
        Matcher matcher,
      ) async {
        final wrong = <String>[];
        for (final MapEntry(key: name, value: body) in bodies.entries) {
          final result = await fetchBody(body);
          if (!matcher.matches(result, {})) {
            wrong.add(switch (result) {
              IconFailed(:final kind) => '$name: IconFailed($kind)',
              _ => '$name: ${result.runtimeType}',
            });
          }
        }
        expect(wrong, isEmpty);
      }

      Matcher failedAs(IconFailureKind kind) => isA<IconFailed>()
          .having((f) => f.kind, 'kind', kind)
          .having((f) => f.connectionFailure, 'connectionFailure', isFalse);

      final sof = [
        0xFF, 0xC0, ..._be16(17), 8, ..._be16(64), ..._be16(64), 3, //
        1, 0x22, 0, 2, 0x11, 1, 3, 0x11, 1,
      ];
      final sos = [
        0xFF, 0xDA, ..._be16(12), 3, 1, 0, 2, 0x11, 3, 0x11, 0, 0x3F, 0, //
      ];

      test('real-sized PNG, WebP and JPEG bodies are fetched', () async {
        await expectAll({
          'PNG 128x128': _pngOf(128, 128),
          'VP8 128x128': _riff(_vp8(128, 128)),
          'VP8L 314x177': _riff(_vp8l(314, 177)),
          'VP8X still 128x128': _riff([
            ..._vp8x(128, 128),
            ..._chunk('ALPH', [0, 1, 2]),
            ..._vp8(128, 128),
          ]),
          'JPEG baseline 64x64': _jpegOf(64, 64),
          'JPEG progressive 64x64': _jpegOf(64, 64, sof: 0xC2),
          'APNG with a smaller frame after IDAT': [
            ..._png.sublist(0, 8),
            ..._ihdr(128, 128),
            ..._pngChunk('acTL', [..._be32(2), ..._be32(0)]),
            ..._fctl(128, 128),
            ..._pngChunk('IDAT', [1, 2, 3]),
            ..._fctl(64, 64, x: 8, y: 8),
            ..._pngChunk('fdAT', [0, 0, 0, 1, 4, 5]),
            ..._pngChunk('IEND', []),
          ],
          'VP8 with an exact 10-byte payload': _riff(
            _chunk('VP8 ', [0x10, 0, 0, 0x9D, 0x01, 0x2A, 64, 0, 64, 0]),
          ),
        }, isA<IconFetched>());
      });

      test('a picture at each limit is fetched', () async {
        await expectAll({
          'PNG 2048x2048': _pngOf(2048, 2048),
          'APNG 256x256, 64 frames': _apng(256, 256, 64),
          'animated WebP 256x256, 64 frames': _animatedWebp(256, 256, 64),
          'JPEG 2048x1024': _jpegOf(2048, 1024),
        }, isA<IconFetched>());
      });

      test(
        'a small body claiming 30000 x 30000 is overBudget in every format',
        () async {
          await expectAll({
            'PNG': _pngOf(30000, 30000),
            'PNG one side': _pngOf(2049, 1),
            'VP8': _riff(_vp8(16383, 16383)),
            'VP8L': _riff(_vp8l(16384, 16384)),
            'VP8X canvas': _riff([
              ..._vp8x(30000, 30000, animated: true),
              ..._anmf(0, 0, 64, 64, _vp8l(64, 64)),
            ]),
            'JPEG': _jpegOf(30000, 30000),
          }, failedAs(IconFailureKind.overBudget));
        },
      );

      test('too many frames or frame pixels is overBudget', () async {
        await expectAll({
          'APNG 65 frames': _apng(64, 64, 65),
          'animated WebP 65 frames': _animatedWebp(64, 64, 65),
          'APNG 512x512 x 17': _apng(512, 512, 17),
          'animated WebP 512x512 x 17': _animatedWebp(512, 512, 17),
        }, failedAs(IconFailureKind.overBudget));
      });

      test('contradictory or unreadable headers are notImage', () async {
        final pngSignature = _png.sublist(0, 8);
        await expectAll({
          'PNG first chunk not IHDR': _pngOf(
            64,
            64,
            head: _pngChunk('tEXt', [1, 2]),
          ),
          'PNG short IHDR': _pngOf(64, 64, head: _pngChunk('IHDR', _be32(64))),
          'PNG zero width': _pngOf(0, 64),
          'PNG second IHDR': _pngOf(64, 64, before: _ihdr(64, 64)),
          'PNG chunk past the body': _pngOf(
            64,
            64,
            before: [..._be32(1000000), ...'tEXt'.codeUnits, 1, 2, 3, 4],
          ),
          'APNG frame outside the canvas': _pngOf(
            64,
            64,
            before: [
              ..._pngChunk('acTL', [..._be32(1), ..._be32(0)]),
              ..._fctl(64, 64, x: 1),
            ],
          ),
          'APNG more frames than declared': _apng(64, 64, 1, controls: 2),
          'APNG fewer frames than declared': _apng(64, 64, 3, controls: 2),
          'APNG zero frames': _apng(64, 64, 0, controls: 0),
          'APNG default frame smaller than IHDR': _pngOf(
            128,
            128,
            before: [
              ..._pngChunk('acTL', [..._be32(1), ..._be32(0)]),
              ..._fctl(64, 64),
            ],
          ),
          'APNG fcTL without acTL': _pngOf(64, 64, before: _fctl(64, 64)),
          'APNG acTL after IDAT': [
            ...pngSignature,
            ..._ihdr(64, 64),
            ..._pngChunk('IDAT', [1, 2, 3]),
            ..._pngChunk('acTL', [..._be32(1), ..._be32(0)]),
            ..._fctl(64, 64),
            ..._pngChunk('IEND', []),
          ],
          'WebP first chunk not an image': _riff(_chunk('EXIF', [1, 2])),
          'WebP chunk past the body': _riff([
            ...'VP8L'.codeUnits,
            ..._le32(5000),
            0x2F,
            ..._le32(_vp8l64),
            0,
          ]),
          'VP8L chunk header cut short': [
            ...'RIFF'.codeUnits,
            ..._le32(13),
            ...'WEBPVP8L'.codeUnits,
            ..._le32(5000),
            0x2F,
          ],
          'VP8 chunk header cut short': [
            ...'RIFF'.codeUnits,
            ..._le32(16),
            ...'WEBPVP8 '.codeUnits,
            ..._le32(5000),
            0x10,
            0,
            0,
            0x9D,
          ],
          'VP8X second canvas': _riff([
            ..._vp8x(64, 64),
            ..._vp8x(30000, 30000),
            ..._vp8l(64, 64),
          ]),
          'JPEG scan header cut short': [
            0xFF, 0xD8, ...sof, 0xFF, 0xDA, ..._be16(2), 0xFF, 0xD9, //
          ],
          'JPEG frame header without component records': [
            0xFF, 0xD8, 0xFF, 0xC0, ..._be16(8), 8, ..._be16(64), //
            ..._be16(64), 3, ...sos, 1, 0xFF, 0xD9,
          ],
          'VP8 without its start code': _riff(
            _chunk('VP8 ', [0x10, 0, 0, 0, 0, 0, 64, 0, 64, 0]),
          ),
          'VP8X still image size differs from canvas': _riff([
            ..._vp8x(64, 64),
            ..._vp8l(32, 32),
          ]),
          'VP8X still with two images': _riff([
            ..._vp8x(64, 64),
            ..._vp8l(64, 64),
            ..._vp8l(64, 64),
          ]),
          'VP8X frame without the animation flag': _riff([
            ..._vp8x(64, 64),
            ..._anmf(0, 0, 64, 64, _vp8l(64, 64)),
          ]),
          'VP8X animation without frames': _riff(_vp8x(64, 64, animated: true)),
          'ANMF outside the canvas': _riff([
            ..._vp8x(64, 64, animated: true),
            ..._anmf(2, 0, 64, 64, _vp8l(64, 64)),
          ]),
          'ANMF frame without an image': _riff([
            ..._vp8x(64, 64, animated: true),
            ..._anmf(0, 0, 64, 64, []),
          ]),
          'ANMF frame with two images': _riff([
            ..._vp8x(64, 64, animated: true),
            ..._anmf(0, 0, 64, 64, [..._vp8l(64, 64), ..._vp8l(64, 64)]),
          ]),
          'ANMF image size differs from its frame': _riff([
            ..._vp8x(64, 64, animated: true),
            ..._anmf(0, 0, 64, 64, _vp8l(32, 32)),
          ]),
          'JPEG without a frame header': [0xFF, 0xD8, ...sos, 1, 0xFF, 0xD9],
          'JPEG second frame header': _jpegOf(64, 64, extra: sof),
          'JPEG lossless frame': _jpegOf(64, 64, sof: 0xC3),
          'JPEG zero height': _jpegOf(64, 0),
          'JPEG segment past the body': _jpegOf(
            64,
            64,
            extra: [0xFF, 0xE1, ..._be16(60000)],
          ),
        }, failedAs(IconFailureKind.notImage));
      });
    });
  });
}
