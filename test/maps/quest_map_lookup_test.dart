import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:targrid/maps/prepared_map.dart';
import 'package:targrid/maps/prepared_map_loader.dart';
import 'package:targrid/maps/quest_map_lookup.dart';

import '../support/prepared_pack_manifest.dart';

PreparedMapPack pack(String version, {String woodsName = 'Woods'}) {
  final root = 'test/versions/$version/';
  PreparedMap map(String id, String key, String name) => PreparedMap.fromJson({
    ...minimalPreparedMap(id),
    'sourceKey': key,
    'name': name,
  }, assetRoot: root);
  return PreparedMapPack(
    version: version,
    assetRoot: root,
    maps: [
      map('woods', 'woods-key', woodsName),
      map('factory', 'factory-key', 'Factory'),
      map('ground-zero', 'ground-zero-key', 'Ground Zero'),
      map('customs', 'customs-key', 'Customs'),
    ],
  );
}

ByteData mapSource(List<(String, String)> entries) => preparedJsonBytes({
  'data': {
    'maps': {
      for (final (index, (key, id)) in entries.indexed)
        '$index': {'normalizedName': key, 'id': id},
    },
  },
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'the shipped inventory joins original IDs without variant fallback',
    () async {
      final lookup = QuestMapLookup();
      addTearDown(lookup.dispose);
      await lookup.update(await PreparedMapPackLoader().load());
      final maps = lookup.current!;
      expect(maps.resolve('55f2d3fd4bdc2d5f408b4567')?.id, 'factory');
      expect(maps.resolve('653e6760052c01c1c805532f')?.id, 'groundzero');
      expect(maps.resolve('59fc81d786f774390775787e'), isNull);
      expect(maps.resolve('65b8d6f5cdde2479cb2a3125'), isNull);
    },
  );
  test('joins exact prepared, source and original IDs only', () async {
    final index = QuestMapLookup(
      loadSource: (path) async {
        expect(path, 'test/versions/a/evidence/markers/maps.json');
        return mapSource([
          ('woods-key', 'woods-original'),
          ('factory-key', 'factory-day'),
          ('factory-night-key', 'factory-night'),
          ('ground-zero-key', 'ground-zero-base'),
          ('ground-zero-21-key', 'ground-zero-21'),
          ('customs-key', 'ambiguous'),
          ('duplicate-unused', 'ambiguous'),
        ]);
      },
    );
    addTearDown(index.dispose);
    await index.update(pack('a'));
    final maps = index.current!;
    expect(maps.resolve('woods'), maps.resolve('woods-key'));
    expect(maps.resolve('woods-key')?.id, 'woods');
    expect(maps.resolve('woods-original')?.id, 'woods');
    expect(maps.resolve('factory-day')?.id, 'factory');
    for (final unknown in [
      'Woods',
      'WOODS',
      'Factory',
      'factory-night',
      'ground-zero-21',
      'ambiguous',
      'any',
    ]) {
      expect(maps.resolve(unknown), isNull, reason: unknown);
    }
  });

  test(
    'ambiguous prepared keys and multiple matching records do not resolve',
    () async {
      final original = pack('a');
      final index = QuestMapLookup(
        loadSource: (_) async => mapSource([
          ('woods-key', 'woods-original'),
          ('woods-key', 'woods-second'),
          ('factory-key', 'factory-original'),
          ('ground-zero-key', 'woods'),
        ]),
      );
      addTearDown(index.dispose);
      await index.update(original);
      final maps = index.current!;
      expect(maps.resolve('woods-key')?.id, 'woods');
      expect(maps.resolve('woods-original'), isNull);
      expect(maps.resolve('woods-second'), isNull);
      expect(maps.resolve('woods'), isNull);
      expect(maps.resolve('factory-original')?.id, 'factory');
    },
  );

  test(
    'stale version cannot publish; artwork replacement reuses the load',
    () async {
      final started = Completer<void>();
      final stale = Completer<ByteData>();
      final requested = <String>[];
      final index = QuestMapLookup(
        loadSource: (path) {
          requested.add(path);
          if (path.contains('/a/')) {
            started.complete();
            return stale.future;
          }
          return Future.value(mapSource([('woods-key', 'new')]));
        },
      );
      addTearDown(index.dispose);
      final first = index.update(pack('a'));
      await started.future;
      expect(index.loading, isTrue);
      final next = index.update(pack('b'));
      final repeated = index.update(pack('b', woodsName: 'New artwork'));
      await Future.wait([next, repeated]);
      final ready = index.current!;
      expect(ready.resolve('new')?.name, 'Woods');
      stale.complete(mapSource([('woods-key', 'old')]));
      await first;
      await index.update(pack('b', woodsName: 'Replacement'));
      expect(index.current, same(ready));
      expect(index.current!.resolve('old'), isNull);
      expect(index.loading, isFalse);
      expect(requested, [
        'test/versions/a/evidence/markers/maps.json',
        'test/versions/b/evidence/markers/maps.json',
      ]);
    },
  );

  test(
    'oversized and missing sources stay unavailable for the version',
    () async {
      final requests = <String>[];
      final index = QuestMapLookup(
        maxBytes: 120,
        loadSource: (path) async {
          requests.add(path);
          if (path.contains('/large/')) return ByteData(121);
          if (path.contains('/missing/')) throw FlutterError('no bundle asset');
          if (path.contains('/invalid/')) {
            return preparedJsonBytes({'data': []});
          }
          return mapSource([('woods-key', 'raw')]);
        },
      );
      addTearDown(index.dispose);
      for (final version in ['large', 'missing', 'invalid']) {
        await index.update(pack(version));
        expect(index.loading, isFalse, reason: version);
        expect(index.current, isNull, reason: version);
        await index.update(pack(version));
      }
      await index.update(pack('usable'));
      expect(index.current?.resolve('raw')?.id, 'woods');
      expect(requests, hasLength(4));
    },
  );
}
