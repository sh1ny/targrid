/// Number keys reserved for areas, including areas that cannot open yet.
///
/// Reserving future area keys keeps saved Map bindings from losing their keys
/// when those areas open.
enum AreaKey {
  map('Map', '1'),
  scanner('Scanner', '2'),
  market('Market', '3'),
  quests('Quests', '4'),
  hideout('Hideout', '5'),
  loadout('Loadout', '6');

  const AreaKey(this.label, this.key);

  /// The area name.
  final String label;

  /// The number key as shown to the player.
  final String key;

  /// Names the area reserving [key], if any.
  static String? ownerOf(String key) {
    for (final area in values) {
      if (area.key == key) return area.label;
    }
    return null;
  }
}
