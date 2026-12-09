import 'dart:async';
import 'dart:ui' show ViewFocusEvent, ViewFocusState;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../application/app_services.dart';
import '../application/scan_coordinator.dart';
import '../domain/catalog.dart';
import '../domain/raid_timers.dart';
import 'app_logo.dart';
import 'answer_strip.dart';
import 'import_dialog.dart';
import 'labels.dart';
import 'map_inspector.dart';
import 'map_screen.dart';
import 'quests/quest_inspector.dart';
import 'quests/quests_screen.dart';
import 'scanner_inspector.dart';
import 'scanner_screen.dart';
import 'settings/commit_field.dart';
import 'settings/map_artwork_settings.dart';
import 'settings/settings_page.dart';
import 'settings/settings_section.dart';
import 'stats_dialog.dart';
import 'top_item_search.dart';
import 'ember/theme_access.dart';
import 'ember/ember_tokens.dart';

part 'raid_timer_strip.dart';
part 'shell_rail.dart';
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
  final _questProgress = ValueNotifier(false);
  final _areaScopes = List.generate(
    3,
    (i) => FocusScopeNode(debugLabel: 'Workspace $i'),
  );
  MapInspectorTab _mapTab = MapInspectorTab.raid;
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
  final _query = TextEditingController();
  final _searchFocus = FocusNode(debugLabel: 'Item search');
  final _searchOpener = FocusNode(debugLabel: 'Compact search');
  final _searchKey = GlobalKey();
  bool _compactSearch = false;
  bool _windowFocused = true;
  final _inspectorFocus = FocusNode(debugLabel: 'Inspector toggle');
  final _rootFocus = FocusNode(debugLabel: 'Targrid');
  final _settingsFlush = SettingsFlushController();
  _SettingsView? _settings;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _query.text = widget.services.selection.query;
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
    _query.dispose();
    _searchFocus.dispose();
    _searchOpener.dispose();
    _inspectorFocus.dispose();
    _rootFocus.dispose();
    _inspectorScope.dispose();
    for (final scope in _areaScopes) {
      scope.dispose();
    }
    super.dispose();
  }

  void _focusOverlay() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _inspectorOpen && _isOverlay && _settings == null) {
        final first = FocusTraversalGroup.of(context)
            .findFirstFocus(_inspectorScope);
        (first ?? _inspectorScope).requestFocus();
      }
    });
  }

  void _showQuestDetails(String questId) {
    _questInspectorOpener = questId;
    _inspectorOpener = _inspectorFocus;
    _setInspectorOpen(true);
  }

  void _setInspectorOpen(bool open) {
    setState(() {
      _inspectorOpen = open;
      if (open) _inspectorVisible = true;
    });
    if (open) {
      if (_isOverlay) _focusOverlay();
      return;
    }
    final quest = _questInspectorOpener;
    final opener = _inspectorOpener;
    _questInspectorOpener = null;
    _inspectorOpener = null;
    _restoreFocus(opener, quest: quest);
  }

  void _toggleInspector() {
    if (!_inspectorOpen) _inspectorOpener = _inspectorFocus;
    _setInspectorOpen(!_inspectorOpen);
  }

  void _openSettings({SettingsSection? section, FocusNode? opener}) {
    final open = _settings;
    if (open != null) {
      if (section != null) setState(() => _settings = open.retarget(section));
      return;
    }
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
    unawaited(_settingsFlush.flush());
    setState(() {
      _area = area ?? open.backArea;
      _settings = null;
    });
    _restoreFocus(area == null || area == open.backArea ? open.opener : null);
  }

  void _restoreFocus(FocusNode? opener, {String? quest}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _settings != null) return;
      if (quest != null &&
          _area == _questsArea &&
          _questScreen.currentState?.restoreQuestFocus(quest) == true) {
        return;
      }
      final covered = _inspectorOpen && _isOverlay;
      if (opener != null &&
          opener.context != null &&
          opener.canRequestFocus &&
          opener.ancestors.contains(_rootFocus) &&
          (!covered || !opener.ancestors.contains(_areaScopes[_area]))) {
        opener.requestFocus();
      } else if (covered) {
        final first = FocusTraversalGroup.of(context)
            .findFirstFocus(_inspectorScope);
        (first ?? _inspectorScope).requestFocus();
      } else {
        _areaScopes[_area].requestFocus();
      }
    });
  }

  void _selectArea(int area, {FocusNode? opener}) {
    if (_settings != null) {
      _closeSettings(area: area);
    } else if (area != _area) {
      _questInspectorOpener = null;
      setState(() => _area = area);
      if (opener == null || (_inspectorOpen && _isOverlay)) {
        _restoreFocus(opener);
      }
    }
  }

  void _pickedItem() =>
      _selectArea((_settings?.backArea ?? _area) == 0 ? 0 : 1);

  void _showSearch() {
    if (!_compactSearch) {
      _searchFocus.requestFocus();
      return;
    }
    final opener = FocusManager.instance.primaryFocus;
    unawaited(
      showDialog<bool>(
        context: context,
        builder: (context) =>
            _CompactSearch(services: widget.services, query: _query),
      ).then((picked) {
        if (!mounted) return;
        if (picked == true) _pickedItem();
        if (picked != true &&
            opener != null &&
            opener.context != null &&
            opener.canRequestFocus) {
          opener.requestFocus();
        }
      }),
    );
  }

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    if (!_windowFocused || event is KeyUpEvent) return KeyEventResult.ignored;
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
        hardware.isMetaPressed ||
        hardware.isShiftPressed) {
      return KeyEventResult.ignored;
    }
    if (hardware.isControlPressed) {
      if (key == LogicalKeyboardKey.keyK) {
        _showSearch();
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
    final focus = FocusManager.instance.primaryFocus?.context;
    if (focus?.widget is EditableText ||
        focus?.findAncestorWidgetOfExactType<EditableText>() != null ||
        focus?.findAncestorWidgetOfExactType<TextField>() != null) {
      return KeyEventResult.ignored;
    }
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
        showStats(context, widget.services.localStats);
      case _RailItem.import:
        showLegacyImport(context, widget.services);
      case _RailItem.settings:
        _openSettings(opener: opener);
      default:
        break;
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
                searchKey: _searchKey,
                searchFocus: _searchFocus,
                searchOpener: _searchOpener,
                query: _query,
                onSearch: _showSearch,
                onPicked: _pickedItem,
                onSearchModeChanged: (compact) => _compactSearch = compact,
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
                  _ShellRail(current: _currentRail, activate: _railAction),
                  Expanded(
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: Visibility(
                            visible: _settings == null,
                            maintainState: true,
                            maintainAnimation: true,
                            child: Column(
                              children: [
                                ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxHeight:
                                        MediaQuery.sizeOf(context).height * .55,
                                  ),
                                  child: SingleChildScrollView(
                                    child: AnswerStrip(
                                      services: widget.services,
                                    ),
                                  ),
                                ),
                                Expanded(child: _main()),
                              ],
                            ),
                          ),
                        ),
                        if (_settings case final settings?)
                          Positioned.fill(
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
            Container(
              key: const Key('shell-status-bar'),
              width: double.infinity,
              height: 28 * MediaQuery.textScalerOf(context).scale(1),
              decoration: BoxDecoration(
                color: context.ember.canvas,
                border: Border(top: BorderSide(color: context.ember.hairline)),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ListenableBuilder(
                    listenable: Listenable.merge([
                      widget.services.catalog,
                      widget.services.progress,
                      widget.services.scanner,
                      widget.services.mapSession,
                    ]),
                    builder: (context, _) => Row(
                      children: [
                        InkWell(
                          key: const Key('status-item-data'),
                          onTap: () =>
                              _openSettings(section: SettingsSection.itemData),
                          child: Text(
                            'Item data ${catalogStatusLabel(widget.services.catalog.status)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        const SizedBox(width: 22),
                        InkWell(
                          key: const Key('status-progress'),
                          onTap: () => _openSettings(
                            section: SettingsSection.localProgress,
                          ),
                          child: Text(
                            'Progress ${progressStatusLabel(widget.services.progress.status)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        const SizedBox(width: 22),
                        ListenableBuilder(
                          listenable: widget.services.scanner,
                          builder: (context, _) => InkWell(
                            key: const Key('status-live-scan'),
                            onTap: () => widget.services.scanner.setLiveScan(
                              !widget.services.scanner.switchOn,
                            ),
                            child: _liveScanFooter(
                              widget.services.scanner.status.state,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _main() => LayoutBuilder(
    builder: (context, constraints) {
      final overlay = _isOverlay;
      if (overlay != _wasOverlay) {
        _wasOverlay = overlay;
        if (overlay && _inspectorOpen) _focusOverlay();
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
                    ),
                  ),
                  _mountedArea(
                    1,
                    covered,
                    ScannerScreen(
                      key: const PageStorageKey('scanner'),
                      services: widget.services,
                    ),
                  ),
                  _mountedArea(
                    _questsArea,
                    covered,
                    QuestsScreen(
                      key: _questScreen,
                      controller: widget.services.questTree,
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
                              onOpenQuest: (id) {
                                if (covered) _setInspectorOpen(false);
                                _questScreen.currentState?.openQuest(id);
                              },
                            ),
                          ),
                          _ => MapInspector(
                            services: widget.services,
                            tab: _mapTab,
                            onTab: (tab) => setState(() => _mapTab = tab),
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

  Widget _liveScanFooter(LiveScanState state) {
    final scanner = widget.services.scanner;
    final text = switch (state) {
      LiveScanState.off => 'Live scan off · no capture',
      LiveScanState.starting => 'Live scan starting',
      LiveScanState.ready => switch (scanner.hotkeyState) {
        ScanHotkeyRegistered(:final key) =>
          'Live scan on · ${key.label} or click',
        ScanHotkeyUnavailable(:final reason) =>
          'Live scan on · click ($reason)',
        _ => 'Live scan on · click',
      },
      LiveScanState.stopping => 'Live scan stopping',
      LiveScanState.unavailable =>
        'Live scan unavailable · ${scanner.status.reason ?? "reason unknown"}',
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          key: const Key('live-scan-state-dot'),
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: state == LiveScanState.ready
                ? context.ember.accentText
                : context.ember.inkTertiary,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(color: context.ember.inkSecondary, fontSize: 11),
        ),
      ],
    );
  }
}

class _CompactSearch extends StatefulWidget {
  const _CompactSearch({required this.services, required this.query});
  final AppServices services;
  final TextEditingController query;

  @override
  State<_CompactSearch> createState() => _CompactSearchState();
}

class _CompactSearchState extends State<_CompactSearch> {
  final _focus = FocusNode(debugLabel: 'Item search');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Dialog(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: TopItemSearch(
        services: widget.services,
        controller: widget.query,
        focusNode: _focus,
        onPicked: () => Navigator.pop(context, true),
      ),
    ),
  );
}
