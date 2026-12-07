import 'dart:typed_data';

import 'prepared_map.dart';

const _localPrefix = 'local-map-art/';

/// The byte reader for a complete artwork path.
typedef MapArtworkAssetReader = Future<ByteData> Function(String path);

/// The artwork reader receives the configured bundle reader for non-local art.
typedef MapArtworkAssetRoute = Future<ByteData> Function(
  String path,
  MapArtworkAssetReader bundle,
);

/// The immutable root of a verified local generation's asset keys.
String localArtworkRoot(String mapId, String identity) =>
    '$_localPrefix$mapId/$identity/';

/// Whether a path belongs to the reserved local artwork namespace.
bool isLocalArtworkPath(String path) =>
    path.startsWith(_localPrefix) || path == 'local-map-art';

/// The identity and relative path of a local key, or `null` for a bundle key.
///
/// Throws a [FormatException] for a malformed local key rather than letting it
/// fall through to the bundle.
({String mapId, String identity, String relative})? localArtworkKey(
  String path,
) {
  if (!isLocalArtworkPath(path)) return null;
  final mapEnd = path.indexOf('/', _localPrefix.length);
  final identityEnd = mapEnd < 0 ? -1 : path.indexOf('/', mapEnd + 1);
  if (mapEnd <= _localPrefix.length ||
      identityEnd <= mapEnd + 1 ||
      identityEnd == path.length - 1) {
    throw const FormatException('Invalid local artwork asset');
  }
  return (
    mapId: path.substring(_localPrefix.length, mapEnd),
    identity: path.substring(mapEnd + 1, identityEnd),
    relative: path.substring(identityEnd + 1),
  );
}

/// Reads bundled artwork only and refuses keys that would require a lease.
Future<ByteData> readBundledMapArtwork(
  String path,
  MapArtworkAssetReader bundle,
) async {
  if (isLocalArtworkPath(path)) {
    throw const FormatException('Local artwork is not available');
  }
  return bundle(path);
}

/// Whether a map belongs to an inventory that carries draw-ready bundled art.
bool canDrawBundledMap(PreparedMapPack pack, PreparedMap? map) =>
    map != null && !pack.downloadedArtwork;
