import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../application/app_services.dart';
import '../domain/map_coordinates.dart';
import '../domain/settings.dart';
import '../maps/map_marker_icons.dart';
import '../maps/marker_presentation.dart';
import 'ember/ember_tokens.dart';
import 'ember/theme_access.dart';
import 'ember/view_states.dart';
import 'labels.dart';
import 'map_quests_section.dart';
import 'marker_preferences.dart';
import 'pin_editor.dart';

/// An existing working list in the Map inspector.
enum MapInspectorTab {
  /// Extracts matched by this raid's screenshot.
  raid('This raid'),

  /// Marker search and filters.
  markers('Markers'),

  /// Custom pins on the current map.
  pins('Pins'),

  /// Started quests.
  quests('Quests');

  const MapInspectorTab(this.label);

  /// The tab's player-facing name.
  final String label;
}

/// The current Map working list beneath its tabs.
class MapInspector extends StatelessWidget {
  /// Creates the inspector for the map `services.maps` shows.
  ///
  /// [clock] supplies the time the screenshot age is measured against; tests
  /// inject a controlled one.
  const MapInspector({
    super.key,
    required this.services,
    required this.tab,
    required this.onTab,
    this.clock,
    this.markerWithoutBubble,
    this.markerSearchFocus,
  });

  /// The services whose map, session and settings the sections use.
  final AppServices services;

  /// The working list selected for the session.
  final MapInspectorTab tab;

  /// Changes the current list in the shell.
  final ValueChanged<MapInspectorTab> onTab;

  /// The current time, or `null` for [DateTime.now].
  final DateTime Function()? clock;

  /// Read-only details of an onscreen marker with no room for its bubble.
  final MarkerPresentation? markerWithoutBubble;

  /// Focus for Find markers when the canvas opens this tab.
  final FocusNode? markerSearchFocus;

  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey('map-inspector'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: context.ember.hairline)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: constraints.maxWidth.clamp(280.0, double.infinity),
                child: SegmentedButton<MapInspectorTab>(
                  expandedInsets: EdgeInsets.zero,
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, EmberSize.segment),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.standard,
                    textStyle: EmberType.control,
                    selectedBackgroundColor: context.ember.segmentOn,
                  ),
                  segments: [
                    for (final section in MapInspectorTab.values)
                      ButtonSegment(
                        value: section,
                        label: Text(
                          section.label,
                          key: ValueKey('map-tab-${section.name}'),
                        ),
                      ),
                  ],
                  selected: {tab},
                  onSelectionChanged: (value) => onTab(value.single),
                ),
              ),
            ),
          ),
        ),
      ),
      Expanded(
        child: SingleChildScrollView(
          key: ValueKey(tab),
          padding: const EdgeInsets.all(14),
          child: switch (tab) {
            MapInspectorTab.raid => _RaidSection(
              services: services,
              clock: clock ?? DateTime.now,
            ),
            MapInspectorTab.markers => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (markerWithoutBubble case final marker?)
                  Padding(
                    key: const ValueKey('marker-inspector-summary'),
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(marker.title, style: EmberType.uiHeading),
                        Text(marker.categoryLabel, style: EmberType.label),
                        for (final fact in marker.facts)
                          if (fact != marker.title)
                            Text(fact, style: EmberType.body),
                      ],
                    ),
                  ),
                MarkerPreferences(
                  services: services,
                  searchFocus: markerSearchFocus,
                ),
              ],
            ),
            MapInspectorTab.pins => _PinsSection(services: services),
            MapInspectorTab.quests => _QuestsPanel(services: services),
          },
        ),
      ),
    ],
  );
}

/// The extracts the latest raid-panel screenshot matched, with its age.
///
/// A one-second timer refreshes the age, and runs only while the section is
/// mounted and a match time exists.
class _RaidSection extends StatefulWidget {
  const _RaidSection({required this.services, required this.clock});

  final AppServices services;
  final DateTime Function() clock;

  @override
  State<_RaidSection> createState() => _RaidSectionState();
}

class _RaidSectionState extends State<_RaidSection> {
  late final Listenable _sources = Listenable.merge([
    widget.services.maps,
    widget.services.mapSession,
  ]);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _sources.addListener(_changed);
  }

  @override
  void dispose() {
    _sources.removeListener(_changed);
    _timer?.cancel();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _syncTimer() {
    final needed = widget.services.mapSession.raidMatchedAt != null;
    if (needed && _timer == null) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!needed) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    // The timer follows the match time. It is started here, not from the
    // listener, so it always belongs to the zone that builds the frame.
    _syncTimer();
    final ember = context.ember;
    final maps = widget.services.maps;
    final matched = widget.services.mapSession.raidMatchedAt;
    final rows = maps.raidMatchedMarkers;
    var age = matched == null
        ? Duration.zero
        : widget.clock().toUtc().difference(matched.toUtc());
    if (age.isNegative) age = Duration.zero;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (matched != null && rows.isNotEmpty)
          Padding(
            key: const ValueKey('raid-age'),
            padding: const EdgeInsets.only(bottom: EmberSpace.xs),
            child: Text(
              'Screenshot ${_shortAge(age)} ago',
              style: EmberType.label.copyWith(color: ember.inkTertiary),
            ),
          ),
        if (rows.isEmpty)
          EmberEmptyState(
            key: const ValueKey('raid-empty'),
            panel: true,
            icon: Icons.outlined_flag,
            title: 'No matched extracts yet',
            instruction: matched == null
                ? 'Save a screenshot of the raid extract list to see matches here.'
                : 'Check marker filters or save a new raid screenshot.',
          )
        else
          for (final row in rows)
            _ListRow(
              rowKey: ValueKey('raid-row-${row.marker.id}'),
              filterKey: row.marker.filterKey,
              icons: widget.services.markerIcons,
              label: row.marker.name,
              onTap: () => maps.revealMarker(row.marker.id),
            ),
      ],
    );
  }
}

/// The pins of the current map, with Add pin and per-row removal.
class _PinsSection extends StatelessWidget {
  const _PinsSection({required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([services.settings, services.maps]),
    builder: (context, _) {
      final settings = services.settings;
      final map = services.maps.selectedMapId ?? settings.settings.selectedMap;
      final pins = settings.pins.where((p) => p.mapId == map).toList();
      final busy = settings.busy;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: const ValueKey('pins-add'),
              onPressed: busy
                  ? null
                  : () => showPinEditor(
                      context,
                      services,
                      coordinates: MapPinCoordinates(
                        mapId: map,
                        point: ArtworkPoint(.5, .5),
                        frame: map == 'thelab'
                            ? MapCoordinateFrame.labsNativeNormalized
                            : MapCoordinateFrame.legacyNormalized,
                      ),
                    ),
              icon: const Icon(Icons.add_location_alt_outlined, size: 18),
              label: const Text('Add pin'),
            ),
          ),
          const SizedBox(height: EmberSpace.sm),
          if (pins.isEmpty)
            const EmberEmptyState(
              panel: true,
              icon: Icons.push_pin_outlined,
              title: 'No saved pins for this map',
              instruction: 'Use Add pin to mark a place on this map.',
            )
          else
            for (final pin in pins)
              _ListRow(
                rowKey: ValueKey('pin-row-${pin.id}'),
                filterKey: 'CustomPins',
                icons: services.markerIcons,
                label: pin.label,
                onTap: busy
                    ? null
                    : () => showPinEditor(context, services, pin: pin),
                trailing: IconButton(
                  key: ValueKey('pin-remove-${pin.id}'),
                  tooltip: 'Remove pin ${pin.label}',
                  iconSize: 16,
                  visualDensity: VisualDensity.compact,
                  onPressed: busy ? null : () => _remove(context, pin),
                  icon: const Icon(Icons.delete_outline),
                ),
              ),
        ],
      );
    },
  );

  Future<void> _remove(BuildContext context, CustomPin pin) async {
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove pin record?'),
        content: Text('${pin.label} · ${mapLabel(pin.mapId)}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (remove == true) await services.settings.removePin(pin);
  }
}

/// The Quests section, fed with the task and objective IDs of the quest
/// markers of the current map.
class _QuestsPanel extends StatelessWidget {
  const _QuestsPanel({required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) {
    final maps = services.maps;
    return MarkerFactsBuilder(
      maps: maps,
      builder: (facts) => QuestsSection(
        controller: services.manualProgress,
        markerTaskIds: facts.questTaskIds,
        markerObjectiveIds: facts.questObjectiveIds,
      ),
    );
  }
}

/// A 30 px row of a map badge and a label, with an optional trailing action.
class _ListRow extends StatelessWidget {
  const _ListRow({
    required this.rowKey,
    required this.filterKey,
    required this.icons,
    required this.label,
    required this.onTap,
    this.trailing,
  });

  /// Keys the pressable part, which leaves the trailing action out.
  final Key rowKey;

  final String filterKey;
  final MapMarkerIcons icons;
  final String label;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: EmberSize.row * scale),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              key: rowKey,
              onTap: onTap,
              child: Row(
                children: [
                  MarkerBadge(icons: icons, filterKey: filterKey),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: EmberType.body.copyWith(color: context.ember.ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// A short age such as `0 s`, `42 s`, `5 min` or `3 h`.
String _shortAge(Duration age) {
  if (age.inMinutes < 1) return '${age.inSeconds} s';
  if (age.inHours < 1) return '${age.inMinutes} min';
  return '${age.inHours} h';
}
