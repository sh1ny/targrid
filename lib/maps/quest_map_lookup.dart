import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/live_map_refresh.dart' show LiveMapRefreshLimits;
import 'map_source_identity.dart';
import 'prepared_map.dart';

/// The map identity and name used by quest planning, independent of artwork.
typedef QuestMap = ({String id, String name});

/// Exact identities and pack order for the maps supported by a prepared pack.
final class QuestMapIndex {
  QuestMapIndex._(PreparedMapPack pack, Map<String, String> sourceIds) {
    final maps = <QuestMap>[];
    final aliases = <String, QuestMap>{};
    final ambiguous = <String>{};
    void add(String key, QuestMap map) {
      final existing = aliases[key];
      if (existing == null) {
        aliases[key] = map;
      } else if (existing != map) {
        ambiguous.add(key);
      }
    }

    for (final record in pack.maps) {
      final map = (id: record.id, name: record.name);
      maps.add(map);
      add(map.id, map);
      if (record.sourceKey case final key?) {
        add(key, map);
        if (sourceIds[key] case final id?) add(id, map);
      }
    }
    for (final key in ambiguous) {
      aliases.remove(key);
    }
    mapsInOrder = List.unmodifiable(maps);
    _byIdentity = aliases;
  }

  /// All supported maps in stable prepared-pack order.
  late final List<QuestMap> mapsInOrder;
  late final Map<String, QuestMap> _byIdentity;

  /// Returns a supported map for an exact, unambiguous identity.
  QuestMap? resolve(String? identity) => _byIdentity[identity];
}

/// Publishes quest map identities when the active pack's bundled source loads.
///
/// Artwork replacements keep the same version and share its read and result.
/// A failed read is cached for that immutable version. Only compact results are
/// retained; no artwork or live source is fetched by this lookup.
final class QuestMapLookup extends ChangeNotifier {
  /// Uses the app bundle, or [loadSource] for an offline fixture.
  QuestMapLookup({Future<ByteData> Function(String)? loadSource, int? maxBytes})
    : _read = loadSource ?? rootBundle.load,
      _maxBytes = maxBytes ?? const LiveMapRefreshLimits().maxRequestBytes;

  final Future<ByteData> Function(String) _read;
  final int _maxBytes;
  final _reads = <String, Future<QuestMapIndex?>>{};
  String? _version;
  int _revision = 0;
  Future<void>? _pending;
  bool _disposed = false;

  /// The current pack's completed exact identity join, if available.
  QuestMapIndex? get current => _current;
  QuestMapIndex? _current;

  /// Whether the current pack's source is still being read.
  bool get loading => _pending != null;

  /// Selects the active inventory and discards results from other versions.
  Future<void> update(PreparedMapPack? pack) async {
    if (_version == pack?.version) return _pending;
    _version = pack?.version;
    final revision = ++_revision;
    _current = null;
    final result = pack == null
        ? null
        : _reads.putIfAbsent(pack.version, () => _load(pack));
    final pending = result == null ? null : _publish(result, revision);
    _pending = pending;
    notifyListeners();
    return pending;
  }

  Future<void> _publish(Future<QuestMapIndex?> result, int revision) async {
    final index = await result;
    if (_disposed || revision != _revision) return;
    _current = index;
    _pending = null;
    notifyListeners();
  }

  Future<QuestMapIndex?> _load(PreparedMapPack pack) async {
    try {
      final bytes = await _read('${pack.assetRoot}$mapSourceEvidencePath');
      if (bytes.lengthInBytes > _maxBytes) return null;
      final sourceIds = await compute(
        _decodeIds,
        bytes,
        debugLabel: 'Quest map identities',
      );
      return QuestMapIndex._(pack, sourceIds);
    } on FlutterError {
      return null;
    } on FormatException {
      return null;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

Map<String, String> _decodeIds(ByteData bytes) {
  final body = jsonDecode(
    utf8.decode(
      bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
    ),
  );
  if (body case {'data': final Map<String, Object?> data}) {
    return MapSourceRecords(data).uniqueIdsByKey();
  }
  throw const FormatException('markers/maps.json: data must be a dictionary');
}
