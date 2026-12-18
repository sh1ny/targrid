import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:targrid/application/picture_cache.dart';
import 'package:targrid/data/database.dart';
import 'package:targrid/data/picture_client.dart';
import 'package:targrid/domain/picture_kind.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:targrid_progress/targrid_progress.dart';

import '../fixtures/m1/catalog/fixture.dart';
import '../data/generated/schema.dart';

/// One request the fake client received, completed on demand by a test.
class FakeCall {
  FakeCall(this.link, this.etag);
  final Uri link;
  final String? etag;
  final Completer<PictureFetchResult> _result = Completer();
  bool cancelled = false;

  Future<PictureFetchResult> get result => _result.future;
  bool get isDone => _result.isCompleted;

  void complete(PictureFetchResult value) {
    if (!_result.isCompleted) _result.complete(value);
  }
}

/// Hand-written client: records every call and answers when a test says so.
class FakeItemIconClient implements PictureClient {
  final calls = <FakeCall>[];
  int maxActive = 0;

  /// Whether a cancel answers the call at once; false models a transport
  /// that is slow to honour aborts, so the test completes the call itself.
  bool answerCancel = true;
  int _active = 0;
  final _waiters = <(int, Completer<void>)>[];

  @override
  Duration get timeout => const Duration(seconds: 15);
  @override
  String get userAgent => 'test';

  @override
  Future<PictureFetchResult> fetch(
    Uri link, {
    String? etag,
    Future<void>? cancel,
    int maxBytes = itemIconMaxBytes,
  }) {
    final call = FakeCall(link, etag);
    calls.add(call);
    _active++;
    maxActive = math.max(maxActive, _active);
    cancel?.then<void>((_) {
      call.cancelled = true;
      if (answerCancel) call.complete(const IconCancelled());
    });
    call.result.whenComplete(() => _active--);
    for (final (count, waiter) in List.of(_waiters)) {
      if (calls.length >= count && !waiter.isCompleted) waiter.complete();
    }
    return call.result;
  }

  /// Completes once at least [count] calls have arrived.
  Future<void> waitForCalls(int count) {
    if (calls.length >= count) return Future.value();
    final waiter = Completer<void>();
    _waiters.add((count, waiter));
    return waiter.future;
  }

  Iterable<FakeCall> get open => calls.where((c) => !c.isDone);
}

/// A database whose icon upserts throw while [failUpserts] is set.
class FlakyDatabase extends BlackgridDatabase {
  FlakyDatabase(super.executor);

  bool failUpserts = false;
  Future<void> Function(Map<PictureKey, PictureRecord?>)? beforeEviction;

  @override
  Future<void> upsertPicture(
    PictureRecordsCompanion row, {
    Map<PictureKey, PictureRecord?> evictions = const {},
  }) async {
    if (evictions.isNotEmpty) await beforeEviction?.call(evictions);
    if (failUpserts) throw StateError('upsert failed');
    await super.upsertPicture(row, evictions: evictions);
  }
}

class _PictureHttp extends http.BaseClient {
  _PictureHttp(this.response);

  final http.StreamedResponse Function() response;
  final requests = <http.BaseRequest>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    return response();
  }
}

final class _HoldTemporaryWrite extends IOOverrides {
  final opening = Completer<void>();
  final resume = Completer<void>();

  @override
  File createFile(String path) {
    final file = super.createFile(path);
    return path.endsWith('.tmp') ? _PausedWriteFile(file, this) : file;
  }
}

class _PausedWriteFile implements File {
  _PausedWriteFile(this._file, this._hold);

  final File _file;
  final _HoldTemporaryWrite _hold;

  @override
  Future<RandomAccessFile> open({FileMode mode = FileMode.read}) async {
    _hold.opening.complete();
    await _hold.resume.future;
    return _file.open(mode: mode);
  }

  @override
  Future<File> rename(String path) => _file.rename(path);

  @override
  Future<FileSystemEntity> delete({bool recursive = false}) =>
      _file.delete(recursive: recursive);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

enum _ShownKind { item, trader, quest }

String _shownLink(_ShownKind kind, String id) => '$_base/${kind.name}-$id.webp';

PictureLease _show(
  PictureCache cache,
  _ShownKind kind,
  String id, {
  String? link,
}) {
  final url = link ?? _shownLink(kind, id);
  return switch (kind) {
    _ShownKind.item => cache.acquire(id, url),
    _ShownKind.trader => cache.acquireTrader(
      CatalogTraderLevels(id: id, name: id, portraitLink: url),
    ),
    _ShownKind.quest => cache.acquireQuest(
      CatalogTask(id: id, name: id, pictureLink: url),
    ),
  };
}

/// A 64 x 64 lossless WebP of exactly [length] bytes, which is even and at
/// least 26, for tests that send bodies through the real client.
Uint8List _sizedWebp(int length) {
  final bytes = Uint8List(length)
    ..setAll(0, 'RIFF'.codeUnits)
    ..setAll(8, 'WEBPVP8L'.codeUnits)
    ..[20] = 0x2F;
  ByteData.sublistView(bytes)
    ..setUint32(4, length - 8, Endian.little)
    ..setUint32(16, length - 20, Endian.little)
    ..setUint32(21, 63 | 63 << 14, Endian.little);
  return bytes;
}

const _base = 'https://assets.tarkov.dev';
String linkFor(String id) => '$_base/$id-icon.webp';

/// A 64 x 64 lossless WebP whose body after the header is [seed] and
/// [extra] copies of it, so different seeds give different files. It is
/// 30 bytes with the default [extra]; an odd chunk gets its pad byte.
Uint8List webp(int seed, {int extra = 4, int side = 64}) {
  final chunk = [
    0x2F, 0, 0, 0, 0, // size field, set below
    seed, ...List.filled(extra, seed),
  ];
  final padded = [...chunk, if (chunk.length.isOdd) 0];
  final bytes = Uint8List.fromList([
    ...'RIFF'.codeUnits, 0, 0, 0, 0, ...'WEBPVP8L'.codeUnits, 0, 0, 0, 0, //
    ...padded,
  ]);
  ByteData.sublistView(bytes)
    ..setUint32(4, bytes.length - 8, Endian.little)
    ..setUint32(16, chunk.length, Endian.little)
    ..setUint32(21, (side - 1) | (side - 1) << 14, Endian.little);
  return bytes;
}

/// A 30-byte WebP whose header claims 16384 x 16384 pixels.
Uint8List overBudgetWebp(int seed) => webp(seed, side: 16384);

IconFetched fetched(Uint8List bytes, {String? etag}) =>
    IconFetched(bytes, IconFormat.webp, etag: etag);

String _hash16(List<int> bytes) =>
    sha256.convert(bytes).toString().substring(0, 16);

String iconName(String id, List<int> bytes) =>
    '${_hash16(utf8.encode(id))}-${_hash16(bytes)}.webp';

/// Matches a stored time by instant, whatever its UTC flag.
Matcher atMoment(DateTime expected) => predicate<DateTime?>(
  (value) => value != null && value.isAtSameMomentAs(expected),
  'is the instant $expected',
);

Future<ReadyPicture> whenReady(PictureLease lease) {
  if (lease.value case final ReadyPicture ready) return Future.value(ready);
  final done = Completer<ReadyPicture>();
  void listener() {
    if (lease.value case final ReadyPicture ready) {
      lease.removeListener(listener);
      done.complete(ready);
    }
  }

  lease.addListener(listener);
  return done.future;
}

void main() {
  late FlakyDatabase db;
  late Directory root;
  late Directory dir;
  late FakeItemIconClient client;
  late List<PictureCache> caches;
  var now = fixtureNow;
  var elapsed = Duration.zero;

  setUp(() async {
    db = FlakyDatabase(NativeDatabase.memory());
    root = await Directory.systemTemp.createTemp('blackgrid-icons-');
    dir = Directory('${root.path}${Platform.pathSeparator}icons')..createSync();
    client = FakeItemIconClient();
    caches = [];
    now = fixtureNow;
    elapsed = Duration.zero;
  });

  tearDown(() async {
    // A call a test left open would hold dispose forever.
    for (final call in client.calls) {
      call.complete(const IconCancelled());
    }
    for (final cache in caches) {
      await cache.dispose();
    }
    await db.close();
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  Future<PictureCache> openCache({
    int budget = 1 << 20,
    int maxConcurrent = 4,
    PictureClient? transport,
    BlackgridDatabase? database,
  }) async {
    final cache = PictureCache(
      database: database ?? db,
      client: transport ?? client,
      directory: dir,
      clock: () => now,
      elapsedClock: () => elapsed,
      budgetBytes: budget,
      maxConcurrent: maxConcurrent,
    );
    caches.add(cache);
    await cache.open();
    return cache;
  }

  /// Writes a row and its file as an earlier session would have.
  Future<File> seed(
    String id, {
    PictureKind kind = PictureKind.itemIcon,
    String? link,
    Uint8List? bytes,
    DateTime? validatedAt,
    DateTime? lastShownAt,
    String? etag,
    DateTime? failedUntil,
    String? failedLink,
    bool writeFile = true,
  }) async {
    final body = bytes ?? webp(1);
    final name = '${kind.filePrefix}${iconName(id, body)}';
    final file = File('${dir.path}${Platform.pathSeparator}$name');
    if (writeFile) file.writeAsBytesSync(body);
    await db.upsertPicture(
      PictureRecordsCompanion.insert(
        kind: kind,
        pictureId: id,
        link: link ?? linkFor(id),
        fileName: Value(name),
        byteSize: Value(body.length),
        etag: Value(etag),
        validatedAt: Value(validatedAt ?? now),
        lastShownAt: lastShownAt ?? now,
        failedUntil: Value(failedUntil),
        failedLink: Value(failedLink),
      ),
    );
    return file;
  }

  Future<PictureRecord?> rowFor(
    String id, {
    PictureKind kind = PictureKind.itemIcon,
  }) async => (await db.readPictures())
      .where((r) => r.kind == kind && r.pictureId == id)
      .firstOrNull;

  List<String> folderNames() =>
      dir.listSync().map((e) => e.uri.pathSegments.last).toList()..sort();

  /// Shows [id] once, fails it, and waits until the failure is recorded.
  Future<void> failOnce(
    PictureCache cache,
    String id, [
    PictureFetchResult failure = const IconFailed(IconFailureKind.status),
  ]) async {
    final lease = cache.acquire(id, linkFor(id));
    final call = client.calls.last;
    call.complete(failure);
    await pictureCacheIdle(cache);
    lease.release();
  }

  Future<File> showAndStore(
    PictureCache cache,
    _ShownKind kind,
    String id, {
    bool release = true,
    Uint8List? bytes,
  }) async {
    final lease = _show(cache, kind, id);
    client.calls.last.complete(fetched(bytes ?? webp(2), etag: '"original"'));
    await pictureCacheIdle(cache);
    final file = (lease.value as ReadyPicture).file;
    if (release) lease.release();
    return file;
  }

  group('catalog pictures', () {
    test('each picture kind sends only its catalog asset request', () async {
      final httpClient = _PictureHttp(
        () => http.StreamedResponse(Stream.value(_sizedWebp(26)), 200),
      );
      final cache = await openCache(
        transport: PictureClient(client: httpClient),
      );
      final leases = [
        for (final kind in _ShownKind.values) _show(cache, kind, 'same-id'),
      ];
      await pictureCacheIdle(cache);

      expect(httpClient.requests.map((r) => r.url.toString()), [
        for (final kind in _ShownKind.values) _shownLink(kind, 'same-id'),
      ]);
      for (final request in httpClient.requests) {
        expect(request.method, 'GET');
        expect(request.headers['User-Agent'], 'Targrid/0.1.0');
        expect(request.followRedirects, isFalse);
      }
      expect(
        leases.map((lease) => (lease.value as ReadyPicture).file.path).toSet(),
        hasLength(_ShownKind.values.length),
      );
    });

    test(
      'each picture kind rejects unapproved links without a request',
      () async {
        final cache = await openCache();
        for (final kind in _ShownKind.values) {
          for (final link in [
            'https://other.invalid/image.webp',
            'http://assets.tarkov.dev/a.webp',
            'https://assets.tarkov.dev:443/a.webp',
            'https://assets.tarkov.dev:8443/a.webp',
            'https://other@assets.tarkov.dev/a.webp',
            'https://assets.tarkov.dev.other.invalid/a.webp',
            'https://assets.tarkov.dev/a.webp?',
            'https://assets.tarkov.dev/a.webp#',
            'https://assets.tarkov.dev/unknown-item-icon.jpg',
            'https://[bad',
          ]) {
            final lease = _show(cache, kind, link, link: link);
            expect(
              lease.value,
              const MissingPicture(),
              reason: '${kind.name}: $link',
            );
            lease.release();
          }
        }
        await pictureCacheIdle(cache);
        expect(client.calls, isEmpty);
        expect(folderNames(), isEmpty);
      },
    );

    test('portrait and quest holds share only their own request', () async {
      final cache = await openCache();
      final pairs = [
        for (final kind in [_ShownKind.trader, _ShownKind.quest])
          (_show(cache, kind, 'overlap'), _show(cache, kind, 'overlap')),
      ];
      expect(client.calls, hasLength(2));
      for (final (index, call) in client.calls.indexed) {
        call.complete(fetched(webp(index)));
      }
      await pictureCacheIdle(cache);
      for (final (first, second) in pairs) {
        expect(first.value, isA<ReadyPicture>());
        expect(first.value, second.value);
      }
      expect(pairs[0].$1.value, isNot(pairs[1].$1.value));
    });

    test(
      'only the last portrait or quest release cancels its request',
      () async {
        final cache = await openCache();
        for (final kind in [_ShownKind.trader, _ShownKind.quest]) {
          final first = _show(cache, kind, 'cancel');
          final second = _show(cache, kind, 'cancel');
          final attempt = client.calls.last;
          first.release();
          await Future<void>.value();
          expect(attempt.cancelled, isFalse);
          second.release();
          await pictureCacheIdle(cache);
          expect(attempt.cancelled, isTrue);
          expect(folderNames(), isEmpty);

          final shown = _show(cache, kind, 'cancel');
          expect(client.calls.last, isNot(same(attempt)));
          client.calls.last.complete(const IconFailed(IconFailureKind.status));
          await pictureCacheIdle(cache);
          shown.release();
        }
      },
    );

    test(
      'equal IDs in different kinds and late old links never share files',
      () async {
        final cache = await openCache();
        final icon = _show(cache, _ShownKind.item, 'same');
        final trader = _show(cache, _ShownKind.trader, 'same');
        final original = _show(cache, _ShownKind.quest, 'same');
        final old = client.calls.last;
        client.answerCancel = false;
        original.release();
        final replacement = _show(
          cache,
          _ShownKind.quest,
          'same',
          link: '$_base/replacement.webp',
        );
        expect(replacement.value, const MissingPicture());
        old.complete(fetched(webp(1)));

        await client.waitForCalls(4);
        for (final (index, call) in client.calls.indexed) {
          if (!call.isDone) call.complete(fetched(webp(index + 4)));
        }
        await pictureCacheIdle(cache);
        final files = [
          for (final lease in [icon, trader, replacement])
            (lease.value as ReadyPicture).file,
        ];
        expect(files.map((file) => file.path).toSet(), hasLength(3));
        expect(files.last.readAsBytesSync(), webp(7));
        expect(folderNames(), hasLength(3));
      },
    );

    test('exact-size bodies are admitted for all picture kinds', () async {
      final bytes = _sizedWebp(itemIconMaxBytes);
      final transport = _PictureHttp(
        () => http.StreamedResponse(
          Stream.value(bytes),
          200,
          contentLength: bytes.length,
        ),
      );
      final cache = await openCache(
        transport: PictureClient(client: transport),
      );
      for (final kind in _ShownKind.values) {
        final lease = _show(cache, kind, 'cap');
        await pictureCacheIdle(cache);
        expect((lease.value as ReadyPicture).file.lengthSync(), bytes.length);
        lease.release();
      }
    });

    test(
      'each kind rejects oversized, incomplete and stalled bodies',
      () async {
        final atLimit = _sizedWebp(itemIconMaxBytes);
        final incomplete = _sizedWebp(26)..[4] = 100;
        for (final (label, response)
            in <(String, http.StreamedResponse Function())>[
              (
                'declared',
                () => http.StreamedResponse(
                  const Stream.empty(),
                  200,
                  contentLength: itemIconMaxBytes + 1,
                ),
              ),
              (
                'streamed',
                () => http.StreamedResponse(
                  Stream.fromIterable([
                    atLimit,
                    [0],
                  ]),
                  200,
                ),
              ),
              (
                'incomplete',
                () => http.StreamedResponse(Stream.value(incomplete), 200),
              ),
            ]) {
          final transport = _PictureHttp(response);
          final cache = await openCache(
            transport: PictureClient(client: transport),
          );
          final leases = [
            for (final kind in _ShownKind.values) _show(cache, kind, label),
          ];
          await pictureCacheIdle(cache);
          expect(transport.requests, hasLength(3));
          expect(
            leases.map((lease) => lease.value),
            everyElement(isA<MissingPicture>()),
          );
          expect(folderNames(), isEmpty);
          await cache.dispose();
        }

        // The client tests run the real HTTP deadline in a fake time zone.
        // At the cache boundary, deliver that outcome without moving file I/O
        // into the fake zone.
        final cache = await openCache();
        for (final kind in _ShownKind.values) {
          final lease = _show(cache, kind, 'stall');
          client.calls.last.complete(const IconFailed(IconFailureKind.timeout));
          await pictureCacheIdle(cache);
          expect(lease.value, const MissingPicture());
          lease.release();
        }
        expect(client.calls, hasLength(3));
        expect(folderNames(), isEmpty);
      },
    );

    test('mixed pictures share a FIFO of four slots', () async {
      final cache = await openCache();
      const order = [
        _ShownKind.trader,
        _ShownKind.quest,
        _ShownKind.item,
        _ShownKind.trader,
        _ShownKind.quest,
        _ShownKind.item,
      ];
      for (final (i, kind) in order.indexed) {
        _show(cache, kind, '$i');
      }
      expect(client.calls, hasLength(4));
      for (final i in order.asMap().keys) {
        await client.waitForCalls(i + 1);
        expect(client.calls[i].link.toString(), _shownLink(order[i], '$i'));
        client.calls[i].complete(fetched(webp(i)));
      }
      await pictureCacheIdle(cache);
      expect(client.calls, hasLength(order.length));
      expect(client.maxActive, 4);
    });

    for (final fails in _ShownKind.values) {
      test(
        'each kind can pause every kind including already queued pictures: ${fails.name}',
        () async {
          final cache = await openCache(maxConcurrent: 2);
          _show(cache, fails, 'failed');
          _show(cache, _ShownKind.item, 'already-sent');
          for (final kind in _ShownKind.values) {
            _show(cache, kind, 'queued');
          }
          client.calls.first.complete(
            const IconFailed(
              IconFailureKind.transport,
              connectionFailure: true,
            ),
          );
          await Future<void>.value();
          elapsed = const Duration(seconds: 59);
          client.calls[1].complete(
            const IconFailed(IconFailureKind.timeout, connectionFailure: true),
          );
          await pictureCacheIdle(cache);

          for (final kind in _ShownKind.values) {
            expect(_show(cache, kind, 'queued').value, const MissingPicture());
            _show(cache, kind, 'new');
          }
          expect(client.calls, hasLength(2));
          elapsed = const Duration(seconds: 60);
          for (final kind in _ShownKind.values) {
            _show(cache, kind, 'queued');
          }
          expect(client.calls.skip(2).map((call) => call.link.toString()), [
            for (final kind in _ShownKind.values.take(2))
              _shownLink(kind, 'queued'),
          ]);
        },
      );
    }

    test('wall-clock changes do not change the elapsed pause', () async {
      final cache = await openCache();
      await failOnce(
        cache,
        'offline',
        const IconFailed(IconFailureKind.transport, connectionFailure: true),
      );

      now = fixtureNow.add(const Duration(hours: 2));
      _show(cache, _ShownKind.trader, 'forward');
      expect(client.calls, hasLength(1));

      now = fixtureNow.subtract(const Duration(hours: 2));
      _show(cache, _ShownKind.trader, 'backward');
      expect(client.calls, hasLength(1));

      elapsed = const Duration(seconds: 60);
      _show(cache, _ShownKind.trader, 'backward');
      expect(client.calls.map((call) => call.link.toString()), [
        linkFor('offline'),
        _shownLink(_ShownKind.trader, 'backward'),
      ]);
    });

    test('releasing a hold does not retry a skipped picture', () async {
      final cache = await openCache();
      await failOnce(
        cache,
        'offline',
        const IconFailed(IconFailureKind.transport, connectionFailure: true),
      );
      _show(cache, _ShownKind.trader, 'skipped');
      final second = _show(cache, _ShownKind.trader, 'skipped');
      elapsed = const Duration(seconds: 60);
      second.release();
      expect(client.calls, hasLength(1));
      _show(cache, _ShownKind.trader, 'skipped');
      expect(client.calls, hasLength(2));
    });

    test('cached files survive a skipped revalidation', () async {
      final cache = await openCache();
      final file = await showAndStore(cache, _ShownKind.trader, 'saved');
      now = fixtureNow.add(const Duration(days: 30));
      await failOnce(
        cache,
        'offline',
        const IconFailed(IconFailureKind.transport, connectionFailure: true),
      );
      final lease = _show(cache, _ShownKind.trader, 'saved');
      expect(lease.value, ReadyPicture(file));
      expect(client.calls, hasLength(2));
      elapsed = const Duration(seconds: 60);
      _show(cache, _ShownKind.trader, 'saved');
      expect(client.calls.last.etag, '"original"');
      expect(
        client.calls.last.link.toString(),
        _shownLink(_ShownKind.trader, 'saved'),
      );
    });

    test('only pre-header failures pause unrelated pictures', () async {
      final cache = await openCache();
      final a = _show(cache, _ShownKind.quest, 'cancelled');
      a.release();
      await pictureCacheIdle(cache);
      for (final (kind, failure) in [
        (_ShownKind.trader, const IconFailed(IconFailureKind.timeout)),
        (_ShownKind.quest, const IconFailed(IconFailureKind.transport)),
        (_ShownKind.item, const IconFailed(IconFailureKind.status)),
      ]) {
        _show(cache, kind, 'response-fails');
        client.calls.last.complete(failure);
        await pictureCacheIdle(cache);
      }
      db.failUpserts = true;
      _show(cache, _ShownKind.quest, 'storage-fails');
      client.calls.last.complete(fetched(webp(3)));
      await pictureCacheIdle(cache);
      _show(cache, _ShownKind.item, 'unrelated');
      expect(client.calls, hasLength(6));
      expect(
        client.calls.last.link.toString(),
        _shownLink(_ShownKind.item, 'unrelated'),
      );
    });

    test(
      "restart clears the shared pause but keeps a failed link's wait",
      () async {
        final cache = await openCache();
        await failOnce(
          cache,
          'offline',
          const IconFailed(IconFailureKind.transport, connectionFailure: true),
        );
        await cache.dispose();

        final reopened = await openCache();
        reopened.acquire('offline', linkFor('offline'));
        _show(reopened, _ShownKind.quest, 'new');
        expect(client.calls, hasLength(2));
        expect(
          client.calls.last.link.toString(),
          _shownLink(_ShownKind.quest, 'new'),
        );
      },
    );

    test(
      'a 304 renews each non-item kind without replacing the file',
      () async {
        final cache = await openCache();
        for (final kind in [_ShownKind.trader, _ShownKind.quest]) {
          final file = await showAndStore(cache, kind, 'renew');
          now = now.add(const Duration(days: 30));
          final old = _show(cache, kind, 'renew');
          expect(old.value, ReadyPicture(file));
          expect(client.calls.last.etag, '"original"');
          final count = client.calls.length;
          client.calls.last.complete(const IconNotModified());
          await pictureCacheIdle(cache);
          old.release();
          expect(_show(cache, kind, 'renew').value, ReadyPicture(file));
          expect(client.calls, hasLength(count));
        }
      },
    );

    test(
      'cached portraits and quest pictures keep their paths on reopen',
      () async {
        final cache = await openCache();
        final files = [
          for (final kind in [_ShownKind.trader, _ShownKind.quest])
            await showAndStore(cache, kind, 'retained'),
        ];
        await cache.dispose();
        final reopened = await openCache();
        for (final (i, kind) in [_ShownKind.trader, _ShownKind.quest].indexed) {
          expect(
            _show(reopened, kind, 'retained').value,
            ReadyPicture(files[i]),
          );
        }
        expect(client.calls, hasLength(2));
        expect(folderNames(), hasLength(2));
      },
    );

    test(
      'failed revalidation leaves each non-item file usable after reopen',
      () async {
        final cache = await openCache();
        final kinds = [_ShownKind.trader, _ShownKind.quest];
        final files = [
          for (final kind in kinds) await showAndStore(cache, kind, 'old'),
        ];
        now = now.add(const Duration(days: 30));
        for (final kind in kinds) {
          _show(cache, kind, 'old');
          client.calls.last.complete(const IconFailed(IconFailureKind.status));
        }
        await pictureCacheIdle(cache);
        await cache.dispose();
        final reopened = await openCache();
        for (final (i, kind) in kinds.indexed) {
          expect(_show(reopened, kind, 'old').value, ReadyPicture(files[i]));
        }
        expect(client.calls, hasLength(4));
      },
    );

    test(
      'storing mixed kinds under the injected budget evicts nothing',
      () async {
        final cache = await openCache(budget: 92);
        for (final kind in _ShownKind.values) {
          await showAndStore(cache, kind, 'fits');
        }
        expect(folderNames(), hasLength(3));
      },
    );

    test(
      'incoming icons reclaim held non-item space before item files',
      () async {
        final cache = await openCache(budget: 60);
        final oldestIcon = await showAndStore(
          cache,
          _ShownKind.item,
          'initial',
        );
        final portrait = await showAndStore(
          cache,
          _ShownKind.trader,
          'held',
          release: false,
        );
        final newestIcon = await showAndStore(cache, _ShownKind.item, 'new');
        expect(oldestIcon.existsSync(), isTrue);
        expect(newestIcon.existsSync(), isTrue);
        expect(portrait.existsSync(), isFalse);
      },
    );

    test(
      'non-item writes replace only the oldest unheld non-item files',
      () async {
        final cache = await openCache(budget: 120);
        final item = await showAndStore(cache, _ShownKind.item, 'item');
        final held = await showAndStore(
          cache,
          _ShownKind.trader,
          'held',
          release: false,
        );
        now = now.add(const Duration(seconds: 1));
        final older = await showAndStore(cache, _ShownKind.quest, 'oldest');
        now = now.add(const Duration(seconds: 1));
        final newer = await showAndStore(cache, _ShownKind.trader, 'newer');
        final added = await showAndStore(cache, _ShownKind.quest, 'added');
        expect(
          [item, held, newer, added].map((file) => file.existsSync()),
          everyElement(isTrue),
        );
        expect(older.existsSync(), isFalse);
        expect(folderNames(), hasLength(4));
      },
    );

    test(
      'rejected new pictures do not redownload or delete good files',
      () async {
        final cache = await openCache(budget: 60);
        final icon = await showAndStore(cache, _ShownKind.item, 'kept');
        final held = await showAndStore(
          cache,
          _ShownKind.trader,
          'held',
          release: false,
        );
        final quest = _show(cache, _ShownKind.quest, 'waiting');
        final sent = client.calls.length;
        client.calls.last.complete(fetched(webp(5)));
        // Let the response settle. A retry without a failure wait sends a new GET.
        await Future.any([
          pictureCacheIdle(cache),
          client.waitForCalls(sent + 1),
        ]);
        expect(quest.value, const MissingPicture());
        quest.release();
        now = now.add(const Duration(hours: 23));
        _show(cache, _ShownKind.quest, 'waiting');
        expect(client.calls, hasLength(sent));
        expect(icon.existsSync(), isTrue);
        expect(held.existsSync(), isTrue);
      },
    );

    test('rejected replacements keep their old file and wait', () async {
      final cache = await openCache(budget: 60);
      await showAndStore(cache, _ShownKind.item, 'kept');
      final portrait = await showAndStore(cache, _ShownKind.trader, 'small');
      now = now.add(const Duration(days: 30));
      final lease = _show(cache, _ShownKind.trader, 'small');
      final sent = client.calls.length;
      client.calls.last.complete(fetched(webp(3, extra: 5)));
      await Future.any([
        pictureCacheIdle(cache),
        client.waitForCalls(sent + 1),
      ]);
      expect(lease.value, ReadyPicture(portrait));
      _show(cache, _ShownKind.trader, 'small');
      expect(client.calls, hasLength(sent));
      expect(portrait.readAsBytesSync(), webp(2));
    });

    for (final writingKind in [_ShownKind.item, _ShownKind.trader]) {
      test(
        '${writingKind.name} storage uses its existing request-slot rule',
        () async {
          final cache = await openCache(budget: 30, maxConcurrent: 1);
          await showAndStore(cache, _ShownKind.quest, 'victim');
          final entering = Completer<void>();
          final unblock = Completer<void>();
          db.beforeEviction = (_) {
            entering.complete();
            return unblock.future;
          };
          final writing = _show(cache, writingKind, 'writing');
          client.calls.last.complete(fetched(webp(7)));
          try {
            await entering.future;
            _show(cache, _ShownKind.quest, 'queued');
            expect(
              client.calls,
              hasLength(writingKind == _ShownKind.item ? 3 : 2),
            );
          } finally {
            unblock.complete();
            db.beforeEviction = null;
          }
          await client.waitForCalls(3);
          client.calls.last.complete(const IconFailed(IconFailureKind.status));
          await pictureCacheIdle(cache);
          expect(writing.value, isA<ReadyPicture>());
        },
      );
    }

    for (final commits in [true, false]) {
      test(
        commits
            ? 'acquisition during storage never shows an about-to-be-evicted file'
            : 'failed eviction restores the file and keeps a concurrent wait',
        () async {
          final cache = await openCache(budget: 30);
          final victim = await showAndStore(cache, _ShownKind.quest, 'victim');
          now = now.add(const Duration(days: 30));
          final entering = Completer<void>();
          final unblock = Completer<void>();
          db.beforeEviction = (_) {
            entering.complete();
            return unblock.future;
          };
          final added = _show(cache, _ShownKind.trader, 'new');
          client.calls.last.complete(fetched(webp(7)));
          late PictureLease duringCommit;
          try {
            await entering.future;
            duringCommit = _show(cache, _ShownKind.quest, 'victim');
            expect(duringCommit.value, const MissingPicture());
            final refetch = client.calls.last;
            expect(
              refetch.link.toString(),
              _shownLink(_ShownKind.quest, 'victim'),
            );
            expect(refetch.etag, isNull);
            refetch.complete(const IconFailed(IconFailureKind.status));
            await refetch.result;
          } finally {
            if (commits) {
              unblock.complete();
            } else {
              unblock.completeError(StateError('fixture commit failed'));
            }
            db.beforeEviction = null;
          }

          await pictureCacheIdle(cache);
          final expectedVictim = commits
              ? const MissingPicture()
              : ReadyPicture(victim);
          expect(duringCommit.value, expectedVictim);
          expect(victim.existsSync(), !commits);
          if (commits) {
            expect(added.value, isA<ReadyPicture>());
          } else {
            expect(added.value, const MissingPicture());
            expect(folderNames(), [victim.uri.pathSegments.last]);
          }
          await cache.dispose();

          final reopened = await openCache(budget: 30);
          expect(
            _show(reopened, _ShownKind.quest, 'victim').value,
            expectedVictim,
          );
          expect(
            client.calls,
            hasLength(3),
            reason: 'the new wait survives the transaction',
          );
        },
      );
    }

    test('a new hold during the file write prevents eviction', () async {
      final cache = await openCache(budget: 30);
      final victim = await showAndStore(cache, _ShownKind.quest, 'victim');
      final hold = _HoldTemporaryWrite();
      await IOOverrides.runWithIOOverrides(() async {
        final added = _show(cache, _ShownKind.trader, 'new');
        client.calls.last.complete(fetched(webp(7)));
        late PictureLease showing;
        try {
          await hold.opening.future;
          showing = _show(cache, _ShownKind.quest, 'victim');
          expect(showing.value, ReadyPicture(victim));
        } finally {
          hold.resume.complete();
        }
        await Future.any([pictureCacheIdle(cache), client.waitForCalls(3)]);
        expect(added.value, const MissingPicture());
        expect(showing.value, ReadyPicture(victim));
        expect(folderNames(), [victim.uri.pathSegments.last]);

        now = now.add(const Duration(hours: 23));
        _show(cache, _ShownKind.trader, 'new');
        expect(client.calls, hasLength(2));
      }, hold);
    });

    test('an evicted non-item failure survives eviction and reopen', () async {
      final cache = await openCache(budget: 30);
      final previous = await showAndStore(cache, _ShownKind.quest, 'old');
      now = now.add(const Duration(days: 30));
      _show(cache, _ShownKind.quest, 'old');
      client.calls.last.complete(const IconFailed(IconFailureKind.status));
      await pictureCacheIdle(cache);
      await showAndStore(cache, _ShownKind.item, 'makes-room');
      expect(previous.existsSync(), isFalse);
      await cache.dispose();

      final reopened = await openCache(budget: 30);
      expect(
        _show(reopened, _ShownKind.quest, 'old').value,
        const MissingPicture(),
      );
      expect(client.calls, hasLength(3));
    });
  });

  group('legacy icon cache upgrade', () {
    Future<(BlackgridDatabase, File)> oldCache({bool due = false}) async {
      final schema = await SchemaVerifier(GeneratedHelper()).schemaAt(13);
      addTearDown(schema.close);
      final bytes = webp(6);
      final name = iconName('a', bytes);
      final file = File('${dir.path}${Platform.pathSeparator}$name')
        ..writeAsBytesSync(bytes);
      final validated = due ? now.subtract(const Duration(days: 30)) : now;
      const sql =
          'INSERT INTO item_icon_records VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)';
      schema.rawDatabase.execute(sql, [
        'a',
        linkFor('a'),
        name,
        bytes.length,
        '"old-etag"',
        validated.millisecondsSinceEpoch ~/ 1000,
        now.millisecondsSinceEpoch ~/ 1000,
        null,
        null,
      ]);
      schema.rawDatabase.execute(sql, [
        'retry',
        linkFor('retry'),
        null,
        0,
        null,
        null,
        now.millisecondsSinceEpoch ~/ 1000,
        now.add(const Duration(hours: 23)).millisecondsSinceEpoch ~/ 1000,
        linkFor('retry'),
      ]);
      final database = BlackgridDatabase(schema.newConnection());
      addTearDown(() async {
        for (final cache in caches) {
          await cache.dispose();
        }
        await database.close();
      });
      return (database, file);
    }

    test('a v13 icon is ready at its original path after upgrade', () async {
      final (database, file) = await oldCache();
      final cache = await openCache(database: database);
      expect(cache.acquire('a', linkFor('a')).value, ReadyPicture(file));
      expect(client.calls, isEmpty);
      final version = await database
          .customSelect('PRAGMA user_version')
          .getSingle();
      expect(
        version.read<int>('user_version'),
        allOf(database.schemaVersion, greaterThan(13)),
      );
    });

    test('a v13 cache keeps validators and failed-link waits', () async {
      final (database, file) = await oldCache(due: true);
      final cache = await openCache(database: database);
      expect(cache.acquire('a', linkFor('a')).value, ReadyPicture(file));
      expect(
        cache.acquire('retry', linkFor('retry')).value,
        const MissingPicture(),
      );
      expect(client.calls.single.etag, '"old-etag"');
      client.calls.single.complete(const IconNotModified());
      await pictureCacheIdle(cache);
      final version = await database
          .customSelect('PRAGMA user_version')
          .getSingle();
      expect(
        version.read<int>('user_version'),
        allOf(database.schemaVersion, greaterThan(13)),
      );
    });
  });

  group('item icon cache', () {
    test('Read-only icon lookup makes no request or cache write', () async {
      final old = now.subtract(const Duration(days: 31));
      final file = await seed('a', validatedAt: old, lastShownAt: old);
      final cache = await openCache();
      expect(cache.peek('a', linkFor('a')), ReadyPicture(file));
      expect(cache.peek('a', linkFor('replaced')), const MissingPicture());
      expect(
        cache.peek('uncached', linkFor('uncached')),
        const MissingPicture(),
      );
      file.deleteSync();
      expect(cache.peek('a', linkFor('a')), const MissingPicture());
      await pictureCacheIdle(cache);
      expect(client.calls, isEmpty);
      expect((await rowFor('a'))!.lastShownAt, atMoment(old));
      expect((await rowFor('a'))!.fileName, isNotNull);
      expect(await rowFor('uncached'), isNull);
    });

    test(
      'names files from hashes so unsafe item ids stay inside the folder',
      () async {
        final cache = await openCache();
        const ids = ['../../x', r'a\b', 'c:d'];
        final leases = [
          for (final (i, id) in ids.indexed) cache.acquire(id, linkFor('x$i')),
        ];
        expect(client.calls, hasLength(3));
        for (var i = 0; i < ids.length; i++) {
          client.calls[i].complete(fetched(webp(i + 1)));
        }
        final ready = [for (final lease in leases) await whenReady(lease)];
        await pictureCacheIdle(cache);

        final entities = dir.listSync();
        expect(entities, hasLength(3));
        for (final entity in entities) {
          expect(entity, isA<File>());
          expect(entity.parent.path, dir.path);
          final name = entity.uri.pathSegments.last;
          for (final id in ids) {
            expect(name, isNot(contains(id)));
          }
          expect(name, matches(RegExp(r'^[0-9a-f]{16}-[0-9a-f]{16}\.webp$')));
        }
        for (final r in ready) {
          expect(r.file.parent.path, dir.path);
        }
        expect(root.listSync().map((e) => e.path), [dir.path]);
      },
    );

    test(
      'first acquire of an uncached item sends one GET and becomes ready',
      () async {
        final cache = await openCache();
        final lease = cache.acquire('a', linkFor('a'));
        expect(lease.pictureId, 'a');
        expect(lease.value, isA<MissingPicture>());
        expect(client.calls, hasLength(1));
        expect(client.calls.single.link, Uri.parse(linkFor('a')));
        expect(client.calls.single.etag, isNull);

        final body = webp(7);
        client.calls.single.complete(fetched(body, etag: '"e1"'));
        final ready = await whenReady(lease);
        expect(ready.file.readAsBytesSync(), body);
        expect(ready.file.parent.path, dir.path);
        final row = await rowFor('a');
        expect(row!.link, linkFor('a'));
        expect(row.fileName, iconName('a', body));
        expect(row.byteSize, body.length);
        expect(row.etag, '"e1"');
        expect(row.validatedAt, atMoment(now));
        expect(client.calls, hasLength(1));
      },
    );

    test('an item with no icon link stays generic and sends nothing', () async {
      final cache = await openCache();
      final lease = cache.acquire('a', null);
      await pictureCacheIdle(cache);
      expect(lease.value, isA<MissingPicture>());
      expect(client.calls, isEmpty);
      expect(await db.readPictures(), isEmpty);
      lease.release();
    });

    test('two leases on one item share one request', () async {
      final cache = await openCache();
      final card = cache.acquire('a', linkFor('a'));
      final row = cache.acquire('a', linkFor('a'));
      expect(client.calls, hasLength(1));
      client.calls.single.complete(fetched(webp(1)));
      final cardReady = await whenReady(card);
      final rowReady = await whenReady(row);
      expect(cardReady.file.path, rowReady.file.path);
      expect(client.calls, hasLength(1));
    });

    test(
      're-acquiring during a held download sends no second request',
      () async {
        final cache = await openCache();
        final card = cache.acquire('a', linkFor('a'));
        final row = cache.acquire('a', linkFor('a'));
        card.release();
        final again = cache.acquire('a', linkFor('a'));
        expect(client.calls, hasLength(1));
        expect(client.calls.single.cancelled, isFalse);
        client.calls.single.complete(fetched(webp(1)));
        await whenReady(row);
        await whenReady(again);
        expect(client.calls, hasLength(1));
        expect(client.calls.single.cancelled, isFalse);
      },
    );

    test(
      'a 400-day-old icon validated 10 days ago is used without a request',
      () async {
        final file = await seed(
          'a',
          validatedAt: now.subtract(const Duration(days: 10)),
          lastShownAt: now.subtract(const Duration(days: 400)),
        );
        final cache = await openCache();
        final lease = cache.acquire('a', linkFor('a'));
        expect((lease.value as ReadyPicture).file.path, file.path);
        await pictureCacheIdle(cache);
        expect(client.calls, isEmpty);
        expect(file.existsSync(), isTrue);
      },
    );

    test('a new icon link downloads once and removes the old file unless it is the same file', () async {
      final sameBody = webp(1);
      final oldBody = webp(2);
      final sameFile = await seed(
        'same',
        link: '$_base/old-same.webp',
        bytes: sameBody,
      );
      final oldFile = await seed(
        'moved',
        link: '$_base/old-moved.webp',
        bytes: oldBody,
      );
      final cache = await openCache();

      final moved = cache.acquire('moved', linkFor('moved'));
      final same = cache.acquire('same', linkFor('same'));
      expect(moved.value, isA<MissingPicture>());
      expect(same.value, isA<MissingPicture>());
      expect(client.calls.map((c) => c.link.toString()), [
        linkFor('moved'),
        linkFor('same'),
      ]);

      final newBody = webp(3);
      client.calls[0].complete(fetched(newBody));
      client.calls[1].complete(fetched(sameBody));
      final movedReady = await whenReady(moved);
      final sameReady = await whenReady(same);
      await pictureCacheIdle(cache);

      expect(oldFile.existsSync(), isFalse);
      expect(movedReady.file.path, isNot(oldFile.path));
      expect(movedReady.file.readAsBytesSync(), newBody);
      expect(sameReady.file.path, sameFile.path);
      expect(sameFile.existsSync(), isTrue);
      expect((await rowFor('moved'))!.link, linkFor('moved'));
      expect((await rowFor('same'))!.link, linkFor('same'));
      expect(client.calls, hasLength(2));
    });

    test('a recorded icon whose file is gone downloads again', () async {
      await seed('a', writeFile: false);
      final cache = await openCache();
      final lease = cache.acquire('a', linkFor('a'));
      expect(lease.value, isA<MissingPicture>());
      expect(client.calls, hasLength(1));
      client.calls.single.complete(fetched(webp(5)));
      final ready = await whenReady(lease);
      expect(ready.file.existsSync(), isTrue);
      expect(client.calls, hasLength(1));
    });

    test('an icon validated 29 days ago is not revalidated', () async {
      await seed('a', validatedAt: now.subtract(const Duration(days: 29)));
      final cache = await openCache();
      final lease = cache.acquire('a', linkFor('a'));
      await pictureCacheIdle(cache);
      expect(lease.value, isA<ReadyPicture>());
      expect(client.calls, isEmpty);
    });

    test('a 30-day-old icon revalidates with If-None-Match and a 304 keeps the file', () async {
      final file = await seed(
        'a',
        etag: '"e1"',
        validatedAt: now.subtract(const Duration(days: 30)),
      );
      final modified = file.lastModifiedSync();
      final cache = await openCache();
      final lease = cache.acquire('a', linkFor('a'));
      expect((lease.value as ReadyPicture).file.path, file.path);
      expect(client.calls, hasLength(1));
      expect(client.calls.single.etag, '"e1"');

      client.calls.single.complete(const IconNotModified());
      await pictureCacheIdle(cache);
      expect((lease.value as ReadyPicture).file.path, file.path);
      expect(file.lastModifiedSync(), modified);
      final row = await rowFor('a');
      expect(row!.validatedAt, atMoment(now));
      expect(row.fileName, iconName('a', webp(1)));

      cache.acquire('a', linkFor('a'));
      expect(client.calls, hasLength(1));
    });

    test('a 304 after the file vanished mid-revalidation downloads it again without a wait', () async {
      final file = await seed(
        'a',
        etag: '"e1"',
        validatedAt: now.subtract(const Duration(days: 30)),
      );
      final cache = await openCache();
      final card = cache.acquire('a', linkFor('a'));
      expect(client.calls.single.etag, '"e1"');

      file.deleteSync();
      final row = cache.acquire('a', linkFor('a'));
      expect(row.value, isA<MissingPicture>());
      expect(client.calls, hasLength(1));

      client.calls.single.complete(const IconNotModified());
      // Idle with no second call means the 304 ended the work, as a failure.
      await Future.any([client.waitForCalls(2), pictureCacheIdle(cache)]);
      expect(client.calls, hasLength(2));
      expect(client.calls[1].link.toString(), linkFor('a'));
      expect(client.calls[1].etag, isNull);

      client.calls[1].complete(fetched(webp(5)));
      final ready = await whenReady(row);
      expect(ready.file.existsSync(), isTrue);
      await pictureCacheIdle(cache);
      final stored = await rowFor('a');
      expect(stored!.failedUntil, isNull);
      expect(stored.failedLink, isNull);
      expect(client.calls, hasLength(2));
      card.release();
      row.release();
    });

    test(
      'a 304 to an unconditional first download is a failure with one GET',
      () async {
        final cache = await openCache();
        final lease = cache.acquire('a', linkFor('a'));
        expect(client.calls.single.etag, isNull);

        client.calls.single.complete(const IconNotModified());
        // Idle with no second call means the 304 ended the work.
        await Future.any([client.waitForCalls(2), pictureCacheIdle(cache)]);
        expect(client.calls, hasLength(1));
        expect(lease.value, isA<MissingPicture>());
        final row = await rowFor('a');
        expect(row!.fileName, isNull);
        expect(row.failedUntil, atMoment(now.add(const Duration(hours: 24))));
        expect(row.failedLink, linkFor('a'));

        cache.acquire('a', linkFor('a'));
        expect(client.calls, hasLength(1));
        lease.release();
      },
    );

    test(
      'a 304 to an ETag-less revalidation keeps the file and waits',
      () async {
        final validated = now.subtract(const Duration(days: 30));
        final file = await seed('a', validatedAt: validated);
        final cache = await openCache();
        final lease = cache.acquire('a', linkFor('a'));
        expect((lease.value as ReadyPicture).file.path, file.path);
        expect(client.calls.single.etag, isNull);

        client.calls.single.complete(const IconNotModified());
        await Future.any([client.waitForCalls(2), pictureCacheIdle(cache)]);
        expect(client.calls, hasLength(1));
        expect((lease.value as ReadyPicture).file.path, file.path);
        final row = await rowFor('a');
        expect(row!.fileName, iconName('a', webp(1)));
        expect(row.validatedAt, atMoment(validated));
        expect(row.failedUntil, atMoment(now.add(const Duration(hours: 24))));
        expect(row.failedLink, linkFor('a'));

        cache.acquire('a', linkFor('a'));
        expect(client.calls, hasLength(1));
        lease.release();
      },
    );

    test(
      'a 304 after the file vanished allows one plain GET, then waits',
      () async {
        final file = await seed(
          'a',
          etag: '"e1"',
          validatedAt: now.subtract(const Duration(days: 30)),
        );
        final cache = await openCache();
        final lease = cache.acquire('a', linkFor('a'));
        expect(client.calls.single.etag, '"e1"');

        file.deleteSync();
        client.calls.single.complete(const IconNotModified());
        await Future.any([client.waitForCalls(2), pictureCacheIdle(cache)]);
        expect(client.calls, hasLength(2));
        expect(client.calls[1].etag, isNull);

        client.calls[1].complete(const IconNotModified());
        await Future.any([client.waitForCalls(3), pictureCacheIdle(cache)]);
        expect(client.calls, hasLength(2));
        expect(lease.value, isA<MissingPicture>());
        final row = await rowFor('a');
        expect(row!.failedUntil, atMoment(now.add(const Duration(hours: 24))));
        expect(row.failedLink, linkFor('a'));

        cache.acquire('a', linkFor('a'));
        expect(client.calls, hasLength(2));
        lease.release();
      },
    );

    test(
      'a shared pause holds the plain GET after a vanished-file 304',
      () async {
        final file = await seed(
          'a',
          etag: '"e1"',
          validatedAt: now.subtract(const Duration(days: 30)),
        );
        final cache = await openCache();
        final lease = cache.acquire('a', linkFor('a'));
        final revalidation = client.calls.single;
        expect(revalidation.etag, '"e1"');
        final offline = cache.acquire('offline', linkFor('offline'));

        // The connection failure lands first and starts the shared pause;
        // then the 304 finds the file gone.
        file.deleteSync();
        client.calls[1].complete(
          const IconFailed(IconFailureKind.transport, connectionFailure: true),
        );
        revalidation.complete(const IconNotModified());
        await Future.any([client.waitForCalls(3), pictureCacheIdle(cache)]);
        expect(client.calls, hasLength(2));
        expect(lease.value, isA<MissingPicture>());

        elapsed = const Duration(seconds: 60);
        await Future.any([client.waitForCalls(3), pictureCacheIdle(cache)]);
        expect(client.calls, hasLength(2));

        cache.acquire('a', linkFor('a'));
        expect(client.calls, hasLength(3));
        expect(client.calls[2].link.toString(), linkFor('a'));
        expect(client.calls[2].etag, isNull);
        lease.release();
        offline.release();
      },
    );

    test('a cached file that cannot be read downloads again', () async {
      final file = await seed('a');
      // An exclusive lock through another handle makes reads fail on
      // Windows while the file still exists.
      final lock = file.openSync(mode: FileMode.append)
        ..lockSync(FileLock.exclusive);
      var locked = true;
      addTearDown(() {
        if (locked) lock.closeSync();
      });
      final cache = await openCache();
      final lease = cache.acquire('a', linkFor('a'));
      expect(lease.value, isA<MissingPicture>());
      expect(client.calls, hasLength(1));
      expect(client.calls.single.etag, isNull);

      lock
        ..unlockSync()
        ..closeSync();
      locked = false;
      client.calls.single.complete(fetched(webp(8)));
      final ready = await whenReady(lease);
      expect(ready.file.readAsBytesSync(), webp(8));
      lease.release();
    }, testOn: 'windows');

    test(
      'a 304 for a file deleted with no new acquire downloads it again',
      () async {
        final file = await seed(
          'a',
          etag: '"e1"',
          validatedAt: now.subtract(const Duration(days: 30)),
        );
        final cache = await openCache();
        final lease = cache.acquire('a', linkFor('a'));
        expect(client.calls.single.etag, '"e1"');

        file.deleteSync();
        client.calls.single.complete(const IconNotModified());
        await Future.any([client.waitForCalls(2), pictureCacheIdle(cache)]);
        expect(client.calls, hasLength(2));
        expect(client.calls[1].etag, isNull);
        expect(lease.value, isA<MissingPicture>());

        client.calls[1].complete(fetched(webp(6)));
        final ready = await whenReady(lease);
        expect(ready.file.existsSync(), isTrue);
        lease.release();
      },
    );

    test(
      'a 304 whose write fails records no failure and sends nothing more',
      () async {
        final file = await seed(
          'a',
          etag: '"e1"',
          validatedAt: now.subtract(const Duration(days: 30)),
        );
        final cache = await openCache();
        final card = cache.acquire('a', linkFor('a'));
        db.failUpserts = true;
        client.calls.single.complete(const IconNotModified());
        await pictureCacheIdle(cache);
        // No new revalidation while the database keeps failing.
        expect(client.calls, hasLength(1));
        expect(card.value, isA<ReadyPicture>());

        // Without a failure wait, a vanished file downloads again at once.
        db.failUpserts = false;
        file.deleteSync();
        final row = cache.acquire('a', linkFor('a'));
        expect(client.calls, hasLength(2));
        expect(client.calls[1].etag, isNull);
        client.calls[1].complete(fetched(webp(7)));
        await whenReady(row);
        card.release();
        row.release();
      },
    );

    test(
      'a 200 revalidation replaces the icon and stores the new etag',
      () async {
        final oldFile = await seed(
          'a',
          etag: '"e1"',
          validatedAt: now.subtract(const Duration(days: 31)),
        );
        final cache = await openCache();
        final lease = cache.acquire('a', linkFor('a'));
        final newBody = webp(9);
        client.calls.single.complete(fetched(newBody, etag: '"e2"'));
        await pictureCacheIdle(cache);

        final ready = lease.value as ReadyPicture;
        expect(ready.file.path, isNot(oldFile.path));
        expect(ready.file.readAsBytesSync(), newBody);
        expect(oldFile.existsSync(), isFalse);
        final row = await rowFor('a');
        expect(row!.etag, '"e2"');
        expect(row.fileName, iconName('a', newBody));
        expect(row.validatedAt, atMoment(now));
      },
    );

    test('a 200 revalidation with identical bytes keeps the file and sends nothing next time', () async {
      final body = webp(1);
      final file = await seed(
        'a',
        bytes: body,
        etag: '"e1"',
        validatedAt: now.subtract(const Duration(days: 40)),
      );
      final modified = file.lastModifiedSync();
      final cache = await openCache();
      final lease = cache.acquire('a', linkFor('a'));
      client.calls.single.complete(fetched(body, etag: '"e2"'));
      await pictureCacheIdle(cache);

      expect((lease.value as ReadyPicture).file.path, file.path);
      expect(file.existsSync(), isTrue);
      expect(file.lastModifiedSync(), modified);
      expect(folderNames(), [iconName('a', body)]);
      final row = await rowFor('a');
      expect(row!.etag, '"e2"');
      expect(row.validatedAt, atMoment(now));

      cache.acquire('a', linkFor('a'));
      await pictureCacheIdle(cache);
      expect(client.calls, hasLength(1));
    });

    test('a failed revalidation keeps the cached icon ready', () async {
      final file = await seed(
        'a',
        etag: '"e1"',
        validatedAt: now.subtract(const Duration(days: 45)),
      );
      final cache = await openCache();
      final lease = cache.acquire('a', linkFor('a'));
      client.calls.single.complete(const IconFailed(IconFailureKind.status));
      await pictureCacheIdle(cache);

      expect((lease.value as ReadyPicture).file.path, file.path);
      expect(file.existsSync(), isTrue);
      final row = await rowFor('a');
      expect(row!.fileName, isNotNull);
      expect(row.failedLink, linkFor('a'));
      expect(row.failedUntil, atMoment(now.add(const Duration(hours: 24))));
      cache.acquire('a', linkFor('a'));
      expect(client.calls, hasLength(1));
    });

    test('a 404 item shown 50 times in 23 hours sends one request', () async {
      final cache = await openCache();
      await failOnce(cache, 'a');
      expect(client.calls, hasLength(1));
      for (var i = 1; i <= 50; i++) {
        now = fixtureNow.add(Duration(minutes: i * 23 * 60 ~/ 50));
        final lease = cache.acquire('a', linkFor('a'));
        expect(lease.value, isA<MissingPicture>());
        lease.release();
      }
      await pictureCacheIdle(cache);
      expect(client.calls, hasLength(1));
    });

    test('a reopened cache keeps the failure wait', () async {
      final first = await openCache();
      await failOnce(first, 'a');
      await first.dispose();

      now = fixtureNow.add(const Duration(hours: 5));
      final second = await openCache();
      final lease = second.acquire('a', linkFor('a'));
      await pictureCacheIdle(second);
      expect(lease.value, isA<MissingPicture>());
      expect(client.calls, hasLength(1));
    });

    test('after 24 hours a failed item gets exactly one new request', () async {
      final cache = await openCache();
      await failOnce(cache, 'a');

      now = fixtureNow.add(
        const Duration(hours: 24) - const Duration(seconds: 1),
      );
      cache.acquire('a', linkFor('a')).release();
      expect(client.calls, hasLength(1));

      now = fixtureNow.add(const Duration(hours: 24));
      final first = cache.acquire('a', linkFor('a'));
      final second = cache.acquire('a', linkFor('a'));
      expect(client.calls, hasLength(2));
      client.calls.last.complete(fetched(webp(4)));
      await whenReady(first);
      await whenReady(second);
      expect(client.calls, hasLength(2));
    });

    test(
      'a new icon link inside the wait sends one request to the new link',
      () async {
        final cache = await openCache();
        await failOnce(cache, 'a');

        now = fixtureNow.add(const Duration(hours: 1));
        final lease = cache.acquire('a', '$_base/a-icon-v2.webp');
        cache.acquire('a', '$_base/a-icon-v2.webp');
        expect(client.calls, hasLength(2));
        expect(client.calls.last.link, Uri.parse('$_base/a-icon-v2.webp'));
        client.calls.last.complete(fetched(webp(6)));
        await whenReady(lease);
        expect((await rowFor('a'))!.failedUntil, isNull);
      },
    );

    test("one item's failure wait does not block another", () async {
      final cache = await openCache();
      await failOnce(cache, 'a');
      final other = cache.acquire('b', linkFor('b'));
      expect(client.calls, hasLength(2));
      expect(client.calls.last.link, Uri.parse(linkFor('b')));
      client.calls.last.complete(fetched(webp(2)));
      await whenReady(other);
    });

    test('client failures start the wait', () async {
      final cache = await openCache();
      for (final (i, kind) in IconFailureKind.values.indexed) {
        elapsed = Duration(minutes: i);
        now = fixtureNow.add(elapsed);
        await failOnce(
          cache,
          'item$i',
          IconFailed(
            kind,
            connectionFailure:
                kind == IconFailureKind.transport ||
                kind == IconFailureKind.timeout,
          ),
        );
        final row = await rowFor('item$i');
        expect(row!.fileName, isNull, reason: '$kind');
        expect(row.failedUntil, atMoment(now.add(const Duration(hours: 24))));
        expect(row.failedLink, linkFor('item$i'));
        final lease = cache.acquire('item$i', linkFor('item$i'));
        expect(lease.value, isA<MissingPicture>());
        lease.release();
      }
      expect(client.calls, hasLength(IconFailureKind.values.length));
      expect(folderNames(), isEmpty);
    });

    test('six shown items run at most four requests at once and download each once', () async {
      final cache = await openCache();
      final ids = ['a', 'b', 'c', 'd', 'e', 'f'];
      final leases = [for (final id in ids) cache.acquire(id, linkFor(id))];
      expect(client.calls, hasLength(4));
      for (var done = 0; done < ids.length; done++) {
        await client.waitForCalls(math.min(ids.length, done + 4));
        client.calls[done].complete(fetched(webp(done + 1)));
      }
      for (final lease in leases) {
        await whenReady(lease);
      }
      expect(client.maxActive, 4);
      expect(client.calls.map((c) => c.link.toString()).toSet(), {
        for (final id in ids) linkFor(id),
      });
      expect(client.calls, hasLength(6));
    });

    test(
      'a cancelled request keeps its slot until its fetch returns',
      () async {
        client.answerCancel = false;
        final cache = await openCache(maxConcurrent: 1);
        cache.acquire('a', linkFor('a')).release();
        final b = cache.acquire('b', linkFor('b'));
        await Future<void>.value();
        expect(client.calls, hasLength(1));
        expect(client.calls.single.cancelled, isTrue);

        client.calls.single.complete(const IconCancelled());
        await client.waitForCalls(2);
        client.calls.last.complete(fetched(webp(2)));
        await whenReady(b);
        expect(client.maxActive, 1);
      },
    );

    test(
      'an item acquired again waits for its cancelled request to return',
      () async {
        client.answerCancel = false;
        final cache = await openCache();
        cache.acquire('a', linkFor('a')).release();
        final again = cache.acquire('a', linkFor('a'));
        await Future<void>.value();
        expect(client.calls, hasLength(1));
        expect(client.calls.single.cancelled, isTrue);

        client.calls.single.complete(const IconCancelled());
        await client.waitForCalls(2);
        client.calls.last.complete(fetched(webp(4)));
        await whenReady(again);
        expect(client.maxActive, 1);
      },
    );

    test(
      'a new link waits for the cancelled request of the old link',
      () async {
        client.answerCancel = false;
        final cache = await openCache();
        final old = cache.acquire('a', '$_base/a-old.webp');
        final current = cache.acquire('a', '$_base/a-new.webp');
        old.release();
        await Future<void>.value();
        expect(client.calls, hasLength(1));
        expect(client.calls.single.cancelled, isTrue);

        client.calls.single.complete(const IconCancelled());
        await client.waitForCalls(2);
        expect(client.calls.last.link.toString(), '$_base/a-new.webp');
        client.calls.last.complete(fetched(webp(5)));
        await whenReady(current);
        expect(client.maxActive, 1);
      },
    );

    test('releasing the last lease aborts without a wait', () async {
      final cache = await openCache();
      final lease = cache.acquire('a', linkFor('a'));
      lease.release();
      lease.release();
      expect(await client.calls.single.result, isA<IconCancelled>());
      await pictureCacheIdle(cache);
      expect(client.calls.single.cancelled, isTrue);
      expect(await db.readPictures(), isEmpty);
      expect(folderNames(), isEmpty);
    });

    test(
      'a cancelled item sends one new request when acquired again',
      () async {
        final cache = await openCache();
        cache.acquire('a', linkFor('a')).release();
        expect(await client.calls.single.result, isA<IconCancelled>());
        final again = cache.acquire('a', linkFor('a'));
        expect(client.calls, hasLength(2));
        client.calls.last.complete(fetched(webp(8)));
        await whenReady(again);
        expect(client.calls, hasLength(2));
      },
    );

    test('releasing one of two leases keeps the download', () async {
      final cache = await openCache();
      final card = cache.acquire('a', linkFor('a'));
      final row = cache.acquire('a', linkFor('a'));
      card.release();
      client.calls.single.complete(fetched(webp(3)));
      await whenReady(row);
      expect(client.calls.single.cancelled, isFalse);
      expect(client.calls, hasLength(1));
    });

    test('storing under the injected budget evicts nothing', () async {
      final cache = await openCache(budget: 102);
      for (final (i, id) in ['a', 'b', 'c'].indexed) {
        final lease = cache.acquire(id, linkFor(id));
        client.calls[i].complete(fetched(webp(i + 1, extra: 7)));
        await whenReady(lease);
        await pictureCacheIdle(cache);
        lease.release();
        now = now.add(const Duration(minutes: 1));
      }
      expect(await db.readPictures(), hasLength(3));
      expect(folderNames(), hasLength(3));
    });

    test(
      'over budget evicts least recently shown and keeps the new icon',
      () async {
        final cache = await openCache(budget: 85);

        Future<PictureView> show(String id, int seed) async {
          final lease = cache.acquire(id, linkFor(id));
          if (lease.value is MissingPicture) {
            client.calls.last.complete(fetched(webp(seed, extra: 7)));
            await whenReady(lease);
          }
          await pictureCacheIdle(cache);
          final view = lease.value;
          lease.release();
          return view;
        }

        await show('a', 1);
        now = now.add(const Duration(hours: 2));
        await show('b', 2);
        now = now.add(const Duration(hours: 2));
        await show('a', 1);
        now = now.add(const Duration(hours: 2));
        expect(client.calls, hasLength(2));

        final newest = await show('c', 3);

        expect(newest, isA<ReadyPicture>());
        expect(await rowFor('b'), isNull);
        expect(await rowFor('a'), isNotNull);
        expect(await rowFor('c'), isNotNull);
        expect(
          folderNames(),
          unorderedEquals([
            iconName('a', webp(1, extra: 7)),
            iconName('c', webp(3, extra: 7)),
          ]),
        );
      },
    );

    test(
      'open removes a leftover tmp file and the item downloads when shown',
      () async {
        final body = webp(1);
        final tmp = File(
          '${dir.path}${Platform.pathSeparator}${iconName('a', body)}.tmp',
        )..writeAsBytesSync(body.sublist(0, 6));
        final cache = await openCache();
        expect(tmp.existsSync(), isFalse);
        expect(folderNames(), isEmpty);

        final lease = cache.acquire('a', linkFor('a'));
        expect(client.calls, hasLength(1));
        client.calls.single.complete(fetched(body));
        await whenReady(lease);
        expect(folderNames(), [iconName('a', body)]);
      },
    );

    test(
      'open removes files no row names before any acquire is admitted',
      () async {
        final kept = await seed('kept');
        final stray = File('${dir.path}${Platform.pathSeparator}stray.webp')
          ..writeAsBytesSync(webp(2));
        final cache = PictureCache(
          database: db,
          client: client,
          directory: dir,
          clock: () => now,
        );
        caches.add(cache);

        final opening = cache.open();
        final early = cache.acquire('kept', linkFor('kept'));
        final earlyMissing = cache.acquire('other', linkFor('other'));
        expect(early.value, isA<MissingPicture>());
        expect(earlyMissing.value, isA<MissingPicture>());
        expect(client.calls, isEmpty);

        await opening;
        expect(stray.existsSync(), isFalse);
        expect(kept.existsSync(), isTrue);
        expect(client.calls, isEmpty);
        expect(
          cache.acquire('kept', linkFor('kept')).value,
          isA<ReadyPicture>(),
        );
      },
    );
  });

  group('decode budget', () {
    Future<PictureCache> openReal(_PictureHttp transport) async {
      final cache = PictureCache(
        database: db,
        client: PictureClient(client: transport),
        directory: dir,
        clock: () => now,
        elapsedClock: () => elapsed,
      );
      caches.add(cache);
      await cache.open();
      return cache;
    }

    _PictureHttp serving(Uint8List body) =>
        _PictureHttp(() => http.StreamedResponse(Stream.value(body), 200));

    test('an overBudget download keeps initials and waits 24 hours', () async {
      final transport = serving(overBudgetWebp(1));
      final cache = await openReal(transport);
      final lease = _show(cache, _ShownKind.trader, 'p');
      await pictureCacheIdle(cache);
      expect(lease.value, const MissingPicture());
      expect(transport.requests, hasLength(1));
      final row = await rowFor('p', kind: PictureKind.traderPortrait);
      expect(row!.fileName, isNull);
      expect(row.failedUntil, atMoment(now.add(const Duration(hours: 24))));
      expect(folderNames(), isEmpty);

      _show(cache, _ShownKind.trader, 'p');
      expect(transport.requests, hasLength(1));
      lease.release();
    });

    test('an overBudget replacement keeps the cached file and waits across restart', () async {
      final file = await seed(
        'p',
        kind: PictureKind.traderPortrait,
        link: _shownLink(_ShownKind.trader, 'p'),
        etag: '"e1"',
        validatedAt: now.subtract(const Duration(days: 30)),
      );
      final transport = serving(overBudgetWebp(2));
      final cache = await openReal(transport);
      final lease = _show(cache, _ShownKind.trader, 'p');
      await pictureCacheIdle(cache);
      expect(lease.value, ReadyPicture(file));
      expect(transport.requests.single.headers['If-None-Match'], '"e1"');
      final row = await rowFor('p', kind: PictureKind.traderPortrait);
      expect(row!.fileName, file.uri.pathSegments.last);
      expect(row.failedUntil, atMoment(now.add(const Duration(hours: 24))));
      lease.release();
      await cache.dispose();

      final reopened = await openReal(transport);
      final again = _show(reopened, _ShownKind.trader, 'p');
      expect(again.value, ReadyPicture(file));
      await pictureCacheIdle(reopened);
      expect(transport.requests, hasLength(1));
      expect(file.readAsBytesSync(), webp(1));
      again.release();
    });

    test('a stored file within budget is shown without a request', () async {
      final file = await seed(
        'p',
        kind: PictureKind.traderPortrait,
        link: _shownLink(_ShownKind.trader, 'p'),
      );
      final cache = await openCache();
      final lease = _show(cache, _ShownKind.trader, 'p');
      expect(lease.value, ReadyPicture(file));
      await pictureCacheIdle(cache);
      expect(client.calls, isEmpty);
      lease.release();
    });

    test(
      'a stored file over budget is not shown and downloads again',
      () async {
        final link = _shownLink(_ShownKind.trader, 'p');
        await seed(
          'p',
          kind: PictureKind.traderPortrait,
          link: link,
          bytes: overBudgetWebp(1),
          etag: '"e1"',
        );
        final cache = await openCache();
        final lease = _show(cache, _ShownKind.trader, 'p');
        expect(lease.value, const MissingPicture());
        expect(client.calls, hasLength(1));
        expect(client.calls.single.link.toString(), link);
        expect(client.calls.single.etag, isNull);

        client.calls.single.complete(
          const IconFailed(IconFailureKind.overBudget),
        );
        await pictureCacheIdle(cache);
        expect(lease.value, const MissingPicture());
        final row = await rowFor('p', kind: PictureKind.traderPortrait);
        expect(row!.failedUntil, atMoment(now.add(const Duration(hours: 24))));
        _show(cache, _ShownKind.trader, 'p');
        expect(client.calls, hasLength(1));
        lease.release();
      },
    );

    test('a stored file over budget during a wait sends nothing', () async {
      final link = _shownLink(_ShownKind.trader, 'p');
      final until = now.add(const Duration(hours: 12));
      await seed(
        'p',
        kind: PictureKind.traderPortrait,
        link: link,
        bytes: overBudgetWebp(1),
        failedUntil: until,
        failedLink: link,
      );
      final cache = await openCache();
      final lease = _show(cache, _ShownKind.trader, 'p');
      await pictureCacheIdle(cache);
      expect(lease.value, const MissingPicture());
      expect(client.calls, isEmpty);
      final row = await rowFor('p', kind: PictureKind.traderPortrait);
      expect(row!.failedUntil, atMoment(until));
      expect(row.failedLink, link);
      lease.release();
    });

    test('a stored file with a cut-short header is not shown', () async {
      final cut = Uint8List.fromList([
        ...'RIFF'.codeUnits, 13, 0, 0, 0, ...'WEBPVP8L'.codeUnits, //
        0x88, 0x13, 0, 0, 0x2F,
      ]);
      await seed('cut', bytes: cut);
      final cache = await openCache();
      expect(cache.peek('cut', linkFor('cut')), const MissingPicture());
      final lease = cache.acquire('cut', linkFor('cut'));
      expect(lease.value, const MissingPicture());
      expect(client.calls, hasLength(1));
      expect(client.calls.single.etag, isNull);
      lease.release();
    });

    test(
      'a damaged stored file is shown once the same bytes download again',
      () async {
        final good = webp(1);
        final file = await seed('d', bytes: good);
        file.writeAsBytesSync(good.sublist(0, 20));
        final cache = await openCache();
        final lease = cache.acquire('d', linkFor('d'));
        expect(lease.value, const MissingPicture());
        expect(client.calls, hasLength(1));
        client.calls.single.complete(fetched(good));
        await pictureCacheIdle(cache);
        expect(lease.value, isA<ReadyPicture>());
        cache.acquire('d', linkFor('d')).release();
        await pictureCacheIdle(cache);
        expect(client.calls, hasLength(1));
        lease.release();
      },
    );

    test('peek refuses a stored file over budget or over 256 KiB and sends nothing', () async {
      await seed('claims', bytes: overBudgetWebp(1));
      await seed('large', bytes: webp(2, extra: itemIconMaxBytes));
      await seed('fine');
      final cache = await openCache();
      expect(cache.peek('claims', linkFor('claims')), const MissingPicture());
      expect(cache.peek('large', linkFor('large')), const MissingPicture());
      expect(cache.peek('fine', linkFor('fine')), isA<ReadyPicture>());
      await pictureCacheIdle(cache);
      expect(client.calls, isEmpty);
    });

    test(
      'a refused file restored by an eviction rollback is not shown',
      () async {
        final victim = await seed(
          'victim',
          kind: PictureKind.questPicture,
          link: _shownLink(_ShownKind.quest, 'victim'),
          bytes: overBudgetWebp(1),
        );
        final cache = await openCache(budget: 30);
        final entering = Completer<void>();
        final unblock = Completer<void>();
        db.beforeEviction = (_) {
          entering.complete();
          return unblock.future;
        };
        final added = _show(cache, _ShownKind.trader, 'new');
        client.calls.last.complete(fetched(webp(7)));
        late PictureLease duringCommit;
        try {
          await entering.future;
          // The row is hidden while the eviction commits, so this hold
          // checks no file.
          duringCommit = _show(cache, _ShownKind.quest, 'victim');
          expect(duringCommit.value, const MissingPicture());
          final refetch = client.calls.last;
          refetch.complete(const IconFailed(IconFailureKind.status));
          await refetch.result;
        } finally {
          unblock.completeError(StateError('fixture commit failed'));
          db.beforeEviction = null;
        }
        await pictureCacheIdle(cache);
        expect(victim.existsSync(), isTrue);
        expect(added.value, const MissingPicture());
        expect(duringCommit.value, const MissingPicture());
        added.release();
        duringCommit.release();
      },
    );
  });

  group('item icon cache lifecycle', () {
    test(
      'dispose aborts every request and releasing afterwards does not throw',
      () async {
        final cache = await openCache(maxConcurrent: 1);
        final first = cache.acquire('a', linkFor('a'));
        final queued = cache.acquire('b', linkFor('b'));
        expect(client.calls, hasLength(1));

        await cache.dispose();
        expect(await client.calls.single.result, isA<IconCancelled>());
        first.release();
        queued.release();
        final late = cache.acquire('c', linkFor('c'));
        expect(late.value, isA<MissingPicture>());
        late.release();
        expect(client.calls, hasLength(1));
      },
    );

    test('a cache that cannot open stays generic and sends nothing', () async {
      // A file where the folder should be makes opening fail.
      final blocked = File('${root.path}${Platform.pathSeparator}blocked')
        ..writeAsStringSync('');
      final cache = PictureCache(
        database: db,
        client: client,
        directory: Directory(blocked.path),
        clock: () => now,
      );
      caches.add(cache);

      await cache.open();
      final lease = cache.acquire('a', linkFor('a'));

      expect(lease.value, isA<MissingPicture>());
      lease.release();
      expect(client.calls, isEmpty);
    });

    test('a disabled cache is generic and sends nothing', () async {
      final cache = PictureCache.disabled();
      await cache.open();
      final lease = cache.acquire('a', linkFor('a'));
      expect(lease.value, isA<MissingPicture>());
      lease.release();
      await cache.dispose();
      expect(client.calls, isEmpty);
    });
  });
}
