import 'package:targrid_progress/targrid_progress.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/local_progress_access.dart';
import '../../application/picture_cache.dart';
import '../../application/quest_tree_controller.dart';
import '../../application/quest_view_input.dart';
import '../../domain/local_progress.dart';
import '../../domain/number_text.dart';
import '../ember/ember_tokens.dart';
import '../ember/theme_access.dart';
import '../trader_badge.dart';
import 'quest_availability_text.dart';
import 'quest_edit_feedback.dart';
import 'quest_visuals.dart';

typedef _OpenQuestMenu = ({
  String id,
  QuestViewInput view,
  ProgressCatalog? catalog,
  QuestScrollRequest? request,
  ProgressWriteFence fence,
  Object? treeAnchor,
});

/// One window-clamped menu anchor for both pointer and keyboard graph picks.
class QuestNodeMenu extends StatefulWidget {
  /// Wraps the graph with its menu and returns focus through [graphFocus].
  const QuestNodeMenu({
    super.key,
    required this.controller,
    required this.graphFocus,
    required this.onShowDetails,
    required this.child,
    this.pictures,
  });

  /// The shared cache for shown trader portraits.
  final PictureCache? pictures;

  /// The visible quest view and the only write path.
  final QuestTreeController controller;

  /// Focus target when the menu closes.
  final FocusNode graphFocus;

  /// Opens the inspector for a selected quest.
  final ValueChanged<String> onShowDetails;

  /// The graph occupying the anchor's coordinate space.
  final Widget child;

  @override
  State<QuestNodeMenu> createState() => QuestNodeMenuState();
}

/// Keeps menu actions in the catalog and write scope where the menu opened.
class QuestNodeMenuState extends State<QuestNodeMenu> {
  final _anchor = MenuController();
  final _first = FocusNode(debugLabel: 'First quest menu item');
  bool _opening = false;
  _OpenQuestMenu? _opened;

  QuestTreeController get _q => widget.controller;

  /// Whether the graph should yield keyboard input to the open menu.
  bool get isOpen => _opened != null;

  @override
  void initState() {
    super.initState();
    _q.addListener(_changed);
  }

  @override
  void didUpdateWidget(covariant QuestNodeMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != _q) {
      oldWidget.controller.removeListener(_changed);
      _q.addListener(_changed);
      _changed();
    }
  }

  @override
  void dispose() {
    _q.removeListener(_changed);
    _releaseAnchor(_opened?.treeAnchor);
    _first.dispose();
    super.dispose();
  }

  /// Opens the menu at an offset in the graph viewport.
  void open(String id, Offset position) {
    if (_anchor.isOpen && _opened?.id == id) return;
    if (_anchor.isOpen) {
      // The old overlay can finish closing after the replacement is queued.
      _closed();
      _anchor.close();
    }
    _q.selectQuest(id, holdMenuAnchor: true);
    final view = _q.view;
    final treeAnchor = _q.treeMenuAnchor;
    if (view == null || !view.contains(id)) {
      _releaseAnchor(treeAnchor);
      return;
    }
    final fence = _q.progress.writeFence();
    final next = (
      id: id,
      view: view,
      catalog: _q.catalogIdentity,
      request: _q.scrollRequest,
      fence: fence,
      treeAnchor: treeAnchor,
    );
    _opening = true;
    setState(() => _opened = next);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_valid(next)) return;
      _anchor.open(position: position);
      _opening = false;
      _first.requestFocus();
    });
  }

  bool _valid(_OpenQuestMenu opened) =>
      _opened == opened &&
      identical(_q.view, opened.view) &&
      _q.selectedId == opened.id &&
      identical(_q.scrollRequest, opened.request) &&
      identical(_q.catalogIdentity, opened.catalog) &&
      _q.writeScope == opened.fence.scope;

  void _changed() {
    final opened = _opened;
    if (opened == null) return;
    if (!_valid(opened)) {
      _closed();
      if (_anchor.isOpen) _anchor.close();
    } else {
      setState(() {});
    }
  }

  void _closed() {
    final opened = _opened;
    if (opened == null) return;
    _opening = false;
    setState(() => _opened = null);
    _releaseAnchor(opened.treeAnchor);
  }

  void _releaseAnchor(Object? anchor) {
    if (anchor == null) return;
    final controller = _q;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.releaseTreeMenuAnchor(anchor);
    });
  }

  VoidCallback _pick(_OpenQuestMenu opened, VoidCallback action) => () {
    if (!_valid(opened)) return;
    _anchor.close();
    widget.graphFocus.requestFocus();
    action();
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.ember;
    final opened = _opened;
    return MenuAnchor(
      controller: _anchor,
      childFocusNode: widget.graphFocus,
      useRootOverlay: true,
      onClose: () {
        if (!_opening) _closed();
      },
      style: MenuStyle(
        minimumSize: const WidgetStatePropertyAll(Size(220, 0)),
        elevation: const WidgetStatePropertyAll(10),
        backgroundColor: WidgetStatePropertyAll(colors.raised),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        side: WidgetStatePropertyAll(BorderSide(color: colors.hairlineStrong)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(EmberRadius.l),
          ),
        ),
      ),
      menuChildren: opened == null || !_valid(opened)
          ? const []
          : _entries(context, opened),
      child: widget.child,
    );
  }

  List<Widget> _entries(BuildContext context, _OpenQuestMenu opened) {
    final q = _q;
    final colors = context.ember;
    final id = opened.id;
    final quest = q.task(id)!;
    final owner = q.owningTrader(quest);
    final trader = q.showsNodeTrader(id) ? owner : null;
    final details = q.questState(id)!;
    final state = details.state;
    final disabled = details.editDisabledReason;
    final failure = q.saveFailure(id);
    final stateShown = state.recordedState;
    final entryWord = questEntryWord(state);
    final lock = questLockReasons(q.questStates!, state).firstOrNull;
    final shown = q.shownChange(id, opened.fence);
    final editStyle = MenuItemButton.styleFrom(
      minimumSize: const Size(0, 30),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      foregroundColor: colors.ink,
      textStyle: EmberType.control,
    );
    void mark(ProgressTaskStatus? state) => showQuestEditResult(
      context,
      q,
      q.setState(id, state, fence: opened.fence),
    );
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 5, 8, 6),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                quest.name,
                style: EmberType.control,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  if (owner != null)
                    TraderBadge(
                      name: owner.name,
                      trader: q.catalogTrader(owner.id),
                      cache: widget.pictures,
                      state: state.displayState,
                    ),
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (owner != null)
                          Text(owner.name, style: EmberType.label),
                        if (entryWord != null)
                          Text(entryWord, style: EmberType.control),
                        Text(
                          questRecordedSummary(state),
                          style: EmberType.label.copyWith(
                            color: colors.inkTertiary,
                          ),
                        ),
                        if (state.kappa == QuestGoalMembership.required)
                          const Text('Kappa required', style: EmberType.label),
                        if (state.lightkeeper == QuestGoalMembership.required)
                          const Text(
                            'Lightkeeper required',
                            style: EmberType.label,
                          ),
                        if (state.loyalty?.currentLevel case final level?)
                          Text(
                            'Loyalty level ${formatCount(level)}',
                            style: EmberType.label,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      if (lock != null)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 260),
            child: Tooltip(
              message: lock,
              child: Text(
                lock,
                style: EmberType.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      const Divider(height: 8),
      for (final (i, state) in questEditStates.indexed)
        MenuItemButton(
          focusNode: i == 0 && disabled == null ? _first : null,
          requestFocusOnHover: false,
          closeOnActivate: false,
          style: editStyle,
          leadingIcon: SizedBox(
            width: 16,
            child: stateShown == state
                ? Icon(Icons.check, size: 14, color: colors.accentText)
                : null,
          ),
          onPressed: disabled == null ? _pick(opened, () => mark(state)) : null,
          child: Semantics(
            inMutuallyExclusiveGroup: true,
            checked: stateShown == state,
            child: Text('Mark ${questStateWord(state).toLowerCase()}'),
          ),
        ),
      MenuItemButton(
        requestFocusOnHover: false,
        closeOnActivate: false,
        style: editStyle,
        onPressed: disabled == null && stateShown != null
            ? _pick(opened, () => mark(null))
            : null,
        trailingIcon: Text(
          'back to Unknown',
          style: EmberType.label.copyWith(color: colors.inkTertiary),
        ),
        child: const Text('Clear state'),
      ),
      if (shown case final change?)
        MenuItemButton(
          requestFocusOnHover: false,
          closeOnActivate: false,
          style: editStyle,
          onPressed: disabled == null
              ? _pick(
                  opened,
                  () =>
                      showQuestEditResult(context, q, q.undoOrRedo(id, change)),
                )
              : null,
          child: Text(change.undo ? 'Undo last change' : 'Redo last change'),
        ),
      const Divider(height: 8),
      if (trader != null)
        MenuItemButton(
          focusNode: disabled != null ? _first : null,
          requestFocusOnHover: false,
          closeOnActivate: false,
          style: editStyle,
          onPressed: _pick(opened, () => q.openInTrader(id)),
          child: Text("Open in ${trader.name}'s quests"),
        ),
      MenuItemButton(
        focusNode: disabled != null && trader == null ? _first : null,
        requestFocusOnHover: false,
        closeOnActivate: false,
        style: editStyle,
        onPressed: _pick(opened, () => widget.onShowDetails(id)),
        child: const Text('Show details'),
      ),
      Padding(
        key: const ValueKey('quest-menu-footnote'),
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
        child: SizedBox(
          width: 230,
          child: Text(
            failure ?? disabled ?? questEditHelp,
            style: EmberType.label.copyWith(
              color: failure == null ? colors.inkTertiary : colors.errInk,
            ),
          ),
        ),
      ),
    ];
  }
}
