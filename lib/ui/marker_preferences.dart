import 'package:material_ui/material_ui.dart';

import '../application/app_services.dart';
import '../application/map_controller.dart';
import '../application/settings_controller.dart';
import '../domain/map_marker_query.dart';
import '../domain/marker_categories.dart';
import '../domain/number_text.dart';
import '../domain/settings.dart';
import '../maps/map_marker_icons.dart';
import '../maps/prepared_map.dart';
import 'ember/blackgrid_tokens.dart';
import 'ember/ember_toggle_switch.dart';
import 'ember/ember_tokens.dart';
import 'ember/theme_access.dart';
import 'listenable_selector.dart';

/// What the Markers section reads from the current map's marker inventory.
///
/// It is derived in one pass over the inventory and kept until the content
/// changes, so panning and zooming never count the markers again.
class MarkerFacts {
  MarkerFacts._({
    required this.generation,
    required this.mapId,
    required this.markers,
    required this.keys,
    required this.counts,
    required this.traders,
    required this.hasQuestMarkers,
    required this.objectivesByTask,
    required List<(String, List<String>)> groups,
  }) : _groups = groups;

  /// The facts of the selected map in [maps].
  ///
  /// The same instance comes back until the content generation, the selected
  /// map or the marker inventory changes.
  factory MarkerFacts.of(MapController maps) {
    final cached = _cache[maps];
    final markers = maps.activeMarkers;
    if (cached != null &&
        cached.generation == maps.contentGeneration &&
        cached.mapId == maps.selectedMapId &&
        identical(cached.markers, markers)) {
      return cached;
    }
    final counts = <String, int>{};
    final traders = <String>{};
    final objectivesByTask = <String, Set<String>>{};
    for (final marker in markers) {
      counts[marker.filterKey] = (counts[marker.filterKey] ?? 0) + 1;
      final metadata = MapMarkerMetadata(
        name: marker.name,
        type: marker.filterKey,
        category: marker.category,
        details: marker.details,
        source: marker.source,
      );
      if (metadata.isQuest) traders.addAll(metadata.traders);
      if ((marker.filterKey, metadata.questTaskId, metadata.sourceId) case (
        'QuestItems' || 'QuestObjectives',
        final taskId?,
        final objectiveId?,
      )) {
        (objectivesByTask[taskId] ??= {}).add(objectiveId);
      }
    }
    final keys = markerPreferenceKeys(maps.applicableCategories);
    final groups = <(String, List<String>)>[];
    for (final (label, categories) in markerCategoryGroups) {
      final applicable = categories
          .where(keys.contains)
          .toList(growable: false);
      if (applicable.isNotEmpty) groups.add((label, applicable));
    }
    return _cache[maps] = MarkerFacts._(
      generation: maps.contentGeneration,
      mapId: maps.selectedMapId,
      markers: markers,
      keys: List.unmodifiable(keys),
      counts: Map.unmodifiable(counts),
      traders: List.unmodifiable(traders.toList()..sort()),
      hasQuestMarkers:
          (counts['QuestItems'] ?? 0) + (counts['QuestObjectives'] ?? 0) > 0,
      objectivesByTask: Map.unmodifiable({
        for (final entry in objectivesByTask.entries)
          entry.key: Set<String>.unmodifiable(entry.value),
      }),
      groups: groups,
    );
  }

  static final _cache = Expando<MarkerFacts>();

  /// The content generation these facts were derived for.
  final int generation;

  /// The selected map these facts were derived for.
  final String? mapId;

  /// The marker inventory these facts were derived from.
  final List<PreparedMarker> markers;

  /// The saveable categories of the map, Saved pins included, in list order.
  final List<String> keys;

  /// The number of markers of each category, without saved pins.
  final Map<String, int> counts;

  /// The traders of the map's quest markers, sorted.
  final List<String> traders;

  /// Whether the map has quest objective or quest item markers.
  final bool hasQuestMarkers;

  /// The distinct objective IDs of each task found in this map's inventory.
  final Map<String, Set<String>> objectivesByTask;

  final List<(String, List<String>)> _groups;

  int _count(String key, int pinCount) =>
      key == 'CustomPins' ? pinCount : counts[key] ?? 0;
}

/// Builds [builder] with the [MarkerFacts] of the map [maps] shows.
///
/// It builds again only when the content generation, the marker inventory or
/// the selected map changes, never for a pan or a zoom.
class MarkerFactsBuilder extends StatelessWidget {
  /// Creates a builder over the map `maps` shows.
  const MarkerFactsBuilder({
    super.key,
    required this.maps,
    required this.builder,
  });

  /// The controller whose current map the facts describe.
  final MapController maps;

  /// Builds the widget from the current map's facts.
  final Widget Function(MarkerFacts facts) builder;

  @override
  Widget build(BuildContext context) =>
      ListenableSelector<
        (int, List<PreparedMarker>, String?, bool, Object?, PreparedMap?)
      >(
        listenable: maps,
        select: () => (
          maps.contentGeneration,
          maps.activeMarkers,
          maps.selectedMapId,
          maps.inventoryLoading,
          maps.packLoadFailure,
          maps.preparedMap,
        ),
        builder: (context) => builder(MarkerFacts.of(maps)),
      );
}

/// Draws the unselected map badge of one category on a 24 px canvas.
///
/// The drawing is the one the map uses, so a list and the map agree. A
/// category whose icon failed draws the map's fallback badge.
class MarkerBadge extends StatelessWidget {
  /// Creates the badge of [filterKey], dimmed when [dimmed] is `true`.
  const MarkerBadge({
    super.key,
    required this.icons,
    required this.filterKey,
    this.dimmed = false,
  });

  /// The icons the map draws its badges from.
  final MapMarkerIcons icons;

  /// The category key of the badge.
  final String filterKey;

  /// Whether the badge is drawn at the dimmed-marker opacity.
  final bool dimmed;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(24),
    painter: _BadgePainter(icons: icons, filterKey: filterKey, dimmed: dimmed),
  );
}

class _BadgePainter extends CustomPainter {
  _BadgePainter({
    required this.icons,
    required this.filterKey,
    required this.dimmed,
  }) : super(repaint: icons);

  final MapMarkerIcons icons;
  final String filterKey;
  final bool dimmed;

  @override
  void paint(Canvas canvas, Size size) => paintMarkerBadge(
    canvas,
    size.center(Offset.zero),
    icons,
    filterKey: filterKey,
    selected: false,
    highlighted: false,
    dimmed: dimmed,
  );

  // The icons notify once, when loading ends, through `repaint`.
  @override
  bool shouldRepaint(_BadgePainter old) =>
      old.filterKey != filterKey || old.dimmed != dimmed || old.icons != icons;
}

/// The Markers section: filters, bulk switches and the marker rows.
///
/// The filters come first: a marker search, a quest name filter and one chip
/// per trader of the map plus All. Show all and Hide all set every row of the
/// map. Saving marker filters lives in Settings, not here.
class MarkerPreferences extends StatelessWidget {
  /// Creates the section for the map `services.maps` shows.
  const MarkerPreferences({
    super.key,
    required this.services,
    this.searchFocus,
  });

  /// The services whose map, settings and marker icons the section uses.
  final AppServices services;

  /// Optional focus target owned by the shell's Show filters action.
  final FocusNode? searchFocus;

  @override
  Widget build(BuildContext context) {
    final maps = services.maps;
    return ListenableSelector<(int, List<PreparedMarker>, String)>(
      listenable: maps,
      select: () =>
          (maps.contentGeneration, maps.activeMarkers, maps.questTrader),
      builder: (context) {
        final facts = MarkerFacts.of(maps);
        final active = maps.questTrader.trim();
        final allActive = active.isEmpty || active.toLowerCase() == 'all';
        // An active trader the map lacks stays as a selected chip, so a
        // filter is never active out of sight.
        final traders = [
          ...facts.traders,
          if (!allActive &&
              !facts.traders.any(
                (name) => name.toLowerCase() == active.toLowerCase(),
              ))
            active,
        ];
        final settings = services.settings;
        return ListenableBuilder(
          listenable: settings,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                key: const ValueKey('marker-section-search'),
                focusNode: searchFocus,
                initialValue: maps.search,
                decoration: const InputDecoration(
                  labelText: 'Find markers',
                  hintText: 'door, tunnel',
                ),
                onChanged: maps.setSearch,
              ),
              const SizedBox(height: EmberSpace.sm),
              TextFormField(
                key: const ValueKey('marker-quest-name'),
                initialValue: maps.questName,
                decoration: const InputDecoration(
                  labelText: 'Quest name contains',
                ),
                onChanged: (value) => maps.setQuestFilters(name: value),
              ),
              const SizedBox(height: EmberSpace.md),
              Text(
                'Quest trader',
                style: EmberType.label.copyWith(
                  color: context.ember.inkTertiary,
                ),
              ),
              const SizedBox(height: EmberSpace.xs),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _TraderChip(
                    chipKey: const ValueKey('trader-chip-all'),
                    label: 'All',
                    selected: allActive,
                    onSelected: () => maps.setQuestFilters(trader: ''),
                  ),
                  for (final name in traders)
                    _TraderChip(
                      chipKey: ValueKey('trader-chip-$name'),
                      label: name,
                      selected:
                          !allActive &&
                          name.toLowerCase() == active.toLowerCase(),
                      onSelected: () => maps.setQuestFilters(trader: name),
                    ),
                ],
              ),
              const SizedBox(height: EmberSpace.sm),
            ],
          ),
          builder: (context, filters) {
            final mapId = facts.mapId ?? settings.settings.selectedMap;
            final pinCount = settings.pins
                .where((pin) => pin.mapId == mapId)
                .length;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _MarkerGroupChips(
                  facts: facts,
                  settings: settings,
                  pinCount: pinCount,
                ),
                const SizedBox(height: EmberSpace.md),
                filters!,
                Wrap(
                  spacing: EmberSpace.xs,
                  children: [
                    for (final (label, value) in [
                      ('Show all', true),
                      ('Hide all', false),
                    ])
                      TextButton(
                        onPressed: settings.busy
                            ? null
                            : () => settings.save(
                                (current) =>
                                    _setCategories(current, facts.keys, value),
                              ),
                        child: Text(label),
                      ),
                  ],
                ),
                _MarkerRows(
                  services: services,
                  facts: facts,
                  pinCount: pinCount,
                ),
              ],
            );
          },
        );
      },
    );
  }
}

bool _categoryOn(AppSettings settings, String key) =>
    settings.markerFilters[key] ?? true;

AppSettings _setCategories(AppSettings settings, List<String> keys, bool on) =>
    settings.copyWith(
      markerFilters: {
        ...settings.markerFilters,
        for (final key in keys) key: on,
      },
    );

class _MarkerGroupChips extends StatelessWidget {
  const _MarkerGroupChips({
    required this.facts,
    required this.settings,
    required this.pinCount,
  });

  final MarkerFacts facts;
  final SettingsController settings;
  final int pinCount;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: EmberSpace.xs,
    children: [
      Text(
        'One click per group. Detail filters are below.',
        style: EmberType.label.copyWith(color: context.ember.inkSecondary),
      ),
      Wrap(
        key: const ValueKey('marker-group-chips'),
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final (label, keys) in facts._groups)
            _MarkerGroupChip(
              label: label,
              count: keys.fold(
                0,
                (count, key) => count + facts._count(key, pinCount),
              ),
              pressed: keys.every((key) => _categoryOn(settings.settings, key)),
              onPressed: settings.busy
                  ? null
                  : () => settings.save(
                      (current) => _setCategories(
                        current,
                        keys,
                        !keys.every((key) => _categoryOn(current, key)),
                      ),
                    ),
            ),
        ],
      ),
    ],
  );
}

class _MarkerGroupChip extends StatelessWidget {
  const _MarkerGroupChip({
    required this.label,
    required this.count,
    required this.pressed,
    required this.onPressed,
  });

  final String label;
  final int count;
  final bool pressed;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final ember = context.ember;
    final formatted = formatCount(count);
    return MergeSemantics(
      key: ValueKey('marker-chip-$label'),
      child: Semantics(
        label: '$label, $formatted',
        toggled: pressed,
        enabled: onPressed != null,
        child: OutlinedButton(
          onPressed: onPressed,
          style:
              OutlinedButton.styleFrom(
                textStyle: EmberType.control,
                foregroundColor: pressed
                    ? ember.accentText
                    : ember.inkSecondary,
                backgroundColor: pressed ? ember.accentSoft : ember.raised,
                minimumSize: const Size(0, EmberSize.segment),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                visualDensity: VisualDensity.standard,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: const StadiumBorder(),
              ).copyWith(
                side: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.focused)
                      ? BorderSide(color: ember.focus, width: 2)
                      : BorderSide(
                          color: pressed
                              ? ember.accentLine
                              : ember.hairlineStrong,
                        ),
                ),
              ),
          child: ExcludeSemantics(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                Text(label),
                Text(
                  formatted,
                  style: BlackgridType.label.copyWith(color: ember.inkTertiary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TraderChip extends StatelessWidget {
  const _TraderChip({
    required this.chipKey,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final Key chipKey;
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    key: chipKey,
    label: Text(label),
    selected: selected,
    visualDensity: VisualDensity.compact,
    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    onSelected: (_) => onSelected(),
  );
}

/// The marker categories of the current map as grouped 30 px rows.
///
/// Each row draws the category's map badge, its player-facing label, its
/// count on this map and a switch. Clicking anywhere on a row shows or hides
/// the category through `services.settings.setMarker`; a hidden row dims its
/// badge and label. Rows ignore clicks while settings are being saved.
class _MarkerRows extends StatelessWidget {
  const _MarkerRows({
    required this.services,
    required this.facts,
    required this.pinCount,
  });

  final AppServices services;
  final MarkerFacts facts;
  final int pinCount;

  @override
  Widget build(BuildContext context) {
    final settings = services.settings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (title, keys) in facts._groups) ...[
          _GroupHeading(title),
          for (final key in keys)
            _MarkerRow(
              key: ValueKey('marker-row-$key'),
              switchKey: ValueKey('marker-switch-$key'),
              filterKey: key,
              icons: services.markerIcons,
              count: facts._count(key, pinCount),
              shown: _categoryOn(settings.settings, key),
              onToggle: settings.busy
                  ? null
                  : () => settings.setMarker(
                      key,
                      !_categoryOn(settings.settings, key),
                    ),
            ),
          if (title == 'Quests' && facts.hasQuestMarkers)
            _ShowAllQuestsRow(
              on: settings.settings.showAllQuests,
              onToggle: settings.busy
                  ? null
                  : () => settings.setShowAllQuests(
                      !settings.settings.showAllQuests,
                    ),
            ),
        ],
      ],
    );
  }
}

/// The Show all quests switch, which sits last in the Quests group.
///
/// It reads as a row of the group, without a badge or count, and is announced
/// as a toggle with its label and state.
class _ShowAllQuestsRow extends StatelessWidget {
  const _ShowAllQuestsRow({required this.on, required this.onToggle});

  final bool on;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return Semantics(
      toggled: on,
      label: 'Show all quests',
      enabled: onToggle != null,
      onTap: onToggle,
      excludeSemantics: true,
      child: InkWell(
        key: const ValueKey('show-all-quests'),
        onTap: onToggle,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: EmberSize.row * scale),
          child: Row(
            children: [
              // Aligns the label with the labels of the rows above.
              const SizedBox(width: 34),
              Expanded(
                child: Text(
                  'Show all quests',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: EmberType.body.copyWith(color: context.ember.ink),
                ),
              ),
              const SizedBox(width: 10),
              EmberToggleSwitch(
                key: const ValueKey('show-all-quests-switch'),
                on: on,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupHeading extends StatelessWidget {
  const _GroupHeading(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    key: ValueKey('marker-group-$title'),
    padding: const EdgeInsets.only(top: EmberSpace.md, bottom: EmberSpace.xs),
    child: Text(
      title,
      style: EmberType.label.copyWith(color: context.ember.inkTertiary),
    ),
  );
}

class _MarkerRow extends StatelessWidget {
  const _MarkerRow({
    super.key,
    required this.switchKey,
    required this.filterKey,
    required this.icons,
    required this.count,
    required this.shown,
    required this.onToggle,
  });

  final Key switchKey;
  final String filterKey;
  final MapMarkerIcons icons;
  final int count;
  final bool shown;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final ember = context.ember;
    final label = markerCategoryLabel(filterKey);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return Semantics(
      toggled: shown,
      label: label,
      enabled: onToggle != null,
      onTap: onToggle,
      excludeSemantics: true,
      child: InkWell(
        onTap: onToggle,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: EmberSize.row * scale),
          child: Row(
            children: [
              MarkerBadge(icons: icons, filterKey: filterKey, dimmed: !shown),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: EmberType.body.copyWith(
                    color: shown ? ember.ink : ember.inkTertiary,
                  ),
                ),
              ),
              Text(
                formatCount(count),
                style: BlackgridType.label.copyWith(color: ember.inkTertiary),
              ),
              const SizedBox(width: 10),
              EmberToggleSwitch(key: switchKey, on: shown),
            ],
          ),
        ),
      ),
    );
  }
}
