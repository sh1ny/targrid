/// Bundle-relative path of the original map records used to prepare a pack.
const mapSourceEvidencePath = 'evidence/markers/maps.json';

/// The exact source ID carried by a raw map record, if well-formed.
String? originalMapId(Map<Object?, Object?> record) => switch (record['id']) {
  final String id when id.isNotEmpty => id,
  _ => null,
};

/// Raw map records indexed by the exact source key in the prepared manifest.
final class MapSourceRecords {
  /// Indexes the source dictionary without copying geometry or marker data.
  MapSourceRecords(Map<String, Object?> data) {
    final maps = data['maps'];
    if (maps is! Map<String, Object?>) {
      throw const FormatException(
        'markers/maps.json: data.maps must be a dictionary',
      );
    }
    for (final record in maps.values) {
      if (record case final Map<Object?, Object?> record) {
        if (record['normalizedName'] case final String key) {
          (_byKey[key] ??= []).add(record);
        }
        if (originalMapId(record) case final id?) {
          if (!_seenIds.add(id)) _duplicateIds.add(id);
        }
      }
    }
  }

  final _byKey = <String, List<Map<Object?, Object?>>>{};
  final _seenIds = <String>{};
  final _duplicateIds = <String>{};

  /// Returns every source record with [key], including ambiguous matches.
  Iterable<Map<Object?, Object?>> matches(String key) =>
      _byKey[key] ?? const [];

  /// Joins keys that have exactly one source record with a unique original ID.
  Map<String, String> uniqueIdsByKey() => {
    for (final MapEntry(key: key, value: matches) in _byKey.entries)
      if (matches.length == 1)
        if (originalMapId(matches.single) case final id?
            when !_duplicateIds.contains(id))
          key: id,
  };
}
