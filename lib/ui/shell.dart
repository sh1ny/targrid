import 'dart:async';
import 'dart:ui' show ViewFocusEvent, ViewFocusState;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../application/app_services.dart';
import '../application/catalog_controller.dart';
import '../application/command_palette_results.dart';
import '../application/command_palette_sources.dart';
import '../application/live_map_data_controller.dart';
import '../application/local_progress_access.dart' show WriteScope;
import '../application/quest_list_session.dart';
import '../application/quest_tree_controller.dart' show QuestReady;
import '../application/progress_reader.dart';
import '../application/scan_coordinator.dart';
import '../domain/area_keys.dart';
import '../domain/catalog.dart';
import '../domain/map_session.dart';
import '../domain/raid_timers.dart';
import 'app_logo.dart';
import '../maps/marker_presentation.dart';
import 'command_palette.dart';
import 'import_dialog.dart';
import 'labels.dart';
import 'map_inspector.dart';
import 'map_screen.dart';
import 'map_workspace.dart' show MapCanvasCommand, MapWorkspaceState;
import 'quests/quest_inspector.dart';
import 'quests/quests_screen.dart';
import 'scanner_inspector.dart';
import 'scanner_screen.dart';
import 'settings/commit_field.dart';
import 'settings/map_artwork_settings.dart';
import 'settings/settings_page.dart';
import 'settings/settings_section.dart';
import 'stats_dialog.dart';
import 'shortcuts_sheet.dart';
import 'whats_new_dialog.dart';
import 'ember/theme_access.dart';
import 'ember/ember_icon.dart';
import 'ember/ember_popup_menu_item.dart';
import 'ember/ember_segments.dart';
import 'ember/ember_tokens.dart';
import 'ember/key_cap.dart';

part 'raid_timer_strip.dart';
part 'shell_area_descriptions.dart';
part 'shell_palette.dart';
part 'shell_rail.dart';
part 'shell_status_bar.dart';
part 'shell_top_bar.dart';

/// The application frame and its window-local navigation.
class BlackgridShell extends StatefulWidget {
  const BlackgridShell({super.key, required this.services});
  final AppServices services;
  @override
  State<BlackgridShell> createState() => _BlackgridShellState();
}

class _SettingsView {
  const _SettingsView({
    required this.backArea,
    this.opener,
    this.section,
    this.request = 0,
  });

  final _Workspace backArea;
  final FocusNode? opener;
  final SettingsSection? section;
  final int request;

  _SettingsView retarget(SettingsSection section) => _SettingsView(
    backArea: backArea,
    opener: opener,
    section: section,
    request: request + 1,
  );
}

class _BlackgridShellState extends State<BlackgridShell>
    with WidgetsBindingObserver {
  final _questScreen = GlobalKey<QuestsScreenState>();
  final _mapWorkspace = GlobalKey<MapWorkspaceState>();
  final _questView = ValueNotifier(QuestView.list);
  late final _questList = QuestListSession(quests: widget.services.questTree);
  bool _watchingQuestMaps = false;
  (String?, bool)? _questMapInventory;

  void _selectQuestView(QuestView view) {
    if (_questView.value == view) return;
    ++_navigationRevision;
    if (_area != _Workspace.quests ||
        (!_onQuestProgress && view != QuestView.progress)) {
      _questView.value = view;
      return;
    }
    final losingInspectorFocus =
        view == QuestView.progress && _inspectorScope.hasFocus;
    setState(() {
      _questView.value = view;
      _inspectorVisible = _inspectorOpen;
    });
    if (losingInspectorFocus) {
      _restoreFocus(null);
    } else if (_settings == null && _inspectorCoversWorkspace) {
      _focusOverlay();
    }
  }

  void _findQuest() {
    final screen = _questScreen.currentState;
    if (screen == null || !_canFindQuest) return;
    if (_onQuestProgress && _isOverlay && _inspectorOpen) {
      // The requested Tree search needs the area that the restored sheet
      // would cover. Don't restore focus to the previous sheet opener.
      _inspectorOpen = false;
      _inspectorVisible = false;
      _inspectorOpener = null;
      _questInspectorOpener = null;
    }
    screen.focusSearch();
  }

  void _openQuestInList(String id, WriteScope scope, QuestView shownView) {
    final quests = widget.services.questTree;
    if (_area != _Workspace.quests ||
        _settings != null ||
        _questView.value != shownView ||
        shownView == QuestView.list ||
        quests.selectedId != id ||
        !_inspectorShown) {
      return;
    }
    final revision = _navigationRevision + 1;
    if (!_questList.openQuestInList(
      id,
      scope,
      isCurrent: () =>
          mounted &&
          revision == _navigationRevision &&
          _area == _Workspace.quests &&
          _questView.value == QuestView.list &&
          _settings == null &&
          !_x22Open &&
          _windowFocused &&
          _frameRouteCurrent &&
          !_inspectorCoversWorkspace,
    )) {
      return;
    }
    _selectQuestView(QuestView.list);
    if (_isOverlay) {
      setState(() {
        _inspectorOpen = false;
        _questInspectorOpener = null;
        _inspectorOpener = null;
      });
    }
  }

  void _syncQuestMaps() {
    final maps = widget.services.maps;
    final pack = maps.pack;
    final loading = maps.inventoryLoading;
    final inventory = (pack?.version, loading);
    if (inventory == _questMapInventory) return;
    _questMapInventory = inventory;
    unawaited(_questList.updateMapInventory(pack, loading: loading));
  }

  final _areaScopes = {
    for (final area in _Workspace.values)
      area: FocusScopeNode(
        debugLabel: 'Workspace ${area.index}',
        traversalEdgeBehavior: TraversalEdgeBehavior.parentScope,
      ),
  };
  final _mapInspector =
      ValueNotifier<({MapInspectorTab tab, MarkerPresentation? marker})>((
        tab: MapInspectorTab.raid,
        marker: null,
      ));
  final _mapTabFocus = {
    for (final tab in MapInspectorTab.values)
      tab: FocusNode(debugLabel: 'Map inspector ${tab.label}'),
  };
  final _mapCanvasFocus = FocusNode(debugLabel: 'Native map workspace');
  bool _utilityDialogOpen = false;
  FocusNode? _inspectorOpener;
  (String, QuestView, GameMode)? _questInspectorOpener;
  ({String id, GameMode mode})? _treeFocusOnExit;
  var _area = _Workspace.map;
  bool _inspectorOpen = false;
  bool _inspectorVisible = false;
  bool _wasOverlay = false;
  bool _inspectorInitialized = false;
  final _inspectorScope = FocusScopeNode(
    traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
  );
  final _markerSearchFocus = FocusNode(debugLabel: 'Find markers');
  final _searchOpener = FocusNode(debugLabel: 'Search');
  final _settingsScope = FocusScopeNode(debugLabel: 'Settings region');
  bool _x22Open = false;
  int _navigationRevision = 0;
  bool _windowFocused = true;
  final _inspectorFocus = FocusNode(debugLabel: 'Inspector toggle');
  final _rootFocus = FocusNode(debugLabel: 'Targrid');
  final _settingsFlush = SettingsFlushController();
  _SettingsView? _settings;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.services.artwork != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_offerMapArtwork());
      });
    }
  }

  Future<void> _offerMapArtwork() async {
    final artwork = widget.services.artwork!;
    if (!await artwork.shouldOfferDownload() || !mounted) return;
    final download = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Download map artwork?'),
        content: const Text(mapArtworkHosts),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Download maps'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    final remembered = await artwork.rememberPrompt();
    if (!mounted) return;
    final message = artwork.message;
    if (!remembered && message != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
    if (download == true) {
      _openSettings(section: SettingsSection.maps);
      unawaited(artwork.install());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_inspectorInitialized) {
      _inspectorInitialized = true;
      _wasOverlay = _isOverlay;
      _inspectorOpen = !_wasOverlay;
      _inspectorVisible = _inspectorOpen;
      if (_inspectorOpen) _inspectorOpener = _inspectorFocus;
    }
  }

  bool get _isOverlay => MediaQuery.sizeOf(context).width <= 1080;
  bool get _onQuestProgress =>
      _area == _Workspace.quests && _questView.value == QuestView.progress;
  bool get _inspectorSupported => !_onQuestProgress;
  bool get _inspectorShown => _inspectorSupported && _inspectorOpen;
  bool get _inspectorCoversWorkspace => _inspectorShown && _isOverlay;
  bool get _canToggleInspector => _settings == null && _inspectorSupported;
  bool get _canFindQuest =>
      _area == _Workspace.quests &&
      _settings == null &&
      !_inspectorCoversWorkspace &&
      widget.services.questTree.areaState is QuestReady;

  @override
  void didChangeViewFocus(ViewFocusEvent event) {
    if (event.viewId == View.of(context).viewId) {
      _windowFocused = event.state == ViewFocusState.focused;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_watchingQuestMaps) widget.services.maps.removeListener(_syncQuestMaps);
    _questList.dispose();
    _questView.dispose();
    _markerSearchFocus.dispose();
    _searchOpener.dispose();
    _settingsScope.dispose();
    _mapInspector.dispose();
    for (final node in _mapTabFocus.values) {
      node.dispose();
    }
    _mapCanvasFocus.dispose();
    _inspectorFocus.dispose();
    _rootFocus.dispose();
    _inspectorScope.dispose();
    for (final scope in _areaScopes.values) {
      scope.dispose();
    }
    super.dispose();
  }

  FocusNode _focusInspectorDefault() {
    final tab = _area.inspectorFocus(this);
    final target = tab?.context;
    if (tab != null && target != null && tab.canRequestFocus) {
      tab.requestFocus();
      unawaited(Scrollable.ensureVisible(target));
      return tab;
    }
    final first =
        FocusTraversalGroup.of(context).findFirstFocus(_inspectorScope) ??
        _inspectorScope;
    first.requestFocus();
    return first;
  }

  void _focusOverlay({bool keepInspectorFocus = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          _inspectorCoversWorkspace &&
          !_x22Open &&
          _settings == null &&
          (!keepInspectorFocus || !_inspectorScope.hasFocus)) {
        _focusInspectorDefault();
      }
    });
  }

  void _mapExtractRevealed() {
    if (_area == _Workspace.map && _inspectorOpen && _isOverlay) {
      _setInspectorOpen(false, destination: _mapCanvasFocus);
    }
  }

  void _showMapFilters(FocusNode opener) {
    _questInspectorOpener = null;
    _inspectorOpener = opener;
    _mapInspector.value = (
      tab: MapInspectorTab.markers,
      marker: _mapInspector.value.marker,
    );
    _setInspectorOpen(true, focusOverlay: false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _markerSearchFocus.context;
      if (mounted &&
          _inspectorOpen &&
          _area == _Workspace.map &&
          _mapInspector.value.tab == MapInspectorTab.markers &&
          _settings == null &&
          target != null) {
        _markerSearchFocus.requestFocus();
        unawaited(Scrollable.ensureVisible(target));
      }
    });
  }

  void _showQuestDetails(String questId) {
    _questInspectorOpener = (
      questId,
      _questView.value,
      widget.services.questTree.mode,
    );
    _inspectorOpener = _inspectorFocus;
    _setInspectorOpen(true);
  }

  void _setInspectorOpen(
    bool open, {
    FocusNode? destination,
    bool focusOverlay = true,
  }) {
    ++_navigationRevision;
    setState(() {
      _inspectorOpen = open;
      if (open) _inspectorVisible = true;
    });
    if (open) {
      if (focusOverlay && _isOverlay) _focusOverlay();
      return;
    }
    final quest = _questInspectorOpener;
    final opener = _inspectorOpener;
    _questInspectorOpener = null;
    _inspectorOpener = null;
    _restoreFocus(
      opener,
      quest: quest?.$1,
      questView: quest?.$2 ?? QuestView.tree,
      questMode: quest?.$3,
      destination: destination,
    );
  }

  void _toggleInspector() {
    if (!_canToggleInspector) return;
    if (!_inspectorOpen) _inspectorOpener = _inspectorFocus;
    _setInspectorOpen(!_inspectorOpen);
  }

  void _openSettings({SettingsSection? section, FocusNode? opener}) {
    final open = _settings;
    if (open != null) {
      if (section != null) setState(() => _settings = open.retarget(section));
      if (section != null) ++_navigationRevision;
      return;
    }
    _rememberTreeFocus();
    ++_navigationRevision;
    setState(
      () => _settings = _SettingsView(
        backArea: _area,
        opener: opener ?? FocusManager.instance.primaryFocus,
        section: section,
        request: section == null ? 0 : 1,
      ),
    );
  }

  void _closeSettings({_Workspace? area}) {
    final open = _settings;
    if (open == null) return;
    ++_navigationRevision;
    unawaited(_settingsFlush.flush());
    setState(() {
      _area = area ?? open.backArea;
      _settings = null;
    });
    if (area == null || area == open.backArea) {
      if (_area == _Workspace.quests) _treeFocusOnExit = null;
      _restoreFocus(open.opener);
    } else {
      _restoreAreaFocus(area);
    }
  }

  void _restoreFocus(
    FocusNode? opener, {
    String? quest,
    QuestView questView = QuestView.tree,
    GameMode? questMode,
    FocusNode? destination,
    bool inSettings = false,
    bool revealQuest = true,
    ValueChanged<FocusNode>? onTarget,
  }) {
    final revision = _navigationRevision;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !_windowFocused ||
          revision != _navigationRevision ||
          _x22Open ||
          !_frameRouteCurrent ||
          (_settings != null && !inSettings)) {
        return;
      }
      if (quest != null &&
          _area == _Workspace.quests &&
          _questView.value == questView) {
        final screen = _questScreen.currentState;
        final mode = widget.services.questTree.mode;
        if (questView == QuestView.list && screen != null) {
          screen.restoreListFocus(questMode == mode ? quest : null);
          return;
        }
        if ((questMode == null || questMode == mode) &&
            screen?.restoreQuestFocus(quest, reveal: revealQuest) == true) {
          return;
        }
      }
      final covered = _inspectorCoversWorkspace;
      if (destination != null &&
          destination.context != null &&
          destination.canRequestFocus &&
          !covered &&
          _area == _Workspace.map) {
        destination.requestFocus();
        return;
      }
      final settingsOpen = _settings != null;
      // Detached openers can still report their cached ancestors.
      if (opener != null &&
          opener.parent != null &&
          opener.canRequestFocus &&
          opener.ancestors.contains(_rootFocus) &&
          (settingsOpen ||
              !covered ||
              !opener.ancestors.contains(_area.defaultFocus(this)))) {
        onTarget?.call(opener);
        opener.requestFocus();
      } else if (settingsOpen) {
        onTarget?.call(_settingsScope);
        _settingsScope.requestFocus();
      } else if (covered) {
        final tab = _focusInspectorDefault();
        onTarget?.call(tab);
      } else {
        final target = _area.defaultFocus(this);
        onTarget?.call(target);
        target.requestFocus();
      }
    });
  }

  void _rememberTreeFocus() {
    if (_area != _Workspace.quests) return;
    final quests = widget.services.questTree;
    final id = quests.focusedId;
    _treeFocusOnExit =
        _questView.value == QuestView.tree &&
            _questScreen.currentState?.graphHasFocus == true &&
            id != null
        ? (id: id, mode: quests.mode)
        : null;
  }

  void _restoreAreaFocus(_Workspace area, {FocusNode? opener}) {
    final covered = _inspectorCoversWorkspace;
    final treeFocus =
        area == _Workspace.quests &&
            _questView.value == QuestView.tree &&
            !covered
        ? _treeFocusOnExit
        : null;
    if (area == _Workspace.quests) _treeFocusOnExit = null;
    if (treeFocus != null) {
      _restoreFocus(
        opener,
        quest: treeFocus.id,
        questMode: treeFocus.mode,
        revealQuest: false,
      );
    } else if (opener == null || covered) {
      _restoreFocus(opener);
    }
  }

  void _selectArea(_Workspace area, {FocusNode? opener}) {
    if (area == _Workspace.quests && !_watchingQuestMaps) {
      _watchingQuestMaps = true;
      widget.services.maps.addListener(_syncQuestMaps);
      _syncQuestMaps();
    }
    if (_settings != null) {
      _closeSettings(area: area);
    } else if (area != _area) {
      _rememberTreeFocus();
      _questInspectorOpener = null;
      ++_navigationRevision;
      setState(() => _area = area);
      _restoreAreaFocus(area, opener: opener);
    }
  }

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    if (!_windowFocused ||
        _x22Open ||
        !_frameRouteCurrent ||
        event is KeyUpEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape &&
        (_settings != null ||
            (_inspectorShown && (_isOverlay || _inspectorScope.hasFocus)))) {
      if (event is KeyDownEvent) {
        if (_settings != null) {
          _closeSettings();
        } else {
          _setInspectorOpen(false);
        }
      }
      return KeyEventResult.handled;
    }
    final hardware = HardwareKeyboard.instance;
    if (event is! KeyDownEvent ||
        hardware.isAltPressed ||
        hardware.isMetaPressed) {
      return KeyEventResult.ignored;
    }
    if (!hardware.isControlPressed &&
        (event.character == '?' ||
            key.keyLabel == '?' ||
            (hardware.isShiftPressed && key == LogicalKeyboardKey.slash))) {
      if (_editorHasFocus || !_canOpenFloat) return KeyEventResult.ignored;
      unawaited(_openShortcuts(FocusManager.instance.primaryFocus));
      return KeyEventResult.handled;
    }
    if (hardware.isShiftPressed) return KeyEventResult.ignored;
    if (hardware.isControlPressed) {
      if (key == LogicalKeyboardKey.keyK) {
        if (!_canOpenFloat) return KeyEventResult.ignored;
        unawaited(_openPalette());
      } else if (key == LogicalKeyboardKey.keyF && _canFindQuest) {
        _findQuest();
      } else {
        return KeyEventResult.ignored;
      }
      return KeyEventResult.handled;
    }
    if (_editorHasFocus) return KeyEventResult.ignored;
    if (_RailItem.forKey(key) case final item?) {
      _railAction(item);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyI && _canToggleInspector) {
      _toggleInspector();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  bool get _editorHasFocus {
    final focus = FocusManager.instance.primaryFocus?.context;
    return focus?.widget is EditableText ||
        focus?.findAncestorWidgetOfExactType<EditableText>() != null ||
        focus?.findAncestorWidgetOfExactType<TextField>() != null;
  }

  _RailItem get _currentRail =>
      _settings != null ? _RailItem.settings : _area.rail;

  void _railAction(_RailItem item, [FocusNode? opener]) {
    if (item.comingLater) return;
    if (item == _RailItem.settings) {
      _openSettings(opener: opener);
    } else if (item.showUtility case final show?) {
      show(this, opener!);
    } else {
      _selectArea(_Workspace.forRail(item), opener: opener);
    }
  }

  Future<void> _openUtility(
    Future<void> Function() show,
    FocusNode opener, {
    bool restoreInSettings = false,
  }) async {
    ++_navigationRevision;
    setState(() => _utilityDialogOpen = true);
    try {
      await show();
    } finally {
      if (mounted) {
        setState(() => _utilityDialogOpen = false);
        _restoreFocus(opener, inSettings: restoreInSettings);
      }
    }
  }

  void _reportMarkerWithoutBubble(MarkerPresentation? marker) {
    if (!mounted) return;
    final current = _mapInspector.value;
    if (marker?.text != current.marker?.text) {
      _mapInspector.value = (tab: current.tab, marker: marker);
    }
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: _rootFocus,
    autofocus: true,
    onKeyEvent: _key,
    child: Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            ValueListenableBuilder(
              valueListenable: _questView,
              builder: (context, view, _) => _ShellTopBar(
                services: widget.services,
                area: _currentRail.label,
                hasViews: _settings == null && _area.hasViews,
                questView: view,
                onQuestView: _selectQuestView,
                searchOpener: _searchOpener,
                onSearch: () => unawaited(_openPalette(opener: _searchOpener)),
                onOpenTimers: () =>
                    _openSettings(section: SettingsSection.raidTimers),
                inspectorFocus: _inspectorFocus,
                showInspector: _settings != null || _inspectorSupported,
                inspectorOpen: _inspectorShown,
                onInspector: _canToggleInspector ? _toggleInspector : null,
              ),
            ),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ListenableBuilder(
                    listenable: widget.services.releaseAwareness,
                    builder: (context, _) => _ShellRail(
                      current: _currentRail,
                      activate: _railAction,
                      unreadNews:
                          widget.services.releaseAwareness.hasUnreadNotes,
                    ),
                  ),
                  Expanded(
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: Visibility(
                            visible: _settings == null,
                            maintainState: true,
                            maintainAnimation: true,
                            child: _main(),
                          ),
                        ),
                        if (_settings case final settings?)
                          Positioned.fill(
                            child: FocusScope(
                              node: _settingsScope,
                              child: SettingsPage(
                                services: widget.services,
                                alerts: widget.services.alerts,
                                screenshotCleanup:
                                    widget.services.screenshotCleanup,
                                backLabel:
                                    'Back to ${settings.backArea.rail.label}',
                                onBack: _closeSettings,
                                flush: _settingsFlush,
                                section: settings.section,
                                request: settings.request,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            ListenableBuilder(
              listenable: widget.services.scanner,
              builder: (context, _) => widget.services.scanner.error == null
                  ? const SizedBox.shrink()
                  : Text(
                      widget.services.scanner.error!,
                      key: const Key('status-live-scan-error'),
                    ),
            ),
            _ShellStatusBar(
              services: widget.services,
              openSettings: (section) => _openSettings(section: section),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _main() => LayoutBuilder(
    builder: (context, constraints) {
      final overlay = _isOverlay;
      _inspectorScope.traversalEdgeBehavior = overlay
          ? TraversalEdgeBehavior.closedLoop
          : TraversalEdgeBehavior.parentScope;
      if (overlay != _wasOverlay) {
        _wasOverlay = overlay;
        if (_inspectorCoversWorkspace) _focusOverlay(keepInspectorFocus: true);
      }
      final panelWidth = overlay
          ? (constraints.maxWidth * .86).clamp(0.0, EmberSize.inspector)
          : EmberSize.inspector;
      final shown = _inspectorShown;
      final covered = shown && overlay;
      return Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.only(
                right: shown && !overlay ? panelWidth : 0,
              ),
              child: IndexedStack(
                index: _Workspace.values.indexOf(_area),
                children: [
                  for (final area in _Workspace.values)
                    _mountedArea(
                      area,
                      covered,
                      area == _Workspace.scanner
                          ? Padding(
                              padding: const EdgeInsets.all(14),
                              child: area.content(this),
                            )
                          : area.content(this),
                    ),
                ],
              ),
            ),
          ),
          if (covered)
            Positioned.fill(
              child: GestureDetector(
                key: const Key('inspector-scrim'),
                onTap: () => _setInspectorOpen(false),
                child: ColoredBox(color: context.ember.scrim),
              ),
            ),
          if (_inspectorSupported)
            AnimatedPositioned(
              top: 0,
              bottom: 0,
              right: shown ? 0 : -panelWidth,
              width: panelWidth,
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : EmberMotion.panel,
              curve: EmberMotion.panelEase,
              onEnd: () {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted && !_inspectorOpen && _inspectorVisible) {
                    setState(() => _inspectorVisible = false);
                  }
                });
              },
              child: Offstage(
                offstage: !_inspectorVisible,
                child: FocusScope(
                  node: _inspectorScope,
                  canRequestFocus: shown,
                  descendantsAreFocusable: shown,
                  descendantsAreTraversable: shown,
                  child: DecoratedBox(
                    key: const Key('shell-inspector'),
                    decoration: BoxDecoration(
                      color: context.ember.panel,
                      border: Border(
                        left: BorderSide(color: context.ember.hairline),
                      ),
                      boxShadow: !overlay
                          ? null
                          : Theme.of(context).brightness == Brightness.dark
                          ? EmberShadows.floatDark
                          : EmberShadows.floatLight,
                    ),
                    child: _inspectorVisible
                        ? _area.inspector(this, context, covered)
                        : const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );

  Widget _mountedArea(_Workspace area, bool covered, Widget child) =>
      Visibility(
        visible: _area == area,
        maintainState: true,
        maintainAnimation: true,
        child: ExcludeFocus(
          excluding: covered,
          child: FocusScope(node: area.defaultFocus(this), child: child),
        ),
      );
}
