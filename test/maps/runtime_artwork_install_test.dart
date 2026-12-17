import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:targrid/maps/runtime_artwork_install.dart';
import 'package:targrid/maps/runtime_artwork_plan.dart';
import 'package:targrid/maps/runtime_artwork_store.dart';
import 'package:test/test.dart';

import 'support/runtime_artwork_fixture.dart';

void main() {
  late ({RuntimeArtworkPlan plan, Map<Uri, Uint8List> originals}) a;
  late ({RuntimeArtworkPlan plan, Map<Uri, Uint8List> originals}) b;
  late Directory profile;
  late RuntimeArtworkStore store;

  setUpAll(() async {
    a = await syntheticArtwork();
    b = await syntheticArtwork(revision: 2);
  });
  setUp(() async {
    profile = await Directory.systemTemp.createTemp('targrid-map-install-');
    addTearDown(() => profile.delete(recursive: true));
    store = RuntimeArtworkStore(profile);
  });

  test('publishes Factory before Customs finishes and preserves an interrupted earlier Customs on restart', () async {
    final older = a.plan.maps['customs']!;
    await installArtworkFixture(
      RuntimeArtworkInstaller(
        store,
        _Http.originals(
          a.originals,
          allow: (uri) => uri.host == 'assets.tarkov.dev',
        ),
      ),
      a.plan,
      ready: {'customs'},
    );
    expect(
      await _availability(store, older),
      RuntimeArtworkAvailability.current,
    );
    final updating = b.plan.maps['customs']!;
    final before = await store.resolve(updating);
    final oldId = before.generation!.identity;
    expect(before.availability, RuntimeArtworkAvailability.earlier);
    await before.generation!.close();

    final inside = Completer<void>();
    final seen = <Uri>[];
    final client = _Http((request) async {
      seen.add(request.url);
      if (request.url.host != 'assets.tarkov.dev') {
        return _response(
          b.originals[request.url],
          allow: request.url.path.endsWith('/factory.svg'),
        );
      }
      final body = StreamController<Uint8List>(onListen: inside.complete);
      unawaited(
        (request as http.AbortableRequest).abortTrigger!.then((_) async {
          body.addError(http.RequestAbortedException(request.url));
          await body.close();
        }),
      );
      return http.StreamedResponse(body.stream, 200);
    });
    final installer = RuntimeArtworkInstaller(store, client);
    final started = installer.install(b.plan);
    await inside.future;
    expect(
      await _availability(store, b.plan.maps['factory']!),
      RuntimeArtworkAvailability.current,
    );
    expect(identical(installer.install(b.plan), started), isTrue);
    installer.cancel();
    final interrupted = await started;
    expect(
      interrupted.status,
      RuntimeArtworkRun.stopped,
      reason: '$interrupted',
    );
    expect(interrupted.failure, isNull);
    expect(seen.where((url) => url.host == 'assets.tarkov.dev'), hasLength(1));
    final reopened = RuntimeArtworkStore(profile);
    final kept = await reopened.resolve(updating);
    expect(kept.generation!.identity, oldId);
    expect(kept.availability, RuntimeArtworkAvailability.earlier);
    await kept.generation!.close();
    expect(
      await _availability(reopened, b.plan.maps['factory']!),
      RuntimeArtworkAvailability.current,
    );
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('rejects a wrong SVG hash, keeps its old map and installs independent Customs', () async {
    await installArtworkFixture(
      RuntimeArtworkInstaller(store, _Http.originals(a.originals)),
      a.plan,
    );
    final factory = b.plan.maps['factory']!.sources.values.single;
    final errors = <RuntimeArtworkProgress>[];
    final httpClient = _Http(
      (request) async => _response(
        request.url == factory.uri
            ? Uint8List.fromList([0, 1, 2, 3])
            : b.originals[request.url],
      ),
    );
    await installArtworkFixture(
      RuntimeArtworkInstaller(store, httpClient),
      b.plan,
      ready: b.plan.maps.keys.toSet()..remove('factory'),
      onProgress: errors.add,
    );
    expect(
      errors.where((event) => event.mapId == 'factory').last.stage,
      RuntimeArtworkStage.failed,
    );
    expect(
      await _availability(store, b.plan.maps['factory']!),
      RuntimeArtworkAvailability.earlier,
    );
    expect(
      await _availability(store, b.plan.maps['customs']!),
      RuntimeArtworkAvailability.current,
    );
    expect(
      await File('${store.cacheDirectory.path}/${factory.sha256}').exists(),
      isFalse,
    );
  });

  test('uses only canonical bytes on disk and downloads again when that cache file is damaged', () async {
    final customs = a.plan.maps['customs']!;
    final blank =
        a.plan.sourcesByHash[customs.outputs.entries
            .singleWhere((e) => e.key.startsWith('evidence/'))
            .value
            .originalSha256]!;
    final alternative = testRgbaPng(Uint8List(256 * 256 * 4)..[0] = 77);
    final requested = <Uri>[];
    final client = _Http((request) async {
      requested.add(request.url);
      return _response(
        request.url == blank.uri ? alternative : a.originals[request.url],
      );
    });
    await installArtworkFixture(RuntimeArtworkInstaller(store, client), a.plan);
    final canonical = File('${store.cacheDirectory.path}/${blank.sha256}');
    expect(fixtureSha(await canonical.readAsBytes()), blank.png!.fileSha256);
    expect(requested.where((uri) => uri == blank.uri), hasLength(1));
    final installed = (await store.resolve(customs)).generation!;
    final tile = installed.outputs.keys.firstWhere(
      (path) => path.startsWith('artwork/'),
    );
    await installed.close();
    await File('${installed.directory.path}/$tile').writeAsBytes([1]);
    await canonical.writeAsBytes([1]);
    await installArtworkFixture(
      RuntimeArtworkInstaller(RuntimeArtworkStore(profile), client),
      a.plan,
    );
    expect(requested.where((uri) => uri == blank.uri), hasLength(2));
    expect(fixtureSha(await canonical.readAsBytes()), blank.png!.fileSha256);
    expect(
      await _availability(store, customs),
      RuntimeArtworkAvailability.current,
    );
  });

  test('an interrupted map resumes from the verified source cache', () async {
    final map = a.plan.maps['customs']!;
    final pins = map.sources.values
        .map((source) => source.sha256)
        .toSet()
        .map((hash) => a.plan.sourcesByHash[hash]!)
        .toList();
    final good = pins.first;
    final held = pins.last;
    expect(good.uri, isNot(held.uri));
    await store.cacheDirectory.create(recursive: true);
    final pin = File('${store.cacheDirectory.path}/${good.sha256}');
    final saved = Completer<void>();
    final events = store.cacheDirectory.watch().listen((event) {
      if (!saved.isCompleted && pin.existsSync()) saved.complete();
    });
    final startedBody = Completer<void>();
    final client = _Http((request) async {
      if (request.url != held.uri) return _response(a.originals[request.url]);
      final body = StreamController<Uint8List>(onListen: startedBody.complete);
      unawaited(
        (request as http.AbortableRequest).abortTrigger!.then((_) async {
          body.addError(http.RequestAbortedException(request.url));
          await body.close();
        }),
      );
      return http.StreamedResponse(body.stream, 200);
    });
    final installer = RuntimeArtworkInstaller(store, client);
    final interrupted = installer.install(a.plan);
    try {
      await Future.wait([startedBody.future, saved.future]);
    } finally {
      installer.cancel();
      await events.cancel();
    }
    final stopped = await interrupted;
    expect(stopped.status, RuntimeArtworkRun.stopped, reason: '$stopped');
    expect(stopped.failure, isNull);
    expect(fixtureSha(await pin.readAsBytes()), good.sha256);
    expect(
      await _availability(store, map),
      RuntimeArtworkAvailability.unavailable,
    );
    final fetched = <Uri>[];
    final retry = RuntimeArtworkInstaller(
      RuntimeArtworkStore(profile),
      _Http((request) async {
        fetched.add(request.url);
        return _response(a.originals[request.url]);
      }),
    );
    await installArtworkFixture(retry, a.plan);
    expect(fetched, contains(held.uri));
    expect(fetched, isNot(contains(good.uri)));
    expect(await _availability(store, map), RuntimeArtworkAvailability.current);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test(
    'candidate verification failure is recorded while other maps finish',
    () async {
      final fixture = await syntheticArtwork(badFactoryOutput: true);
      final result = await installArtworkFixture(
        RuntimeArtworkInstaller(store, _Http.originals(fixture.originals)),
        fixture.plan,
        ready: fixture.plan.maps.keys.toSet()..remove('factory'),
      );
      expect(result.failure.toString(), 'map=factory step=verifying');
    },
  );

  test('cancellation does not hide a prior cache write failure', () async {
    final installer = RuntimeArtworkInstaller(
      store,
      _Http.originals(a.originals),
    );
    final hash = a.plan.maps['factory']!.sources.values.single.sha256;
    final result = await _RefusingCacheWrite(
      hash,
      installer.cancel,
    ).run(() => installer.install(a.plan));
    expect(result.status, RuntimeArtworkRun.stopped, reason: '$result');
    expect(result.message, 'Artwork installation stopped.');
    expect(result.failure.toString(), 'map=factory step=cacheWrite osCode=5');
  });

  test(
    'preparation cancellation records only a real stage cleanup failure',
    () async {
      final installer = RuntimeArtworkInstaller(
        store,
        _Http.originals(a.originals),
      );
      final result = await IOOverrides.runWithIOOverrides(
        () => installer.install(a.plan),
        _CancelDuringStageCleanup(installer.cancel),
      );
      expect(result.status, RuntimeArtworkRun.stopped);
      expect(result.message, 'Artwork installation stopped.');
      expect(result.failure.toString(), 'map=factory step=cleanup osCode=5');
    },
  );

  test('verification failure is kept when stage cleanup also fails', () async {
    final fixture = await syntheticArtwork(badFactoryOutput: true);
    final installer = RuntimeArtworkInstaller(
      store,
      _Http.originals(fixture.originals),
    );
    final result = await IOOverrides.runWithIOOverrides(
      () => installer.install(fixture.plan),
      _CancelDuringStageCleanup(() {}),
    );
    expect(result.status, RuntimeArtworkRun.stopped);
    expect(result.message, startsWith('Could not use map storage:'));
    expect(result.failure.toString(), 'map=factory step=verifying');
  });

  test(
    'download byte limit records the active map without an OS error',
    () async {
      final result = await RuntimeArtworkInstaller(
        store,
        _Http.originals(a.originals),
        downloadRunLimit: 1,
      ).install(a.plan);
      expect(result.status, RuntimeArtworkRun.stopped);
      expect(result.message, 'Artwork installation limit reached.');
      expect(result.failure.toString(), 'map=factory step=downloading');
    },
  );

  test(
    'an earlier map failure is kept when a later download hits the limit',
    () async {
      final factory = a.plan.maps['factory']!.sources.values.single.uri;
      final client = _Http(
        (request) async =>
            _response(a.originals[request.url], allow: request.url != factory),
      );
      final result = await RuntimeArtworkInstaller(
        store,
        client,
        downloadRunLimit: 1,
      ).install(a.plan);
      expect(result.status, RuntimeArtworkRun.stopped);
      expect(result.failure.toString(), 'map=factory step=downloading');
    },
  );

  test(
    'deadline during a successful move names that move, not the next map',
    () async {
      const runDeadline = Duration(minutes: 13);
      late void Function() expire;
      final expiring = RuntimeArtworkStore(
        profile,
        rename: (stage, path) async {
          expire();
          return stage.rename(path);
        },
      );
      final result = await _withRunDeadline(
        () => RuntimeArtworkInstaller(
          expiring,
          _Http.originals(a.originals),
          runDeadline: runDeadline,
        ).install(a.plan),
        runDeadline,
        (callback) => expire = callback,
      );
      expect(result.status, RuntimeArtworkRun.stopped);
      expect(result.message, 'Artwork installation timed out.');
      expect(result.failure.toString(), 'map=factory step=publishing');
      expect(
        await _availability(expiring, a.plan.maps['factory']!),
        RuntimeArtworkAvailability.current,
      );
    },
  );

  test('a deadline is kept when stage cleanup also fails', () async {
    const runDeadline = Duration(minutes: 13);
    late void Function() expire;
    final installer = RuntimeArtworkInstaller(
      store,
      _Http.originals(a.originals),
      runDeadline: runDeadline,
    );
    final result = await _withRunDeadline(
      () => IOOverrides.runWithIOOverrides(
        () => installer.install(a.plan),
        _CancelDuringStageCleanup(() => expire()),
      ),
      runDeadline,
      (callback) => expire = callback,
    );
    expect(result.status, RuntimeArtworkRun.stopped);
    expect(result.message, 'Artwork installation timed out.');
    expect(result.failure.toString(), 'map=factory step=preparing');
  });

  test(
    'deadline during a successful move precedes a later lease close failure',
    () async {
      for (final fixture in [a, b]) {
        await installArtworkFixture(
          RuntimeArtworkInstaller(store, _Http.originals(fixture.originals)),
          fixture.plan,
        );
      }
      final c = await syntheticArtwork(revision: 3);
      const runDeadline = Duration(minutes: 13);
      late void Function() expire;
      final expiring = RuntimeArtworkStore(
        profile,
        rename: (stage, path) async {
          expire();
          return stage.rename(path);
        },
        closePruneLease: (handle) async {
          await handle.close();
          throw _storageError('private');
        },
      );
      final result = await _withRunDeadline(
        () => RuntimeArtworkInstaller(
          expiring,
          _Http.originals(c.originals),
          runDeadline: runDeadline,
        ).install(c.plan),
        runDeadline,
        (callback) => expire = callback,
      );
      expect(result.status, RuntimeArtworkRun.stopped);
      expect(result.message, 'Artwork installation timed out.');
      expect(result.failure.toString(), 'map=factory step=publishing');
    },
  );

  test('writer lease failure names no map', () async {
    final result = await RuntimeArtworkInstaller(
      _RefusingWriterStore(profile),
      _Http.originals(a.originals),
    ).install(a.plan);
    expect(result.status, RuntimeArtworkRun.stopped, reason: '$result');
    expect(result.failure.toString(), 'step=lease osCode=5');
  });

  test('closing a failed writer keeps the first failure', () async {
    final faulty = RuntimeArtworkStore(
      profile,
      rename: (_, destination) async => throw _storageError(destination),
      releaseWriter: (handle) async {
        await handle.close();
        throw const FileSystemException(
          'Close refused',
          'private',
          OSError('denied', 6),
        );
      },
    );
    final result = await withArtworkRenameTimers(
      () => RuntimeArtworkInstaller(
        faulty,
        _Http.originals(a.originals),
      ).install(a.plan),
      [],
    );
    expect(result.status, RuntimeArtworkRun.stopped, reason: '$result');
    expect(result.failure.toString(), 'map=factory step=publishing osCode=5');
    expect(result.message, 'Map artwork could not be installed.');
  });

  test(
    'cancellation does not hide a prior publication storage error',
    () async {
      final refusing = Completer<void>();
      final proceed = Completer<void>();
      final faulty = RuntimeArtworkStore(
        profile,
        rename: (_, destination) async {
          final refusal = _storageError(destination);
          refusing.complete();
          await proceed.future;
          throw refusal;
        },
      );
      final installer = RuntimeArtworkInstaller(
        faulty,
        _Http.originals(a.originals),
      );
      final installing = installer.install(a.plan);
      await refusing.future;
      installer.cancel();
      proceed.complete();
      final result = await installing;
      expect(result.status, RuntimeArtworkRun.stopped, reason: '$result');
      expect(result.message, 'Artwork installation stopped.');
      expect(result.failure.toString(), 'map=factory step=publishing osCode=5');
    },
  );

  test('deadline while downloading records the active map', () async {
    const runDeadline = Duration(minutes: 13);
    final started = Completer<void>();
    late void Function() expire;
    final client = _Http((request) async {
      started.complete();
      await (request as http.AbortableRequest).abortTrigger;
      throw http.RequestAbortedException(request.url);
    });
    final installing = runZoned(
      () => RuntimeArtworkInstaller(
        store,
        client,
        runDeadline: runDeadline,
      ).install(a.plan),
      zoneSpecification: ZoneSpecification(
        createTimer: (self, parent, zone, duration, callback) {
          if (duration != runDeadline) {
            return parent.createTimer(zone, duration, callback);
          }
          expire = () => zone.run(callback);
          return parent.createTimer(zone, duration, () {});
        },
      ),
    );
    await started.future;
    expire();
    final result = await installing;
    expect(result.status, RuntimeArtworkRun.stopped, reason: '$result');
    expect(result.message, 'Artwork installation timed out.');
    expect(result.failure.toString(), 'map=factory step=downloading');
  });

  for (final code in [5, 32]) {
    test(
      'retries each eligible Windows code and publishes once ($code)',
      () async {
        final waitsByMap = <String, List<Duration>>{};
        final stages = <RuntimeArtworkStage>[];
        late String movingMap;
        final calls = <Uri>[];
        var moves = 0;
        final faulty = RuntimeArtworkStore(
          profile,
          windowsRenameRetry: true,
          rename: (stage, destination) async {
            movingMap = File(destination).parent.uri.pathSegments
                .where((segment) => segment.isNotEmpty)
                .last;
            if (movingMap == 'factory' && ++moves == 1) {
              throw _storageError(destination, code: code);
            }
            return stage.rename(destination);
          },
        );
        final client = _Http((request) async {
          calls.add(request.url);
          return _response(a.originals[request.url]);
        });
        final result = await withArtworkRenameTimers(
          () => installArtworkFixture(
            RuntimeArtworkInstaller(faulty, client),
            a.plan,
            onProgress: (progress) {
              if (progress.mapId == 'factory') stages.add(progress.stage);
            },
          ),
          [],
          onDuration: (duration) =>
              (waitsByMap[movingMap] ??= []).add(duration),
        );
        expect(result.failure, isNull);
        expect(moves, 2);
        expect(waitsByMap['factory'], [const Duration(milliseconds: 50)]);
        expect(
          stages.where((stage) => stage == RuntimeArtworkStage.preparing),
          hasLength(1),
        );
        final factory = a.plan.maps['factory']!;
        expect(
          calls.where((uri) => uri == factory.sources.values.single.uri),
          hasLength(1),
        );
        expect(
          await _availability(faulty, factory),
          RuntimeArtworkAvailability.current,
        );
      },
    );
  }

  test(
    'rename exhaustion keeps the final code and no visible generation',
    () async {
      final waits = <Duration>[];
      var attempts = 0;
      final faulty = RuntimeArtworkStore(
        profile,
        windowsRenameRetry: true,
        rename: (stage, destination) async {
          throw _storageError(destination, code: ++attempts == 1 ? 5 : 32);
        },
      );
      final result = await withArtworkRenameTimers(
        () => RuntimeArtworkInstaller(
          faulty,
          _Http.originals(a.originals),
        ).install(a.plan),
        waits,
      );
      expect(result.status, RuntimeArtworkRun.stopped);
      expect(
        result.failure.toString(),
        'map=factory step=publishing osCode=32',
      );
      expect(waits, artworkRenameWaits);
      expect(attempts, artworkRenameWaits.length + 1);
      expect(
        await _availability(faulty, a.plan.maps['factory']!),
        RuntimeArtworkAvailability.unavailable,
      );
    },
  );

  test('maps in one run share the rename wait budget', () async {
    final waits = <Duration>[];
    var factory = 0;
    var customs = 0;
    final faulty = RuntimeArtworkStore(
      profile,
      windowsRenameRetry: true,
      rename: (stage, destination) async {
        if (destination.replaceAll('\\', '/').contains('/factory/')) {
          if (++factory == 3) {
            // Publish the verified fixture without an uncontrolled OS rename.
            final published = Directory(destination)..createSync();
            for (final entity in stage.listSync(recursive: true)) {
              final target =
                  '${published.path}${entity.path.substring(stage.path.length)}';
              switch (entity) {
                case Directory():
                  Directory(target).createSync(recursive: true);
                case File():
                  File(target).parent.createSync(recursive: true);
                  entity.copySync(target);
              }
            }
            stage.deleteSync(recursive: true);
            return published;
          }
        } else {
          customs++;
        }
        throw _storageError(destination);
      },
    );
    final result = await withArtworkRenameTimers(
      () => installArtworkFixture(
        RuntimeArtworkInstaller(faulty, _Http.originals(a.originals)),
        a.plan,
        status: RuntimeArtworkRun.stopped,
        ready: {'factory'},
      ),
      waits,
    );
    expect(result.failure.toString(), 'map=customs step=publishing osCode=5');
    expect(waits, artworkRenameWaits);
    expect((factory, customs), (3, 4));
  });

  test(
    'cancelling a move wait keeps the refusal but makes no new attempt',
    () async {
      final waits = <Duration>[];
      final waiting = Completer<void>();
      var attempts = 0;
      final faulty = RuntimeArtworkStore(
        profile,
        windowsRenameRetry: true,
        rename: (_, destination) async {
          attempts++;
          throw _storageError(destination);
        },
      );
      final installer = RuntimeArtworkInstaller(
        faulty,
        _Http.originals(a.originals),
      );
      final work = withArtworkRenameTimers(
        () => installer.install(a.plan),
        waits,
        onWait: (_) => waiting.complete(),
      );
      try {
        await waiting.future;
        final competing = RuntimeArtworkInstaller(
          RuntimeArtworkStore(profile),
          _Http((_) async => fail('A busy writer must not make requests')),
        );
        await installArtworkFixture(
          competing,
          a.plan,
          status: RuntimeArtworkRun.busy,
          ready: {},
        );
      } finally {
        installer.cancel();
      }
      final result = await work;
      expect(result.status, RuntimeArtworkRun.stopped);
      expect(result.message, 'Artwork installation stopped.');
      expect(result.failure.toString(), 'map=factory step=publishing osCode=5');
      expect(waits, [artworkRenameWaits.first]);
      expect(attempts, 1);
    },
  );

  for (final block in ['code', 'non-Windows', 'destination', 'stage']) {
    test(
      'noneligible code, non-Windows platform and changed stage or destination do not retry ($block)',
      () async {
        final waits = <Duration>[];
        var attempts = 0;
        final faulty = RuntimeArtworkStore(
          profile,
          windowsRenameRetry: block != 'non-Windows',
          rename: (stage, destination) async {
            attempts++;
            if (block == 'stage') await stage.delete(recursive: true);
            if (block == 'destination') await Directory(destination).create();
            throw _storageError(destination, code: block == 'code' ? 123 : 5);
          },
        );
        final result = await withArtworkRenameTimers(
          () => RuntimeArtworkInstaller(
            faulty,
            _Http.originals(a.originals),
          ).install(a.plan),
          waits,
        );
        expect(result.status, RuntimeArtworkRun.stopped);
        expect(
          result.failure.toString(),
          'map=factory step=publishing osCode=${block == 'code' ? 123 : 5}',
        );
        expect(waits, isEmpty);
        expect(attempts, 1);
      },
    );
  }

  test('destination appearing during a wait prevents the next move', () async {
    final waits = <Duration>[];
    late Directory destination;
    var attempts = 0;
    final faulty = RuntimeArtworkStore(
      profile,
      windowsRenameRetry: true,
      rename: (_, path) async {
        attempts++;
        destination = Directory(path);
        throw _storageError(path);
      },
    );
    final result = await withArtworkRenameTimers(
      () => RuntimeArtworkInstaller(
        faulty,
        _Http.originals(a.originals),
      ).install(a.plan),
      waits,
      onWait: (fire) => scheduleMicrotask(() {
        destination.createSync();
        fire();
      }),
    );
    expect(result.status, RuntimeArtworkRun.stopped);
    expect(result.failure.toString(), 'map=factory step=publishing osCode=5');
    expect(waits, [artworkRenameWaits.first]);
    expect(attempts, 1);
    expect(destination.listSync(), isEmpty);
  });

  for (final useDeadline in [false, true]) {
    test(
      'a stop during a move or retry check prevents another move (deadline: $useDeadline)',
      () async {
        const deadline = Duration(minutes: 13);
        late void Function() expire;
        late RuntimeArtworkInstaller installer;
        final waits = <Duration>[];
        var attempts = 0;
        final faulty = RuntimeArtworkStore(
          profile,
          windowsRenameRetry: true,
          rename: (_, destination) async {
            attempts++;
            if (useDeadline) expire();
            throw _storageError(destination);
          },
        );
        installer = RuntimeArtworkInstaller(
          faulty,
          _Http.originals(a.originals),
          runDeadline: deadline,
        );
        final result = await runZoned(
          () => withArtworkRenameTimers(
            () => installer.install(a.plan),
            waits,
            onWait: (fire) => scheduleMicrotask(() {
              fire();
              scheduleMicrotask(installer.cancel);
            }),
          ),
          zoneSpecification: ZoneSpecification(
            createTimer: (_, parent, zone, delay, callback) {
              if (delay != deadline) {
                return parent.createTimer(zone, delay, callback);
              }
              expire = () => zone.run(callback);
              return parent.createTimer(zone, delay, () {});
            },
          ),
        );
        expect(result.status, RuntimeArtworkRun.stopped);
        expect(
          result.message,
          useDeadline
              ? 'Artwork installation timed out.'
              : 'Artwork installation stopped.',
        );
        expect(
          result.failure.toString(),
          'map=factory step=publishing osCode=5',
        );
        expect(waits, useDeadline ? isEmpty : [artworkRenameWaits.first]);
        expect(attempts, 1);
      },
    );
  }

  test(
    'a second writer does not request anything and later uses published maps',
    () async {
      final locked = (await store.tryLockWriter())!;
      final secondStore = RuntimeArtworkStore(profile);
      final calls = <Uri>[];
      final client = _Http((request) async {
        calls.add(request.url);
        return _response(a.originals[request.url]);
      });
      try {
        final busy = await installArtworkFixture(
          RuntimeArtworkInstaller(secondStore, client),
          a.plan,
          status: RuntimeArtworkRun.busy,
          ready: {},
        );
        expect(busy.failure, isNull);
        expect(calls, isEmpty);
      } finally {
        await locked.close();
      }
      final first = await installArtworkFixture(
        RuntimeArtworkInstaller(store, _Http.originals(a.originals)),
        a.plan,
      );
      expect(first.failure, isNull);
      final second = await installArtworkFixture(
        RuntimeArtworkInstaller(secondStore, client),
        a.plan,
      );
      expect(second.failure, isNull);
      expect(calls, isEmpty);
    },
  );
}

Future<T> _withRunDeadline<T>(
  Future<T> Function() work,
  Duration duration,
  void Function(void Function()) capture,
) => runZoned(
  work,
  zoneSpecification: ZoneSpecification(
    createTimer: (_, parent, zone, delay, callback) {
      if (delay != duration) return parent.createTimer(zone, delay, callback);
      capture(() => zone.run(callback));
      return parent.createTimer(zone, delay, () {});
    },
  ),
);

FileSystemException _storageError(String path, {int code = 5}) =>
    FileSystemException('Refused', path, OSError('denied', code));

final class _CancelDuringStageCleanup extends IOOverrides {
  _CancelDuringStageCleanup(this.cancel);

  final void Function() cancel;

  @override
  Directory createDirectory(String path) {
    final directory = super.createDirectory(path);
    return path.replaceAll('\\', '/').endsWith('/map-art/staging')
        ? _StagingDirectory(directory, cancel)
        : directory;
  }
}

class _StagingDirectory implements Directory {
  _StagingDirectory(this._directory, this._cancel);

  final Directory _directory;
  final void Function() _cancel;

  @override
  Future<Directory> create({bool recursive = false}) =>
      _directory.create(recursive: recursive);

  @override
  Stream<FileSystemEntity> list({
    bool recursive = false,
    bool followLinks = true,
  }) => _directory.list(recursive: recursive, followLinks: followLinks);

  @override
  String get path => _directory.path;

  @override
  Future<Directory> createTemp([String? prefix]) async =>
      _Stage(await _directory.createTemp(prefix), _cancel);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Stage implements Directory {
  _Stage(this._directory, this._cancel);

  final Directory _directory;
  final void Function() _cancel;

  @override
  String get path {
    scheduleMicrotask(_cancel);
    return _directory.path;
  }

  @override
  Future<bool> exists() => _directory.exists();

  @override
  Future<Directory> delete({bool recursive = false}) async =>
      throw _storageError(_directory.path);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _RefusingCacheWrite extends IOOverrides {
  _RefusingCacheWrite(this.hash, this.cancel);

  final String hash;
  final void Function() cancel;

  Future<T> run<T>(Future<T> Function() body) =>
      IOOverrides.runWithIOOverrides(body, this);

  @override
  File createFile(String path) => path.endsWith('$hash.tmp')
      ? _DeniedFile(path, cancel)
      : super.createFile(path);
}

class _DeniedFile implements File {
  _DeniedFile(this.path, this.cancel);

  @override
  final String path;
  final void Function() cancel;

  @override
  Future<bool> exists() async => false;

  @override
  Future<File> writeAsBytes(
    List<int> bytes, {
    FileMode mode = FileMode.write,
    bool flush = false,
  }) {
    final refusal = Future<File>.error(_storageError(path));
    cancel();
    return refusal;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RefusingWriterStore extends RuntimeArtworkStore {
  _RefusingWriterStore(super.profile);

  @override
  Future<RuntimeArtworkWriter?> tryLockWriter() async =>
      throw _storageError('private');
}

class _Http extends http.BaseClient {
  _Http(this.respond);
  _Http.originals(Map<Uri, Uint8List> originals, {bool Function(Uri)? allow})
    : this(
        (request) async => _response(
          originals[request.url],
          allow: allow?.call(request.url) ?? true,
        ),
      );
  final Future<http.StreamedResponse> Function(http.BaseRequest) respond;
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      respond(request);
}

http.StreamedResponse _response(Uint8List? bytes, {bool allow = true}) =>
    allow && bytes != null
    ? http.StreamedResponse(Stream.value(bytes), 200)
    : http.StreamedResponse(const Stream.empty(), 503);

Future<RuntimeArtworkAvailability> _availability(
  RuntimeArtworkStore store,
  RuntimeArtworkMap map,
) async {
  final choice = await store.resolve(map);
  await choice.generation?.close();
  return choice.availability;
}
