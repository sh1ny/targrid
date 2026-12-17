import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:targrid/maps/live_map_normalizer.dart' show canonicalJson;
import 'package:targrid/maps/runtime_artwork_install.dart';
import 'package:targrid/maps/runtime_artwork_plan.dart';
import 'package:targrid/maps/runtime_artwork_store.dart';
import 'package:test/test.dart';

import 'support/runtime_artwork_fixture.dart';

typedef Fixture = ({RuntimeArtworkPlan plan, Map<Uri, Uint8List> originals});

Future<(Directory, Map<String, dynamic>)> _restorePreviousFactory(
  Directory profile,
) async {
  final fixture = jsonDecode(
    await File(
      'test/fixtures/maps/runtime_artwork/previous_factory_receipt.json',
    ).readAsString(),
  ) as Map<String, dynamic>;
  final receipt = fixture['receipt'] as Map<String, dynamic>;
  final id = receipt['payload']['identity'] as String;
  final destination = Directory('${profile.path}/map-art/maps/factory/$id');
  await destination.create(recursive: true);
  for (final file in (fixture['files'] as Map<String, dynamic>).entries) {
    final output = File('${destination.path}/${file.key}');
    await output.parent.create(recursive: true);
    await output.writeAsBytes(base64Decode(file.value as String));
  }
  await File('${destination.path}/receipt.json')
      .writeAsString(jsonEncode(receipt));
  await File('${profile.path}/map-art/leases/factory/$id.lock')
      .create(recursive: true);
  return (destination, receipt);
}

void main() {
  late Fixture a, b, c;
  late Directory profile;
  late RuntimeArtworkStore store;
  setUpAll(() async {
    a = await syntheticArtwork();
    b = await syntheticArtwork(revision: 2);
    c = await syntheticArtwork(revision: 3);
  });
  setUp(() async {
    profile = await Directory.systemTemp.createTemp('targrid-map-store-');
    addTearDown(() => profile.delete(recursive: true));
    store = RuntimeArtworkStore(profile);
  });

  test(
    'ignores staging and chooses current, earlier, or unavailable local art',
    () async {
      final old = a.plan.maps['factory']!;
      final current = b.plan.maps['factory']!;
      await Directory('${profile.path}/map-art/staging/work-interrupted')
          .create(recursive: true);
      expect(
        (await store.resolve(old)).availability,
        RuntimeArtworkAvailability.unavailable,
      );
      await _install(store, (
        plan: a.plan,
        originals: Map.of(a.originals)
          ..removeWhere((uri, _) => !uri.path.endsWith('/factory.svg')),
      ), notReady: a.plan.maps.keys.toSet()..remove('factory'));
      expect(
        (await store.resolve(a.plan.maps['customs']!)).availability,
        RuntimeArtworkAvailability.unavailable,
      );
      final selected = await store.resolve(old);
      expect(selected.availability, RuntimeArtworkAvailability.current);
      final installed = selected.generation!;
      final vec = installed.outputs.keys.firstWhere(
        (path) => path.endsWith('.vec'),
      );
      expect(
        fixtureSha(await installed.readAsset(vec)),
        old.outputs[vec]!.originalSha256,
      );
      await installed.close();
      final earlier = await store.resolve(current);
      expect(earlier.availability, RuntimeArtworkAvailability.earlier);
      await earlier.generation!.close();
      await File('${installed.directory.path}/$vec').writeAsBytes([1]);
      final rejected = await store.resolve(current);
      expect(rejected.availability, RuntimeArtworkAvailability.unavailable);
      expect(rejected.rejectedLocal, isTrue);
    },
  );

  test(
    'rename refusal preserves published maps and retry uses verified cache',
    () async {
      await _install(store, a);
      final old = (await store.resolve(a.plan.maps['customs']!)).generation!;
      final previous = old.identity;
      await old.close();
      var attempted = false;
      final locked = RuntimeArtworkStore(
        profile,
        rename: (stage, destination) async {
          if (!destination.replaceAll('\\', '/').contains('/customs/')) {
            return stage.rename(destination);
          }
          attempted = true;
          expect(await File('${stage.path}/receipt.json').exists(), isTrue);
          throw FileSystemException(
            'Rename refused',
            destination,
            const OSError('Access denied', 5),
          );
        },
      );
      final run = await withArtworkRenameTimers(
        () => RuntimeArtworkInstaller(
          locked,
          _FixtureClient(b.originals),
        ).install(b.plan),
        [],
      );
      expect(attempted, isTrue);
      expect(run.status, RuntimeArtworkRun.stopped, reason: '$run');
      expect(run.failure.toString(), 'map=customs step=publishing osCode=5');
      final reopened = RuntimeArtworkStore(profile);
      final factory = await reopened.resolve(b.plan.maps['factory']!);
      expect(factory.availability, RuntimeArtworkAvailability.current);
      await factory.generation?.close();
      final retained = await reopened.resolve(b.plan.maps['customs']!);
      expect(retained.availability, RuntimeArtworkAvailability.earlier);
      expect(retained.generation!.identity, previous);
      await retained.generation!.close();
      final client = _FixtureClient(b.originals);
      await installArtworkFixture(
        RuntimeArtworkInstaller(reopened, client),
        b.plan,
      );
      final customsSources = b.plan.maps['customs']!.sources.values.map(
        (source) => b.plan.sourcesByHash[source.sha256]!.uri,
      );
      expect(client.requests.where(customsSources.contains), isEmpty);
      final current = await reopened.resolve(b.plan.maps['customs']!);
      expect(current.availability, RuntimeArtworkAvailability.current);
      await current.generation?.close();
    },
  );

  test(
    'opening a saved generation lease reports lease, not verification',
    () async {
      await _install(store, a);
      final factory = (await store.resolve(a.plan.maps['factory']!))
          .generation!;
      final leasePath =
          '${profile.path}/map-art/leases/factory/${factory.identity}.lock';
      await factory.close();
      await File(leasePath).delete();
      await Directory(leasePath).create();
      final refused = await installArtworkFixture(
        RuntimeArtworkInstaller(store, _FixtureClient(a.originals)),
        a.plan,
        status: RuntimeArtworkRun.stopped,
        ready: {},
      );
      expect(refused.failure.toString(), 'map=factory step=lease');
    },
  );

  for (final failMove in [false, true]) {
    test(
      'closing the predecessor lease reports lease (move failed: $failMove)',
      () async {
        await _install(store, a);
        await _install(store, b);
        final c = await syntheticArtwork(revision: 3);
        final faulty = RuntimeArtworkStore(
          profile,
          rename: (stage, path) async {
            if (failMove) {
              throw const FileSystemException(
                'Move refused',
                '',
                OSError('denied', 6),
              );
            }
            return stage.rename(path);
          },
          closePruneLease: (handle) async {
            await handle.close();
            throw const FileSystemException(
              'Lease close refused',
              '',
              OSError('denied', 5),
            );
          },
        );
        final result = await installArtworkFixture(
          RuntimeArtworkInstaller(faulty, _FixtureClient(c.originals)),
          c.plan,
          status: RuntimeArtworkRun.stopped,
          ready: c.plan.maps.keys.toSet()..removeAll({'factory', 'customs'}),
        );
        expect(
          result.failure.toString(),
          failMove
              ? 'map=factory step=publishing osCode=6'
              : 'map=factory step=lease osCode=5',
        );
      },
    );
  }

  test('retained storage budget refusal names the map', () async {
    await _install(store, a);
    final factory = (await store.resolve(a.plan.maps['factory']!)).generation!;
    final directory = factory.directory;
    await factory.close();
    final result = await IOOverrides.runWithIOOverrides(
      () => installArtworkFixture(
        RuntimeArtworkInstaller(store, _FixtureClient(b.originals)),
        b.plan,
        status: RuntimeArtworkRun.stopped,
        ready: b.plan.maps.keys.toSet()..removeAll({'factory', 'customs'}),
      ),
      _UnreadableRetainedTree(directory),
    );
    expect(
      result.failure.toString(),
      'map=factory step=storagePreparation osCode=5',
    );
  });

  test('leftover prune refusal names its map and cleanup step', () async {
    await _install(store, a);
    await _install(store, b);
    const identity = '000000000000-fedcba9876543210';
    final leftover = await Directory(
      '${profile.path}/map-art/maps/factory/$identity',
    ).create();
    await File('${profile.path}/map-art/leases/factory/$identity.lock')
        .create();
    final c = await syntheticArtwork(revision: 3);
    String? pruned;
    final faulty = RuntimeArtworkStore(
      profile,
      deleteGeneration: (directory) async {
        pruned = directory.uri.pathSegments
            .where((part) => part.isNotEmpty)
            .last;
        throw const FileSystemException(
          'Cannot prune',
          '',
          OSError('denied', 5),
        );
      },
      closePruneLease: (handle) async {
        await handle.close();
        throw const FileSystemException(
          'Close refused',
          '',
          OSError('denied', 6),
        );
      },
    );
    final result = await installArtworkFixture(
      RuntimeArtworkInstaller(faulty, _FixtureClient(c.originals)),
      c.plan,
      status: RuntimeArtworkRun.stopped,
      ready: c.plan.maps.keys.toSet()..removeAll({'factory', 'customs'}),
    );
    expect(result.failure.toString(), 'map=factory step=cleanup osCode=5');
    expect(pruned, identity);
    expect(await leftover.exists(), isTrue);
  });

  test(
    'a deferred cleanup failure is kept even when the last map publishes',
    () async {
      await _install(store, a);
      await _install(store, b);
      final c = await syntheticArtwork(revision: 3);
      await _install(
        store,
        (
          plan: c.plan,
          originals: Map.of(c.originals)
            ..removeWhere((uri, _) => !uri.path.endsWith('/factory.svg')),
        ),
        notReady: {'customs'},
      );
      final faulty = RuntimeArtworkStore(
        profile,
        deleteGeneration: (_) async {
          throw const FileSystemException(
            'Cannot prune',
            '',
            OSError('denied', 5),
          );
        },
      );
      final result = await installArtworkFixture(
        RuntimeArtworkInstaller(faulty, _FixtureClient(c.originals)),
        c.plan,
      );
      expect(result.failure.toString(), 'map=customs step=cleanup osCode=5');
      final customs = await store.resolve(c.plan.maps['customs']!);
      expect(customs.availability, RuntimeArtworkAvailability.current);
      await customs.generation?.close();
    },
  );

  test('deferred cleanup refusal names the map whose cleanup failed', () async {
    await _install(store, a);
    await _install(store, b);
    final c = await syntheticArtwork(revision: 3);
    final faulty = RuntimeArtworkStore(
      profile,
      deleteGeneration: (directory) async {
        throw FileSystemException(
          'Cannot prune',
          directory.path,
          const OSError('denied', 5),
        );
      },
    );
    final result = await installArtworkFixture(
      RuntimeArtworkInstaller(faulty, _FixtureClient(c.originals)),
      c.plan,
      status: RuntimeArtworkRun.stopped,
      ready: c.plan.maps.keys.toSet()..remove('customs'),
    );
    expect(result.failure.toString(), 'map=factory step=cleanup osCode=5');
    final customs = await store.resolve(c.plan.maps['customs']!);
    expect(customs.availability, RuntimeArtworkAvailability.earlier);
    await customs.generation?.close();
  });

  test('a canonical receipt is current only when its files use the stated representation', () async {
    final map = a.plan.maps['customs']!;
    final hash = map.outputs.entries
        .singleWhere((e) => e.key.startsWith('evidence/'))
        .value
        .originalSha256;
    final blank = a.plan.sourcesByHash[hash]!;
    await _install(
      store,
      a,
      overrides: {blank.uri: testRgbaPng(Uint8List(256 * 256 * 4)..[0] = 100)},
    );
    final choice = await store.resolve(map);
    expect(choice.availability, RuntimeArtworkAvailability.current);
    final local = choice.generation!;
    final file = File('${local.directory.path}/receipt.json');
    await local.close();
    final receipt = jsonDecode(await file.readAsString()) as Map;
    final payload = receipt['payload'] as Map;
    (payload['canonicalSources'] as Map).clear();
    receipt['sha256'] = fixtureSha(utf8.encode(canonicalJson(payload)));
    await file.writeAsString(jsonEncode(receipt));
    expect(
      (await store.resolve(map)).availability,
      RuntimeArtworkAvailability.unavailable,
    );
  });

  test(
    'reopens an unchanged receipt from the previous publisher without fetching',
    () async {
      await _restorePreviousFactory(profile);
      final current = await store.resolve(a.plan.maps['factory']!);
      addTearDown(() => current.generation?.close());
      expect(current.availability, RuntimeArtworkAvailability.current);
      const path = 'artwork/factory/Base.vec';
      final bytes = await current.generation!.readAsset(path);
      expect(
        fixtureSha(bytes),
        a.plan.maps['factory']!.outputs[path]!.originalSha256,
      );
      await current.generation!.close();
      final earlier = await store.resolve(b.plan.maps['factory']!);
      addTearDown(() => earlier.generation?.close());
      expect(earlier.availability, RuntimeArtworkAvailability.earlier);
      expect(await earlier.generation!.readAsset(path), bytes);
    },
  );

  test(
    'refuses a resealed receipt whose outputs or substitutions exceed its map',
    () async {
      for (final change in ['missing', 'extra', 'unused']) {
        final root = await profile.createTemp('$change-');
        final (directory, receipt) = await _restorePreviousFactory(root);
        final payload = receipt['payload'] as Map<String, dynamic>;
        final outputs = payload['outputs'] as Map<String, dynamic>;
        switch (change) {
          case 'missing':
            const path = 'artwork/factory/Base.compiler.svg';
            outputs.remove(path);
            await File('${directory.path}/$path').delete();
          case 'extra':
            const path = 'artwork/factory/extra.svg';
            final bytes = utf8.encode('<svg/>');
            await File('${directory.path}/$path').writeAsBytes(bytes);
            outputs[path] = fixtureSha(bytes);
          case 'unused':
            final substitutions =
                payload['canonicalSources'] as Map<String, dynamic>;
            substitutions[fixtureSha([0])] = fixtureSha([1]);
        }
        receipt['sha256'] = fixtureSha(utf8.encode(canonicalJson(payload)));
        await File('${directory.path}/receipt.json')
            .writeAsString(jsonEncode(receipt));
        final result = await RuntimeArtworkStore(root)
            .resolve(a.plan.maps['factory']!);
        await result.generation?.close();
        expect(
          result.availability,
          RuntimeArtworkAvailability.unavailable,
          reason: change,
        );
        expect(result.rejectedLocal, isTrue, reason: change);
      }
    },
  );

  test('a validly sealed receipt cannot opt into an unsupported preparation format', () async {
    final map = a.plan.maps['factory']!;
    await _install(store, a);
    final local = (await store.resolve(map)).generation!;
    final file = File('${local.directory.path}/receipt.json');
    await local.close();
    final receipt = jsonDecode(await file.readAsString()) as Map;
    final payload = receipt['payload'] as Map;
    payload['preparationVersion'] = 4;
    receipt['sha256'] = fixtureSha(utf8.encode(canonicalJson(payload)));
    await file.writeAsString(jsonEncode(receipt));
    expect(
      (await store.resolve(map)).availability,
      RuntimeArtworkAvailability.unavailable,
    );
  });

  test(
    'an old generation leased by a different process cannot be pruned',
    () async {
      await _install(store, a);
      final first = (await store.resolve(a.plan.maps['factory']!)).generation!;
      final lockPath =
          '${profile.path}/map-art/leases/factory/${first.identity}.lock';
      await first.close();
      final process = await Process.start('dart', [
        'run',
        'test/maps/support/hold_artwork_lock.dart',
        lockPath,
      ], runInShell: Platform.isWindows);
      final errors = process.stderr.transform(utf8.decoder).join();
      try {
        final signal = await process.stdout
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .first;
        expect(signal, 'locked');
        await _install(store, b);
        final refused = await _install(store, c, notReady: {'factory'});
        expect(refused.failure.toString(), 'map=factory step=lease');
        final chosen = await store.resolve(c.plan.maps['factory']!);
        expect(chosen.availability, RuntimeArtworkAvailability.earlier);
        await chosen.generation!.close();
        expect(await first.directory.exists(), isTrue);
      } finally {
        process.stdin.writeln('release');
        await process.stdin.close();
        expect(await process.exitCode, 0, reason: await errors);
      }
      await _install(store, c);
      final current = await store.resolve(c.plan.maps['factory']!);
      expect(current.availability, RuntimeArtworkAvailability.current);
      await current.generation!.close();
      expect(await first.directory.exists(), isFalse);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'a leased leftover generation does not block independent maps',
    () async {
      await _install(store, a);
      await _install(store, b);
      const identity = '000000000000-fedcba9876543210';
      final leftover = await Directory(
        '${profile.path}/map-art/maps/factory/$identity',
      ).create();
      final lease = await File(
        '${profile.path}/map-art/leases/factory/$identity.lock',
      ).create();
      final process = await Process.start('dart', [
        'run',
        'test/maps/support/hold_artwork_lock.dart',
        lease.path,
      ], runInShell: Platform.isWindows);
      final errors = process.stderr.transform(utf8.decoder).join();
      try {
        final signal = await process.stdout
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .first;
        expect(signal, 'locked');
        final failed = <String>[];
        final result =
            await RuntimeArtworkInstaller(
              store,
              _FixtureClient(c.originals),
            ).install(
              c.plan,
              onProgress: (progress) {
                if (progress.stage == RuntimeArtworkStage.failed) {
                  failed.add(progress.mapId);
                }
              },
            );
        expect(result.status, RuntimeArtworkRun.complete, reason: '$result');
        expect(failed, ['factory']);
        final customs = await store.resolve(c.plan.maps['customs']!);
        expect(customs.availability, RuntimeArtworkAvailability.current);
        await customs.generation!.close();
        expect(await leftover.exists(), isTrue);
      } finally {
        process.stdin.writeln('release');
        await process.stdin.close();
        expect(await process.exitCode, 0, reason: await errors);
      }
      await _install(store, c);
      final factory = await store.resolve(c.plan.maps['factory']!);
      expect(factory.availability, RuntimeArtworkAvailability.current);
      await factory.generation!.close();
      expect(await leftover.exists(), isFalse);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}

Future<RuntimeArtworkInstallResult> _install(
  RuntimeArtworkStore store,
  Fixture fixture, {
  Map<Uri, Uint8List> overrides = const {},
  Set<String> notReady = const {},
}) async {
  return installArtworkFixture(
    RuntimeArtworkInstaller(
      store,
      _FixtureClient({...fixture.originals, ...overrides}),
    ),
    fixture.plan,
    ready: fixture.plan.maps.keys.toSet()..removeAll(notReady),
  );
}

final class _UnreadableRetainedTree extends IOOverrides {
  _UnreadableRetainedTree(Directory root)
    : _identity = root.uri.pathSegments.where((part) => part.isNotEmpty).last;

  final String _identity;

  @override
  Directory createDirectory(String path) {
    final dir = super.createDirectory(path);
    return path.replaceAll('\\', '/').endsWith('/map-art/maps/factory')
        ? _ParentWithUnreadableGeneration(dir, _identity)
        : dir;
  }
}

class _ParentWithUnreadableGeneration implements Directory {
  _ParentWithUnreadableGeneration(this._directory, this._identity);

  final Directory _directory;
  final String _identity;

  @override
  String get path => _directory.path;

  @override
  Stream<FileSystemEntity> list({
    bool recursive = false,
    bool followLinks = true,
  }) async* {
    await for (final entry in _directory.list(
      recursive: recursive,
      followLinks: followLinks,
    )) {
      final name = entry.uri.pathSegments.where((part) => part.isNotEmpty).last;
      yield name == _identity ? _UnreadableDirectory(entry.path) : entry;
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnreadableDirectory implements Directory {
  _UnreadableDirectory(this.path);

  @override
  final String path;

  @override
  Stream<FileSystemEntity> list({
    bool recursive = false,
    bool followLinks = true,
  }) async* {
    throw FileSystemException(
      'Cannot list retained tree',
      path,
      const OSError('denied', 5),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FixtureClient extends http.BaseClient {
  _FixtureClient(this.responses);
  final Map<Uri, Uint8List> responses;
  final requests = <Uri>[];
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request.url);
    final bytes = responses[request.url];
    return bytes == null
        ? http.StreamedResponse(const Stream.empty(), 503)
        : http.StreamedResponse(Stream.value(bytes), 200);
  }
}
