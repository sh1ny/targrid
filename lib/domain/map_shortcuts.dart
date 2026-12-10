/// The map actions whose keys can be changed in Settings.
enum MapShortcut {
  jumpToPlayer('Jump to player', 'C'),
  fitMap('Fit map', 'Home'),
  floorUp('Floor up', 'Page Up'),
  floorDown('Floor down', 'Page Down'),
  toggleAutoFloor('Toggle Auto floor', 'A'),
  focusFloorRail('Focus floor rail', 'F');

  const MapShortcut(this.label, this.defaultKey);

  /// The action's name in Settings, help and conflict messages.
  final String label;

  /// The stable key name used when no override is saved.
  final String defaultKey;
}

/// The saved app-local bindings, independent of Flutter's key events.
final class MapShortcuts {
  /// The original Map and floor-rail keys.
  const MapShortcuts.defaults() : _overrides = const {};
  MapShortcuts._(this._overrides);

  final Map<MapShortcut, String> _overrides;

  /// The unmodified keys offered by the Settings picker.
  static const choices = <String>[
    'A',
    'B',
    'C',
    'D',
    'E',
    'F',
    'G',
    'H',
    'I',
    'J',
    'K',
    'L',
    'M',
    'N',
    'O',
    'P',
    'Q',
    'R',
    'S',
    'T',
    'U',
    'V',
    'W',
    'X',
    'Y',
    'Z',
    '0',
    '1',
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
    'F1',
    'F2',
    'F3',
    'F4',
    'F5',
    'F6',
    'F7',
    'F8',
    'F9',
    'F10',
    'F11',
    'F12',
    'F13',
    'F14',
    'F15',
    'F16',
    'F17',
    'F18',
    'F19',
    'F20',
    'F21',
    'F22',
    'F23',
    'F24',
    'Home',
    'Page Up',
    'Page Down',
  ];

  static const _fixed = {
    '1': 'Map',
    '2': 'Scanner',
    '3': 'Market',
    '4': 'Quests',
    '5': 'Hideout',
    '6': 'Loadout',
    'I': 'Inspector',
    'N': 'Add a pin',
    'T': 'Raid clock',
  };

  static String? _fixedOwner(MapShortcut action, String key) =>
      key == 'Home' &&
          action != MapShortcut.jumpToPlayer &&
          action != MapShortcut.fitMap
      ? 'Floor list navigation'
      : _fixed[key];

  /// Returns the key used by [action].
  String operator [](MapShortcut action) =>
      _overrides[action] ?? action.defaultKey;

  /// Finds the current editable Map binding for [key].
  MapShortcut? ownerOf(String key) {
    for (final action in MapShortcut.values) {
      if (this[action] == key) return action;
    }
    return null;
  }

  /// Names the overlapping action if [key] cannot be assigned to [action].
  String? conflict(MapShortcut action, String key, {required String scanKey}) {
    if (key == scanKey) return 'Scan key';
    final other = ownerOf(key);
    return _fixedOwner(action, key) ?? (other == action ? null : other?.label);
  }

  /// Replaces [action]'s binding after admission has checked conflicts.
  MapShortcuts bind(MapShortcut action, String key) =>
      MapShortcuts._({..._overrides, action: key});

  /// Encodes the six key names without depending on enum ordinals.
  Map<String, String> toJson() => {
    for (final action in MapShortcut.values) action.name: this[action],
  };

  /// Restores usable overrides and resolves collisions without changing Scan.
  factory MapShortcuts.fromJson(Object? value, {required String scanKey}) {
    if (value is! Map<Object?, Object?>) return const MapShortcuts.defaults();
    final overrides = <MapShortcut, String>{};
    for (final action in MapShortcut.values) {
      final key = value[action.name];
      if (key is String &&
          key != action.defaultKey &&
          key != scanKey &&
          choices.contains(key) &&
          _fixedOwner(action, key) == null) {
        overrides[action] = key;
      }
    }
    // Removing a conflicting override can free its key and claim its default.
    // Each pass removes one override; defaults never conflict with each other.
    while (true) {
      MapShortcut? loser;
      final owners = <String, MapShortcut>{};
      for (final action in MapShortcut.values) {
        final key = overrides[action] ?? action.defaultKey;
        final prior = owners[key];
        if (prior != null) {
          loser = key == action.defaultKey ? prior : action;
          break;
        }
        owners[key] = action;
      }
      if (loser == null) break;
      overrides.remove(loser);
    }
    return MapShortcuts._(overrides);
  }
}
