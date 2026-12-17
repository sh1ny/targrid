import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../application/app_services.dart';
import '../application/map_controller.dart';
import '../application/map_session_controller.dart';
import '../application/quest_list_plan.dart';
import '../application/quest_list_session.dart';
import '../domain/catalog.dart' show CatalogItem;
import '../domain/compact_item_quote.dart';
import '../domain/decision.dart';
import '../domain/map_coordinates.dart';
import '../domain/map_floors.dart';
import '../domain/map_place_labels.dart';
import '../domain/map_session.dart' show ScreenshotReadFailure;
import '../domain/map_shortcuts.dart';
import '../domain/map_zone_style.dart';
import '../domain/marker_categories.dart';
import '../domain/number_text.dart';
import '../domain/price_freshness.dart';
import '../domain/settings.dart';
import '../maps/map_marker_icons.dart';
import '../maps/map_palette.dart';
import '../maps/marker_presentation.dart';
import '../maps/prepared_map.dart';
import 'age_tick.dart';
import 'answer_strip.dart' show provenanceLine;
import 'app_key_events.dart';
import 'freshness_tag.dart';
import 'item_icon.dart';
import 'map_answer_visibility.dart';
import 'map_floor_rail.dart';
import 'marker_popup.dart';
import 'marker_preferences.dart' show MarkerFacts;
import 'pin_editor.dart';
import 'labels.dart';
import 'ember/blackgrid_tokens.dart';
import 'ember/ember_compact_controls.dart';
import 'ember/ember_icon.dart';
import 'ember/ember_theme.dart' show blackgridTheme;
import 'ember/ember_tokens.dart';
import 'ember/theme_access.dart';
import 'ember/view_states.dart';
import 'verdict_plate.dart';

part 'map_answer_card.dart';
part 'map_overlay_layout.dart';

const _actionColumnWidth = 36.0;
const _actionInset = 14.0;

/// Opens the pin editor at the visible center, or the artwork center before layout.
void addMapPinAtCenter(BuildContext context, AppServices services) {
  if (services.settings.busy) return;
  final maps = services.maps;
  if (maps.preparedMap != null &&
      !maps.unavailable &&
      !maps.viewportSize.isEmpty) {
    final coordinates = maps.pinCreationAt(
      ViewportPoint(maps.viewportSize.width / 2, maps.viewportSize.height / 2),
    );
    if (coordinates == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a point inside the map artwork.')),
      );
      return;
    }
    showPinEditor(context, services, coordinates: coordinates);
    return;
  }
  final mapId = maps.selectedMapId ?? services.settings.settings.selectedMap;
  showPinEditor(
    context,
    services,
    coordinates: MapPinCoordinates(
      mapId: mapId,
      point: ArtworkPoint(.5, .5),
      frame: mapId == 'thelab'
          ? MapCoordinateFrame.labsNativeNormalized
          : MapCoordinateFrame.legacyNormalized,
    ),
  );
}

/// How the player's position reaches the map, as the map help explains it.
const _positionHelp =
    "Your position and facing come from screenshots you take during a raid "
    "with the game's own screenshot key. Targrid reads them from the "
    'Screenshot folder set in Settings. Without such a screenshot the map '
    'shows no position. Targrid never captures the screen for this.';

/// The map controls listed in the map help, as (control, action) pairs.
Iterable<(String, String)> _controlHelp(MapShortcuts keys) => [
  ('Select a marker badge or Browse', 'Open its anchored summary bubble'),
  ('Scroll inside the bubble', 'Scroll the marker summary'),
  ('Drag or arrow keys outside the bubble', 'Pan the map'),
  ('Mouse wheel or + / - outside the bubble', 'Zoom in or out'),
  (keys[MapShortcut.fitMap], 'Fit the map to the view'),
  (keys[MapShortcut.jumpToPlayer], 'Center on your position'),
  (
    '${keys[MapShortcut.floorUp]} / ${keys[MapShortcut.floorDown]}',
    'Step one floor',
  ),
  (
    '${keys[MapShortcut.toggleAutoFloor]} · Auto',
    'Toggle Auto floor following',
  ),
  ('${keys[MapShortcut.focusFloorRail]} · Floors', 'Focus the floor rail'),
  ('Enter', 'Browse markers'),
  ('N or right-click', 'Add a pin'),
  ('Delete', 'Remove the selected pin'),
  ('Escape', 'Leave the floor rail or clear the map selection'),
  ('Hover over an extract', 'Show its area'),
];

/// Gap between the map's edge and the controls drawn over it.
const _overlayInset = 12.0;

/// The artwork credit for [map]: `Map creator: <author>` when its pack names
/// an author, else the map's name alone.
String _creditText(PreparedMap map) => switch (map.attribution['author']) {
  final String author when author.isNotEmpty => 'Map creator: $author',
  _ => map.name,
};

/// The map ground stays dark in both rooms (DESIGN.md X6), so controls drawn on
/// it take the dark room's roles, as the map's own text does.
const _overlayInk = EmberColors.dark;
final _mapNoticeTheme = blackgridTheme(Brightness.dark);

/// Compact entries keep all thirteen maps and the screenshot item on screen.
final _menuItemStyle = MenuItemButton.styleFrom(
  visualDensity: VisualDensity.standard,
  minimumSize: const Size(0, 32),
  fixedSize: const Size.fromHeight(32),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  textStyle: BlackgridType.control,
);

/// The surface of a control group floating over the map.
final _overlaySurface = BoxDecoration(
  color: _overlayInk.raised,
  border: Border.all(color: _overlayInk.hairlineStrong),
  borderRadius: BorderRadius.circular(EmberRadius.m),
);

/// Map actions that can be run without synthesizing a key event.
enum MapCanvasCommand {
  fitMap('Fit map', shortcut: MapShortcut.fitMap),
  zoomIn('Zoom in', fixedKey: '+'),
  zoomOut('Zoom out', fixedKey: '−'),
  jumpToPlayer('Jump to player', shortcut: MapShortcut.jumpToPlayer),
  addPin('Add a pin', fixedKey: 'N'),
  browse('Browse markers', fixedKey: 'Enter'),
  floorUp('Floor up', shortcut: MapShortcut.floorUp),
  floorDown('Floor down', shortcut: MapShortcut.floorDown),
  autoFloor('Toggle Auto floor', shortcut: MapShortcut.toggleAutoFloor),
  focusFloors('Focus floor rail', shortcut: MapShortcut.focusFloorRail);

  const MapCanvasCommand(this.label, {this.fixedKey, this.shortcut});

  /// The name in palette results.
  final String label;
  final String? fixedKey;
  final MapShortcut? shortcut;

  /// The key cap for this action under the committed bindings.
  String keyFor(MapShortcuts bindings) => switch (shortcut) {
    final action? => bindings[action],
    null => fixedKey!,
  };
}

/// Native artwork and screen-space targets share the controller's view geometry.
///
/// While mounted it also attaches `services.manualProgress` and pushes the
/// quest marker filter to the map: the started tasks and done objectives of
/// the effective mode's active wipe, or `null` while Show all quests is on or
/// local progress is not usable. The Map stays mounted for the whole app
/// session, so the projection is read for the session, with one read in flight
/// and changes arriving meanwhile coalesced into one more read.
class MapWorkspace extends StatefulWidget {
  /// Creates the map viewport and its session-connected selection controls.
  const MapWorkspace({
    super.key,
    required this.services,
    this.onOpenMapsSettings,
    this.onShowFilters,
    this.onOpenScanner,
    this.showAnswer = true,
    this.onMarkerWithoutBubble,
    this.canvasFocus,
    this.hasViewFocus,
    this.questList,
    this.onBrowserSelection,
  });

  /// Supplies the current next-raid plan without applying List filters.
  final QuestListSession? questList;

  /// Restores canvas focus when browsing from the overlay inspector.
  final VoidCallback? onBrowserSelection;

  /// The initialized application services shared with the Map screen.
  final AppServices services;

  /// Opens Maps in Settings without starting a download.
  final VoidCallback? onOpenMapsSettings;

  /// Opens the Markers inspector and remembers the note action's focus.
  final ValueChanged<FocusNode>? onShowFilters;

  /// Opens Scanner without selecting the inspected item again.
  final VoidCallback? onOpenScanner;

  /// Shows the answer floats when not under a utility dialog.
  final bool showAnswer;

  /// Updates the Markers inspector when an onscreen marker has no room.
  final ValueChanged<MarkerPresentation?>? onMarkerWithoutBubble;

  /// The caller-owned canvas focus node, when supplied.
  final FocusNode? canvasFocus;

  /// Reads the frame's window focus when handling a shortcut.
  final bool Function()? hasViewFocus;

  @override
  MapWorkspaceState createState() => MapWorkspaceState();
}

/// Access to the mounted Map's actions and their current admission rules.
class MapWorkspaceState extends State<MapWorkspace> {
  String? _hoveredMarker;
  int? _hoverGeneration;

  /// Where the mouse last hovered over the map, or `null` once it left.
  ViewportPoint? _hoverPoint;
  FocusNode? _ownedCanvasFocus;
  FocusNode get _focus =>
      widget.canvasFocus ??
      (_ownedCanvasFocus ??= FocusNode(debugLabel: 'Native map workspace'));
  final _itemFocus = FocusNode(debugLabel: 'Map item answer');
  final _reviewFocus = FocusNode(debugLabel: 'Map scan review notice');
  final _bubbleFocus = FocusNode(debugLabel: 'Map marker details');
  final _bottomFocus = FocusNode(debugLabel: 'Map pin actions');
  final _filtersFocus = FocusNode(debugLabel: 'Show filters');
  final _answers = MapAnswerVisibility();
  bool _floatsDisplaced = false;
  bool _bubblePlaced = false;
  MarkerPresentation? _unplacedMarker;
  int _lastOverlay = 0;
  final _rail = GlobalKey<MapFloorRailState>();
  final _mapMenu = MenuController();
  bool _railCollapsed = false;
  Timer? _floorToastTimer;
  (String mapId, String message)? _floorToast;
  MapController get maps => widget.services.maps;

  @override
  void initState() {
    super.initState();
    maps.addListener(_rehover);
    maps.addListener(_syncFloorRail);
    final services = widget.services;
    services.manualProgress.addListener(_syncQuestFilter);
    services.settings.addListener(_syncQuestFilter);
    services.manualProgress.attach();
    // A filter left by an earlier mount is replaced after the first frame, so
    // no listener is notified while the tree is being built.
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncQuestFilter());
  }

  @override
  void dispose() {
    maps.removeListener(_rehover);
    maps.removeListener(_syncFloorRail);
    final services = widget.services;
    services.manualProgress.removeListener(_syncQuestFilter);
    services.settings.removeListener(_syncQuestFilter);
    services.manualProgress.detach();
    _ownedCanvasFocus?.dispose();
    _itemFocus.dispose();
    _reviewFocus.dispose();
    _bubbleFocus.dispose();
    _bottomFocus.dispose();
    _filtersFocus.dispose();
    _floorToastTimer?.cancel();
    super.dispose();
  }

  /// Pushes the quest marker filter that follows progress and Show all quests.
  void _syncQuestFilter() {
    if (!mounted) return;
    final services = widget.services;
    maps.setQuestProgressFilter(
      services.settings.settings.showAllQuests
          ? null
          : services.manualProgress.questMarkerFilter,
    );
  }

  bool get _canvasAvailable => maps.preparedMap != null && !maps.unavailable;

  /// Whether the Map picker currently owns the keyboard.
  bool get menuOpen => _mapMenu.isOpen;

  /// Whether [action] can run against the current canvas and rail.
  bool canRun(MapCanvasCommand action) {
    if (!_canvasAvailable) return false;
    return switch (action) {
      MapCanvasCommand.fitMap ||
      MapCanvasCommand.zoomIn ||
      MapCanvasCommand.zoomOut => true,
      MapCanvasCommand.jumpToPlayer => maps.playerPosition != null,
      MapCanvasCommand.addPin => !widget.services.settings.busy,
      MapCanvasCommand.browse =>
        maps.visibleMarkers().isNotEmpty ||
            (maps.showSavedPins && maps.savedPinsOnMap.isNotEmpty),
      MapCanvasCommand.floorUp => _canStep(1),
      MapCanvasCommand.floorDown => _canStep(-1),
      MapCanvasCommand.autoFloor =>
        _rail.currentState?.isVisible == true && maps.automaticFloorSupported,
      MapCanvasCommand.focusFloors => _rail.currentState?.isVisible == true,
    };
  }

  bool _canStep(int by) {
    final selection = _railFloorState?.selection;
    if (selection == null || _rail.currentState?.isVisible != true) {
      return false;
    }
    final next = selection.currentIndex + by;
    return next >= 0 && next < selection.policy.floors.length;
  }

  /// Runs [action] through the same methods as the toolbar and local keys.
  void runCommand(MapCanvasCommand action) {
    if (!canRun(action)) return;
    switch (action) {
      case MapCanvasCommand.fitMap:
        maps.fit();
      case MapCanvasCommand.zoomIn:
        maps.zoomAt(_viewportCenter, 1.25);
      case MapCanvasCommand.zoomOut:
        maps.zoomAt(_viewportCenter, .8);
      case MapCanvasCommand.jumpToPlayer:
        maps.centerOnPlayer();
      case MapCanvasCommand.addPin:
        addMapPinAtCenter(context, widget.services);
      case MapCanvasCommand.browse:
        unawaited(_browse());
      case MapCanvasCommand.floorUp:
        _stepFloor(1);
      case MapCanvasCommand.floorDown:
        _stepFloor(-1);
      case MapCanvasCommand.autoFloor:
        _toggleAutomaticFloor();
      case MapCanvasCommand.focusFloors:
        _rail.currentState?.focusCurrent();
    }
  }

  ViewportPoint get _viewportCenter =>
      ViewportPoint(maps.viewportSize.width / 2, maps.viewportSize.height / 2);

  void _closeSelection() {
    _focus.requestFocus();
    maps.clearSelection();
  }

  void _dismissFloat(MapAnswerFloat target) {
    final focus = target == MapAnswerFloat.item ? _itemFocus : _reviewFocus;
    if (focus.hasFocus) _focus.requestFocus();
    setState(() => _answers.dismiss(target));
  }

  KeyEventResult _escape(KeyEvent event) {
    if (widget.hasViewFocus?.call() == false) return KeyEventResult.ignored;
    if (event.logicalKey != LogicalKeyboardKey.escape || event is KeyUpEvent) {
      return KeyEventResult.ignored;
    }
    if (event is KeyRepeatEvent) return KeyEventResult.handled;
    if (maps.dismissCanvasSelection()) {
      _focus.requestFocus();
      return KeyEventResult.handled;
    }
    if (!widget.showAnswer) return KeyEventResult.ignored;
    final focused = _itemFocus.hasFocus
        ? MapAnswerFloat.item
        : _reviewFocus.hasFocus
        ? MapAnswerFloat.review
        : null;
    final target = _answers.escapeTarget(
      focused: focused,
      covered: _floatsDisplaced,
    );
    if (target == null) return KeyEventResult.ignored;
    _dismissFloat(target);
    return KeyEventResult.handled;
  }

  void _reportLayout(_BubbleOutcome outcome, MarkerPresentation? marker) {
    final ticket = ++_lastOverlay;
    final summary = outcome.placed ? null : marker;
    final previous = _unplacedMarker;
    final summaryChanged =
        previous?.title != summary?.title ||
        previous?.categoryLabel != summary?.categoryLabel ||
        !listEquals(previous?.facts, summary?.facts);
    if (_floatsDisplaced == outcome.displaced &&
        _bubblePlaced == outcome.placed &&
        !summaryChanged) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || ticket != _lastOverlay) return;
      if ((outcome.displaced &&
              (_itemFocus.hasFocus ||
                  _reviewFocus.hasFocus ||
                  _bottomFocus.hasFocus)) ||
          (!outcome.placed && _bubbleFocus.hasFocus)) {
        _focus.requestFocus();
      }
      if (_floatsDisplaced != outcome.displaced ||
          _bubblePlaced != outcome.placed) {
        setState(() {
          _floatsDisplaced = outcome.displaced;
          _bubblePlaced = outcome.placed;
        });
      }
      if (summaryChanged) {
        _unplacedMarker = summary;
        widget.onMarkerWithoutBubble?.call(summary);
      }
    });
  }

  Widget _showFloat({required bool visible, required Widget child}) =>
      Visibility(
        visible: visible,
        maintainSize: true,
        maintainState: true,
        maintainAnimation: true,
        child: child,
      );

  /// The hovered marker id, unless the map or its content changed since.
  String? get _liveHover =>
      _hoverGeneration == maps.contentGeneration ? _hoveredMarker : null;

  void _hover(PointerHoverEvent event) {
    _hoverPoint = ViewportPoint(event.localPosition.dx, event.localPosition.dy);
    _rehover();
  }

  /// Hit-tests the last hover point again, so the hover follows the map when
  /// it pans or zooms under a still pointer.
  void _rehover() {
    final point = _hoverPoint;
    if (point == null || !mounted) return;
    final id = !_canvasAvailable
        ? null
        : maps
              .hitTestMarker(point, radius: 22, hoveredMarkerId: _liveHover)
              ?.marker
              .id;
    if (id == _liveHover) return;
    setState(() {
      _hoveredMarker = id;
      _hoverGeneration = maps.contentGeneration;
    });
  }

  void _leave() {
    _hoverPoint = null;
    if (_hoveredMarker == null) return;
    setState(() {
      _hoveredMarker = null;
      _hoverGeneration = null;
    });
  }

  void _createPinAt(ViewportPoint point) {
    final coordinates = maps.pinCreationAt(point);
    if (coordinates == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a point inside the map artwork.')),
      );
      return;
    }
    showPinEditor(context, widget.services, coordinates: coordinates);
  }

  /// Opens the map help, then gives keyboard focus back to the map.
  Future<void> _showHelp() async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Map help'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your position',
                style: EmberType.uiHeading.copyWith(color: context.ember.ink),
              ),
              const SizedBox(height: EmberSpace.xs),
              const Text(_positionHelp),
              const SizedBox(height: EmberSpace.lg),
              Text(
                'Controls',
                style: EmberType.uiHeading.copyWith(color: context.ember.ink),
              ),
              const SizedBox(height: EmberSpace.xs),
              for (final (control, action) in _controlHelp(_bindings))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 180, child: Text(control)),
                      Expanded(
                        child: Text(
                          action,
                          style: EmberType.body.copyWith(
                            color: context.ember.inkSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
    if (mounted) _focus.requestFocus();
  }

  Future<void> _removePin(CustomPin pin) async {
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
    if (remove == true) await widget.services.settings.removePin(pin);
  }

  void _select(ViewportPoint point) {
    _focus.requestFocus();
    maps.selectAt(point, hoveredMarkerId: _liveHover);
  }

  Future<void> _browse() async {
    final mapId = maps.selectedMapId;
    if (mapId == null) return;
    final visible = maps.visibleMarkers();
    final visiblePins = maps.showSavedPins
        ? maps.savedPinsOnMap.toList()
        : const <CustomPin>[];
    if (visible.isEmpty && visiblePins.isEmpty) return;
    final generation = maps.contentGeneration;
    final target = await showModalBottomSheet<MapSelection>(
      context: context,
      showDragHandle: true,
      builder: (context) => SizedBox(
        height: 450,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(EmberSpace.md),
              child: Text(
                'Visible map markers and pins',
                style: EmberType.title.copyWith(color: context.ember.ink),
              ),
            ),
            Expanded(
              child: ListView.builder(
                key: const ValueKey('marker-browser-list'),
                itemCount: visible.length + visiblePins.length,
                itemBuilder: (context, index) {
                  if (index < visible.length) {
                    final marker = visible[index].marker;
                    return MarkerBrowserRow(
                      title: marker.name,
                      subtitle: markerCategoryLabel(marker.filterKey),
                      onTap: () => Navigator.pop(
                        context,
                        MapMarkerSelection(mapId, marker.id),
                      ),
                    );
                  }
                  final pin = visiblePins[index - visible.length];
                  return MarkerBrowserRow(
                    title: pin.label,
                    subtitle: 'Saved pin',
                    onTap: () => Navigator.pop(context, MapPinSelection(pin)),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (mounted &&
        target != null &&
        maps.selectBrowserTarget(target, generation)) {
      widget.onBrowserSelection?.call();
      _focus.requestFocus();
    }
  }

  MapShortcuts get _bindings => widget.services.settings.settings.mapShortcuts;

  KeyEventResult _key(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) return _escape(event);
    if (widget.hasViewFocus?.call() == false || !_focus.hasPrimaryFocus) {
      return KeyEventResult.ignored;
    }
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed ||
        (keyboard.isShiftPressed &&
            key != LogicalKeyboardKey.add &&
            key != LogicalKeyboardKey.equal)) {
      return KeyEventResult.ignored;
    }
    final shortcut = keyboard.isShiftPressed
        ? null
        : _bindings.ownerOf(appKeyToken(key));
    if (shortcut == MapShortcut.fitMap) {
      maps.fit();
      return KeyEventResult.handled;
    }
    if (shortcut == MapShortcut.jumpToPlayer) {
      maps.centerOnPlayer();
      return KeyEventResult.handled;
    }
    if (_runFloorKey(event, shortcut) == KeyEventResult.handled) {
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft) {
      maps.panBy(40, 0);
    } else if (key == LogicalKeyboardKey.arrowRight) {
      maps.panBy(-40, 0);
    } else if (key == LogicalKeyboardKey.arrowUp) {
      maps.panBy(0, 40);
    } else if (key == LogicalKeyboardKey.arrowDown) {
      maps.panBy(0, -40);
    } else if (key == LogicalKeyboardKey.add ||
        key == LogicalKeyboardKey.equal ||
        key == LogicalKeyboardKey.numpadAdd) {
      maps.zoomAt(_viewportCenter, 1.25);
    } else if (key == LogicalKeyboardKey.minus ||
        key == LogicalKeyboardKey.numpadSubtract) {
      maps.zoomAt(_viewportCenter, .8);
    } else if (key == LogicalKeyboardKey.keyN) {
      if (!widget.services.settings.busy) {
        addMapPinAtCenter(context, widget.services);
      }
    } else if (key == LogicalKeyboardKey.enter) {
      _browse();
    } else if (key == LogicalKeyboardKey.delete) {
      final pin = maps.selectedPin;
      if (pin != null && !widget.services.settings.busy) _removePin(pin);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  /// Applies the picker's choice. A hand-picked map turns log following off.
  void _chooseMap(String id) {
    if (widget.services.settings.busy) return;
    widget.services.settings.setMap(id);
  }

  /// Reads the newest saved screenshot and says why nothing was applied.
  ///
  /// An applied read shows in the map, and a superseded one is silent.
  Future<void> _readLatest() async {
    final messenger = ScaffoldMessenger.of(context);
    final outcome = await widget.services.mapSession.readLatest();
    if (!mounted) return;
    final message = switch (outcome) {
      ReadLatestApplied() || ReadLatestSuperseded() => null,
      ReadLatestNoScreenshot() =>
        'There is no screenshot to read. Save one, then try again.',
      ReadLatestUnavailable(:final reason) => switch (reason) {
        ScreenshotReadFailure.noFolder ||
        ScreenshotReadFailure.folderUnavailable => 'The screenshot folder could not be opened. Check Game files in Settings.',
        ScreenshotReadFailure.notReady => 'The latest screenshot is not ready. Wait for it to finish saving, then try again.',
        ScreenshotReadFailure.unreadable => 'The screenshot could not be read. Try again or save a new screenshot.',
        ScreenshotReadFailure.tooLarge => 'The latest screenshot is too large to read. Save a smaller screenshot.',
      },
    };
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  MapFloorState? get _railFloorState {
    final state = maps.floorState;
    if (state == null ||
        (maps.error != null && maps.scene == null) ||
        maps.unavailable) {
      return null;
    }
    final policy = state.selection.policy;
    return policy.floors.length > 1 || policy.supportsAutomaticHeight
        ? state
        : null;
  }

  void _syncFloorRail() {
    if (_floorToast case (final mapId, _) when maps.selectedMapId != mapId) {
      _floorToastTimer?.cancel();
      _floorToastTimer = null;
      _floorToast = null;
    }
    if (_rail.currentState?.hasFocus == true && _railFloorState == null) {
      _focus.requestFocus();
    }
  }

  KeyEventResult _floorKey(KeyEvent event) {
    if (widget.hasViewFocus?.call() == false ||
        appKeyHasModifiers ||
        (event is! KeyDownEvent && event is! KeyRepeatEvent)) {
      return KeyEventResult.ignored;
    }
    return _runFloorKey(
      event,
      _bindings.ownerOf(appKeyToken(event.logicalKey)),
    );
  }

  KeyEventResult _runFloorKey(KeyEvent event, MapShortcut? action) {
    final key = event.logicalKey;
    final pageKey =
        key == LogicalKeyboardKey.pageUp || key == LogicalKeyboardKey.pageDown;
    // Flutter would otherwise scroll the route for a vacated Page key.
    final unassigned = pageKey
        ? KeyEventResult.handled
        : KeyEventResult.ignored;
    if (_railFloorState == null || _rail.currentState?.isVisible != true) {
      return unassigned;
    }
    switch (action) {
      case MapShortcut.floorUp || MapShortcut.floorDown:
        _stepFloor(action == MapShortcut.floorUp ? 1 : -1);
      case MapShortcut.toggleAutoFloor when maps.automaticFloorSupported:
        if (event is KeyDownEvent) _toggleAutomaticFloor();
      case MapShortcut.focusFloorRail:
        if (event is KeyDownEvent) _rail.currentState?.focusCurrent();
      default:
        return unassigned;
    }
    return KeyEventResult.handled;
  }

  void _toggleAutomaticFloor() =>
      maps.setAutomaticFloorFollowing(!maps.automaticFloorFollowing);

  void _stepFloor(int by) {
    final selection = _railFloorState?.selection;
    if (selection == null) return;
    final floors = selection.policy.floors;
    final next = selection.currentIndex + by;
    if (next < 0 || next >= floors.length) return;
    final floor = floors[next];
    maps.showOnlyFloor(floor.id);
    _rail.currentState?.revealStep(next);
    _floorToastTimer?.cancel();
    setState(
      () => _floorToast = (
        selection.policy.mapId,
        'Floor: ${floor.label}, ${formatCount(next + 1)} of '
            '${formatCount(floors.length)}',
      ),
    );
    _floorToastTimer = Timer(const Duration(milliseconds: 2600), () {
      setState(() => _floorToast = null);
    });
  }

  /// The map's name as a button that opens the map menu.
  Widget _mapPicker(BuildContext context) {
    final settings = widget.services.settings;
    final session = widget.services.mapSession.state;
    final current = maps.selectedMapId ?? settings.settings.selectedMap;
    final reading = session.readingLatest;
    final hasScreenshotFolder =
        settings.settings.screenshotDirectory.isNotEmpty ||
        session.screenshot.directory.isNotEmpty;
    return MenuAnchor(
      controller: _mapMenu,
      menuChildren: [
        for (final id in supportedMaps)
          MenuItemButton(
            key: Key('map-picker-item-$id'),
            style: _menuItemStyle,
            leadingIcon: SizedBox(
              width: 18,
              child: id == current ? const EmberIcon(EmberGlyph.check) : null,
            ),
            onPressed: settings.busy ? null : () => _chooseMap(id),
            child: SizedBox(
              width: 184,
              child: Row(
                children: [
                  Expanded(
                    child: Text(mapLabel(id), overflow: TextOverflow.ellipsis),
                  ),
                  if (widget.questList case final list?)
                    ListenableBuilder(
                      listenable: list,
                      builder: (context, _) =>
                          _questCount(context, list.plan, id),
                    )
                  else
                    _questCount(context, null, id),
                ],
              ),
            ),
          ),
        const Padding(
          padding: EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: SizedBox(
            width: 240,
            child: Text(
              'Choosing a map turns log following off until you turn it back '
              'on in Settings.',
              style: TextStyle(fontSize: 12),
            ),
          ),
        ),
        const Divider(),
        MenuItemButton(
          key: const Key('map-picker-read-latest'),
          style: _menuItemStyle,
          leadingIcon: const EmberIcon(EmberGlyph.refresh),
          onPressed: reading || !hasScreenshotFolder ? null : _readLatest,
          child: Text(reading ? 'Reading latest…' : 'Read latest screenshot'),
        ),
        MenuItemButton(
          key: const Key('map-picker-help'),
          style: _menuItemStyle,
          leadingIcon: const EmberIcon(EmberGlyph.help),
          onPressed: _showHelp,
          child: const Text('Map help'),
        ),
      ],
      builder: (context, controller, _) => OutlinedButton(
        key: const Key('map-picker'),
        style: OutlinedButton.styleFrom(
          foregroundColor: _overlayInk.ink,
          backgroundColor: _overlayInk.raised,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          side: BorderSide(color: _overlayInk.hairlineStrong),
        ),
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Flexible(
              child: Text(
                mapLabel(current),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            EmberIcon(EmberGlyph.down, color: _overlayInk.inkTertiary),
          ],
        ),
      ),
    );
  }

  Widget _questCount(BuildContext context, QuestListPlan? plan, String id) {
    int? count;
    if (plan != null &&
        plan.raidStatus == QuestRaidStatus.ready &&
        plan.maps.any((map) => map.id == id)) {
      count = 0;
      for (final row in plan.raidMaps) {
        if (row.map.id == id) {
          count = row.total;
          break;
        }
      }
    }
    return Text(
      count == null ? '–' : formatCount(count),
      style: EmberType.label.copyWith(color: context.ember.inkTertiary),
      semanticsLabel: switch (count) {
        null => 'Quest count unknown',
        1 => '1 quest to work on',
        _ => '${formatCount(count)} quests to work on',
      },
    );
  }

  /// The four canvas actions at the map's lower right.
  Widget _actionStack() {
    Widget button(MapCanvasCommand action, String label, EmberGlyph glyph) =>
        EmberCompactIconButton(
          label: label,
          glyph: glyph,
          onPressed: canRun(action) ? () => runCommand(action) : null,
        );
    return Theme(
      data: _mapNoticeTheme,
      child: DecoratedBox(
        key: const Key('map-actions'),
        decoration: _overlaySurface,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              button(MapCanvasCommand.zoomIn, 'Zoom in', EmberGlyph.plus),
              button(MapCanvasCommand.zoomOut, 'Zoom out', EmberGlyph.minus),
              button(MapCanvasCommand.fitMap, 'Fit map', EmberGlyph.fit),
              button(
                MapCanvasCommand.jumpToPlayer,
                'Center on player',
                EmberGlyph.follow,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The bar at the bottom of the map for the selected saved [pin].
  Widget _pinBar(CustomPin pin) {
    final busy = widget.services.settings.busy;
    final style = TextButton.styleFrom(
      foregroundColor: _overlayInk.ink,
      disabledForegroundColor: _overlayInk.inkTertiary,
      textStyle: EmberType.control,
    );
    return DecoratedBox(
      key: const Key('map-pin-bar'),
      decoration: _overlaySurface,
      child: Padding(
        padding: const EdgeInsets.only(left: 12, right: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                pin.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: EmberType.uiHeading.copyWith(color: _overlayInk.ink),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              key: const Key('map-pin-edit'),
              style: style,
              onPressed: busy
                  ? null
                  : () => showPinEditor(context, widget.services, pin: pin),
              child: const Text('Edit'),
            ),
            TextButton.icon(
              key: const Key('map-pin-remove'),
              style: style,
              onPressed: busy ? null : () => _removePin(pin),
              icon: const EmberIcon(EmberGlyph.minus),
              label: const Text('Remove'),
            ),
            TextButton.icon(
              key: const Key('map-pin-close'),
              style: style,
              onPressed: _closeSelection,
              icon: const EmberIcon(EmberGlyph.close),
              label: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mapPlaceholder(bool checkingArtwork, VoidCallback? openArtwork) {
    if (!maps.loading && maps.packLoadFailure != null) {
      return const _MapStateNote(
        'Map data could not be opened',
        'Restart Targrid to try again.',
        tone: EmberBannerTone.error,
      ).build('map-metadata-state');
    }
    if (maps.loading || checkingArtwork) {
      return Text(
        checkingArtwork ? 'Checking saved artwork…' : 'Loading map picture…',
        style: EmberType.body.copyWith(color: _overlayInk.inkSecondary),
      );
    }
    return _MapStateNote(
      maps.unavailable ? 'Map unavailable' : 'Map picture could not be loaded',
      openArtwork == null
          ? 'Choose another map in the picker.'
          : 'The map picture is not available.',
      onAction: openArtwork,
      actionLabel: 'Open Maps in Settings',
      tone: maps.error == null
          ? EmberBannerTone.neutral
          : EmberBannerTone.error,
    ).build('map-artwork-state');
  }

  _MapStateNote? _markerNote(Iterable<CustomPin> mapPins, bool showPins) {
    final (reason: initial, :offKeys) = maps.markerAvailability;
    if (initial == MapMarkerAvailability.matches) return null;
    var reason = initial;
    if (mapPins.isNotEmpty) {
      if (showPins) {
        if (mapPins.any(maps.pinMatchesSearch)) return null;
        reason = MapMarkerAvailability.search;
      } else if (reason == MapMarkerAvailability.emptyFloor) {
        reason = MapMarkerAvailability.categoriesOff;
      }
    }
    return switch (reason) {
      MapMarkerAvailability.matches => null,
      MapMarkerAvailability.emptyFloor => _MapStateNote(
        'No markers on this floor',
        (maps.floorSelection?.policy.floors.length ?? 0) > 1
            ? 'Choose another floor to see its markers.'
            : 'Choose another map to see its markers.',
      ),
      MapMarkerAvailability.categoriesOff => _MapStateNote(
        _offMarkerTitle(
          {...offKeys, if (!showPins && mapPins.isNotEmpty) 'CustomPins'},
          MarkerFacts.of(maps).keys,
          maps.categoryVisibility,
        ),
        'Turn marker switches back on in Markers.',
      ),
      MapMarkerAvailability.questFilters => _MapStateNote(
        'Filters hide every marker',
        'Change Quest name, Quest trader or Show all quests in Markers.',
        onAction: widget.onShowFilters == null
            ? null
            : () => widget.onShowFilters!(_filtersFocus),
        actionLabel: 'Show filters',
        actionFocus: _filtersFocus,
      ),
      MapMarkerAvailability.search => _MapStateNote(
        'No markers match your search',
        'Change or clear Find markers.',
        onAction: widget.onShowFilters == null
            ? null
            : () => widget.onShowFilters!(_filtersFocus),
        actionLabel: 'Show filters',
        actionFocus: _filtersFocus,
      ),
    };
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      maps,
      widget.services.settings,
      widget.services.catalog,
      widget.services.mapSession,
      widget.services.artwork,
      widget.services.selection,
    ]),
    builder: (context, _) {
      final map = maps.preparedMap;
      final canvasAvailable = _canvasAvailable;
      final selectedId = maps.selectedMapId;
      final checkingArtwork =
          selectedId != null &&
          widget.services.artwork?.statusFor(selectedId).checkingSaved == true;
      final mapPins = maps.savedPinsOnMap;
      final showPins = maps.showSavedPins;
      final generation = maps.contentGeneration;
      final hasScene = canvasAvailable && maps.scene != null;
      final openArtwork = widget.services.artwork == null
          ? null
          : widget.onOpenMapsSettings;
      final note = !hasScene
          ? null
          : maps.error != null
          ? _MapStateNote(
              'Map picture could not be loaded',
              'The previous picture is still in use.${openArtwork == null ? ' Try fitting the map again.' : ''}',
              onAction: openArtwork,
              actionLabel: 'Open Maps in Settings',
              tone: EmberBannerTone.warning,
            )
          : _markerNote(mapPins, showPins);
      final selectedProjection = canvasAvailable
          ? maps.selectedMarkerProjection
          : null;
      final selected = selectedProjection?.marker;
      final selectedPin = canvasAvailable ? maps.selectedPin : null;
      return LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          // Tile demand follows layout. Scheduling avoids notification in build.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) maps.updateViewport(size);
          });
          final floorState = _railFloorState;
          final rail = floorState == null
              ? null
              : _MapSlot(
                  _MapOverlay.rail,
                  child: MapFloorRail(
                    key: _rail,
                    floorState: floorState,
                    collapsed: _railCollapsed,
                    onActivate: floorState.selection.policy.exclusive
                        ? maps.showOnlyFloor
                        : maps.toggleFloor,
                    onStep: _stepFloor,
                    onToggleAuto: _toggleAutomaticFloor,
                    onCollapseChanged: (value) =>
                        setState(() => _railCollapsed = value),
                    onReturnToMap: _focus.requestFocus,
                    onKeyEvent: _floorKey,
                  ),
                );
          final selection = widget.services.selection;
          final item = selection.item;
          final decision = selection.decision;
          _answers.update(
            inspection: item != null && decision != null
                ? selection.inspectionId
                : null,
            offer: selection.correctionOffer?.reportId,
          );
          final showItem = widget.showAnswer && _answers.showsItem;
          final showNotice = widget.showAnswer && _answers.showsReview;
          final anchor = selectedProjection == null
              ? null
              : Offset(
                  selectedProjection.viewportPoint.x,
                  selectedProjection.viewportPoint.y,
                );
          final marker = anchor != null && (Offset.zero & size).contains(anchor)
              ? presentMarker(
                  selected!,
                  mapMarkers: maps.activeMarkers,
                  activeMode: widget.services.catalog.mode,
                  catalogSnapshot: widget.services.catalog.snapshot,
                )
              : null;
          final popupMetrics = marker == null
              ? null
              : (
                  anchor: anchor!,
                  minimum: MarkerPopup.minimumSize(context, marker),
                );
          final toast = _floorToast;
          Widget overlays(BuildContext context, DateTime now) {
            final measure = showItem || showNotice || note != null
                ? _MapFloatText(context)
                : null;
            final data = showItem
                ? _MapAnswerData(
                    item!,
                    decision!,
                    provenanceLine(selection, now),
                    now,
                    measure!,
                  )
                : null;
            final noticeWidth = showNotice ? measure!.noticeWidth : 0.0;
            return FocusTraversalGroup(
              policy: OrderedTraversalPolicy(
                secondary: WidgetOrderTraversalPolicy(),
              ),
              child: _MapOverlayStack(
                key: const ValueKey('map-overlay-layout'),
                metrics: (
                  itemMinimum: data?.twoRows ?? 0,
                  reviewMinimum: showNotice && !showItem ? noticeWidth : 0,
                  noteMinimum: note?.minimumWidth(measure!) ?? 0,
                  bubble: popupMetrics,
                ),
                onBubble: (outcome) => _reportLayout(outcome, marker),
                children: [
                  _MapSlot(_MapOverlay.picker, child: _mapPicker(context)),
                  ?rail,
                  if (data != null)
                    _MapSlot(
                      _MapOverlay.item,
                      child: _showFloat(
                        visible: !_floatsDisplaced,
                        child: _MapItemCard(
                          data: data,
                          services: widget.services,
                          focus: _itemFocus,
                          onOpen: widget.onOpenScanner,
                          dismiss: () => _dismissFloat(MapAnswerFloat.item),
                        ),
                      ),
                    ),
                  if (showNotice)
                    _MapSlot(
                      _MapOverlay.review,
                      child: _showFloat(
                        visible: !_floatsDisplaced,
                        child: _MapReviewNotice(
                          widthNeeded: noticeWidth,
                          focus: _reviewFocus,
                          onOpen: widget.onOpenScanner,
                          dismiss: () => _dismissFloat(MapAnswerFloat.review),
                        ),
                      ),
                    ),
                  if (note != null)
                    _MapSlot(
                      _MapOverlay.note,
                      child: LayoutBuilder(
                        builder: (context, limits) => limits.maxWidth == 0
                            ? const SizedBox.shrink()
                            : note.build('map-state-note'),
                      ),
                    ),
                  _MapSlot(
                    _MapOverlay.actions,
                    child: SingleChildScrollView(
                      primary: false,
                      child: _actionStack(),
                    ),
                  ),
                  if (selectedPin != null)
                    _MapSlot(
                      _MapOverlay.pin,
                      child: _showFloat(
                        visible: !_floatsDisplaced,
                        child: Focus(
                          focusNode: _bottomFocus,
                          canRequestFocus: false,
                          child: _pinBar(selectedPin),
                        ),
                      ),
                    ),
                  if (map != null)
                    _MapSlot(
                      _MapOverlay.credit,
                      child: _showFloat(
                        visible: !_floatsDisplaced,
                        child: DecoratedBox(
                          key: const Key('map-credit-backdrop'),
                          decoration: BoxDecoration(
                            color: _overlayInk.raised,
                            borderRadius: BorderRadius.circular(EmberRadius.s),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            child: Text(
                              _creditText(map),
                              key: const Key('map-attribution'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: EmberType.label.copyWith(
                                fontSize: 11,
                                color: _overlayInk.inkTertiary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (marker != null)
                    _MapSlot(
                      _MapOverlay.popup,
                      child: LayoutBuilder(
                        builder: (context, limits) => limits.maxWidth == 0
                            ? const SizedBox.shrink()
                            : ExcludeFocus(
                                excluding: !_bubblePlaced,
                                child: Focus(
                                  focusNode: _bubbleFocus,
                                  canRequestFocus: false,
                                  child: MarkerPopup.placed(
                                    key: ValueKey(selected!.id),
                                    presentation: marker,
                                    anchor: anchor!,
                                    onClose: _closeSelection,
                                  ),
                                ),
                              ),
                      ),
                    ),
                  if (toast case (final mapId, final message)
                      when floorState?.selection.policy.mapId == mapId)
                    _MapSlot(
                      _MapOverlay.toast,
                      child: _buildFloorToast(message),
                    ),
                ],
              ),
            );
          }

          return DecoratedBox(
            decoration: BoxDecoration(color: context.blackgrid.mapGround),
            child: ClipRect(
              child: Focus(
                canRequestFocus: false,
                skipTraversal: true,
                onKeyEvent: (_, event) => _escape(event),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Focus(
                      focusNode: _focus,
                      onKeyEvent: canvasAvailable
                          ? (_, event) => _key(event)
                          : null,
                      child: Listener(
                        onPointerSignal: (event) {
                          if (canvasAvailable && event is PointerScrollEvent) {
                            GestureBinding.instance.pointerSignalResolver
                                .register(event, (_) {
                                  maps.zoomAt(
                                    ViewportPoint(
                                      event.localPosition.dx,
                                      event.localPosition.dy,
                                    ),
                                    event.scrollDelta.dy < 0 ? 1.15 : 1 / 1.15,
                                  );
                                });
                          }
                        },
                        child: MouseRegion(
                          onHover: canvasAvailable ? _hover : null,
                          onExit: (_) => _leave(),
                          child: GestureDetector(
                            key: const Key('native-map-viewport'),
                            behavior: HitTestBehavior.opaque,
                            onPanUpdate: canvasAvailable
                                ? (event) =>
                                      maps.panBy(event.delta.dx, event.delta.dy)
                                : null,
                            onTapUp: canvasAvailable
                                ? (event) => _select(
                                    ViewportPoint(
                                      event.localPosition.dx,
                                      event.localPosition.dy,
                                    ),
                                  )
                                : null,
                            onSecondaryTapUp: canvasAvailable
                                ? (event) {
                                    if (!widget.services.settings.busy) {
                                      _createPinAt(
                                        ViewportPoint(
                                          event.localPosition.dx,
                                          event.localPosition.dy,
                                        ),
                                      );
                                    }
                                  }
                                : null,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (canvasAvailable)
                                  CustomPaint(
                                    painter: _MapPainter(
                                      maps,
                                      widget.services.markerIcons,
                                      mapPins,
                                      showPins: showPins,
                                      selectedMarker: selected?.id,
                                      hoveredMarker: _liveHover,
                                      selectedPin: selectedPin?.id,
                                      selectMarker: (id) {
                                        if (generation ==
                                                maps.contentGeneration &&
                                            maps.setSelectedMarker(id)) {
                                          _focus.requestFocus();
                                        }
                                      },
                                      selectPin: (id) {
                                        if (generation ==
                                                maps.contentGeneration &&
                                            maps.selectPin(id)) {
                                          _focus.requestFocus();
                                        }
                                      },
                                    ),
                                  ),
                                if (!hasScene &&
                                    (maps.loading ||
                                        checkingArtwork ||
                                        maps.error != null ||
                                        maps.unavailable))
                                  Center(
                                    child: SingleChildScrollView(
                                      padding: const EdgeInsets.all(24),
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 360,
                                        ),
                                        child: _mapPlaceholder(
                                          checkingArtwork,
                                          openArtwork,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    AgeTick(
                      clock: widget.services.clock,
                      enabled: showItem && Visibility.of(context),
                      builder: overlays,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

extension on MapWorkspaceState {
  Widget _buildFloorToast(String message) => IgnorePointer(
    child: Semantics(
      key: const Key('map-floor-toast'),
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        decoration: _overlaySurface,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Text(
            message,
            style: EmberType.control.copyWith(color: _overlayInk.ink),
          ),
        ),
      ),
    ),
  );
}

const _labelFontSize = 12.0;
const _labelHaloWidth = 3.0;
const _labelGap = 4.0;
const _labelMaxWidth = 180.0;

class _MapPainter extends CustomPainter {
  _MapPainter(
    this.maps,
    this.markerIcons,
    this.pins, {
    required this.showPins,
    required this.selectedMarker,
    required this.hoveredMarker,
    required this.selectedPin,
    required this.selectMarker,
    required this.selectPin,
  }) : super(repaint: Listenable.merge([maps, markerIcons]));
  final MapController maps;
  final MapMarkerIcons markerIcons;
  final Iterable<CustomPin> pins;
  final bool showPins;
  final String? selectedMarker;
  final String? hoveredMarker;
  final String? selectedPin;
  final ValueChanged<String> selectMarker;
  final ValueChanged<String> selectPin;
  final _badgePaints = MarkerBadgePaints();
  late final _fill = _badgePaints.fill;
  final _edge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;

  @override
  void paint(Canvas canvas, Size size) {
    maps.scene?.paint(canvas, maps.transform, size);
    final map = maps.preparedMap;
    if (map == null) return;
    final markerBounds = Rect.fromLTWH(
      -22,
      -22,
      size.width + 44,
      size.height + 44,
    );
    _placeLabels(canvas, size);
    final visible = maps.visibleMarkers();
    for (final projected in visible) {
      if (_outlineShown(projected.marker)) _outline(canvas, projected);
    }
    for (final projected in visible) {
      final point = Offset(
        projected.viewportPoint.x,
        projected.viewportPoint.y,
      );
      if (markerBounds.contains(point)) _name(canvas, point, projected);
    }
    for (final projected in visible) {
      final point = Offset(
        projected.viewportPoint.x,
        projected.viewportPoint.y,
      );
      if (!markerBounds.contains(point)) continue;
      _badge(
        canvas,
        point,
        filterKey: projected.marker.filterKey,
        selected: projected.marker.id == selectedMarker,
        highlighted: projected.linkedHighlighted || projected.raidHighlighted,
        dimmed: projected.dimmed,
      );
    }
    final player = maps.playerViewportPoint;
    if (player != null) {
      final point = Offset(player.x, player.y);
      final direction = maps.playerSceneDirection;
      canvas.save();
      canvas.translate(point.dx, point.dy);
      _fill.color = mapPlayerMarkerFill;
      canvas.drawCircle(Offset.zero, 6, _fill);
      if (direction != null) {
        canvas.rotate(math.atan2(direction.y, direction.x));
        final arrow = Path()
          ..moveTo(22, 0)
          ..lineTo(8, -6)
          ..lineTo(8, 6)
          ..close();
        canvas.drawPath(arrow, _fill);
      }
      canvas.restore();
    }
    if (showPins) {
      for (final pin in pins) {
        final point = maps.projectPin(pin);
        if (point != null) {
          _badge(
            canvas,
            Offset(point.x, point.y),
            filterKey: 'CustomPins',
            selected: pin.id == selectedPin,
            highlighted: false,
            dimmed: !maps.pinMatchesSearch(pin),
          );
        }
      }
    }
  }

  /// Draws the place names under every marker drawing.
  ///
  /// Labels keep a fixed screen size at any zoom. Each placed label is centred
  /// on its anchor and rotated clockwise about it. Search and selection never
  /// change them, and they take no hit testing or semantics.
  void _placeLabels(Canvas canvas, Size size) {
    final projected = maps.visiblePlaceLabels();
    if (projected.isEmpty) return;
    final fills = <TextPainter>[];
    final candidates = <PlaceLabelCandidate>[];
    for (final (index, item) in projected.indexed) {
      final text = _placeText(item.label, _placeFill);
      fills.add(text);
      candidates.add(
        PlaceLabelCandidate(
          x: item.viewportPoint.x,
          y: item.viewportPoint.y,
          width: text.width,
          height: text.height,
          rotationDegrees: item.label.rotation,
          size: item.label.size,
          packIndex: index,
          floorIds: item.label.floorIds.toSet(),
        ),
      );
    }
    final placed = placeLabels(
      candidates,
      PlaceLabelViewport(width: size.width, height: size.height),
      maps.selectedOverlayFloorIds,
    );
    // The halo is laid out for placed labels only; the fill is the measurement.
    for (final halo in [true, false]) {
      for (final index in placed) {
        final item = projected[index];
        final text = halo ? _placeText(item.label, _placeHalo) : fills[index];
        canvas.save();
        canvas.translate(item.viewportPoint.x, item.viewportPoint.y);
        canvas.rotate(item.label.rotation * math.pi / 180);
        text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
        canvas.restore();
        if (halo) text.dispose();
      }
    }
    for (final text in fills) {
      text.dispose();
    }
  }

  TextPainter _placeText(
    PreparedPlaceLabel label,
    TextStyle Function(double) style,
  ) => TextPainter(
    text: TextSpan(
      text: label.text,
      style: style(placeLabelFontSize(label.size)),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();

  TextStyle _placeFill(double fontSize) => TextStyle(
    fontSize: fontSize,
    fontWeight: FontWeight.w600,
    color: mapPlaceLabelColour.withValues(alpha: placeLabelOpacity),
  );

  TextStyle _placeHalo(double fontSize) => TextStyle(
    fontSize: fontSize,
    fontWeight: FontWeight.w600,
    foreground: Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _labelHaloWidth
      ..strokeJoin = StrokeJoin.round
      ..color = markerIcons.background.withValues(alpha: placeLabelOpacity),
  );

  bool _outlineShown(PreparedMarker marker) => outlineDrawn(
    marker.filterKey,
    hovered: marker.id == hoveredMarker,
    selected: marker.id == selectedMarker,
  );

  void _outline(Canvas canvas, ProjectedMapMarker projected) {
    if (projected.outline.isEmpty) return;
    final path = Path();
    for (var index = 0; index < projected.outline.length; index++) {
      final p = projected.outline[index];
      if (index == 0) {
        path.moveTo(p.x, p.y);
      } else {
        path.lineTo(p.x, p.y);
      }
    }
    path.close();
    final colour = projected.marker.id == selectedMarker
        ? mapSelectionColour
        : markerIcons.colourFor(projected.marker.filterKey);
    _fill.color = colour.withValues(alpha: projected.dimmed ? .035 : .16);
    canvas.drawPath(path, _fill);
    _edge.color = colour.withValues(
      alpha: projected.dimmed ? dimmedMarkerOpacity : 1,
    );
    canvas.drawPath(path, _edge);
  }

  /// Draws the name of an extract or transit right of its badge: a halo in the
  /// marker background colour, then the faction colour on top.
  void _name(Canvas canvas, Offset point, ProjectedMapMarker projected) {
    final marker = projected.marker;
    final faction = labelFactionFor(marker.filterKey);
    if (faction == null || marker.name.trim().isEmpty) return;
    final opacity = projected.dimmed ? dimmedMarkerOpacity : 1.0;
    const base = TextStyle(
      fontSize: _labelFontSize,
      fontWeight: FontWeight.w600,
    );
    final halo = markerIcons.background.withValues(alpha: opacity);
    final styles = [
      base.copyWith(
        foreground: Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = _labelHaloWidth
          ..strokeJoin = StrokeJoin.round
          ..color = halo,
      ),
      base.copyWith(
        color: mapExtractLabelColour(faction).withValues(alpha: opacity),
      ),
    ];
    final start =
        point.dx + markerIcons.geometry.selectedDiameter / 2 + _labelGap;
    for (final style in styles) {
      final text = TextPainter(
        text: TextSpan(text: marker.name, style: style),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: _labelMaxWidth);
      text.paint(canvas, Offset(start, point.dy - text.height / 2));
      text.dispose();
    }
  }

  void _badge(
    Canvas canvas,
    Offset point, {
    required String filterKey,
    required bool selected,
    required bool highlighted,
    required bool dimmed,
  }) => paintMarkerBadge(
    canvas,
    point,
    markerIcons,
    filterKey: filterKey,
    selected: selected,
    highlighted: highlighted,
    dimmed: dimmed,
    paints: _badgePaints,
  );

  @override
  SemanticsBuilderCallback get semanticsBuilder => (size) {
    final bounds = Offset.zero & size;
    final targets = <CustomPainterSemantics>[];
    for (final marker in maps.visibleMarkers()) {
      var rect = Rect.fromCircle(
        center: Offset(marker.viewportPoint.x, marker.viewportPoint.y),
        radius: 22,
      );
      if (_outlineShown(marker.marker)) {
        for (final vertex in marker.outline) {
          rect = rect.expandToInclude(Rect.fromLTWH(vertex.x, vertex.y, 1, 1));
        }
      }
      if (!bounds.overlaps(rect)) continue;
      targets.add(
        CustomPainterSemantics(
          rect: rect.intersect(bounds),
          properties: SemanticsProperties(
            label:
                '${marker.marker.name}, ${markerCategoryLabel(marker.marker.filterKey)}',
            button: true,
            selected: marker.marker.id == selectedMarker,
            textDirection: TextDirection.ltr,
            onTap: () => selectMarker(marker.marker.id),
          ),
        ),
      );
    }
    if (showPins) {
      for (final pin in pins) {
        final point = maps.projectPin(pin);
        if (point == null) continue;
        final rect = Rect.fromCircle(
          center: Offset(point.x, point.y),
          radius: 22,
        );
        if (!bounds.overlaps(rect)) continue;
        targets.add(
          CustomPainterSemantics(
            rect: rect.intersect(bounds),
            properties: SemanticsProperties(
              label: '${pin.label}, saved pin',
              button: true,
              selected: pin.id == selectedPin,
              textDirection: TextDirection.ltr,
              onTap: () => selectPin(pin.id),
            ),
          ),
        );
      }
    }
    return targets;
  };

  @override
  bool shouldRepaint(covariant _MapPainter oldDelegate) => true;
  @override
  bool shouldRebuildSemantics(covariant _MapPainter oldDelegate) => true;
}

/// One pressable row of the marker browser sheet: a title over a subtitle.
///
/// Takes its type and colours from the Ember theme, keeps at least
/// [EmberSize.row] of height (scaled with the text scaler) and is reachable
/// and activated from the keyboard like a button.
class MarkerBrowserRow extends StatelessWidget {
  /// Creates a row showing [title] over [subtitle] that calls [onTap] when
  /// pressed.
  const MarkerBrowserRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  /// The marker or pin name.
  final String title;

  /// The marker category, or `Saved pin`.
  final String subtitle;

  /// Called when the row is pressed or activated from the keyboard.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ember = context.ember;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: EmberSize.row * scale),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: EmberSpace.lg,
              vertical: EmberSpace.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: EmberType.body.copyWith(color: ember.ink)),
                Text(
                  subtitle,
                  style: EmberType.label.copyWith(color: ember.inkTertiary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
