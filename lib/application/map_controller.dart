import 'dart:async';
import 'dart:ui' show Size;

import 'package:flutter/foundation.dart';

import '../domain/map_coordinates.dart';
import '../domain/map_floors.dart';
import '../domain/map_geometry.dart';
import '../domain/map_marker_query.dart';
import '../domain/map_zone_style.dart';
import '../domain/quest_objective_ref.dart';
import '../domain/settings.dart';
import '../maps/live_map_normalizer.dart' show canonicalJson;
import '../maps/map_artwork_assets.dart';
import '../maps/native_map_scene.dart';
import '../maps/prepared_map.dart';
import '../maps/prepared_map_loader.dart';
import 'quest_checklist.dart' show QuestMarkerFilter;

/// Reads the quest objectives carried by the active inventory of a map.
///
/// Pack installation, live publication, reinitialization and load failure
/// notify listeners regardless of scene or viewport state.
abstract interface class QuestMapSource implements Listenable {
  /// Returns the objectives for [settingsMapId], independently of view filters.
  ///
  /// Only `questObjectives` markers with both a task ID and an objective ID
  /// count. Live markers take precedence; a map omitted from a live
  /// publication has no objectives. Returns `null` when the pack or map is
  /// unavailable and an empty iterable when its inventory has no objectives.
  Iterable<QuestObjectiveRef>? questObjectivesFor(String settingsMapId);
}

/// The first eligibility stage that leaves the active floors with no matches.
enum MapMarkerAvailability {
  matches,
  emptyFloor,
  categoriesOff,
  questFilters,
  search,
}

/// A selected target on the current map.
sealed class MapSelection {
  const MapSelection._();

  /// The map that owns the target.
  String get mapId;

  /// The target's identity within its map and kind.
  String get id;
}

/// A selected built-in marker.
final class MapMarkerSelection extends MapSelection {
  /// Identifies a marker by its map and marker IDs.
  const MapMarkerSelection(this.mapId, this.id) : super._();

  @override
  final String mapId;

  @override
  final String id;
}

/// A selected saved pin, with its current committed record.
final class MapPinSelection extends MapSelection {
  /// Identifies the selected [pin] on its map.
  const MapPinSelection(this.pin) : super._();

  /// The committed pin record.
  final CustomPin pin;

  @override
  String get mapId => pin.mapId;

  @override
  String get id => pin.id;
}

/// App-scope map state with explicit local-resource ownership and no DB writes.
///
/// The caller supplies authoritative settings only after its durable save
/// succeeds. Gesture transforms remain in memory per map, including tab/map
/// revisits. This controller neither tracks the game nor produces accepted
/// scans. Each scene demand invalidates older publication before awaiting.
///
/// Map revisits retain floor selection and Auto, but not player-floor evidence.
/// Reinitializing retains only the Auto choice.
class MapController extends ChangeNotifier implements QuestMapSource {
  MapController({
    required this.loader,
    required this.resources,
    this.unknownHeightVisibility = UnknownHeightVisibility.visible,
    bool Function(PreparedMapPack, PreparedMap?)? canDrawArtwork,
  }) : _canDrawArtwork = canDrawArtwork ?? canDrawBundledMap;
  final PreparedMapPackLoader loader;
  final NativeMapResourceOwner resources;
  final UnknownHeightVisibility unknownHeightVisibility;
  final bool Function(PreparedMapPack, PreparedMap?) _canDrawArtwork;
  PreparedMapPack? _pack;
  PreparedMap? _preparedMap;
  ({PreparedMap map, Completer<bool> result, VoidCallback onBound})?
  _artworkReplacement;
  NativeMapScene? _scene;
  // Only deliberate pan/zoom views are retained; absence means auto-fit.
  final Map<String, MapViewTransform> _views = {};
  final Map<String, MapFloorState> _floors = {};
  final Map<String, List<_MarkerScenePosition>> _markerPositions = {};
  final Map<String, List<PreparedMarker>> _activeMarkerInventories = {};
  ({MapMarkerAvailability reason, Set<String> offKeys})? _markerAvailability;
  List<_MarkerProjection>? _projectedMarkers;
  List<ProjectedMapMarker>? _visibleMarkerCache;
  // Invalidated by map, floor, viewport and transform changes only.
  List<ProjectedPlaceLabel>? _projectedLabels;
  double? _visibleMarkerMargin;
  Map<String, bool> _categoryVisibility = const {};
  List<CustomPin> _savedPins = const [];
  String? _selectedMapId;
  Size _viewport = Size.zero;
  MapViewTransform _transform = MapViewTransform();
  int _generation = 0;
  int _inventoryGeneration = 0;
  int _contentGeneration = 0;
  int _artworkGeneration = 0;
  String _search = '';
  List<String> _searchTerms = const [];
  String _questName = '';
  String _questTrader = '';
  QuestMarkerFilter? _questProgress;
  MapSelection? _selection;
  Set<String> _raidHighlights = const {};
  GamePoint? _playerPosition;
  double? _forwardX;
  double? _forwardZ;
  bool _disposed = false;
  bool _loading = false;
  bool _inventoryLoading = false;
  String? _error;
  Object? _packLoadFailure;

  List<PreparedMap> get maps => _pack?.maps ?? const [];

  /// The already-loaded prepared pack, or `null` before inventory loading.
  PreparedMapPack? get pack => _pack;

  /// Whether the prepared marker inventory is still loading.
  bool get inventoryLoading => _inventoryLoading;

  /// Signals a marker geometry rebind, not artwork availability or lease state.
  int get artworkGeneration => _artworkGeneration;

  /// The most recent prepared-pack load failure, cleared by a successful load.
  Object? get packLoadFailure => _packLoadFailure;

  /// The selected map's active marker inventory, including published metadata.
  List<PreparedMarker> get activeMarkers =>
      _activeMarkerInventories[_selectedMapId] ??
      _preparedMap?.markers ??
      const [];

  @override
  Iterable<QuestObjectiveRef>? questObjectivesFor(String settingsMapId) {
    final markers =
        _activeMarkerInventories[settingsMapId] ??
        _pack?.byId[settingsMapId]?.markers;
    return markers == null ? null : _questObjectives(markers);
  }

  static Iterable<QuestObjectiveRef> _questObjectives(
    List<PreparedMarker> markers,
  ) sync* {
    for (final marker in markers) {
      if (marker.category != 'questObjectives') continue;
      if (_markerMetadata(marker) case MapMarkerMetadata(
        questTaskId: final taskId?,
        sourceId: final objectiveId?,
      )) {
        yield QuestObjectiveRef(taskId, objectiveId);
      }
    }
  }

  String? get selectedMapId => _selectedMapId;

  /// The current target, independent of the viewport and detail placement.
  ///
  /// Settings and map changes clear ineligible targets before notifying
  /// listeners. A reader does not have to recheck the selection's lifetime.
  MapSelection? get selection => _selection;

  String? get _selectedMarkerId => switch (_selection) {
    MapMarkerSelection(:final id) => id,
    _ => null,
  };

  /// The currently selected saved pin, if any.
  CustomPin? get selectedPin => switch (_selection) {
    MapPinSelection(:final pin) => pin,
    _ => null,
  };

  /// The saved pins belonging to the selected map, regardless of filter.
  Iterable<CustomPin> get savedPinsOnMap {
    final mapId = _selectedMapId;
    return mapId == null
        ? const []
        : _savedPins.where((pin) => pin.mapId == mapId);
  }

  /// Whether the committed Saved pins category is shown.
  bool get showSavedPins => _categoryVisibility['CustomPins'] != false;

  bool get _canvasAvailable => _preparedMap != null && !unavailable;

  /// Changes only when selected map or prepared content authority changes.
  int get contentGeneration => _contentGeneration;
  String get search => _search;
  String get questName => _questName;
  String get questTrader => _questTrader;
  GamePoint? get playerPosition => _playerPosition;

  /// Floor choices and player-floor evidence for the currently bound map.
  MapFloorState? get floorState {
    final map = _preparedMap;
    return map == null ? null : _floors[map.id];
  }

  bool get automaticFloorSupported =>
      floorSelection?.policy.supportsAutomaticHeight ?? false;
  bool get automaticFloorFollowing => floorState?.autoFollowing ?? false;
  Set<String> get applicableCategories => {
    ...?(_preparedMap == null
        ? null
        : _activeMarkerInventories[_preparedMap!.id]
                  ?.map((marker) => marker.filterKey)
                  .toSet() ??
              _preparedMap!.categories),
    'CustomPins',
  };
  PreparedMap? get preparedMap => _preparedMap;
  NativeMapScene? get scene => _scene;
  MapFloorSelection? get floorSelection => floorState?.selection;
  MapViewTransform get transform => _transform;
  Size get viewportSize => _viewport;
  Map<String, bool> get categoryVisibility => _categoryVisibility;
  bool get loading => _loading;
  String? get error => _error;
  bool get unavailable {
    final pack = _pack;
    return pack != null &&
        _selectedMapId != null &&
        !_canDrawArtwork(pack, _preparedMap);
  }

  /// Opens the local inventory with the caller's already-persisted selection.
  Future<void> initialize({
    required String selectedMapId,
    Map<String, bool> categoryVisibility = const {},
  }) async {
    if (_disposed) return;
    final inventoryGeneration = ++_inventoryGeneration;
    ++_contentGeneration;
    _markerPositions.clear();
    _activeMarkerInventories.clear();
    _floors.updateAll((_, state) => state.resetFor(state.selection.policy));
    _views.clear();
    _clearEvidence();
    ++_generation;
    _selectedMapId = selectedMapId;
    _categoryVisibility = Map.unmodifiable(categoryVisibility);
    _invalidateMarkers();
    _invalidateLabels();
    _clearScene();
    _completeArtwork(false);
    _preparedMap = null;
    _loading = true;
    _inventoryLoading = true;
    _error = null;
    notifyListeners();
    try {
      late final PreparedMapPack pack;
      try {
        pack = await loader.load();
      } catch (error) {
        if (!_disposed && inventoryGeneration == _inventoryGeneration) {
          _packLoadFailure = error;
        }
        rethrow;
      }
      if (_disposed || inventoryGeneration != _inventoryGeneration) return;
      _packLoadFailure = null;
      _pack = pack;
      _inventoryLoading = false;
      _bindSelectedMap();
      // The scene request also publishes the pack when no scene is needed.
      await _requestScene();
    } catch (error) {
      if (_disposed || inventoryGeneration != _inventoryGeneration) return;
      _loading = false;
      _inventoryLoading = false;
      _error = 'Map list could not be opened: $error';
      notifyListeners();
    }
  }

  /// Applies the caller's effective selection authority: a durable manual
  /// identity or the Map session's detected saved-log identity.
  ///
  /// Unsupported/unbundled identities remain authoritative but expose an
  /// unavailable state. A prior map's scene is cleared before any await.
  Future<void> selectPersistedMap(String id) async {
    if (_disposed || id == _selectedMapId) return;
    ++_generation;
    ++_contentGeneration;
    _clearEvidence();
    _selectedMapId = id;
    _invalidateMarkers();
    _invalidateLabels();
    _clearScene();
    _preparedMap = null;
    if (_artworkReplacement case (map: final ready, result: _, onBound: _)) {
      _publishArtworkRecord(ready);
      _completeArtwork(true);
    }
    if (_pack == null) {
      notifyListeners();
      return;
    }
    _error = null;
    _bindSelectedMap();
    await _requestScene();
  }

  /// Binds an artwork offer already admitted by the artwork owner.
  ///
  /// Runs [onBound] only with record or scene publication, before notifying
  /// listeners. The result follows the winning scene demand through viewport
  /// changes. A failed or retired handoff does not replace the old map.
  Future<bool> replaceArtwork(
    PreparedMap replacement,
    VoidCallback onBound,
  ) async {
    final old = _pack?.byId[replacement.id];
    if (_disposed || old == null) return false;
    if (replacement.id != _selectedMapId) {
      final changed = !identical(old, replacement);
      if (changed) _publishArtworkRecord(replacement);
      onBound();
      if (changed) notifyListeners();
      return true;
    }
    final hadOffer = _artworkReplacement != null;
    _completeArtwork(false);
    if (identical(old, replacement)) {
      onBound();
      if (hadOffer) await _requestScene();
      return true;
    }
    final result = Completer<bool>();
    _artworkReplacement = (map: replacement, result: result, onBound: onBound);
    unawaited(_requestScene());
    return result.future;
  }

  void _completeArtwork(bool bound) {
    final pending = _artworkReplacement;
    _artworkReplacement = null;
    if (pending == null) return;
    if (bound) pending.onBound();
    pending.result.complete(bound);
  }

  void _publishArtworkRecord(PreparedMap map) {
    final previous = _pack!;
    if (identical(
      _activeMarkerInventories[map.id],
      previous.byId[map.id]?.markers,
    )) {
      _activeMarkerInventories.remove(map.id);
    }
    final old = previous.byId[map.id];
    if (map.id != _selectedMapId && old != null) {
      final saved = _floors[map.id];
      if (_sameFrame(old, map)) {
        if (saved != null) {
          _floors[map.id] = saved.rebind(map.floorPolicy, null);
        }
      } else {
        _views.remove(map.id);
        if (saved != null) _floors[map.id] = saved.resetFor(map.floorPolicy);
      }
    }
    _markerPositions.remove(map.id);
    _pack = PreparedMapPack(
      version: previous.version,
      assetRoot: previous.assetRoot,
      downloadedArtwork: previous.downloadedArtwork,
      maps: previous.maps.map((entry) => entry.id == map.id ? map : entry),
    );
    ++_artworkGeneration;
  }

  void _finishArtwork(
    PreparedMap map,
    MapFloorState state,
    MapViewTransform transform, {
    required bool compatible,
  }) {
    _publishArtworkRecord(map);
    _preparedMap = map;
    _floors[map.id] = state;
    _transform = transform;
    if (!compatible) _views.remove(map.id);
    _bindMarkers(map);
    _clearMarkerIfIneligible();
    ++_contentGeneration;
    _invalidateMarkers();
    _invalidateLabels();
    _completeArtwork(true);
  }

  bool _sameFrame(PreparedMap a, PreparedMap b) {
    final ac = a.displayFrame.crop;
    final bc = b.displayFrame.crop;
    return ac.left == bc.left &&
        ac.top == bc.top &&
        ac.width == bc.width &&
        ac.height == bc.height &&
        a.displayFrame.originalArtwork.width ==
            b.displayFrame.originalArtwork.width &&
        a.displayFrame.originalArtwork.height ==
            b.displayFrame.originalArtwork.height &&
        canonicalJson(a.liveMapCalibration['geometry']) ==
            canonicalJson(b.liveMapCalibration['geometry']);
  }

  /// Applies the current map's latest position before its first scene demand.
  void _bindSelectedMap() {
    _markerAvailability = null;
    _invalidateMarkers();
    _invalidateLabels();
    final map = _pack?.byId[_selectedMapId];
    _preparedMap = map;
    if (map == null) {
      _loading = false;
      return;
    }
    final saved = _floors[map.id];
    final policy = map.floorPolicy;
    final state = saved == null
        ? MapFloorState.initial(policy)
        : identical(saved.selection.policy, policy)
        ? saved
        : saved.resetFor(policy);
    _floors[map.id] = state.withPlayerPosition(_playerPosition);
    final savedView = _views[map.id];
    _transform =
        savedView ??
        (_hasViewport
            ? MapViewTransform.fit(
                scene: map.displayFrame.sceneExtent,
                viewport: MapExtent(_viewport.width, _viewport.height),
                padding: _fitPadding,
              )
            : MapViewTransform());
    _bindMarkers(map);
  }

  void _bindMarkers(PreparedMap map) {
    _markerAvailability = null;
    final markers = _activeMarkerInventories.putIfAbsent(
      map.id,
      () => map.markers,
    );
    _markerPositions.putIfAbsent(
      map.id,
      () => List.unmodifiable(
        markers.map(
          (marker) => _MarkerScenePosition(
            marker,
            map.gameToScene(marker.position),
            List.unmodifiable(marker.outline.map(map.gameToScene)),
            map.floorPolicy.floorIdForMarker(
              marker.position,
              floorId: marker.floorId,
            ),
          ),
        ),
      ),
    );
  }

  /// Applies committed category and pin settings without touching scene art.
  ///
  /// When supplied, [savedPins] is Settings' immutable pin snapshot.
  void setCategoryVisibility(
    Map<String, bool> values, {
    List<CustomPin>? savedPins,
  }) {
    if (_disposed) return;
    final filtersChanged = !mapEquals(_categoryVisibility, values);
    final pinsChanged = savedPins != null && !identical(_savedPins, savedPins);
    if (!filtersChanged && !pinsChanged) return;
    final pinsWereShown = showSavedPins;
    if (filtersChanged) {
      _categoryVisibility = Map.unmodifiable(values);
      _markerAvailability = null;
      _clearMarkerIfIneligible();
      _invalidateMarkers();
    }
    if (pinsChanged) _savedPins = savedPins;
    if (pinsChanged || pinsWereShown != showSavedPins) _reconcileSelectedPin();
    notifyListeners();
  }

  void setSearch(String value) {
    if (_disposed || value == _search) return;
    _search = value;
    _searchTerms = mapSearchTerms(value);
    _markerAvailability = null;
    _invalidateMarkers();
    notifyListeners();
  }

  void setQuestFilters({String? name, String? trader}) {
    if (_disposed) return;
    final nextName = name ?? _questName;
    final nextTrader = trader ?? _questTrader;
    if (nextName == _questName && nextTrader == _questTrader) return;
    _questName = nextName;
    _questTrader = nextTrader;
    _clearMarkerIfIneligible();
    _markerAvailability = null;
    _invalidateMarkers();
    notifyListeners();
  }

  /// Hides quest markers of tasks that are not started and of done objectives.
  ///
  /// `null` keeps every quest marker eligible.
  void setQuestProgressFilter(QuestMarkerFilter? filter) {
    if (_disposed || filter == _questProgress) return;
    _questProgress = filter;
    _markerAvailability = null;
    _clearMarkerIfIneligible();
    _invalidateMarkers();
    notifyListeners();
  }

  /// Replaces the marker inventory of every prepared map, keeping artwork,
  /// views, floors, filters and pins.
  ///
  /// [markers] maps prepared map ids to their markers; a map it omits has no
  /// markers. `null` restores the bundled markers. When [changed] is true the
  /// marker selection is cleared and the content generation advances.
  void publishMarkers(
    Map<String, List<PreparedMarker>>? markers, {
    required bool changed,
  }) {
    final pack = _pack;
    if (_disposed || pack == null) return;
    _activeMarkerInventories.clear();
    if (markers != null) {
      for (final map in pack.maps) {
        _activeMarkerInventories[map.id] = markers[map.id] ?? const [];
      }
    }
    _markerPositions.clear();
    if (changed) {
      if (_selection is MapMarkerSelection) _changeSelection(null);
      ++_contentGeneration;
    }
    if (_preparedMap case final map?) _bindMarkers(map);
    _invalidateMarkers();
    notifyListeners();
  }

  MapMarkerMetadata metadataFor(PreparedMarker marker) {
    for (final position
        in _markerPositions[_selectedMapId] ?? const <_MarkerScenePosition>[]) {
      if (identical(position.marker, marker)) return position.metadata;
    }
    throw ArgumentError('Marker is not in the current prepared map.');
  }

  /// Selects an eligible marker without moving the view, or clears on `null`.
  ///
  /// Returns whether the request was admitted. A stale non-null ID does not
  /// disturb the current selection.
  bool setSelectedMarker(String? id) {
    if (id == null) return clearSelection();
    if (_disposed || !_isMarkerEligible(id)) return false;
    _selectEligibleMarker(id);
    return true;
  }

  void _selectEligibleMarker(String id) {
    if (_selectedMarkerId == id) return;
    _changeSelection(MapMarkerSelection(_selectedMapId!, id));
    notifyListeners();
  }

  /// Selects a saved pin that still belongs to the shown map and category.
  bool selectPin(String id) {
    final pin = _eligiblePin(id);
    if (pin == null) return false;
    _selectEligiblePin(pin);
    return true;
  }

  void _selectEligiblePin(CustomPin pin) {
    if (identical(selectedPin, pin)) return;
    _changeSelection(MapPinSelection(pin));
    notifyListeners();
  }

  /// Selects the closest pin hit, then falls back to the marker hit rules.
  ///
  /// Empty canvas space clears the selection. Search dimming does not
  /// disqualify a target.
  void selectAt(ViewportPoint point, {String? hoveredMarkerId}) {
    if (_disposed || !_canvasAvailable) return;
    const radius = 22.0;
    CustomPin? nearest;
    if (showSavedPins) {
      var distance = radius * radius;
      for (final pin in savedPinsOnMap) {
        final anchor = projectPin(pin);
        if (anchor == null) continue;
        final dx = anchor.x - point.x, dy = anchor.y - point.y;
        final next = dx * dx + dy * dy;
        if (next <= distance) {
          distance = next;
          nearest = pin;
        }
      }
    }
    if (nearest != null) {
      _selectEligiblePin(nearest);
      return;
    }
    final marker = hitTestMarker(
      point,
      radius: radius,
      hoveredMarkerId: hoveredMarkerId,
    );
    if (marker == null) {
      clearSelection();
    } else {
      _selectEligibleMarker(marker.marker.id);
    }
  }

  /// Admits a browser choice only while its captured content is current.
  bool selectBrowserTarget(MapSelection target, int generation) {
    if (_disposed ||
        !_canvasAvailable ||
        target.mapId != _selectedMapId ||
        generation != _contentGeneration) {
      return false;
    }
    switch (target) {
      case MapMarkerSelection(:final id):
        if (!visibleMarkers().any((marker) => marker.marker.id == id)) {
          return false;
        }
        _selectEligibleMarker(id);
        return true;
      case MapPinSelection(:final id):
        return selectPin(id);
    }
  }

  /// Dismisses the selection layer if it owns Escape on the canvas.
  bool dismissCanvasSelection() {
    final ownsEscape = switch (_selection) {
      MapMarkerSelection() => selectedMarkerProjection != null,
      MapPinSelection() => _canvasAvailable,
      null => false,
    };
    return ownsEscape && clearSelection();
  }

  /// Clears the selected marker or pin and returns whether there was one.
  bool clearSelection() {
    if (_disposed || _selection == null) return false;
    _changeSelection(null);
    notifyListeners();
    return true;
  }

  void _changeSelection(MapSelection? next) {
    final oldMarker = _selectedMarkerId;
    _selection = next;
    if (oldMarker != _selectedMarkerId) _invalidateMarkers();
  }

  CustomPin? _eligiblePin(String id) {
    if (_disposed || !_canvasAvailable || !showSavedPins) return null;
    for (final pin in savedPinsOnMap) {
      if (pin.id == id) return pin;
    }
    return null;
  }

  void _reconcileSelectedPin() {
    final pin = selectedPin;
    if (pin == null) return;
    final current = _eligiblePin(pin.id);
    if (current == null) {
      _changeSelection(null);
    } else if (!identical(pin, current)) {
      _changeSelection(MapPinSelection(current));
    }
  }

  /// The raid-matched markers on the selected map, in pack order.
  ///
  /// A marker is listed when the raid highlights name it and it passes the
  /// shared category, floor and quest eligibility on the selected map. Panning,
  /// zooming and the viewport edge never remove one, so a list built from this
  /// changes only with those inputs, not with the view. Positions are the
  /// current viewport projection and may lie outside the viewport.
  List<ProjectedMapMarker> get raidMatchedMarkers {
    final map = _preparedMap;
    final floors = floorSelection;
    if (_disposed || _raidHighlights.isEmpty || map == null || floors == null) {
      return const [];
    }
    return List.unmodifiable([
      for (final projection in _projectedMarkers ??= _projectMarkers(
        map,
        floors,
      ))
        if (projection.marker.raidHighlighted) projection.marker,
    ]);
  }

  /// Selects the eligible marker [id] and brings it into view.
  ///
  /// Only when its anchor lies outside the viewport does the view pan, at the
  /// same zoom, to centre it. An id that is not eligible is ignored, so a stale
  /// request does nothing. Selection by [setSelectedMarker] never moves the view.
  ///
  /// To act on a captured Raid row, use [revealRaidMatchedMarker] instead.
  void revealMarker(String id) {
    if (_disposed || !_isMarkerEligible(id)) return;
    _revealEligibleMarker(id);
  }

  /// Reveals an extract from [generation] if it is still matched and eligible.
  ///
  /// Returns whether the request was admitted. Selection and view stay
  /// unchanged when the row no longer belongs to the current raid results.
  bool revealRaidMatchedMarker(String id, int generation) {
    if (_disposed ||
        generation != _contentGeneration ||
        !_raidHighlights.contains(id) ||
        !_isMarkerEligible(id)) {
      return false;
    }
    _revealEligibleMarker(id);
    return true;
  }

  void _revealEligibleMarker(String id) {
    _selectEligibleMarker(id);
    final anchor = selectedMarkerProjection?.viewportPoint;
    if (anchor == null || !_hasViewport) return;
    final inView =
        anchor.x >= 0 &&
        anchor.x <= _viewport.width &&
        anchor.y >= 0 &&
        anchor.y <= _viewport.height;
    if (!inView) {
      panBy(_viewport.width / 2 - anchor.x, _viewport.height / 2 - anchor.y);
    }
  }

  bool _isMarkerEligible(String id) {
    final floors = floorSelection;
    if (floors == null) return false;
    for (final position
        in _markerPositions[_selectedMapId] ?? const <_MarkerScenePosition>[]) {
      if (position.marker.id == id && _markerEligible(position, floors)) {
        return true;
      }
    }
    return false;
  }

  void _clearMarkerIfIneligible() {
    final id = _selectedMarkerId;
    if (id != null && !_isMarkerEligible(id)) _changeSelection(null);
  }

  void setRaidHighlights(Set<String> ids) {
    if (_disposed || setEquals(ids, _raidHighlights)) return;
    _raidHighlights = Set.unmodifiable(ids);
    _invalidateMarkers();
    notifyListeners();
  }

  void _clearEvidence() {
    _playerPosition = null;
    final state = floorState;
    if (state != null && state.playerFloor != null) {
      _floors[state.selection.policy.mapId] = state.withPlayerPosition(null);
    }
    _forwardX = null;
    _forwardZ = null;
    _raidHighlights = const {};
    _changeSelection(null);
  }

  /// Heading is a game-world X/Z vector, projected by the map's geometry.
  void setPlayerSample(
    GamePoint? position, {
    double? forwardX,
    double? forwardZ,
  }) {
    if (_disposed) return;
    if ((forwardX == null) != (forwardZ == null)) {
      throw ArgumentError('A heading requires both X and Z components.');
    }
    if (forwardX != null) {
      requireFinite(forwardX, 'forwardX');
      requireFinite(forwardZ!, 'forwardZ');
      if (forwardX == 0 && forwardZ == 0) {
        throw ArgumentError('A heading must be nonzero.');
      }
    }
    final positionChanged =
        _playerPosition?.x != position?.x ||
        _playerPosition?.z != position?.z ||
        _playerPosition?.height != position?.height;
    if (!positionChanged && _forwardX == forwardX && _forwardZ == forwardZ) {
      return;
    }
    _playerPosition = position;
    _forwardX = forwardX;
    _forwardZ = forwardZ;
    if (positionChanged) {
      final state = floorState;
      if (state != null) {
        _setFloorState(state, state.withPlayerPosition(position));
      }
    }
    notifyListeners();
  }

  ViewportPoint? _trySceneToViewport(ScenePoint point) {
    final x = point.x * _transform.scale + _transform.translationX;
    final y = point.y * _transform.scale + _transform.translationY;
    if (!x.isFinite || !y.isFinite) return null;
    return ViewportPoint(x, y);
  }

  ViewportPoint? get playerViewportPoint {
    final map = _preparedMap;
    final player = _playerPosition;
    if (map == null || player == null) return null;
    return _trySceneToViewport(map.gameToScene(player));
  }

  /// A projected direction, not an arbitrary glyph-angle convention.
  ScenePoint? get playerSceneDirection {
    final map = _preparedMap;
    final x = _forwardX;
    final z = _forwardZ;
    if (map == null || x == null || z == null) return null;
    final origin = map.gameToScene(GamePoint(0, 0));
    final forward = map.gameToScene(GamePoint(x, z));
    return ScenePoint(forward.x - origin.x, forward.y - origin.y);
  }

  void centerOnPlayer() {
    final point = playerViewportPoint;
    if (_disposed || point == null || !_hasViewport) return;
    panBy(_viewport.width / 2 - point.x, _viewport.height / 2 - point.y);
  }

  void setAutomaticFloorFollowing(bool value) {
    final state = floorState;
    if (_disposed ||
        state == null ||
        !state.selection.policy.supportsAutomaticHeight) {
      return;
    }
    _setFloorState(state, state.withAuto(value));
    notifyListeners();
  }

  /// Updates viewport demand, refitting auto-fit maps and preserving manual views.
  void updateViewport(Size size) {
    if (_disposed || size == _viewport) return;
    if (!size.width.isFinite ||
        !size.height.isFinite ||
        size.width < 0 ||
        size.height < 0) {
      throw ArgumentError.value(
        size,
        'size',
        'Viewport must have finite nonnegative dimensions.',
      );
    }
    _viewport = size;
    _invalidateMarkers();
    _invalidateLabels();
    final map = _preparedMap;
    if (map != null && _hasViewport && !_views.containsKey(map.id)) {
      _transform = MapViewTransform.fit(
        scene: map.displayFrame.sceneExtent,
        viewport: MapExtent(size.width, size.height),
        padding: _fitPadding,
      );
    }
    unawaited(_requestScene());
  }

  void panBy(double dx, double dy) {
    if (_disposed || _preparedMap == null) return;
    _setTransform(_transform.panBy(dx, dy));
  }

  /// Zooms around a fixed viewport-space cursor without coordinate clamping.
  void zoomAt(ViewportPoint cursor, double factor) {
    if (_disposed || _preparedMap == null) return;
    _setTransform(_transform.zoomAt(cursor, factor));
  }

  /// Fits the current viewport and returns this map to automatic fitting.
  void fit() {
    final map = _preparedMap;
    if (_disposed || map == null || !_hasViewport) return;
    _views.remove(map.id);
    _setTransform(
      MapViewTransform.fit(
        scene: map.displayFrame.sceneExtent,
        viewport: MapExtent(_viewport.width, _viewport.height),
        padding: _fitPadding,
      ),
      retainView: false,
    );
  }

  void _setTransform(MapViewTransform value, {bool retainView = true}) {
    _transform = value;
    _invalidateMarkers();
    _invalidateLabels();
    if (retainView) _views[_preparedMap!.id] = value;
    unawaited(_requestScene());
  }

  void toggleFloor(String floorId) {
    final state = floorState;
    if (_disposed || state == null) return;
    _setFloorState(state, state.toggle(floorId));
    notifyListeners();
  }

  /// Selects one destination, keeping the base drawn on additive maps.
  ///
  /// Like a manual toggle, this stops Auto on the selected map only.
  void showOnlyFloor(String floorId) {
    final state = floorState;
    if (_disposed || state == null) return;
    _setFloorState(state, state.showOnly(floorId));
    notifyListeners();
  }

  /// Publishes floor state under the same bound policy.
  ///
  /// Installs the selection before rechecking popup eligibility or invalidating
  /// scene art, marker hits and labels. Evidence or Auto changes alone leave
  /// those consumers in place.
  void _setFloorState(MapFloorState previous, MapFloorState next) {
    if (identical(previous, next)) return;
    _floors[next.selection.policy.mapId] = next;
    if (identical(previous.selection, next.selection)) return;
    ++_generation;
    _markerAvailability = null;
    _clearMarkerIfIneligible();
    _invalidateMarkers();
    _invalidateLabels();
    // A hidden floor must disappear immediately from art and marker hits.
    _clearScene();
    unawaited(_requestScene());
  }

  bool get _hasViewport => _viewport.width > 0 && _viewport.height > 0;
  double get _fitPadding => _viewport.shortestSide > 64 ? 24 : 0;

  Future<void> _requestScene() async {
    if (_disposed) return;
    final replacement = _artworkReplacement?.map;
    final current = _preparedMap;
    final map = replacement ?? current;
    final state = floorState;
    final compatible =
        replacement == null ||
        (current != null && _sameFrame(current, replacement));
    final nextState = replacement == null
        ? state
        : state == null
        ? MapFloorState.initial(replacement.floorPolicy)
              .withPlayerPosition(_playerPosition)
        : compatible
        ? state.rebind(replacement.floorPolicy, _playerPosition)
        : state
              .resetFor(replacement.floorPolicy)
              .withPlayerPosition(_playerPosition);
    final floors = nextState?.selection;
    final viewport = _viewport;
    final transform = compatible || !_hasViewport || map == null
        ? _transform
        : MapViewTransform.fit(
            scene: map.displayFrame.sceneExtent,
            viewport: MapExtent(viewport.width, viewport.height),
            padding: _fitPadding,
          );
    if (map == null ||
        (replacement == null && !_canDrawArtwork(_pack!, map)) ||
        floors == null ||
        !_hasViewport) {
      if (replacement != null && nextState != null) {
        _clearScene();
        _finishArtwork(
          replacement,
          nextState,
          transform,
          compatible: compatible,
        );
      }
      ++_generation;
      _loading = _inventoryLoading;
      notifyListeners();
      return;
    }
    if (replacement == null &&
        _scene?.matchesDemand(floors, transform, viewport) == true) {
      ++_generation;
      _loading = false;
      _error = null;
      notifyListeners();
      return;
    }
    final generation = ++_generation;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final scene = await resources.loadScene(
        map,
        floors,
        transform,
        viewport,
        isCurrent: () => !_disposed && generation == _generation,
      );
      if (_disposed || generation != _generation) {
        scene?.dispose();
        return;
      }
      if (scene == null) return;
      final previous = _scene;
      _scene = scene;
      if (replacement != null) {
        _finishArtwork(
          replacement,
          nextState!,
          transform,
          compatible: compatible,
        );
      }
      previous?.dispose();
      _loading = false;
      notifyListeners();
    } catch (error) {
      if (_disposed || generation != _generation) return;
      if (replacement != null) {
        _completeArtwork(false);
        if (current != null) {
          await _requestScene();
          return;
        }
      }
      _loading = false;
      _error = 'Map picture could not be loaded: $error';
      // Previous-good viewport resources are retained only under the same
      // map/floor identity. Map/floor switches cleared them synchronously.
      notifyListeners();
    }
  }

  /// Returns the shared drawable, focusable and hittable marker inventory.
  ///
  /// Categories default to visible unless explicitly disabled. Marker height
  /// stays nullable and the same floor predicate governs all access paths.
  /// Positions and outlines use viewport units so glyph/hit sizes stay fixed.
  List<ProjectedMapMarker> visibleMarkers({double margin = 24}) {
    requireFinite(margin, 'margin');
    if (margin < 0) throw ArgumentError.value(margin, 'margin');
    final map = _preparedMap;
    final floors = floorSelection;
    if (_disposed || map == null || floors == null || !_hasViewport) {
      return const [];
    }
    if (_visibleMarkerCache != null && _visibleMarkerMargin == margin) {
      return _visibleMarkerCache!;
    }
    final projections = _projectedMarkers ??= _projectMarkers(map, floors);
    _visibleMarkerMargin = margin;
    return _visibleMarkerCache = List.unmodifiable([
      for (final projection in projections)
        if (projection.right >= -margin &&
            projection.left <= _viewport.width + margin &&
            projection.bottom >= -margin &&
            projection.top <= _viewport.height + margin)
          projection.marker,
    ]);
  }

  /// The selected eligible marker projected independently of viewport culling.
  ///
  /// The projection uses the current view transform and shared marker eligibility
  /// rules. It remains available when the marker anchor is outside the viewport,
  /// and its [ProjectedMapMarker.dimmed] value reflects search without clearing
  /// the selection.
  ProjectedMapMarker? get selectedMarkerProjection {
    final id = _selectedMarkerId;
    final map = _preparedMap;
    final floors = floorSelection;
    if (_disposed ||
        id == null ||
        map == null ||
        floors == null ||
        !_hasViewport) {
      return null;
    }
    for (final projection in _projectedMarkers ??= _projectMarkers(
      map,
      floors,
    )) {
      if (projection.marker.marker.id == id) return projection.marker;
    }
    return null;
  }

  /// The selected map's place labels on a visible floor, in pack order.
  ///
  /// A label is returned when any floor it belongs to is visible under the
  /// current floor selection, so a base label stays visible under a selected
  /// overlay and an exclusive overlay hides the base floor's labels. Anchors are
  /// in viewport units and are not culled; placement culls and de-overlaps them.
  ///
  /// The result is cached under its own invalidation (map, floor selection,
  /// viewport and view transform), so marker, search, quest, selection and raid
  /// updates return the identical list.
  List<ProjectedPlaceLabel> visiblePlaceLabels() {
    final map = _preparedMap;
    final floors = floorSelection;
    if (_disposed || map == null || floors == null || !_hasViewport) {
      return const [];
    }
    return _projectedLabels ??= List.unmodifiable([
      for (final label in map.placeLabels)
        if (label.floorIds.any(floors.isLayerVisible))
          if (_trySceneToViewport(map.gameToScene(label.position))
              case final point?)
            ProjectedPlaceLabel(label: label, viewportPoint: point),
    ]);
  }

  /// The selected overlay floor ids, the third argument of `placeLabels`.
  Set<String> get selectedOverlayFloorIds =>
      floorSelection?.selectedOverlayIds ?? const {};

  void _invalidateLabels() => _projectedLabels = null;

  /// Describes marker eligibility on the selected floors before viewport
  /// culling. Saved pins are counted separately from built-in markers.
  ({MapMarkerAvailability reason, Set<String> offKeys})
  get markerAvailability =>
      _markerAvailability ??= _measureMarkerAvailability();

  ({MapMarkerAvailability reason, Set<String> offKeys})
  _measureMarkerAvailability() {
    final floors = floorSelection;
    final positions = _markerPositions[_selectedMapId];
    if (floors == null || positions == null) {
      return (reason: MapMarkerAvailability.emptyFloor, offKeys: const {});
    }
    Set<String>? off;
    var reason = MapMarkerAvailability.emptyFloor;
    for (final position in positions) {
      if (!_markerOnFloor(position, floors)) continue;
      if (!_markerCategoryEnabled(position.marker)) {
        if (reason == MapMarkerAvailability.emptyFloor ||
            reason == MapMarkerAvailability.categoriesOff) {
          reason = MapMarkerAvailability.categoriesOff;
          (off ??= {}).add(position.marker.filterKey);
        }
        continue;
      }
      if (!_questFiltersAllow(position.metadata)) {
        if (reason != MapMarkerAvailability.search) {
          reason = MapMarkerAvailability.questFilters;
        }
        continue;
      }
      if (position.metadata.matchesSearch(_searchTerms)) {
        return (reason: MapMarkerAvailability.matches, offKeys: const {});
      }
      reason = MapMarkerAvailability.search;
    }
    return (
      reason: reason,
      offKeys: reason == MapMarkerAvailability.categoriesOff
          ? Set.unmodifiable(off!)
          : const {},
    );
  }

  /// Tests a saved pin's label using the active marker search's OR terms.
  bool pinMatchesSearch(CustomPin pin) =>
      _searchTerms.isEmpty ||
      _searchTerms.any(pin.label.toLowerCase().contains);

  void _invalidateMarkers() {
    _projectedMarkers = null;
    _visibleMarkerCache = null;
    _visibleMarkerMargin = null;
  }

  List<_MarkerProjection> _projectMarkers(
    PreparedMap map,
    MapFloorSelection floors,
  ) {
    final result = <_MarkerProjection>[];
    final selectedId = _selectedMarkerId;
    MapMarkerMetadata? selected;
    for (final position
        in _markerPositions[map.id] ?? const <_MarkerScenePosition>[]) {
      if (position.marker.id == selectedId &&
          position.marker.category == 'extracts' &&
          _markerEligible(position, floors)) {
        selected = position.metadata;
      }
    }
    for (final position
        in _markerPositions[map.id] ?? const <_MarkerScenePosition>[]) {
      final marker = position.marker;
      if (!_markerEligible(position, floors)) {
        continue;
      }
      final point = _trySceneToViewport(position.point);
      if (point == null) continue;
      final vertices = <ViewportPoint>[];
      for (final sceneVertex in position.outline) {
        final vertex = _trySceneToViewport(sceneVertex);
        if (vertex == null) {
          vertices.clear();
          break;
        }
        vertices.add(vertex);
      }
      final outline = List<ViewportPoint>.unmodifiable(vertices);
      var left = point.x;
      var right = point.x;
      var top = point.y;
      var bottom = point.y;
      for (final vertex in outline) {
        if (vertex.x < left) left = vertex.x;
        if (vertex.x > right) right = vertex.x;
        if (vertex.y < top) top = vertex.y;
        if (vertex.y > bottom) bottom = vertex.y;
      }
      result.add(
        _MarkerProjection(
          ProjectedMapMarker(
            marker: marker,
            scenePoint: position.point,
            viewportPoint: point,
            outline: outline,
            dimmed: !position.metadata.matchesSearch(_searchTerms),
            raidHighlighted: _raidHighlights.contains(marker.id),
            linkedHighlighted:
                marker.category == 'switches' &&
                selected != null &&
                ((position.metadata.sourceId != null &&
                        selected.linkedSwitchIds.contains(
                          position.metadata.sourceId,
                        )) ||
                    (selected.sourceId != null &&
                        position.metadata.activatedIds.contains(
                          selected.sourceId,
                        ))),
          ),
          left,
          top,
          right,
          bottom,
        ),
      );
    }
    return List.unmodifiable(result);
  }

  bool _markerEligible(
    _MarkerScenePosition position,
    MapFloorSelection floors,
  ) =>
      _markerCategoryEnabled(position.marker) &&
      _questFiltersAllow(position.metadata) &&
      _markerOnFloor(position, floors);

  bool _markerCategoryEnabled(PreparedMarker marker) =>
      _categoryVisibility[marker.filterKey] != false &&
      _categoryVisibility[marker.category] != false;

  bool _questFiltersAllow(MapMarkerMetadata metadata) =>
      metadata.matchesQuest(name: _questName, trader: _questTrader) &&
      _questProgressAllows(metadata);

  bool _markerOnFloor(
    _MarkerScenePosition position,
    MapFloorSelection floors,
  ) => floors.isVisible(
    floorId: position.floorId,
    unknownHeight: unknownHeightVisibility,
  );

  ///
  /// A quest marker without a task or objective ID cannot be judged and stays.
  bool _questProgressAllows(MapMarkerMetadata metadata) {
    final filter = _questProgress;
    if (filter == null || !metadata.isQuest) return true;
    final taskId = metadata.questTaskId, objectiveId = metadata.sourceId;
    if (taskId == null || objectiveId == null) return true;
    return filter.startedTaskIds.contains(taskId) &&
        !filter.doneObjectiveIds.contains(objectiveId);
  }

  /// Selects a visible marker with a fixed logical-pixel hit radius.
  ///
  /// The nearest badge within [radius] wins, with the topmost badge winning
  /// equal-distance ties. Otherwise the topmost marker whose outline contains
  /// [point] is hit, but only while that outline is
  /// drawn ([outlineDrawn]): an extract or transit outline counts only when
  /// its marker is the selected one or has the id [hoveredMarkerId].
  ///
  /// A point inside the hovered marker's outline hits that marker even when
  /// another drawn outline lies on top, so hover does not jump while the
  /// pointer stays in the area it revealed, and a click there selects the
  /// highlighted marker. A badge within [radius] still wins.
  ProjectedMapMarker? hitTestMarker(
    ViewportPoint point, {
    double radius = 18,
    String? hoveredMarkerId,
  }) {
    requirePositiveFinite(radius, 'radius');
    ProjectedMapMarker? nearest;
    var distance = radius * radius;
    final markers = visibleMarkers(margin: radius);
    for (final marker in markers.reversed) {
      final dx = point.x - marker.viewportPoint.x;
      final dy = point.y - marker.viewportPoint.y;
      final candidate = dx * dx + dy * dy;
      if (candidate <= distance && (nearest == null || candidate < distance)) {
        nearest = marker;
        distance = candidate;
      }
    }
    if (nearest != null) return nearest;
    if (hoveredMarkerId != null) {
      for (final marker in markers) {
        if (marker.marker.id == hoveredMarkerId &&
            _insideOutline(point, marker.outline)) {
          return marker;
        }
      }
    }
    final selected = _selectedMarkerId;
    for (final marker in markers.reversed) {
      final id = marker.marker.id;
      final drawn = outlineDrawn(
        marker.marker.filterKey,
        hovered: id == hoveredMarkerId,
        selected: id == selected,
      );
      if (drawn && _insideOutline(point, marker.outline)) return marker;
    }
    return null;
  }

  /// Projects an unchanged persisted frame, or null if projection overflows.
  ViewportPoint? projectPin(CustomPin pin) {
    final map = _preparedMap;
    if (_disposed || map == null || pin.mapId != map.id) return null;
    final coordinates = MapPinCoordinates.fromPin(pin);
    try {
      final artwork = map.pinProjector.pinToArtwork(coordinates);
      return _transform.sceneToViewport(
        map.displayFrame.artworkToScene(artwork),
      );
    } on ArgumentError catch (error) {
      final value = error.invalidValue;
      if (value is double && !value.isFinite) return null;
      rethrow;
    }
  }

  /// Interprets a viewport location in the selected map's persisted pin frame.
  MapPinCoordinates? pinAt(ViewportPoint point) {
    final map = _preparedMap;
    if (_disposed || map == null) return null;
    return map.pinProjector.artworkToPin(
      map.displayFrame.sceneToArtwork(_transform.viewportToScene(point)),
    );
  }

  /// New pointer/keyboard pins must be inside displayed original artwork.
  /// Existing finite off-artwork records still use [pinAt] without clamping.
  MapPinCoordinates? pinCreationAt(ViewportPoint point) {
    final map = _preparedMap;
    if (_disposed || map == null) return null;
    final scenePoint = _transform.viewportToScene(point);
    final extent = map.displayFrame.sceneExtent;
    if (scenePoint.x < 0 ||
        scenePoint.y < 0 ||
        scenePoint.x > extent.width ||
        scenePoint.y > extent.height) {
      return null;
    }
    return pinAt(point);
  }

  void _clearScene() {
    _scene?.dispose();
    _scene = null;
  }

  /// Silently invalidates all pending work and releases native resources.
  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    ++_generation;
    ++_inventoryGeneration;
    _completeArtwork(false);
    _clearScene();
    resources.dispose();
    super.dispose();
  }
}

/// One visible independent marker projected for painting, focus and details.
class ProjectedMapMarker {
  const ProjectedMapMarker({
    required this.marker,
    required this.scenePoint,
    required this.viewportPoint,
    required this.outline,
    this.dimmed = false,
    this.linkedHighlighted = false,
    this.raidHighlighted = false,
  });
  final bool dimmed;
  final bool linkedHighlighted;
  final bool raidHighlighted;
  final PreparedMarker marker;
  final ScenePoint scenePoint;
  final ViewportPoint viewportPoint;
  final List<ViewportPoint> outline;
}

/// A place label with its anchor projected into viewport units.
class ProjectedPlaceLabel {
  /// Creates a projection of [label] anchored at [viewportPoint].
  const ProjectedPlaceLabel({required this.label, required this.viewportPoint});

  /// The pack label, carrying its text, size, rotation and floor ids.
  final PreparedPlaceLabel label;

  /// The label's anchor in viewport pixels.
  final ViewportPoint viewportPoint;
}

class _MarkerProjection {
  const _MarkerProjection(
    this.marker,
    this.left,
    this.top,
    this.right,
    this.bottom,
  );
  final ProjectedMapMarker marker;
  final double left;
  final double top;
  final double right;
  final double bottom;
}

class _MarkerScenePosition {
  _MarkerScenePosition(this.marker, this.point, this.outline, this.floorId)
    : metadata = _markerMetadata(marker);
  final MapMarkerMetadata metadata;
  final PreparedMarker marker;
  final ScenePoint point;
  final List<ScenePoint> outline;
  final String? floorId;
}

MapMarkerMetadata _markerMetadata(PreparedMarker marker) => MapMarkerMetadata(
  name: marker.name,
  type: marker.filterKey,
  category: marker.category,
  details: marker.details,
  source: marker.source,
);

bool _insideOutline(ViewportPoint point, List<ViewportPoint> outline) {
  if (outline.length < 3) return false;
  var inside = false;
  for (var i = 0, j = outline.length - 1; i < outline.length; j = i++) {
    final a = outline[i];
    final b = outline[j];
    if ((a.y > point.y) != (b.y > point.y) &&
        point.x < (b.x - a.x) * (point.y - a.y) / (b.y - a.y) + a.x) {
      inside = !inside;
    }
  }
  return inside;
}
