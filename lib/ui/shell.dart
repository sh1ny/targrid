import 'dart:async';
import 'dart:ui' show ViewFocusEvent, ViewFocusState;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../application/app_services.dart';
import '../application/catalog_controller.dart';
import '../application/command_palette_results.dart';
import '../application/command_palette_sources.dart';
import '../application/live_map_data_controller.dart';
import '../application/quest_tree_controller.dart' show QuestReady;
import '../application/progress_reader.dart';
import '../application/scan_coordinator.dart';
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
import 'ember/ember_tokens.dart';
import 'ember/key_cap.dart';

part 'raid_timer_strip.dart';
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

  final int backArea;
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
  static const _questsArea = 2;
  final _questScreen = GlobalKey<QuestsScreenState>();
  final _mapWorkspace = GlobalKey<MapWorkspaceState>();
  final _questProgress = ValueNotifier(false);
  final _areaScopes = List.generate(
    3,
    (i) => FocusScopeNode(
      debugLabel: 'Workspace $i',
      traversalEdgeBehavior: TraversalEdgeBehavior.parentScope,
    ),
  );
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
  String? _questInspectorOpener;
  int _area = 0;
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

  @override
  void didChangeViewFocus(ViewFocusEvent event) {
    if (event.viewId == View.of(context).viewId) {
      _windowFocused = event.state == ViewFocusState.focused;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _questProgress.dispose();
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
    for (final scope in _areaScopes) {
      scope.dispose();
    }
    super.dispose();
  }

  FocusNode _focusInspectorDefault() {
    final tab = _area == 0 ? _mapTabFocus[_mapInspector.value.tab] : null;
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
          _inspectorOpen &&
          !_x22Open &&
          _isOverlay &&
          _settings == null &&
          (!keepInspectorFocus || !_inspectorScope.hasFocus)) {
        _focusInspectorDefault();
      }
    });
  }

  void _mapExtractRevealed() {
    if (_area == 0 && _inspectorOpen && _isOverlay) {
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
          _area == 0 &&
          _mapInspector.value.tab == MapInspectorTab.markers &&
          _settings == null &&
          target != null) {
        _markerSearchFocus.requestFocus();
        unawaited(Scrollable.ensureVisible(target));
      }
    });
  }

  void _showQuestDetails(String questId) {
    _questInspectorOpener = questId;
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
    _restoreFocus(opener, quest: quest, destination: destination);
  }

  void _toggleInspector() {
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

  void _closeSettings({int? area}) {
    final open = _settings;
    if (open == null) return;
    ++_navigationRevision;
    unawaited(_settingsFlush.flush());
    setState(() {
      _area = area ?? open.backArea;
      _settings = null;
    });
    _restoreFocus(area == null || area == open.backArea ? open.opener : null);
  }

  void _restoreFocus(
    FocusNode? opener, {
    String? quest,
    FocusNode? destination,
    bool inSettings = false,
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
          _area == _questsArea &&
          _questScreen.currentState?.restoreQuestFocus(quest) == true) {
        return;
      }
      final covered = _inspectorOpen && _isOverlay;
      if (destination != null &&
          destination.context != null &&
          destination.canRequestFocus &&
          !covered &&
          _area == 0) {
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
              !opener.ancestors.contains(_areaScopes[_area]))) {
        onTarget?.call(opener);
        opener.requestFocus();
      } else if (settingsOpen) {
        onTarget?.call(_settingsScope);
        _settingsScope.requestFocus();
      } else if (covered) {
        final tab = _focusInspectorDefault();
        onTarget?.call(tab);
      } else {
        onTarget?.call(_areaScopes[_area]);
        _areaScopes[_area].requestFocus();
      }
    });
  }

  void _selectArea(int area, {FocusNode? opener}) {
    if (_settings != null) {
      _closeSettings(area: area);
    } else if (area != _area) {
      _questInspectorOpener = null;
      ++_navigationRevision;
      setState(() => _area = area);
      if (opener == null || (_inspectorOpen && _isOverlay)) {
        _restoreFocus(opener);
      }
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
            (_inspectorOpen && (_isOverlay || _inspectorScope.hasFocus)))) {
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
      } else if (key == LogicalKeyboardKey.keyF &&
          _area == _questsArea &&
          _settings == null &&
          (!_isOverlay || !_inspectorOpen)) {
        _questScreen.currentState?.focusSearch();
      } else {
        return KeyEventResult.ignored;
      }
      return KeyEventResult.handled;
    }
    if (_editorHasFocus) return KeyEventResult.ignored;
    switch (key) {
      case LogicalKeyboardKey.digit1:
        _selectArea(0);
      case LogicalKeyboardKey.digit2:
        _selectArea(1);
      case LogicalKeyboardKey.digit4:
        _selectArea(_questsArea);
      case LogicalKeyboardKey.comma:
        _openSettings();
      case LogicalKeyboardKey.keyI when _settings == null:
        _toggleInspector();
      case LogicalKeyboardKey.digit3 ||
          LogicalKeyboardKey.digit5 ||
          LogicalKeyboardKey.digit6:
        break;
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  bool get _editorHasFocus {
    final focus = FocusManager.instance.primaryFocus?.context;
    return focus?.widget is EditableText ||
        focus?.findAncestorWidgetOfExactType<EditableText>() != null ||
        focus?.findAncestorWidgetOfExactType<TextField>() != null;
  }

  _RailItem get _currentRail => _settings != null
      ? _RailItem.settings
      : switch (_area) {
          1 => _RailItem.scanner,
          _questsArea => _RailItem.quests,
          _ => _RailItem.map,
        };

  void _railAction(_RailItem item, FocusNode opener) {
    switch (item) {
      case _RailItem.map:
        _selectArea(0, opener: opener);
      case _RailItem.scanner:
        _selectArea(1, opener: opener);
      case _RailItem.quests:
        _selectArea(_questsArea, opener: opener);
      case _RailItem.stats:
        unawaited(
          _openUtility(
            () => showStats(context, widget.services.localStats),
            opener,
          ),
        );
      case _RailItem.import:
        unawaited(
          _openUtility(
            () => showLegacyImport(context, widget.services),
            opener,
          ),
        );
      case _RailItem.whatsNew:
        if (_canOpenFloat) {
          unawaited(
            _openUtility(
              () => showWhatsNew(context, widget.services.releaseAwareness),
              opener,
              restoreInSettings: true,
            ),
          );
        }
      case _RailItem.settings:
        _openSettings(opener: opener);
      default:
        break;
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
              valueListenable: _questProgress,
              builder: (context, progress, _) => _ShellTopBar(
                services: widget.services,
                area: _settings == null ? _areaName(_area) : 'Settings',
                questProgress: progress,
                onQuestProgress: (value) => _questProgress.value = value,
                searchOpener: _searchOpener,
                onSearch: () => unawaited(_openPalette(opener: _searchOpener)),
                onOpenTimers: () =>
                    _openSettings(section: SettingsSection.raidTimers),
                inspectorFocus: _inspectorFocus,
                inspectorOpen: _inspectorOpen,
                onInspector: _settings == null ? _toggleInspector : null,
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
                                    'Back to ${_areaName(settings.backArea)}',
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
        if (overlay && _inspectorOpen) _focusOverlay(keepInspectorFocus: true);
      }
      final panelWidth = overlay
          ? (constraints.maxWidth * .86).clamp(0.0, EmberSize.inspector)
          : EmberSize.inspector;
      final covered = _inspectorOpen && overlay;
      return Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                14,
                14,
                _inspectorOpen && !overlay ? panelWidth + 14 : 14,
                14,
              ),
              child: IndexedStack(
                index: _area,
                children: [
                  _mountedArea(
                    0,
                    covered,
                    MapScreen(
                      key: const PageStorageKey('map'),
                      services: widget.services,
                      onOpenMapsSettings: () =>
                          _openSettings(section: SettingsSection.maps),
                      onShowFilters: _showMapFilters,
                      onOpenScanner: () => _selectArea(1),
                      showAnswer: !_utilityDialogOpen,
                      onMarkerWithoutBubble: _reportMarkerWithoutBubble,
                      canvasFocus: _mapCanvasFocus,
                      hasViewFocus: () => _windowFocused,
                      workspaceKey: _mapWorkspace,
                    ),
                  ),
                  _mountedArea(
                    1,
                    covered,
                    ScannerScreen(
                      key: const PageStorageKey('scanner'),
                      services: widget.services,
                      showAnswer: !_utilityDialogOpen,
                    ),
                  ),
                  _mountedArea(
                    _questsArea,
                    covered,
                    QuestsScreen(
                      key: _questScreen,
                      controller: widget.services.questTree,
                      pictures: widget.services.pictures,
                      progress: _questProgress,
                      onOpenItemData: () =>
                          _openSettings(section: SettingsSection.itemData),
                      onShowDetails: _showQuestDetails,
                    ),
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
          AnimatedPositioned(
            top: 0,
            bottom: 0,
            right: _inspectorOpen ? 0 : -panelWidth,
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
                canRequestFocus: _inspectorOpen,
                descendantsAreFocusable: _inspectorOpen,
                descendantsAreTraversable: _inspectorOpen,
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
                      ? switch (_area) {
                          1 => ScannerInspector(services: widget.services),
                          _questsArea => Material(
                            color: context.ember.panel,
                            child: QuestInspector(
                              controller: widget.services.questTree,
                              pictures: widget.services.pictures,
                              onOpenQuest: (id) {
                                if (covered) _setInspectorOpen(false);
                                _questScreen.currentState?.openQuest(id);
                              },
                            ),
                          ),
                          _ => ValueListenableBuilder(
                            valueListenable: _mapInspector,
                            builder: (context, use, _) => MapInspector(
                              services: widget.services,
                              tab: use.tab,
                              onTab: (tab) => _mapInspector.value = (
                                tab: tab,
                                marker: use.marker,
                              ),
                              markerWithoutBubble: use.marker,
                              markerSearchFocus: _markerSearchFocus,
                              tabFocus: _mapTabFocus,
                              onExtractRevealed: _mapExtractRevealed,
                            ),
                          ),
                        }
                      : const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );

  Widget _mountedArea(int index, bool covered, Widget child) => Visibility(
    visible: _area == index,
    maintainState: true,
    maintainAnimation: true,
    child: ExcludeFocus(
      excluding: covered,
      child: FocusScope(node: _areaScopes[index], child: child),
    ),
  );

  String _areaName(int area) => switch (area) {
    1 => 'Scanner',
    _questsArea => 'Quests',
    _ => 'Map',
  };
}
