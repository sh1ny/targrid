import 'dart:async';

import 'package:flutter/rendering.dart'
    show RenderAbstractViewport, ScrollDirection;
import 'package:material_ui/material_ui.dart';
import 'package:targrid_progress/targrid_progress.dart';

import '../../application/picture_cache.dart';
import '../../application/quest_list_plan.dart';
import '../../application/quest_list_session.dart';
import '../../application/quest_state_projection.dart';
import '../../application/quest_tree_controller.dart';
import '../../domain/number_text.dart';
import '../../maps/quest_map_lookup.dart';
import '../ember/ember_compact_controls.dart';
import '../ember/ember_icon.dart';
import '../ember/ember_segments.dart';
import '../ember/ember_popup_menu_item.dart';
import '../ember/ember_tokens.dart';
import '../ember/progress_bar.dart';
import '../ember/theme_access.dart';
import '../ember/view_states.dart';
import '../picture_viewport.dart';
import '../trader_badge.dart';
import 'quest_availability_text.dart';
import 'quest_progress_view.dart'
    show QuestDataPlaceholder, QuestProgressReadNotice;

/// The quest roster and scope-wide map suggestions for the current mode.
class QuestListView extends StatefulWidget {
  /// Creates List with the selection shared by the shell inspector.
  const QuestListView({
    super.key,
    required this.session,
    required this.onShowDetails,
    required this.onOpenMap,
    required this.onOpenItemData,
    this.pictures,
  });

  /// The independent List controls and current read-side data.
  final QuestListSession session;

  /// Opens the inspector after List selects a quest.
  final ValueChanged<String> onShowDetails;

  /// Opens a resolved prepared map without selecting a marker.
  final ValueChanged<String> onOpenMap;

  /// Opens the recovery settings when catalog data is missing or damaged.
  final VoidCallback onOpenItemData;

  /// Supplies only trader portraits for visible List rows.
  final PictureCache? pictures;

  @override
  State<QuestListView> createState() => QuestListViewState();
}

/// Holds List's focus targets for the shell inspector's return trip.
class QuestListViewState extends State<QuestListView> {
  final _region = FocusNode(debugLabel: 'Quest List');
  final _rowFocus = <String, FocusNode>{};
  final _scroll = ScrollController();
  QuestListReveal? _observedReveal;
  FocusNode? _focusBeforeReveal;
  Map<String, int> _ordinals = const {};
  bool _frameScheduled = false;
  int _stepsRemaining = 0;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_primaryFocusChanged);
  }

  void _primaryFocusChanged() {
    final request = _observedReveal;
    if (request == null) return;
    final primary = FocusManager.instance.primaryFocus;
    final before = _focusBeforeReveal;
    if (before == null || before.context == null || !before.canRequestFocus) {
      // Removing Tree or its compact inspector can detach the old focus
      // before Flutter assigns the workspace's fallback focus.
      _focusBeforeReveal = primary;
    } else if (primary != _focusBeforeReveal) {
      widget.session.cancelReveal(request);
      _endReveal();
    }
  }

  void _endReveal() {
    _observedReveal = null;
    _focusBeforeReveal = null;
    _ordinals = const {};
  }

  void _scheduleReveal() {
    if (_frameScheduled) return;
    _frameScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _frameScheduled = false;
      if (mounted) _advanceReveal();
    });
  }

  void _advanceReveal() {
    final session = widget.session;
    final request = session.reveal;
    if (request == null || !_scroll.hasClients) {
      _endReveal();
      return;
    }
    final target = _ordinals[request.questId];
    final position = _scroll.position;
    if (target == null ||
        !position.hasContentDimensions ||
        position.viewportDimension <= 0) {
      session.cancelReveal(request);
      _endReveal();
      return;
    }
    if (!identical(_observedReveal, request)) {
      _observedReveal = request;
      _focusBeforeReveal = FocusManager.instance.primaryFocus;
      _stepsRemaining = _ordinals.length + 2;
    }
    final node = _rowFocus[request.questId];
    final context = node?.context;
    if (node != null && context != null && node.canRequestFocus) {
      session.cancelReveal(request);
      _endReveal();
      restoreFocus(request.questId);
      return;
    }

    // Mounted cache children and a kept-alive old focus may be outside the
    // viewport. Use only visible row positions to decide which way to scan.
    var step = position.viewportDimension * .8;
    for (final MapEntry(key: id, value: focus) in _rowFocus.entries) {
      final order = _ordinals[id];
      final render = focus.context?.findRenderObject();
      if (order == null ||
          render is! RenderBox ||
          !render.attached ||
          !render.hasSize) {
        continue;
      }
      final viewport = RenderAbstractViewport.maybeOf(render);
      if (viewport == null) continue;
      final top = viewport.getOffsetToReveal(render, 0).offset;
      if (top >= position.pixels + position.viewportDimension ||
          top + render.size.height <= position.pixels) {
        continue;
      }
      if (order > target) {
        step = -step;
        break;
      }
    }
    final next = (position.pixels + step).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (next == position.pixels || _stepsRemaining-- == 0) {
      session.cancelReveal(request);
      _endReveal();
      return;
    }
    position.jumpTo(next);
    _scheduleReveal();
  }

  void _setRevealOrdinals(Iterable<QuestReadState> rows) {
    if (widget.session.reveal == null) return;
    _ordinals = {for (final (i, row) in rows.indexed) row.task.id: i};
    _scheduleReveal();
  }

  /// Restores the row when still visible, or focuses the List region.
  void restoreFocus(String? id) {
    final node = widget.session.rows.any((row) => row.task.id == id)
        ? _rowFocus[id]
        : null;
    final context = node?.context;
    if (node != null && context != null && node.canRequestFocus) {
      node.requestFocus();
      // Reveal a clipped edge without moving a row that's already on screen.
      unawaited(
        Scrollable.ensureVisible(
          context,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
        ),
      );
      unawaited(
        Scrollable.ensureVisible(
          context,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ),
      );
    } else {
      _region.requestFocus();
    }
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_primaryFocusChanged);
    if (_observedReveal case final observed?) {
      widget.session.cancelReveal(observed);
    }
    _scroll.dispose();
    _region.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: _region,
    skipTraversal: true,
    child: ListenableBuilder(
      listenable: widget.session,
      builder: (context, _) {
        final plan = widget.session.plan;
        if (plan != null) return _content(plan);
        final quests = widget.session.quests;
        if (quests.areaState is QuestInvalid &&
            quests.catalogIdentity?.tasks.isNotEmpty == true) {
          return Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: EmberStateBanner(
                title: "Quest data can't be shown",
                message:
                    'Two quests share one ID. Refresh item data in Settings.',
                tone: EmberBannerTone.error,
                action: OutlinedButton(
                  onPressed: widget.onOpenItemData,
                  child: const Text('Open item data in Settings'),
                ),
              ),
            ),
          );
        }
        return QuestDataPlaceholder(
          mode: quests.mode,
          loading: quests.areaState is QuestLoading,
          onOpenItemData: widget.onOpenItemData,
          rowHeight: _listRowStandardHeight,
          picture: true,
        );
      },
    ),
  );

  Widget _content(QuestListPlan plan) => LayoutBuilder(
    builder: (context, constraints) {
      final compact = constraints.maxWidth < 920;
      final session = widget.session;
      final traders = _TraderRoster(
        plan,
        session,
        compact: compact,
        pictures: widget.pictures,
      );
      final progressNotice =
          session.quests.progress.progressUnavailableReason != null;
      final main = Listener(
        onPointerSignal: (_) => session.cancelReveal(),
        onPointerDown: (_) => session.cancelReveal(),
        child: NotificationListener<UserScrollNotification>(
          onNotification: (notice) {
            if (notice.direction != ScrollDirection.idle) {
              session.cancelReveal();
            }
            return false;
          },
          child: CustomScrollView(
            key: const ValueKey('quest-list-scroll'),
            controller: _scroll,
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    if (progressNotice)
                      QuestProgressReadNotice(mode: session.quests.mode),
                    _ListControls(
                      session,
                      plan,
                      traderPicker: compact ? traders : null,
                    ),
                    _NextRaid(
                      plan,
                      widget.onOpenMap,
                      progressNotice: progressNotice,
                    ),
                  ],
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 8)),
              ..._rowSlivers(plan),
            ],
          ),
        ),
      );
      return Padding(
        padding: const EdgeInsets.all(12),
        child: PictureViewport(
          child: compact
              ? main
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    SizedBox(width: 210, child: traders),
                    VerticalDivider(width: 1, color: context.ember.hairline),
                    Expanded(child: main),
                  ],
                ),
        ),
      );
    },
  );

  List<Widget> _rowSlivers(QuestListPlan plan) {
    final session = widget.session;
    final rows = session.rows;
    if (rows.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: switch ((session.status, plan.raidStatus)) {
            (final status, QuestRaidStatus.checkingProgress)
                when status != QuestStatusGroup.locked =>
              const EmberEmptyState(
                panel: true,
                icon: Icons.checklist_outlined,
                title: 'Checking quest progress',
                instruction: 'Waiting for progress in this mode.',
              ),
            (final status, QuestRaidStatus.progressUnavailable)
                when status != QuestStatusGroup.locked =>
              const EmberEmptyState(
                panel: true,
                icon: Icons.checklist_outlined,
                title: 'Quest progress is unknown',
                instruction: 'Choose Locked to see quests without confirmed availability.',
              ),
            _ => const EmberEmptyState(
              panel: true,
              icon: Icons.checklist_outlined,
              title: 'No quests match these filters',
              instruction: 'Choose a different status, trader or map.',
            ),
          },
        ),
      ];
    }
    final filter = session.map;
    final selected = session.selection?.task.id;
    Widget rowSliver(
      List<QuestReadState> section, [
      QuestMapPlacement? placement,
    ]) => SliverList.builder(
      itemCount: section.length,
      itemBuilder: (_, index) {
        final row = section[index];
        final id = row.task.id;
        return _QuestListRow(
          key: ValueKey('quest-list-row-$id'),
          row: row,
          plan: plan,
          placement: placement ?? plan.placement(id, filteredMap: filter),
          selected: id == selected,
          rowFocus: _rowFocus,
          pictures: widget.pictures,
          onInspect: () {
            session.selectQuest(id);
            widget.onShowDetails(id);
          },
          onOpenMap: widget.onOpenMap,
        );
      },
    );

    if (!session.groupByMap) {
      _setRevealOrdinals(rows);
      return [rowSliver(rows)];
    }
    final groups = <QuestMapPlacement, List<QuestReadState>>{};
    for (final row in rows) {
      final placement = plan.placement(row.task.id, filteredMap: filter);
      (groups[placement] ??= []).add(row);
    }
    final placements = [
      for (final map in plan.maps) (map: map, multiple: false),
      (map: null, multiple: true),
      (map: null, multiple: false),
    ];
    _setRevealOrdinals(
      placements.expand((placement) => groups[placement] ?? const []),
    );
    return [
      for (final placement in placements)
        if (groups[placement] case final section?) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(2, 8, 2, 4),
              child: Semantics(
                header: true,
                child: Text(
                  placement.map?.name ??
                      (placement.multiple ? 'Multiple maps' : 'Map not known'),
                  style: EmberType.control,
                ),
              ),
            ),
          ),
          rowSliver(section, placement),
        ],
    ];
  }
}

String _statusName(QuestStatusGroup status) => switch (status) {
  QuestStatusGroup.availableNow => 'Available now',
  QuestStatusGroup.active => 'Active',
  QuestStatusGroup.locked => 'Locked',
  QuestStatusGroup.done => 'Done',
};

class _ListControls extends StatelessWidget {
  const _ListControls(this.session, this.plan, {this.traderPicker});
  final QuestListSession session;
  final QuestListPlan plan;
  final Widget? traderPicker;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 6,
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      EmberSegments<QuestStatusGroup>(
        selected: session.status,
        onChanged: session.selectStatus,
        options: [
          for (final status in QuestStatusGroup.values)
            (
              key: ValueKey('quest-list-status-${status.name}'),
              value: status,
              focus: null,
              label: Text.rich(
                TextSpan(
                  text: '${_statusName(status)} ',
                  children: [
                    TextSpan(
                      text:
                          status != QuestStatusGroup.locked &&
                              plan.availableTotal == null
                          ? 'Unknown'
                          : formatCount(session.count(status)),
                      style: TextStyle(color: context.ember.inkTertiary),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ?traderPicker,
          EmberChip(
            label: 'Kappa only',
            leading: const EmberIcon(EmberGlyph.star, size: 12),
            selected: session.kappaOnly,
            onPressed: () => session.setKappaOnly(!session.kappaOnly),
          ),
          PopupMenuButton<QuestMap?>(
            key: const ValueKey('quest-list-map-picker'),
            borderRadius: const BorderRadius.all(Radius.circular(99)),
            tooltip: 'Choose a map',
            enabled: plan.maps.isNotEmpty,
            onSelected: session.selectMap,
            itemBuilder: (context) => [
              // A null result from PopupMenuButton means dismiss, not Any map.
              EmberPopupMenuItem(
                onTap: () => session.selectMap(null),
                child: const Text('Any map'),
              ),
              for (final map in plan.maps)
                EmberPopupMenuItem(value: map, child: Text(map.name)),
            ],
            child: EmberChip.popup(
              label: session.map?.name ?? 'Any map',
              leading: const EmberIcon(EmberGlyph.map, size: 12),
              selected: session.map != null,
              enabled: plan.maps.isNotEmpty,
            ),
          ),
          EmberChip(
            label: 'By map',
            leading: const EmberIcon(EmberGlyph.sort, size: 12),
            selected: session.groupByMap,
            onPressed: () => session.setGroupByMap(!session.groupByMap),
          ),
        ],
      ),
    ],
  );
}

class _TraderRoster extends StatelessWidget {
  const _TraderRoster(
    this.plan,
    this.session, {
    required this.compact,
    required this.pictures,
  });
  final QuestListPlan plan;
  final QuestListSession session;
  final bool compact;
  final PictureCache? pictures;

  String _name(QuestTraderFilter filter) => filter.all
      ? 'All traders'
      : plan.projection.traders[filter.id]?.name ?? 'Other';
  String _count(QuestTraderFilter filter) {
    final count = filter.all
        ? plan.availableTotal
        : plan.availableFor(filter.id);
    return count == null
        ? 'Available count unknown'
        : '${formatCount(count)} available';
  }

  String? _loyalty(QuestTraderFilter filter) {
    if (filter.id case final id?) {
      final level = plan.projection.loyaltyByTrader[id]?.currentLevel;
      return level == null
          ? 'Loyalty level unknown'
          : 'Loyalty level ${formatCount(level)}';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final choices = [
      allQuestTraders,
      for (final id in plan.projection.traders.keys) (id: id, all: false),
      otherQuestTraders,
    ];
    if (compact) {
      return PopupMenuButton<QuestTraderFilter>(
        key: const ValueKey('quest-list-trader-picker'),
        borderRadius: const BorderRadius.all(Radius.circular(99)),
        tooltip: 'Choose a trader',
        onSelected: session.selectTrader,
        initialValue: session.trader,
        itemBuilder: (context) => [
          for (final choice in choices)
            EmberPopupMenuItem(value: choice, child: _labels(choice)),
        ],
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 200),
          child: EmberChip.popup(
            label: _name(session.trader),
            leading: _badge(session.trader, pictures, size: 18),
            selected: !session.trader.all,
            disclosure: true,
          ),
        ),
      );
    }
    return Material(
      type: MaterialType.transparency,
      child: ListView(
        key: const ValueKey('quest-list-traders'),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(8, 4, 8, 8),
            child: Text('Traders', style: EmberType.uiHeading),
          ),
          for (final choice in choices)
            ListTile(
              key: ValueKey(
                'quest-list-trader-${choice.all ? 'all' : choice.id ?? 'other'}',
              ),
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              selected: choice == session.trader,
              selectedTileColor: context.ember.segmentOn,
              leading: _badge(choice, pictures),
              title: _labels(choice, menu: false),
              onTap: () => session.selectTrader(choice),
            ),
        ],
      ),
    );
  }

  TraderBadge? _badge(
    QuestTraderFilter choice,
    PictureCache? cache, {
    double size = 28,
  }) {
    final trader = plan.projection.traders[choice.id];
    return trader == null
        ? null
        : TraderBadge(
            name: trader.name,
            trader: trader,
            cache: cache,
            size: size,
          );
  }

  Widget _labels(QuestTraderFilter choice, {bool menu = true}) {
    final labels = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _name(choice),
          style: EmberType.control,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (_loyalty(choice) case final loyalty?)
          Text(loyalty, style: EmberType.label),
        Text(_count(choice), style: EmberType.label),
      ],
    );
    final badge = menu ? _badge(choice, null) : null;
    return badge == null
        ? labels
        : Row(
            spacing: 8,
            children: [
              badge,
              Expanded(child: labels),
            ],
          );
  }
}

class _OtherIdeasLabel extends StatelessWidget {
  const _OtherIdeasLabel();

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(maxWidth: 200),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    decoration: BoxDecoration(
      border: Border.all(color: context.ember.hairlineStrong),
      borderRadius: BorderRadius.circular(EmberRadius.s),
    ),
    child: const Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Flexible(
          child: Text(
            'Other ideas',
            style: EmberType.control,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Icon(Icons.arrow_drop_down, size: 16),
      ],
    ),
  );
}

const _listRowVerticalInset = 8.0;
const _listRowGap = 4.0;
// Keep the row baseline independent of platform tap density. Wrapped text can
// still make a loaded row taller.
const _listRowStandardHeight = 68.0;

class _QuestListRow extends StatefulWidget {
  const _QuestListRow({
    super.key,
    required this.row,
    required this.plan,
    required this.placement,
    required this.selected,
    required this.rowFocus,
    required this.pictures,
    required this.onInspect,
    required this.onOpenMap,
  });
  final QuestReadState row;
  final QuestListPlan plan;
  final QuestMapPlacement placement;
  final bool selected;
  final Map<String, FocusNode> rowFocus;
  final PictureCache? pictures;
  final VoidCallback onInspect;
  final ValueChanged<String> onOpenMap;

  @override
  State<_QuestListRow> createState() => _QuestListRowState();
}

class _QuestListRowState extends State<_QuestListRow> {
  late final _focus = FocusNode(
    debugLabel: 'Quest List row ${widget.row.task.id}',
  );

  @override
  void initState() {
    super.initState();
    widget.rowFocus[widget.row.task.id] = _focus;
  }

  @override
  void dispose() {
    final id = widget.row.task.id;
    if (identical(widget.rowFocus[id], _focus)) widget.rowFocus.remove(id);
    _focus.dispose();
    super.dispose();
  }

  Widget _mapAction(QuestMap map) {
    final label = 'Open ${map.name}';
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: TextButton(
        onPressed: () => widget.onOpenMap(map.id),
        child: Text('Map', semanticsLabel: label),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    final trader = widget.plan.projection.traders[row.task.traderId];
    final map = widget.placement.map;
    final lock = questLockReasons(widget.plan.projection, row).firstOrNull;
    final summary = widget.plan.projection.objectiveSummary(row.task);
    final entryWord =
        questEntryWord(row) ?? (row.displayState == null ? 'Locked' : null);
    final colors = context.ember;
    return Container(
      constraints: const BoxConstraints(minHeight: _listRowStandardHeight),
      padding: const EdgeInsets.only(bottom: _listRowGap),
      child: Material(
        color: widget.selected ? colors.segmentOn : colors.canvas,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(EmberRadius.s),
          side: BorderSide(
            color: widget.selected ? colors.hairlineStrong : colors.hairline,
          ),
        ),
        child: InkWell(
          focusNode: _focus,
          onTap: widget.onInspect,
          child: Semantics(
            selected: widget.selected,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: _listRowVerticalInset,
              ),
              child: Row(
                spacing: 8,
                children: [
                  if (trader != null)
                    TraderBadge(
                      name: trader.name,
                      trader: trader,
                      cache: widget.pictures,
                      state: row.displayState,
                    )
                  else
                    const SizedBox(
                      width: 32,
                      child: Icon(Icons.assignment_outlined, size: 16),
                    ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 3,
                      children: [
                        Text(
                          row.task.name,
                          style: EmberType.control,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 2,
                          children: [
                            if (entryWord != null)
                              Text(entryWord, style: EmberType.label),
                            if (row.recordedState != null || entryWord == null)
                              Text(
                                questRecordedSummary(row),
                                style: EmberType.label,
                              ),
                            Text(
                              trader?.name ?? 'Other trader',
                              style: EmberType.label.copyWith(
                                color: colors.inkTertiary,
                              ),
                            ),
                            if (row.kappa == QuestGoalMembership.required)
                              const Text(
                                'Kappa required',
                                style: EmberType.label,
                              ),
                            if (row.lightkeeper == QuestGoalMembership.required)
                              const Text(
                                'Lightkeeper required',
                                style: EmberType.label,
                              ),
                            if (summary != null) _ObjectiveMeter(summary),
                          ],
                        ),
                        if (lock != null)
                          Text(
                            lock,
                            style: EmberType.label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  if (map != null) _mapAction(map),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ObjectiveMeter extends StatelessWidget {
  const _ObjectiveMeter(this.summary);
  final QuestObjectiveSummary summary;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: [
      SizedBox(
        width: 48,
        child: EmberProgressBar(
          key: const ValueKey('quest-list-objective-progress'),
          done: summary.done,
          total: summary.total,
          label: 'Listed objectives complete',
        ),
      ),
      ExcludeSemantics(
        child: Text(
          '${formatCount(summary.done)}/${formatCount(summary.total)}',
          style: EmberType.label,
        ),
      ),
    ],
  );
}

class _NextRaid extends StatelessWidget {
  const _NextRaid(this.plan, this.onOpenMap, {required this.progressNotice});
  final QuestListPlan plan;
  final ValueChanged<String> onOpenMap;
  final bool progressNotice;

  @override
  Widget build(BuildContext context) {
    final colors = context.ember;
    final best = plan.raidMaps.firstOrNull;
    final status = switch (plan.raidStatus) {
      QuestRaidStatus.checkingProgress => 'Checking progress',
      QuestRaidStatus.progressUnavailable =>
        progressNotice ? null : 'Progress unavailable',
      QuestRaidStatus.checkingMaps => 'Checking map data',
      QuestRaidStatus.mapsUnavailable => 'Map data unavailable',
      QuestRaidStatus.ready => 'No next raid suggestion',
    };
    return DecoratedBox(
      key: const ValueKey('quest-next-raid'),
      decoration: BoxDecoration(
        color: colors.canvas,
        border: Border.all(color: colors.hairline),
        borderRadius: BorderRadius.circular(EmberRadius.s),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Next raid', style: EmberType.uiHeading),
            if (best == null)
              SizedBox(
                key: const ValueKey('quest-next-raid-status'),
                height: MediaQuery.textScalerOf(context).scale(24),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: status == null
                      ? null
                      : Text(
                          status,
                          style: EmberType.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                ),
              )
            else ...[
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: Text(
                      best.map.name,
                      style: EmberType.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton(
                    onPressed: () => onOpenMap(best.map.id),
                    child: const Text('Map'),
                  ),
                  if (plan.raidMaps.length > 1)
                    PopupMenuButton<QuestMap>(
                      tooltip: 'Other ideas',
                      onSelected: (map) => onOpenMap(map.id),
                      itemBuilder: (_) => [
                        for (final idea in plan.raidMaps.skip(1))
                          EmberPopupMenuItem(
                            value: idea.map,
                            child: Text(
                              '${idea.map.name} · ${_raidSummary(idea)}',
                            ),
                          ),
                      ],
                      child: const _OtherIdeasLabel(),
                    ),
                ],
              ),
              Text(
                _raidSummary(best),
                style: EmberType.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _raidSummary(QuestRaidMap row) {
  final counts =
      '${formatCount(row.active)} active · ${formatCount(row.pickups)} to pick up';
  final traders = row.pickupTraders;
  return traders.isEmpty ? counts : '$counts · ${traders.join(', ')}';
}
