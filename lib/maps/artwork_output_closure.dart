import 'artwork_geometry.dart' show rawTilePath;

/// The evidence path of an omitted tile, keyed by its original source hash.
String emptyTileWitnessPath(String sourceHash) =>
    'evidence/tile-alpha/$sourceHash.png';

/// The output identity and source of a drawn tile or empty-tile witness.
typedef ArtworkRasterOutput = ({
  String sourcePath,
  String sourceSha256,
  String outputPath,
  bool empty,
  Object? alphaBounds,
});

/// The authorized file hashes for one artwork output.
typedef ArtworkOutputPin = ({
  String originalSha256,
  bool raster,
  String? canonicalSha256,
});

final _digest = RegExp(r'^[a-f0-9]{64}$');
final _unsafePart = RegExp(r'[/\\:]');

/// The exact artwork outputs derived from one map's prepared record.
///
/// Compiled maps include the vector payload and both SVG intermediates. An
/// uncompiled candidate still includes both intermediates, but no payload.
/// Witnesses shared by tiles or grids appear once under their original digest.
class ArtworkOutputClosure {
  ArtworkOutputClosure._(this._paths, this.rasterOutputs);

  /// Checks the record's artwork identities without reading any files.
  factory ArtworkOutputClosure.fromRecord(
    Map<String, dynamic> record, {
    bool compiled = true,
  }) {
    final mapId = _part(record['id']);
    final paths = <String, String?>{};
    final tiles = <ArtworkRasterOutput>[];
    final grids = <String>{};

    void add(String path, String? original, {bool shared = false}) {
      if (paths.containsKey(path) && !shared) {
        throw FormatException('$mapId: duplicate artwork output $path');
      }
      paths[path] = original;
    }

    for (final (group, raster, dependency) in _groups(record)) {
      final id = _part(group['id']);
      final art = _object(group['artwork']);
      if (!raster) {
        for (final component in _rows(art['components'])) {
          final root = 'artwork/$mapId/${_part(component['id'])}';
          for (final (key, suffix) in const [
            ('sourceSvg', '.svg'),
            ('compilerSvg', '.compiler.svg'),
            ('path', '.vec'),
          ]) {
            final path = '$root$suffix';
            if (component[key] != path || component['type'] != 'vector') {
              throw FormatException('$mapId: invalid vector output $path');
            }
            if (compiled || key != 'path') add(path, null);
          }
        }
        continue;
      }
      final grid = dependency ? 'dependency-$id' : id;
      if (!grids.add(grid)) {
        throw FormatException('$mapId: duplicate raster grid $grid');
      }
      final root = dependency
          ? 'artwork/dependencies/$mapId/$id'
          : 'artwork/$mapId/$id';
      final coordinates = <(int, int)>{};
      var visible = false;
      final inventory = art['tiles'];
      if (inventory is! List || inventory.length != 16 * 16) {
        throw const FormatException('Raster floor requires full z4 grid');
      }
      for (final tile in inventory.map(_object)) {
        final x = tile['x'];
        final y = tile['y'];
        if (x is! int ||
            y is! int ||
            x < 0 ||
            y < 0 ||
            x >= 16 ||
            y >= 16 ||
            !coordinates.add((x, y))) {
          throw const FormatException('Invalid raster tile closure');
        }
        final sourcePath = rawTilePath(mapId, grid, x, y);
        final original = tile['sourceSha256'];
        final empty = tile['empty'];
        if (tile['sourcePath'] != sourcePath ||
            original is! String ||
            !_digest.hasMatch(original) ||
            empty is! bool) {
          throw FormatException('$sourcePath: invalid raster source identity');
        }
        final path = empty ? emptyTileWitnessPath(original) : '$root/$x/$y.png';
        if (empty
            ? tile.containsKey('path') || tile['alphaBounds'] != null
            : tile['path'] != path) {
          throw FormatException('$sourcePath: invalid raster output path');
        }
        visible |= !empty;
        add(path, original, shared: empty);
        tiles.add((
          sourcePath: sourcePath,
          sourceSha256: original,
          outputPath: path,
          empty: empty,
          alphaBounds: tile['alphaBounds'],
        ));
      }
      if (!visible) throw const FormatException('Raster floor has no artwork');
    }
    return ArtworkOutputClosure._(paths, List.unmodifiable(tiles));
  }

  final Map<String, String?> _paths;

  /// The checked raster rows, including repeated uses of a witness.
  final List<ArtworkRasterOutput> rasterOutputs;

  /// The file paths used by the metadata loader, including dependency tiles.
  ///
  /// Only coverage of these paths is checked here. Bundled fixtures may omit
  /// source identities, vector intermediates and complete raster grids.
  static Iterable<String> drawablePaths(Map<String, dynamic> record) sync* {
    for (final (group, raster, _) in _groups(record)) {
      final art = _object(group['artwork']);
      for (final row in _rows(art[raster ? 'tiles' : 'components'])) {
        if (raster && row['empty'] == true) continue;
        final path = row['path'];
        if (path is! String) {
          throw const FormatException('Missing artwork path');
        }
        yield path;
      }
    }
  }

  /// Whether this path belongs to an artwork inventory rather than controls.
  static bool containsArtwork(String path) =>
      path.startsWith('artwork/') || isWitness(path);

  /// Whether the path is in the shared empty-tile witness namespace.
  static bool isWitness(String path) => path.startsWith('evidence/tile-alpha/');

  /// Binds the record's expected hashes to the applicable hash authority.
  ///
  /// Vector hashes come from [listed]. Raster originals come from the record.
  /// A release manifest must also list those original hashes. [canonicalPin]
  /// supplies the permitted alternative, not the encoding used by a run.
  Map<String, ArtworkOutputPin> bind(
    Map<String, String> listed, {
    String? Function(String original)? canonicalPin,
    bool requireListedRasterOriginals = false,
  }) {
    final pins = <String, ArtworkOutputPin>{};
    for (final MapEntry(key: path, value: rasterHash) in _paths.entries) {
      final pinned = listed[path];
      if (pinned == null) {
        throw FormatException('Unlisted artwork output $path');
      }
      if (rasterHash != null &&
          requireListedRasterOriginals &&
          pinned != rasterHash) {
        throw FormatException('Unbound raster output $path');
      }
      pins[path] = (
        originalSha256: rasterHash ?? pinned,
        raster: rasterHash != null,
        canonicalSha256: rasterHash == null
            ? null
            : canonicalPin?.call(rasterHash),
      );
    }
    return pins;
  }

  /// Verifies an isolated candidate or receipt with exactly this inventory.
  static void verifyExact(
    Map<String, ArtworkOutputPin> pins,
    Map<String, String> actual, {
    Map<String, String> canonicalSources = const {},
  }) {
    if (actual.length != pins.length) {
      throw const FormatException('Artwork output closure differs');
    }
    final unused = canonicalSources.keys.toSet();
    verifyListed(
      pins,
      actual,
      canonicalSources: canonicalSources,
      onCanonical: unused.remove,
    );
    if (unused.isNotEmpty) {
      throw FormatException(
        'Unused canonical raster representation ${unused.first}',
      );
    }
  }

  /// Verifies one map in a larger inventory, reporting any substitutions used.
  ///
  /// The caller checks extra paths and unused substitutions at pack scope.
  static void verifyListed(
    Map<String, ArtworkOutputPin> pins,
    Map<String, String> actual, {
    required Map<String, String> canonicalSources,
    required void Function(String) onCanonical,
  }) {
    for (final MapEntry(key: path, value: pin) in pins.entries) {
      final original = pin.originalSha256;
      final canonical = pin.raster ? canonicalSources[original] : null;
      if (canonical != null) {
        if (canonical != pin.canonicalSha256) {
          throw FormatException('Unapproved canonical artwork output $path');
        }
        onCanonical(original);
      }
      if (actual[path] != (canonical ?? original)) {
        throw FormatException('Artwork output hash differs for $path');
      }
    }
  }
}

Iterable<(Map<String, dynamic>, bool, bool)> _groups(
  Map<String, dynamic> record,
) sync* {
  final kind = record['kind'];
  if (kind != 'vector' && kind != 'raster') {
    throw const FormatException('Invalid map artwork kind');
  }
  for (final floor in _rows(record['floors'])) {
    yield (floor, kind == 'raster' || floor['sourceTileUrl'] != null, false);
  }
  for (final dependency in _rows(record['rasterDependencies'] ?? const [])) {
    yield (dependency, true, true);
  }
}

Iterable<Map<String, dynamic>> _rows(Object? value) {
  if (value is! List) throw const FormatException('Invalid artwork inventory');
  return value.map(_object);
}

Map<String, dynamic> _object(Object? value) => value is Map<String, dynamic>
    ? value
    : throw const FormatException('Invalid artwork record');

String _part(Object? value) {
  if (value is! String ||
      value.isEmpty ||
      value == '.' ||
      value == '..' ||
      value.contains(_unsafePart)) {
    throw FormatException('Invalid artwork path segment $value');
  }
  return value;
}
