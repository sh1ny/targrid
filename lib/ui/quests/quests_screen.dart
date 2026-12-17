import 'dart:math' as math;

import 'package:flutter/foundation.dart' show Listenable, ValueListenable;
import 'package:flutter/gestures.dart'
    show GestureBinding, PointerDownEvent, PointerEvent;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/picture_cache.dart';
import '../../application/quest_list_session.dart';
import '../../application/quest_state_projection.dart';
import '../../application/quest_tree_controller.dart';
import '../../application/quest_view_input.dart';
import '../../domain/catalog.dart' show GameMode;
import '../../domain/number_text.dart';
import '../ember/blackgrid_tokens.dart';
import '../ember/ember_compact_controls.dart';
import '../ember/ember_icon.dart';
import '../ember/ember_segments.dart';
import '../ember/ember_popup_menu_item.dart';
import '../ember/ember_tokens.dart';
import '../ember/theme_access.dart';
import '../ember/view_states.dart';
import '../labels.dart';
import '../picture_viewport.dart';
import '../trader_badge.dart';
import 'quest_availability_text.dart';
import 'quest_canvas.dart';
import 'quest_list_view.dart';
import 'quest_navigation.dart';
import 'quest_node_menu.dart';
import 'quest_progress_view.dart';
import 'quest_search.dart';
import 'quest_tree_layout.dart';
import 'quest_visuals.dart';

part 'quest_minimap.dart';

/// The Quests views, in top-bar order.
///
/// Tree remains mounted while hidden and is the destination of quest-specific
/// actions. Progress is built only while selected.
enum QuestView {
  list(
    'List',
    EmberGlyph.list,
    'quest-view-list',
    _listView,
    keepMounted: true,
  ),
  tree(
    'Tree',
    EmberGlyph.tree,
    'quest-view-tree',
    _treeView,
    keepMounted: true,
  ),
  progress('Progress', EmberGlyph.star, 'quest-view-progress', _progressView);

  const QuestView(
    this.label,
    this._icon,
    this._tabKey,
    this._build, {
    this.keepMounted = false,
  });

  /// The visible view label.
  final String label;
  final EmberGlyph _icon;
  final String _tabKey;
  final Widget Function(QuestsScreenState, BuildContext) _build;

  /// Whether this view keeps its widget state when another view is selected.
  final bool keepMounted;
}

Widget _listView(QuestsScreenState state, BuildContext context) => _QuestPane(
  child: QuestListView(
    key: state._list,
    session: state.widget.list,
    pictures: state.widget.pictures,
    onOpenItemData: state.widget.onOpenItemData,
    onOpenMap: state.widget.onOpenMap,
    onShowDetails: state.widget.onShowDetails,
  ),
);

Widget _treeView(QuestsScreenState state, BuildContext context) =>
    state._tree(context);

Widget _progressView(QuestsScreenState state, BuildContext context) =>
    _QuestPane(
      child: QuestProgressView(
        key: const ValueKey('quest-progress'),
        controller: state._q,
        pictures: state.widget.pictures,
        onOpenItemData: state.widget.onOpenItemData,
      ),
    );

/// View controls for the active Quests workspace.
class QuestViewTabs extends StatelessWidget {
  /// Creates labelled tabs or a menu when they do not fit.
  const QuestViewTabs({
    super.key,
    required this.selected,
    required this.onChanged,
    this.compact = false,
  });

  /// The current view.
  final QuestView selected;

  /// Selects the requested view without replacing the mounted tree.
  final ValueChanged<QuestView> onChanged;

  /// Shows the current view in a menu when space is short.
  final bool compact;

  TextStyle _labelStyle(BuildContext context) =>
      EmberType.control.copyWith(letterSpacing: 0);

  Widget _label(BuildContext context, QuestView view) => Text(
    view.label,
    key: ValueKey(view._tabKey),
    style: _labelStyle(context),
  );

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return PopupMenuButton<QuestView>(
        key: const Key('quest-view-menu'),
        tooltip: 'Choose Quests view',
        onSelected: onChanged,
        initialValue: selected,
        itemBuilder: (context) => [
          for (final view in QuestView.values)
            EmberPopupMenuItem(value: view, child: Text(view.label)),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(selected.label, style: _labelStyle(context)),
              const SizedBox(width: 4),
              const EmberIcon(EmberGlyph.down, size: 16),
            ],
          ),
        ),
      );
    }
    return EmberSegments<QuestView>(
      selected: selected,
      onChanged: onChanged,
      options: [
        for (final view in QuestView.values)
          (
            value: view,
            key: null,
            focus: null,
            label: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 5,
              children: [
                EmberIcon(view._icon, size: 12),
                _label(context, view),
              ],
            ),
          ),
      ],
    );
  }
}

/// The Quests area's List, interactive Tree and read-only Progress.
class QuestsScreen extends StatefulWidget {
  /// Creates the area over the view shared with the inspector.
  const QuestsScreen({
    super.key,
    required this.controller,
    required this.list,
    required this.onOpenItemData,
    required this.onOpenMap,
    required this.view,
    required this.onRequestView,
    required this.onShowDetails,
    this.pictures,
  });

  /// Supplies quests and progress, and stores the mode's view state.
  final QuestTreeController controller;

  /// Holds List's independent mode-scoped controls.
  final QuestListSession list;

  /// The shared cache for shown trader portraits.
  final PictureCache? pictures;

  /// The view selected by the frame.
  final ValueListenable<QuestView> view;

  /// Selects the requested view synchronously.
  final ValueChanged<QuestView> onRequestView;

  /// Opens Settings at Item and map data.
  final VoidCallback onOpenItemData;

  /// Opens a known map without claiming a marker exists there.
  final ValueChanged<String> onOpenMap;

  /// Opens the inspector for the quest that should regain focus on close.
  final ValueChanged<String> onShowDetails;

  @override
  QuestsScreenState createState() => QuestsScreenState();
}

/// Owns graph geometry, scroll offsets and keyboard focus.
class QuestsScreenState extends State<QuestsScreen> {
  final _viewport = GlobalKey();
  final _list = GlobalKey<QuestListViewState>();
  final _menu = GlobalKey<QuestNodeMenuState>();
  final _graphFocus = FocusNode(debugLabel: 'Quest graph');
  bool _showNodeFocus = true;
  LogicalKeyboardKey? _lastInputKey;
  final _searchFocus = FocusNode(debugLabel: 'Quest search');
  late final _horizontal = ScrollController(
    onAttach: (_) {
      if (_savedX != null) _scheduleScroll();
    },
    onDetach: (position) {
      _savedX ??= position.pixels;
    },
  );
  late final _vertical = ScrollController(
    onAttach: (_) {
      if (_savedY != null) _scheduleScroll();
    },
    onDetach: (position) {
      _savedY ??= position.pixels;
    },
  );
  double? _savedX;
  double? _savedY;
  QuestViewInput? _view;
  QuestChainLayout? _chain;
  QuestStandaloneLayout? _grid;
  QuestEdgePaths? _edgePaths;
  QuestNavigation? _navigation;
  TextScaler? _scaler;
  (List<String>, Size, double, double)? _gridKey;
  Size _nodeSize = const Size(196, 50);
  late Path _lockedBorder;
  QuestScrollRequest? _handledScroll;
  QuestScrollRequest? _modalityScroll;
  bool _scrollWithKeyboard = false;
  bool _scrollScheduled = false;
  final _cameras = <GameMode, _QuestTreeCamera>{};
  var _cameraMode = GameMode.unknown;
  var _scale = 1.0;
  Offset? _zoomAnchor;

  _QuestTreeCamera get _camera =>
      _cameras.putIfAbsent(_cameraMode, _QuestTreeCamera.new);

  QuestTreeController get _q => widget.controller;
  bool get _showingTree => widget.view.value == QuestView.tree;

  /// Whether a quest menu is taking keyboard input.
  bool get menuOpen => _menu.currentState?.isOpen == true;

  /// Whether Tree's graph, rather than a toolbar control, has keyboard focus.
  bool get graphHasFocus => _graphFocus.hasPrimaryFocus;

  /// Opens Tree and focuses its search field when search is available.
  void focusSearch() {
    if (_showTree()) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _showingTree) _focusTreeSearch();
      });
    } else {
      _focusTreeSearch();
    }
  }

  void _focusTreeSearch() {
    if (_q.areaState is QuestReady) _searchFocus.requestFocus();
  }

  /// Opens Tree and reveals a quest requested by the inspector.
  void openQuest(String id, {bool owningTrader = false}) {
    _showTree();
    if (owningTrader) {
      _q.openInTrader(id);
    } else {
      _q.openQuest(id);
    }
  }

  bool _showTree() {
    if (_showingTree) return false;
    widget.onRequestView(QuestView.tree);
    return true;
  }

  /// Returns focus to List's opening quest or region.
  void restoreListFocus(String? id) => _list.currentState?.restoreFocus(id);

  /// Restores focus to a drawn quest, optionally scrolling it into view.
  ///
  /// Returns false if the shell should focus the inspector toggle instead.
  bool restoreQuestFocus(String id, {bool reveal = true}) {
    if (!_showingTree || _q.view?.contains(id) != true || _navigation == null) {
      return false;
    }
    final target = id;
    _q.focusQuest(target);
    _graphFocus.requestFocus();
    _restoreOffsets();
    if (reveal) _reveal(target);
    return true;
  }

  @override
  void initState() {
    super.initState();
    _cameraMode = _q.mode;
    _attach(_q);
    FocusManager.instance.addEarlyKeyEventHandler(_rememberKey);
    GestureBinding.instance.pointerRouter.addGlobalRoute(_rememberPointer);
  }

  KeyEventResult _rememberKey(KeyEvent event) {
    if (event is KeyDownEvent || event is KeyRepeatEvent) {
      _lastInputKey = event.logicalKey;
    }
    return KeyEventResult.ignored;
  }

  void _rememberPointer(PointerEvent event) {
    if (event is PointerDownEvent) _lastInputKey = null;
  }

  void _attach(QuestTreeController q) {
    q.addListener(_changed);
    q.progress.attach();
  }

  void _detach(QuestTreeController q) {
    q.removeListener(_changed);
    q.progress.detach();
  }

  @override
  void didUpdateWidget(covariant QuestsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != _q) {
      _detach(oldWidget.controller);
      _attach(_q);
      _discardGraph();
    }
  }

  @override
  void dispose() {
    FocusManager.instance.removeEarlyKeyEventHandler(_rememberKey);
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_rememberPointer);
    _detach(_q);
    _graphFocus.dispose();
    _searchFocus.dispose();
    _horizontal.dispose();
    _vertical.dispose();
    super.dispose();
  }

  void _changed() {
    final request = _q.scrollRequest;
    if (!identical(_modalityScroll, request)) {
      _modalityScroll = request;
      _scrollWithKeyboard = _lastInputKey != null;
    }
    if (_cameraMode != _q.mode) {
      _camera.offset = Offset(
        _savedX ?? (_horizontal.hasClients ? _horizontal.offset : 0),
        _savedY ?? (_vertical.hasClients ? _vertical.offset : 0),
      );
      _cameraMode = _q.mode;
      final offset = _camera.offset;
      _savedX = offset.dx;
      _savedY = offset.dy;
      _zoomAnchor = null;
      _scheduleScroll();
    }
    if (!identical(_view, _q.view)) _discardGraph();
    setState(() {});
  }

  void _discardGraph() {
    _view = null;
    _chain = null;
    _grid = null;
    _edgePaths = null;
    _navigation = null;
    _gridKey = null;
  }

  void _measureNode(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    if (scaler == _scaler) return;
    _scaler = scaler;
    final name = TextPainter(
      text: TextSpan(text: 'Ag', style: questNodeLabelStyle),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();
    final meta = TextPainter(
      text: const TextSpan(
        text: 'Not saved · Available',
        style: EmberType.label,
      ),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();
    _nodeSize = Size(
      math.max(196, meta.width + 58),
      math.max(50, name.height + meta.height + 16),
    );
    name.dispose();
    meta.dispose();
    _lockedBorder = dashQuestPath(
      Path()..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & _nodeSize).deflate(.5),
          const Radius.circular(EmberRadius.m),
        ),
      ),
      on: 4,
      off: 3,
    );
    _view = null;
  }

  void _layout(QuestViewInput view, double paneWidth) {
    final changed = !identical(_view, view);
    if (changed) {
      _view = view;
      _chain = layoutTraderQuests(view, node: _nodeSize);
      _edgePaths = QuestEdgePaths(_chain!.edges);
    }
    final chain = _chain!;
    final gridKey = (chain.gridIds, _nodeSize, paneWidth, chain.gridTop);
    final gridChanged = _gridKey != gridKey;
    if (gridChanged) {
      _gridKey = gridKey;
      final grid = layoutStandaloneGrid(
        chain.gridIds,
        node: _nodeSize,
        paneWidth: paneWidth,
        top: chain.gridTop,
      );
      _grid = grid;
    }
    if (changed || gridChanged) {
      _navigation = QuestNavigation({
        ...chain.nodes,
        ..._grid!.nodes,
      }, view.edges);
      _scheduleScroll();
    }
    if (!identical(_handledScroll, _q.scrollRequest)) _scheduleScroll();
  }

  void _scheduleScroll() {
    if (_scrollScheduled) return;
    _scrollScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollScheduled = false;
      if (!mounted || _navigation == null || !_vertical.hasClients) return;
      _restoreOffsets();
      if (_zoomAnchor case final anchor?) {
        _zoomAnchor = null;
        _jump(
          _horizontal,
          anchor.dx * _scale - _horizontal.position.viewportDimension / 2,
        );
        _jump(
          _vertical,
          anchor.dy * _scale - _vertical.position.viewportDimension / 2,
        );
      }
      _clamp(_horizontal);
      _clamp(_vertical);
      final request = _q.scrollRequest;
      if (identical(request, _handledScroll)) return;
      _handledScroll = request;
      if (request == null) return;
      if (request.firstReward) {
        final view = _q.view!;
        final target = _navigation!.firstVisual(
          (id) =>
              (_q.treeScope != QuestTreeScope.wholeTrader ||
                  !view.isExternal(id)) &&
              _q.rewardMatches.containsKey(id),
        );
        if (target != null) _reveal(target);
      } else if (request.questId case final id?) {
        _reveal(id);
        if (request.focus && _showingTree) {
          _setNodeFocusOutline(_scrollWithKeyboard);
          _graphFocus.requestFocus();
        }
      }
    });
  }

  void _restoreOffsets() {
    if (!_vertical.hasClients || !_horizontal.hasClients) return;
    if (_savedX case final x?) _jump(_horizontal, x);
    if (_savedY case final y?) _jump(_vertical, y);
    _savedX = _savedY = null;
  }

  void _clamp(ScrollController controller) {
    if (!controller.hasClients) return;
    _jump(controller, controller.offset);
  }

  void _jump(ScrollController controller, double offset) {
    final position = controller.position;
    if (!position.hasContentDimensions) return;
    final next = offset.clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (next != position.pixels) controller.jumpTo(next);
  }

  void _zoom(double? manual) {
    if (manual != null && _horizontal.hasClients && _vertical.hasClients) {
      final x = _horizontal.position;
      final y = _vertical.position;
      _zoomAnchor = Offset(
        (x.pixels + x.viewportDimension / 2) / _scale,
        (y.pixels + y.viewportDimension / 2) / _scale,
      );
    } else {
      _zoomAnchor = null;
    }
    setState(() => _camera.manual = manual);
    _scheduleScroll();
  }

  void _reveal(String id) {
    final rect = _nodeRect(id);
    if (rect == null) return;
    _revealAxis(_horizontal, rect.left * _scale, rect.right * _scale);
    _revealAxis(_vertical, rect.top * _scale, rect.bottom * _scale);
  }

  void _revealAxis(ScrollController controller, double start, double end) {
    if (!controller.hasClients) return;
    const margin = 24.0;
    final position = controller.position;
    final visible = position.viewportDimension;
    final offset = position.pixels;
    if (start - margin < offset) {
      _jump(controller, start - margin);
    } else if (end + margin > offset + visible) {
      _jump(controller, math.min(start, end + margin - visible));
    }
  }

  Rect? _nodeRect(String id) => _chain?.nodes[id] ?? _grid?.nodes[id];

  void _focusChanged(bool focused) {
    setState(() {
      // Tab traversal takes keyboard focus. Other restores keep the outline
      // state of the opener, including a pointer-opened sheet closed by Esc.
      if (focused && _lastInputKey == LogicalKeyboardKey.tab) {
        _showNodeFocus = true;
      }
    });
    final id = _navigation?.first;
    if (focused && _q.focusedId == null && id != null) {
      _q.focusQuest(id);
      _reveal(id);
    }
  }

  void _setNodeFocusOutline(bool show) {
    if (_showNodeFocus != show) setState(() => _showNodeFocus = show);
  }

  void _pick(String id, {bool keyboard = false}) {
    _setNodeFocusOutline(keyboard);
    _q.selectQuest(id);
    _graphFocus.requestFocus();
  }

  void _details(String id) {
    _pick(id);
    widget.onShowDetails(id);
  }

  void _openMenu(String id, Offset globalPosition) {
    final render = _viewport.currentContext?.findRenderObject() as RenderBox?;
    if (render == null) return;
    _menu.currentState?.open(id, render.globalToLocal(globalPosition));
  }

  KeyEventResult _graphKey(FocusNode node, KeyEvent event) {
    if ((event is! KeyDownEvent && event is! KeyRepeatEvent) ||
        _menu.currentState?.isOpen == true) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape && _q.hasRememberedCenter) {
      _q.selectQuest(null);
      return KeyEventResult.handled;
    }
    final navigation = _navigation;
    final current = _q.focusedId ?? navigation?.first;
    if (current == null ||
        navigation == null ||
        _q.view?.contains(current) != true) {
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.space) {
      _pick(current, keyboard: true);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.contextMenu ||
        (key == LogicalKeyboardKey.f10 &&
            HardwareKeyboard.instance.isShiftPressed)) {
      final rect = _nodeRect(current)!;
      final render = _viewport.currentContext?.findRenderObject() as RenderBox?;
      if (render != null) {
        _setNodeFocusOutline(true);
        _reveal(current);
        _openMenu(
          current,
          render.localToGlobal(
            Offset(
              rect.left * _scale - _horizontal.offset,
              rect.bottom * _scale - _vertical.offset,
            ),
          ),
        );
      }
      return KeyEventResult.handled;
    }
    final move = switch (key) {
      LogicalKeyboardKey.arrowDown => QuestMove.down,
      LogicalKeyboardKey.arrowUp => QuestMove.up,
      LogicalKeyboardKey.arrowLeft => QuestMove.left,
      LogicalKeyboardKey.arrowRight => QuestMove.right,
      LogicalKeyboardKey.home => QuestMove.home,
      LogicalKeyboardKey.end => QuestMove.end,
      _ => null,
    };
    if (move == null) return KeyEventResult.ignored;
    _setNodeFocusOutline(true);
    if (navigation.move(current, move) case final next?) {
      _q.focusQuest(next);
      _reveal(next);
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: widget.view,
    builder: (context, selected, _) => Stack(
      fit: StackFit.expand,
      children: [
        for (final view in QuestView.values)
          if (view.keepMounted)
            Visibility(
              key: ValueKey(view),
              visible: view == selected,
              maintainState: true,
              maintainAnimation: true,
              child: ExcludeFocus(
                excluding: view != selected,
                child: view._build(this, context),
              ),
            )
          else if (view == selected)
            KeyedSubtree(
              key: ValueKey(view),
              child: view._build(this, context),
            ),
      ],
    ),
  );

  Widget _tree(BuildContext context) {
    final q = _q;
    final area = q.areaState;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: context.ember.hairline)),
          ),
          child: Padding(
            key: const Key('quest-tree-toolbar'),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final search = SizedBox(
                  width: math.min(280.0, constraints.maxWidth),
                  child: QuestSearch(
                    controller: q,
                    focusNode: _searchFocus,
                    enabled: area is QuestReady,
                  ),
                );
                final picker = _TraderPicker(
                  controller: q,
                  pictures: widget.pictures,
                );
                final graphControls = Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (q.traders.isNotEmpty) picker,
                    if (area is QuestReady)
                      EmberSegments<QuestTreeScope>(
                        selected: q.treeScope,
                        onChanged: q.chooseTreeScope,
                        options: [
                          for (final scope in QuestTreeScope.values)
                            (
                              value: scope,
                              label: Text(scope.label),
                              key: null,
                              focus: null,
                            ),
                        ],
                      ),
                  ],
                );
                return MediaQuery.sizeOf(context).width <= 960 ||
                        constraints.maxWidth < 850
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          graphControls,
                          const SizedBox(height: 8),
                          search,
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: graphControls,
                            ),
                          ),
                          const SizedBox(width: 12),
                          search,
                        ],
                      );
              },
            ),
          ),
        ),
        if (q.rewardItemId case final item?)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: _RewardChip(
                name: q.itemName(item),
                count: q.rewardMatches.length,
                clear: q.clearRewardFilter,
              ),
            ),
          ),
        if (area is QuestReady && q.progress.progressUnavailableReason != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: QuestProgressReadNotice(mode: q.mode),
          ),
        Expanded(
          child: _QuestPane(
            child: switch (area) {
              QuestReady() => _ready(q.view!, q.currentTrader!),
              QuestNoMode() ||
              QuestLoading() ||
              QuestNoData() => QuestDataPlaceholder(
                mode: q.mode,
                loading: area is QuestLoading,
                onOpenItemData: widget.onOpenItemData,
                rowHeight: _nodeSize.height,
                picture: true,
              ),
              QuestInvalid(:final cause) => Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: EmberStateBanner(
                    title: "Quest prerequisites in this data can't be drawn",
                    message:
                        '$cause Prices, item advice and quest progress are not affected. Refreshing item data may fix it.',
                    tone: EmberBannerTone.error,
                    action: OutlinedButton(
                      onPressed: widget.onOpenItemData,
                      child: const Text('Open item data in Settings'),
                    ),
                  ),
                ),
              ),
            },
          ),
        ),
      ],
    );
  }

  Widget _ready(QuestViewInput view, QuestTrader trader) => Focus(
    key: const ValueKey('quest-graph-focus'),
    focusNode: _graphFocus,
    onFocusChange: _focusChanged,
    onKeyEvent: _graphKey,
    child: Builder(
      builder: (context) {
        if (!Visibility.of(context)) return const SizedBox.shrink();
        return _visibleGraph(view, trader);
      },
    ),
  );

  Widget _visibleGraph(
    QuestViewInput view,
    QuestTrader trader,
  ) => LayoutBuilder(
    builder: (context, constraints) {
      final q = _q;
      final colors = context.ember;
      final scope = q.treeScope;
      final whole = scope == QuestTreeScope.wholeTrader;
      final name = whole ? trader.name : scope.label;
      final unknown = scope == QuestTreeScope.kappaPath
          ? q.unknownKappaOutside
          : 0;
      final unknownLabel =
          '${_questCount(unknown)} with unknown Kappa status not shown.';
      if (view.localIds.isEmpty) {
        return EmberEmptyState(
          icon: Icons.account_tree_outlined,
          title: switch (scope) {
            QuestTreeScope.wholeTrader =>
              'No quests from $name in ${modeLabel(q.mode)}',
            QuestTreeScope.aroundSelected => 'No quest selected',
            QuestTreeScope.kappaPath =>
              'No quests are marked for Kappa in this mode',
          },
          instruction: switch (scope) {
            QuestTreeScope.wholeTrader =>
              'Choose another trader to see their quests.',
            QuestTreeScope.aroundSelected => 'Choose a quest in Whole trader.',
            QuestTreeScope.kappaPath =>
              unknown == 0
                  ? 'Choose Whole trader to see the catalog quests.'
                  : unknownLabel,
          },
        );
      }
      _measureNode(context);
      final showMinimap = constraints.maxWidth >= _minimapPaneThreshold;
      final strip = showMinimap ? _minimapStrip : 44.0;
      final canvasWidth = math.max(1.0, constraints.maxWidth - strip);
      _layout(view, canvasWidth);
      final chain = _chain!;
      final grid = _grid!;
      final meta = BlackgridType.label.copyWith(color: colors.inkTertiary);
      final local = view.localIds.length;
      final external = view.externalIds.length;
      final item = q.rewardItemId;
      final counts = whole && item != null && q.matchCount(trader.id) == 0
          ? 'No quests from $name reward ${q.itemName(item)}'
          : chain.linksOmitted
          ? '${_questCount(local)}${whole ? ' · ${formatCount(external)} from other traders' : ''} · links not drawn'
          : '${_questCount(local)} · ${formatCount(chain.chainQuestCount)} in chains · ${formatCount(chain.gridIds.length)} standalone'
                '${external == 0 ? '' : ' · ${formatCount(external)} from other traders'}';
      final aroundNotice = switch ((scope, q.drawnAroundCenter)) {
        (QuestTreeScope.aroundSelected, final center?) => _aroundNotice(
          q,
          view,
          center,
        ),
        _ => null,
      };
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(name, style: EmberType.title),
                Text(counts, style: meta),
                if (!whole && item != null)
                  Text(
                    '${q.itemName(item)} rewards in this view: ${_questCount(view.orderedIds.where(q.rewardMatches.containsKey).length)}',
                    style: meta,
                  ),
                if (unknown != 0) Text(unknownLabel, style: meta),
                const _Legend(),
              ],
            ),
          ),
          if (scope == QuestTreeScope.kappaPath && q.kappaPathIncomplete)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
              child: Text('Some prerequisites are unknown.', style: meta),
            ),
          if (aroundNotice != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
              child: Text(aroundNotice, style: meta),
            ),
          if (chain.linksOmitted)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
              child: Text(
                'Too many links to draw for $name. The unlock path is in the inspector.',
                style: meta,
              ),
            ),
          const Divider(),
          Expanded(
            child: LayoutBuilder(
              builder: (context, viewport) {
                final gridBand = grid.band;
                final gridLabel = gridBand == null
                    ? null
                    : chain.linksOmitted
                    ? 'All quests · ${formatCount(chain.gridIds.length)} (links not drawn)'
                    : 'Standalone · ${_questCount(chain.gridIds.length)} (no links in this view)';
                var drawnWidth = math.max(chain.size.width, grid.size.width);
                if (gridBand != null && gridLabel != null) {
                  final label = TextPainter(
                    text: TextSpan(
                      text: gridLabel,
                      style: DefaultTextStyle.of(context).style.merge(meta),
                    ),
                    textDirection: Directionality.of(context),
                    textScaler: MediaQuery.textScalerOf(context),
                    maxLines: 1,
                  )..layout();
                  drawnWidth = math.max(
                    drawnWidth,
                    gridBand.left + label.width.ceil() + 16,
                  );
                  label.dispose();
                }
                final extent = Size(
                  drawnWidth,
                  math.max(chain.size.height, grid.size.height),
                );
                _scale =
                    _camera.manual ??
                    math.min(
                      1,
                      math.min(
                        canvasWidth / extent.width,
                        viewport.maxHeight / extent.height,
                      ),
                    );
                final scale = _scale;
                final drawn = extent * scale;
                final width = math.max(canvasWidth, drawn.width);
                final height = math.max(viewport.maxHeight, drawn.height);
                final graph = PictureViewport(
                  child: CustomPaint(
                    key: _viewport,
                    painter: QuestGraphBackground(colors),
                    child: QuestNodeMenu(
                      key: _menu,
                      controller: q,
                      graphFocus: _graphFocus,
                      pictures: widget.pictures,
                      onShowDetails: widget.onShowDetails,
                      child: Semantics(
                        label: '$name quest graph',
                        child: ScrollConfiguration(
                          behavior: ScrollConfiguration.of(context)
                              .copyWith(scrollbars: false),
                          child: Scrollbar(
                            controller: _horizontal,
                            scrollbarOrientation: ScrollbarOrientation.bottom,
                            thumbVisibility: width > canvasWidth,
                            notificationPredicate: (notice) =>
                                notice.metrics.axis == Axis.horizontal,
                            child: Scrollbar(
                              controller: _vertical,
                              notificationPredicate: (notice) =>
                                  notice.metrics.axis == Axis.vertical,
                              child: SingleChildScrollView(
                                key: const ValueKey('quest-viewport'),
                                controller: _vertical,
                                child: SingleChildScrollView(
                                  controller: _horizontal,
                                  scrollDirection: Axis.horizontal,
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => q.selectQuest(null),
                                    child: SizedBox(
                                      width: width,
                                      height: height,
                                      child: Align(
                                        alignment: Alignment.topLeft,
                                        child: SizedBox.fromSize(
                                          size: drawn,
                                          child: FittedBox(
                                            fit: BoxFit.fill,
                                            alignment: Alignment.topLeft,
                                            child: SizedBox.fromSize(
                                              size: extent,
                                              child: Stack(
                                                clipBehavior: Clip.none,
                                                children: [
                                                  Positioned.fill(
                                                    child: IgnorePointer(
                                                      child: CustomPaint(
                                                        painter:
                                                            QuestGraphEdges(
                                                              _edgePaths!,
                                                              q,
                                                              colors,
                                                            ),
                                                      ),
                                                    ),
                                                  ),
                                                  if (chain.band
                                                      case final band?)
                                                    _band(
                                                      band,
                                                      'Chains · ${_questCount(chain.chainQuestCount)}',
                                                      meta,
                                                      'chains',
                                                    ),
                                                  if (gridBand != null &&
                                                      gridLabel != null)
                                                    _band(
                                                      gridBand,
                                                      gridLabel,
                                                      meta,
                                                      'grid',
                                                    ),
                                                  for (final MapEntry(
                                                        key: id,
                                                        value: rect,
                                                      )
                                                      in chain.nodes.entries)
                                                    _node(id, rect, item),
                                                  for (final MapEntry(
                                                        key: id,
                                                        value: rect,
                                                      )
                                                      in grid.nodes.entries)
                                                    _node(id, rect, item),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
                return Row(
                  children: [
                    Expanded(child: graph),
                    SizedBox(
                      width: strip,
                      child: Align(
                        alignment: Alignment.bottomRight,
                        child: Padding(
                          padding: EdgeInsets.only(
                            bottom: 10,
                            right: showMinimap ? 10 : 4,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              _QuestZoomControls(
                                zoomIn: scale < 2
                                    ? () => _zoom(
                                        scale < .5
                                            ? .5
                                            : math.min(2, scale * 1.25),
                                      )
                                    : null,
                                zoomOut: scale > .5
                                    ? () => _zoom((scale / 1.25).clamp(.5, 2.0))
                                    : null,
                                fit: () => _zoom(null),
                              ),
                              if (showMinimap) ...[
                                const SizedBox(height: 8),
                                _QuestMinimap(
                                  chain: chain,
                                  grid: grid,
                                  extent: extent,
                                  viewport: Size(
                                    canvasWidth,
                                    viewport.maxHeight,
                                  ),
                                  cameraScale: scale,
                                  horizontal: _horizontal,
                                  vertical: _vertical,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      );
    },
  );

  String? _aroundNotice(
    QuestTreeController q,
    QuestViewInput view,
    String center,
  ) {
    if (q.unlockPathFor(center)!.uncheckedTaskIds.isNotEmpty) {
      return 'Some prerequisites are unknown.';
    }
    if (view.edges.isEmpty) return 'No linked quests in this data.';
    final hasOutsidePrerequisite = q
        .directUnlocks(center)
        .any(
          (edge) =>
              q
                  .task(edge.dependentTaskId)!
                  .prerequisites
                  ?.any((row) => !view.contains(row.taskId)) ??
              true,
        );
    return hasOutsidePrerequisite
        ? 'An unlock shown here can also need quests outside this view.'
        : null;
  }

  Widget _band(Rect band, String label, TextStyle style, String kind) =>
      Positioned(
        key: ValueKey('quest-band-$kind'),
        top: band.top,
        left: band.left,
        right: 16,
        height: band.height,
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            label,
            style: style,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );

  String _questCount(int count) =>
      '${formatCount(count)} ${count == 1 ? 'quest' : 'quests'}';

  Widget _node(String id, Rect rect, String? item) {
    final q = _q;
    final task = q.task(id)!;
    final match = q.rewardMatches[id];
    final projection = q.questStates;
    final state = projection?.byId[id];
    final reason = state == null
        ? null
        : questLockReasons(projection!, state, compact: true).firstOrNull;
    final summary = reason == null ? projection?.objectiveSummary(task) : null;
    return Positioned.fromRect(
      rect: rect,
      key: ValueKey(id),
      child: QuestCanvasNode(
        key: ValueKey('quest-node-$id'),
        name: task.name,
        trader: q.showsNodeTrader(id)
            ? q.owningTrader(task)?.name ?? 'Other trader'
            : null,
        state: state?.displayState,
        owner: projection?.traders[task.traderId],
        pictures: widget.pictures,
        lockedBorder: _lockedBorder,
        fullLockReason: reason == null
            ? null
            : questLockReasons(projection!, state!).first,
        detail:
            reason ??
            (summary == null
                ? null
                : '${formatCount(summary.done)} of ${formatCount(summary.total)} objectives'),
        selected: q.selectedId == id,
        onPath: q.onPath(id),
        focused:
            _showNodeFocus && _graphFocus.hasPrimaryFocus && q.focusedId == id,
        dimmed: q.nodeDimmed(id),
        saving: q.saving(id),
        notSaved: q.saveFailure(id) != null,
        reward: match?.badge,
        rewardLabel: item != null && match != null
            ? match.accessibleLabel(q.itemName(item))
            : null,
        onSelect: () => _pick(id),
        onDetails: () => _details(id),
        onMenu: (event) {
          _setNodeFocusOutline(false);
          _openMenu(id, event.globalPosition);
        },
      ),
    );
  }
}

class _QuestPane extends StatelessWidget {
  const _QuestPane({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRect(child: child);
}

class _TraderPicker extends StatelessWidget {
  const _TraderPicker({required this.controller, required this.pictures});

  final QuestTreeController controller;
  final PictureCache? pictures;

  @override
  Widget build(BuildContext context) {
    final q = controller;
    final current = q.currentTrader;
    if (current == null) return const SizedBox.shrink();
    final colors = context.ember;
    Widget label(QuestTrader trader, {bool button = false}) => Row(
      key: ValueKey(
        button
            ? 'quest-trader-picker-label'
            : 'quest-trader-${trader.id ?? 'other'}',
      ),
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        if (trader.id != null)
          TraderBadge(
            name: trader.name,
            trader: q.catalogTrader(trader.id),
            cache: pictures,
            size: button ? 20 : 28,
          ),
        Flexible(
          child: Text(
            trader.name,
            overflow: TextOverflow.ellipsis,
            style: EmberType.control,
          ),
        ),
        Text(formatCount(trader.questCount), style: BlackgridType.label),
        if (q.rewardItemId != null)
          Tooltip(
            message: '${formatCount(q.matchCount(trader.id))} rewarding quests',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 3,
              children: [
                EmberIcon(EmberGlyph.box, size: 12, color: colors.inkSecondary),
                Text(
                  formatCount(q.matchCount(trader.id)),
                  style: BlackgridType.label,
                ),
              ],
            ),
          ),
      ],
    );
    return EmberPillSelect<QuestTrader>(
      key: const ValueKey('quest-trader-picker'),
      tooltip: 'Choose trader',
      value: current,
      label: label(current, button: true),
      onChanged: q.areaState is QuestReady
          ? (trader) {
              if (trader != null) q.switchTrader(trader.id);
            }
          : null,
      items: [
        for (final trader in q.traders)
          DropdownMenuItem(value: trader, child: label(trader)),
      ],
    );
  }
}

class _RewardChip extends StatelessWidget {
  const _RewardChip({
    required this.name,
    required this.count,
    required this.clear,
  });
  final String name;
  final int count;
  final VoidCallback clear;

  @override
  Widget build(BuildContext context) {
    final colors = context.ember;
    return InputChip(
      label: Text(
        'Rewards $name · ${formatCount(count)} ${count == 1 ? 'quest' : 'quests'}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      avatar: EmberIcon(EmberGlyph.box, color: colors.inkSecondary, size: 14),
      onDeleted: clear,
      deleteButtonTooltipMessage: 'Clear reward filter',
      deleteIcon: const EmberIcon(EmberGlyph.close, size: 14),
      backgroundColor: colors.raised,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final colors = context.ember;
    final meta = EmberType.label.copyWith(color: colors.inkTertiary);
    Widget entry(Widget icon, String word) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        icon,
        const SizedBox(width: 5),
        Text(word, style: meta),
      ],
    );
    return Wrap(
      spacing: 10,
      runSpacing: 4,
      children: [
        for (final state in QuestDisplayState.values)
          entry(
            SizedBox(
              width: 22,
              height: 14,
              child: ColoredBox(
                color: switch (state) {
                  QuestDisplayState.done => colors.panel,
                  QuestDisplayState.locked => colors.canvas,
                  _ => colors.raised,
                },
                child: CustomPaint(
                  foregroundPainter: QuestBorder(
                    color: switch (state) {
                      QuestDisplayState.failed => colors.errInk,
                      QuestDisplayState.done => colors.hairline,
                      _ => colors.hairlineStrong,
                    },
                    radius: 4,
                    dashed: state == QuestDisplayState.locked,
                  ),
                  child: Center(child: QuestStateRing(state: state)),
                ),
              ),
            ),
            state.word,
          ),
      ],
    );
  }
}
