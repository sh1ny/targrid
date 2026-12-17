import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:targrid/application/app_services.dart';
import 'package:targrid/application/map_controller.dart';
import 'package:targrid/application/runtime_map_artwork_controller.dart';
import 'package:targrid/data/database.dart';
import 'package:targrid/domain/settings.dart';
import 'package:targrid/maps/map_artwork_assets.dart';
import 'package:targrid/maps/prepared_map.dart';
import 'package:targrid/maps/runtime_artwork_install.dart';
import 'package:targrid/maps/runtime_artwork_plan.dart';
import 'package:targrid/maps/runtime_artwork_store.dart';

import '../maps/support/runtime_artwork_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'diagnostics log map, publishing and code without raw error text',
    () async {
      final fixture = await syntheticArtwork();
      final profile = await Directory.systemTemp.createTemp(
        'targrid-artwork-log-',
      );
      addTearDown(() => profile.delete(recursive: true));
      final store = RuntimeArtworkStore(
        profile,
        rename: (_, destination) async {
          throw const FileSystemException(
            'Private message https://example.invalid/path',
            r'C:\Users\private\stage',
            OSError('A private OS message', 5),
          );
        },
      );
      final client = MockClient(
        (req) async => http.Response.bytes(fixture.originals[req.url]!, 200),
      );
      final artwork = RuntimeMapArtworkController(
        store: store,
        installer: RuntimeArtworkInstaller(store, client),
        loadPlan: () async => fixture.plan,
      );
      final previous = debugPrint;
      final logs = <String?>[];
      debugPrint = (message, {wrapWidth}) => logs.add(message);
      try {
        await artwork.open((_, bind) async {
          bind();
          return true;
        });
        await withArtworkRenameTimers(artwork.install, []);
        expect(logs, [
          'Map artwork install failure: map=factory step=publishing osCode=5',
        ]);
        expect(
          artwork.lastInstallFailure.toString(),
          'map=factory step=publishing osCode=5',
        );
      } finally {
        debugPrint = previous;
        await artwork.close();
        client.close();
      }
    },
  );

  test('success and requested cancellation keep the last failure', () async {
    final fixture = await syntheticArtwork();
    final profile = await Directory.systemTemp.createTemp(
      'targrid-artwork-last-',
    );
    addTearDown(() => profile.delete(recursive: true));
    var refuse = true;
    final store = RuntimeArtworkStore(
      profile,
      rename: (stage, destination) async {
        if (refuse) throw const FileSystemException('Rename refused');
        return stage.rename(destination);
      },
    );
    final client = MockClient(
      (req) async => http.Response.bytes(fixture.originals[req.url]!, 200),
    );
    final installer = RuntimeArtworkInstaller(store, client);
    final artwork = RuntimeMapArtworkController(
      store: store,
      installer: installer,
      loadPlan: () async => fixture.plan,
    );
    addTearDown(client.close);
    addTearDown(artwork.close);
    await artwork.open((_, bind) async {
      bind();
      return true;
    });
    await artwork.install();
    final failure = artwork.lastInstallFailure;
    expect(failure.toString(), 'map=factory step=publishing');

    void cancelOnDownload() {
      if (artwork.statusFor('customs').progress?.stage ==
          RuntimeArtworkStage.downloading) {
        installer.cancel();
      }
    }

    refuse = false;
    artwork.addListener(cancelOnDownload);
    await artwork.install();
    artwork.removeListener(cancelOnDownload);
    expect(artwork.message, 'Artwork installation stopped.');
    expect(artwork.lastInstallFailure, same(failure));
    await artwork.install();
    expect(artwork.message, isNull);
    expect(artwork.lastInstallFailure, same(failure));
  });

  test('a lock release failure does not replace the failure that stopped the install', () async {
    final fixture = await syntheticArtwork();
    final profile = await Directory.systemTemp.createTemp(
      'targrid-artwork-release-',
    );
    addTearDown(() => profile.delete(recursive: true));
    final store = RuntimeArtworkStore(
      profile,
      rename: (stage, destination) async {
        if (destination.replaceAll('\\', '/').contains('/customs/')) {
          throw const FileSystemException(
            'Rename refused',
            '',
            OSError('denied', 5),
          );
        }
        return stage.rename(destination);
      },
      releaseWriter: (handle) async {
        await handle.close();
        throw const FileSystemException(
          'Close refused',
          '',
          OSError('denied', 6),
        );
      },
    );
    final client = MockClient(
      (req) async => http.Response.bytes(fixture.originals[req.url]!, 200),
    );
    final artwork = RuntimeMapArtworkController(
      store: store,
      installer: RuntimeArtworkInstaller(store, client),
      loadPlan: () async => fixture.plan,
    );
    final prior = debugPrint;
    final logs = <String?>[];
    debugPrint = (message, {wrapWidth}) => logs.add(message);
    try {
      await artwork.open((_, bind) async {
        bind();
        return true;
      });
      await withArtworkRenameTimers(artwork.install, []);
      expect(logs, [
        'Map artwork install failure: map=customs step=publishing osCode=5',
        'Map artwork install failure: step=lease osCode=6',
      ]);
      expect(
        artwork.lastInstallFailure.toString(),
        'map=customs step=publishing osCode=5',
      );
    } finally {
      debugPrint = prior;
      await artwork.close();
      client.close();
    }
  });

  test('plan loading failure records its step and OS code', () async {
    final profile = await Directory.systemTemp.createTemp(
      'targrid-artwork-plan-',
    );
    addTearDown(() => profile.delete(recursive: true));
    final store = RuntimeArtworkStore(profile);
    final client = MockClient(
      (_) async => fail('Plan failure must not make requests'),
    );
    final artwork = RuntimeMapArtworkController(
      store: store,
      installer: RuntimeArtworkInstaller(store, client),
      loadPlan: () async => throw const FileSystemException(
        'Read refused',
        '',
        OSError('denied', 5),
      ),
    );
    final prior = debugPrint;
    final logs = <String?>[];
    debugPrint = (message, {wrapWidth}) => logs.add(message);
    try {
      await artwork.install();
      expect(artwork.message, 'Map artwork could not be installed.');
      expect(logs, ['Map artwork install failure: step=planLoading osCode=5']);
      expect(
        artwork.lastInstallFailure.toString(),
        'step=planLoading osCode=5',
      );
    } finally {
      debugPrint = prior;
      await artwork.close();
      client.close();
    }
  });

  test('a rejected ready map is logged without stopping other maps', () async {
    final fixture = await syntheticArtwork();
    final profile = await Directory.systemTemp.createTemp(
      'targrid-artwork-bind-',
    );
    addTearDown(() => profile.delete(recursive: true));
    final store = RuntimeArtworkStore(profile);
    final client = MockClient(
      (req) async => http.Response.bytes(fixture.originals[req.url]!, 200),
    );
    final artwork = RuntimeMapArtworkController(
      store: store,
      installer: RuntimeArtworkInstaller(store, client),
      loadPlan: () async => fixture.plan,
    );
    final prior = debugPrint;
    final logs = <String?>[];
    debugPrint = (message, {wrapWidth}) => logs.add(message);
    try {
      await artwork.open((map, bind) async {
        if (map.id == 'factory') return false;
        bind();
        return true;
      });
      await artwork.install();
      expect(artwork.message, isNull);
      expect(
        artwork.statusFor('factory').progress?.stage,
        RuntimeArtworkStage.failed,
      );
      expect(
        artwork.statusFor('customs').availability,
        RuntimeArtworkAvailability.current,
      );
      expect(logs, ['Map artwork install failure: map=factory step=handoff']);
      expect(artwork.lastInstallFailure.toString(), 'map=factory step=handoff');
    } finally {
      debugPrint = prior;
      await artwork.close();
      client.close();
    }
  });

  test('an app restart resolves and renders the committed local map without any GET', () async {
    final fixture = await syntheticArtwork();
    final profile = await Directory.systemTemp.createTemp('targrid-app-art-');
    addTearDown(() => profile.delete(recursive: true));
    var gets = 0;
    AppServices open({Future<RuntimeArtworkPlan> Function()? loadPlan}) =>
        AppServices(
          artworkStore: RuntimeArtworkStore(profile),
          loadArtworkPlan: loadPlan ?? () async => fixture.plan,
          database: BlackgridDatabase(NativeDatabase.memory()),
          client: MockClient((req) async {
            final bytes = fixture.originals[req.url];
            if (bytes == null) return http.Response('', 404);
            gets++;
            return http.Response.bytes(bytes, 200);
          }),
        );
    final first = open();
    try {
      await first.initialize();
      expect(await first.settings.setMap('factory'), isTrue);
      final pin = CustomPin(
        id: 'keep',
        mapId: 'factory',
        x: .25,
        y: .5,
        frame: 'legacy-normalized',
        frameRevision: 0,
        label: 'Keep',
        updatedAt: DateTime.utc(2026),
      );
      expect(await first.settings.savePin(pin), isTrue);
      first.maps.updateViewport(const Size(380, 240));
      final local = _localScene(first);
      await first.artwork!.install();
      await local;
      expect(
        first.artwork!.statusFor('factory').availability,
        RuntimeArtworkAvailability.current,
      );
      expect(first.settings.pins.single.toJson(), pin.toJson());
      expect(first.maps.projectPin(first.settings.pins.single), isNotNull);
    } finally {
      await first.dispose();
    }
    final before = gets;
    expect(before, greaterThan(0));
    final asked = Completer<void>();
    final supply = Completer<RuntimeArtworkPlan>();
    final second = open(
      loadPlan: () {
        asked.complete();
        return supply.future;
      },
    );
    try {
      await second.initialize();
      expect(await second.settings.setMap('factory'), isTrue);
      second.maps.updateViewport(const Size(380, 240));
      await asked.future;
      expect(second.artwork!.statusFor('factory').checkingSaved, isTrue);
      expect(second.maps.scene, isNull);
      expect(gets, before);
      supply.complete(fixture.plan);
      final local = _localScene(second);
      await second.artwork!.open(second.maps.replaceArtwork);
      await local;
      expect(second.maps.pack!.byId['factory'], same(second.maps.scene!.map));
      expect(gets, before);
    } finally {
      if (!supply.isCompleted) supply.complete(fixture.plan);
      await second.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('rejecting an offered generation keeps the earlier bytes and retires only the offer', () async {
    final old = await syntheticArtwork(revision: 0);
    final current = await syntheticArtwork();
    final profile = await Directory.systemTemp.createTemp(
      'targrid-artwork-owner-',
    );
    final store = RuntimeArtworkStore(profile);
    addTearDown(() => profile.delete(recursive: true));
    await seedSyntheticFactory(store, old);
    var gets = 0;
    final client = MockClient((req) async {
      if (!req.url.path.endsWith('/factory.svg')) return http.Response('', 404);
      gets++;
      return http.Response.bytes(current.originals[req.url]!, 200);
    });
    final artwork = RuntimeMapArtworkController(
      store: store,
      installer: RuntimeArtworkInstaller(store, client),
      loadPlan: () async => current.plan,
    );
    final accept = Completer<bool>();
    final retryAccepted = Completer<void>();
    final returned = Completer<void>();
    final offered = Completer<PreparedMap>();
    PreparedMap? bound;
    var retry = false;
    final stages = <RuntimeArtworkStage>{};
    artwork.addListener(() {
      if (artwork.statusFor('factory').progress case final progress?) {
        stages.add(progress.stage);
      }
    });
    addTearDown(() async {
      if (!accept.isCompleted) accept.complete(false);
      if (!returned.isCompleted) returned.complete();
      await artwork.close();
      client.close();
    });

    await artwork.open((map, publish) async {
      if (bound == null) {
        bound = map;
        publish();
        return true;
      }
      if (!retry) {
        offered.complete(map);
        return accept.future;
      }
      bound = map;
      publish();
      retryAccepted.complete();
      await returned.future;
      return true;
    });
    final oldPath = bound!.components.single.path;
    final oldBytes = await artwork.readAsset(oldPath, _noBundle);
    final installing = artwork.install();
    final newMap = await offered.future;
    final newPath = newMap.components.single.path;
    final newBytes = await artwork.readAsset(newPath, _noBundle);
    expect(_bytes(oldBytes), isNot(_bytes(newBytes)));
    expect(
      artwork.statusFor('factory').availability,
      RuntimeArtworkAvailability.earlier,
    );
    expect(
      _bytes(await artwork.readAsset(oldPath, _noBundle)),
      _bytes(oldBytes),
    );
    accept.complete(false);
    await installing;
    expect(stages, isNot(contains(RuntimeArtworkStage.ready)));
    expect(
      artwork.statusFor('factory').progress?.stage,
      RuntimeArtworkStage.failed,
    );
    expect(artwork.canRetry, isTrue);
    await expectLater(
      artwork.readAsset(newPath, _noBundle),
      throwsFormatException,
    );
    expect(
      _bytes(await artwork.readAsset(oldPath, _noBundle)),
      _bytes(oldBytes),
    );

    retry = true;
    final retrying = artwork.install();
    await retryAccepted.future;
    expect(
      artwork.statusFor('factory').availability,
      RuntimeArtworkAvailability.current,
    );
    expect(bound!.components.single.path, newPath);
    expect(
      _bytes(await artwork.readAsset(newPath, _noBundle)),
      _bytes(newBytes),
    );
    expect(
      _bytes(await artwork.readAsset(oldPath, _noBundle)),
      _bytes(oldBytes),
    );
    returned.complete();
    await retrying;
    await expectLater(
      artwork.readAsset(oldPath, _noBundle),
      throwsFormatException,
    );
    expect(
      artwork.statusFor('factory').progress?.stage,
      RuntimeArtworkStage.ready,
    );
    expect(gets, 1);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('a saved check with no verified replacement keeps the bound scene but refuses changed bytes', () async {
    final fixture = await syntheticArtwork();
    final profile = await Directory.systemTemp.createTemp(
      'targrid-artwork-recheck-',
    );
    final store = RecheckingArtworkStore(profile);
    addTearDown(() => profile.delete(recursive: true));
    final file = await seedSyntheticFactory(store, fixture);
    final verifiedBytes = await file.readAsBytes();
    final client = MockClient((_) async => http.Response('', 404));
    final artwork = RuntimeMapArtworkController(
      store: store,
      installer: RuntimeArtworkInstaller(store, client),
      loadPlan: () async => fixture.plan,
    );
    addTearDown(() async {
      await artwork.close();
      client.close();
    });
    PreparedMap? bound;
    var reject = false;
    await artwork.open((map, publish) async {
      if (reject) return false;
      bound = map;
      publish();
      return true;
    });
    final previous = bound!;
    final path = previous.components.single.path;
    store.damageAfterFactoryCheck(file);
    await artwork.install();
    expect(bound, same(previous));
    final status = artwork.statusFor('factory');
    expect(status.availability, RuntimeArtworkAvailability.current);
    expect(status.rejectedLocal, isTrue);
    expect(status.keptPrevious, isTrue);
    await expectLater(
      artwork.readAsset(path, _noBundle),
      throwsFormatException,
    );

    await file.writeAsBytes(verifiedBytes);
    reject = true;
    await artwork.install();
    expect(bound, same(previous));
    final retry = artwork.statusFor('factory');
    expect(retry.rejectedLocal, isFalse);
    expect(retry.keptPrevious, isFalse);
    expect(retry.progress?.message, 'Could not open downloaded map artwork.');
  }, timeout: const Timeout(Duration(minutes: 2)));
}

Future<void> _localScene(AppServices services) => _sceneWhen(
  services.maps,
  (map) =>
      map.id == 'factory' &&
      map.components.any((asset) => isLocalArtworkPath(asset.path)),
);

Future<void> _sceneWhen(
  MapController maps,
  bool Function(PreparedMap) predicate,
) {
  bool ready() => switch (maps.scene?.map) {
    final map? => predicate(map),
    null => false,
  };

  if (ready()) return Future.value();
  final done = Completer<void>();
  void listener() {
    if (!ready()) return;
    maps.removeListener(listener);
    done.complete();
  }

  maps.addListener(listener);
  return done.future;
}

List<int> _bytes(ByteData bytes) =>
    bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes);

Future<ByteData> _noBundle(String path) async =>
    fail('Local artwork must not fall through to the bundle: $path');
