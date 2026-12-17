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
          rowHeight: _questRowExtent(context),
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
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Text(
                        _traderName(plan, session.trader),
                        style: EmberType.title,
                      ),
                    ),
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

  Widget _emptyFilters(QuestListPlan plan) {
    final session = widget.session;
    final recovery = session.emptyRecovery;
    final filters = [
      if (session.kappaOnly) 'Kappa only',
      if (session.map case final map?) map.name,
      if (!session.trader.all) _traderName(plan, session.trader),
    ];
    final emptyStatus = switch (session.status) {
      QuestStatusGroup.availableNow => 'No quests available now',
      QuestStatusGroup.active => 'No active quests',
      QuestStatusGroup.locked => 'No locked quests',
      QuestStatusGroup.done => 'No done quests',
    };
    return EmberEmptyState(
      panel: true,
      glyph: EmberGlyph.quests,
      title: recovery == null ? emptyStatus : 'No quests match these filters',
      instruction: filters.isEmpty
          ? 'Choose a different status to see more quests.'
          : 'Active filters: ${filters.join(' · ')}',
      action: recovery == null
          ? null
          : TextButton(
              onPressed: () {
                session.recoverEmpty(recovery);
                _region.requestFocus();
              },
              child: Text(switch (recovery) {
                QuestListRecovery.kappa => 'Turn off Kappa only',
                QuestListRecovery.map => 'Clear map filter',
                QuestListRecovery.trader => 'Show all traders',
                QuestListRecovery.all => 'Clear filters',
              }),
            ),
    );
  }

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
                glyph: EmberGlyph.quests,
                title: 'Checking quest progress',
                instruction: 'Waiting for progress in this mode.',
              ),
            (final status, QuestRaidStatus.progressUnavailable)
                when status != QuestStatusGroup.locked =>
              const EmberEmptyState(
                panel: true,
                glyph: EmberGlyph.quests,
                title: 'Quest progress is unknown',
                instruction: 'Choose Locked to see quests without confirmed availability.',
              ),
            _ => _emptyFilters(plan),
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
                key: ValueKey(
                  'quest-list-map-heading-${placement.map?.id ?? (placement.multiple ? 'multiple' : 'unknown')}',
                ),
                header: true,
                child: Row(
                  spacing: 8,
                  children: [
                    EmberIcon(
                      EmberGlyph.map,
                      size: 12,
                      color: context.ember.inkTertiary,
                    ),
                    Flexible(
                      child: Text(
                        placement.map?.name ??
                            (placement.multiple
                                ? 'Multiple maps'
                                : 'Map not known'),
                        style: EmberType.label.copyWith(
                          color: context.ember.inkTertiary,
                        ),
                      ),
                    ),
                    Text(
                      formatCount(section.length),
                      style: EmberType.label.copyWith(
                        color: context.ember.inkTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          rowSliver(section, placement),
        ],
    ];
  }
}

String _traderName(QuestListPlan plan, QuestTraderFilter filter) => filter.all
    ? 'All traders'
    : plan.projection.traders[filter.id]?.name ?? 'Other';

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

  String _name(QuestTraderFilter filter) => _traderName(plan, filter);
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
            EmberPopupMenuItem(
              value: choice,
              child: _menuDetails(
                context,
                leading: _badge(choice, null),
                name: _name(choice),
                details: [?_loyalty(choice), _count(choice)],
              ),
            ),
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
            child: Text('Available now, per trader', style: EmberType.label),
          ),
          for (final choice in choices)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: _rosterRow(context, choice),
            ),
        ],
      ),
    );
  }

  Widget _rosterRow(BuildContext context, QuestTraderFilter choice) {
    final colors = context.ember;
    final selected = choice == session.trader;
    final count = choice.all
        ? plan.availableTotal
        : plan.availableFor(choice.id);
    final loyalty = _loyalty(choice);
    final level = plan.projection.loyaltyByTrader[choice.id]?.currentLevel;
    final shape = BorderRadius.circular(EmberRadius.s);
    return SizedBox(
      key: ValueKey(
        'quest-list-trader-${choice.all ? 'all' : choice.id ?? 'other'}',
      ),
      height: _scaledExtent(context, 38),
      child: Material(
        color: selected ? colors.hover : Colors.transparent,
        borderRadius: shape,
        child: InkWell(
          borderRadius: shape,
          onTap: () => session.selectTrader(choice),
          child: Semantics(
            selected: selected,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                spacing: 8,
                children: [
                  _badge(choice, pictures) ??
                      SizedBox(
                        width: 28,
                        child: EmberIcon(
                          EmberGlyph.quests,
                          color: colors.inkSecondary,
                        ),
                      ),
                  Expanded(
                    child: Text(
                      _name(choice),
                      style: EmberType.control.copyWith(
                        color: selected ? colors.ink : colors.inkSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (loyalty != null)
                    Tooltip(
                      message: loyalty,
                      excludeFromSemantics: true,
                      child: Text(
                        level == null ? 'LL ?' : 'LL${formatCount(level)}',
                        semanticsLabel: loyalty,
                        style: EmberType.label.copyWith(
                          color: colors.inkTertiary,
                        ),
                      ),
                    ),
                  Text(
                    count == null ? '–' : formatCount(count),
                    semanticsLabel: _count(choice),
                    style: EmberType.label.copyWith(color: colors.ink),
                  ),
                ],
              ),
            ),
          ),
        ),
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
}

/// A popup menu entry's [name] with quieter [details] on the lines below it.
///
/// The space that separates entries belongs here, not in [EmberPopupMenuItem]:
/// padding there would also make every single-line menu taller.
Widget _menuDetails(
  BuildContext context, {
  Widget? leading,
  required String name,
  required List<String> details,
}) {
  final detailStyle = EmberType.label.copyWith(
    color: context.ember.inkTertiary,
  );
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: EmberSpace.sm),
    child: Row(
      spacing: EmberSpace.sm,
      children: [
        ?leading,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(name, style: EmberType.control),
              for (final detail in details) Text(detail, style: detailStyle),
            ],
          ),
        ),
      ],
    ),
  );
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
        EmberIcon(EmberGlyph.down, size: 12),
      ],
    ),
  );
}

double _scaledExtent(BuildContext context, double extent) =>
    MediaQuery.textScalerOf(context)
        .scale(extent)
        .clamp(extent, double.infinity);

double _questRowExtent(BuildContext context) => _scaledExtent(context, 44);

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
        style: _compactMapAction,
        onPressed: () => widget.onOpenMap(map.id),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            const EmberIcon(EmberGlyph.map, size: 12),
            Flexible(child: Text('Map', semanticsLabel: label)),
          ],
        ),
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
    final metadata = [
      ?entryWord,
      if (row.recordedState != null || entryWord == null)
        questRecordedSummary(row),
      trader?.name ?? 'Other trader',
      ?lock,
      if (row.lightkeeper == QuestGoalMembership.required)
        'Lightkeeper required',
    ].join(' · ');
    final metaStyle = EmberType.label.copyWith(
      color: colors.inkTertiary,
      fontSize: 11.5,
    );
    final selected = widget.selected;
    return SizedBox(
      height: _questRowExtent(context),
      child: Material(
        color: selected ? colors.accentSoft : Colors.transparent,
        borderRadius: selected ? BorderRadius.circular(EmberRadius.s) : null,
        child: InkWell(
          focusNode: _focus,
          onTap: widget.onInspect,
          child: Semantics(
            selected: selected,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  left: selected
                      ? BorderSide(width: 3, color: colors.accent)
                      : BorderSide.none,
                  bottom: BorderSide(color: colors.hairline),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final scale = _scaledExtent(context, 1);
                    final showMapTag = constraints.maxWidth >= 500 * scale;
                    final showMeter = constraints.maxWidth >= 270 * scale;
                    return Row(
                      spacing: 8,
                      children: [
                        SizedBox(
                          width: 30,
                          child: trader != null
                              ? Center(
                                  child: TraderBadge(
                                    name: trader.name,
                                    trader: trader,
                                    cache: widget.pictures,
                                    state: row.displayState,
                                  ),
                                )
                              : const EmberIcon(EmberGlyph.quests, size: 16),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                spacing: 4,
                                children: [
                                  Flexible(
                                    child: Text(
                                      row.task.name,
                                      style: EmberType.control.copyWith(
                                        color: colors.ink,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (row.kappa == QuestGoalMembership.required)
                                    Tooltip(
                                      message: 'Needed for Kappa',
                                      excludeFromSemantics: true,
                                      child: Semantics(
                                        label: 'Needed for Kappa',
                                        child: const EmberIcon(
                                          EmberGlyph.star,
                                          size: 12,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              Tooltip(
                                message: metadata,
                                excludeFromSemantics: true,
                                child: Text(
                                  metadata,
                                  style: metaStyle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (showMapTag)
                          SizedBox(
                            width: 112 * scale,
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: _ListTag(
                                map?.name ??
                                    (widget.placement.multiple
                                        ? 'Multiple maps'
                                        : 'Map not known'),
                              ),
                            ),
                          ),
                        if (showMeter)
                          SizedBox(
                            width: 116 * scale,
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: summary != null
                                  ? _ObjectiveMeter(summary)
                                  : row.group == QuestStatusGroup.availableNow
                                  ? const _ListTag(
                                      'Ready to start',
                                      ready: true,
                                    )
                                  : null,
                            ),
                          ),
                        SizedBox(
                          width: 68 * scale,
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: map == null ? null : _mapAction(map),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final _compactMapAction = TextButton.styleFrom(
  minimumSize: const Size(0, 26),
  padding: const EdgeInsets.symmetric(horizontal: 6),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
);

class _ListTag extends StatelessWidget {
  const _ListTag(this.label, {this.ready = false});

  final String label;
  final bool ready;

  @override
  Widget build(BuildContext context) {
    final colors = context.ember;
    final ink = colors.inkSecondary;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: colors.hairlineStrong),
        borderRadius: BorderRadius.circular(EmberRadius.s),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            if (ready)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.ok,
                  shape: BoxShape.circle,
                ),
                child: const SizedBox.square(dimension: 5),
              ),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: EmberType.label.copyWith(color: ink),
              ),
            ),
          ],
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
      QuestRaidStatus.ready => null,
    };
    if (best == null) {
      return status == null
          ? const SizedBox.shrink()
          : KeyedSubtree(
              key: const ValueKey('quest-next-raid-status'),
              child: Text(
                status,
                style: EmberType.label.copyWith(color: colors.inkTertiary),
              ),
            );
    }
    final total = best.active + best.pickups;
    return Container(
      key: const ValueKey('quest-next-raid'),
      constraints: BoxConstraints(minHeight: _scaledExtent(context, 58)),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.panel,
        border: Border.all(color: colors.hairline),
        borderRadius: BorderRadius.circular(EmberRadius.s),
      ),
      alignment: Alignment.centerLeft,
      child: Row(
        spacing: 10,
        children: [
          const EmberIcon(EmberGlyph.bolt, size: 16),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Next raid: ${best.map.name} moves ${formatCount(total)} '
                  '${total == 1 ? 'quest' : 'quests'} at once',
                  style: EmberType.uiHeading,
                ),
                Text(
                  _raidSummary(best),
                  style: EmberType.label.copyWith(color: colors.inkTertiary),
                ),
              ],
            ),
          ),
          TextButton(
            style: _compactMapAction,
            onPressed: () => onOpenMap(best.map.id),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [EmberIcon(EmberGlyph.map, size: 12), Text('Map')],
            ),
          ),
          if (plan.raidMaps.length > 1)
            PopupMenuButton<QuestMap>(
              tooltip: 'Other ideas',
              onSelected: (map) => onOpenMap(map.id),
              itemBuilder: (context) => [
                for (final idea in plan.raidMaps.skip(1))
                  EmberPopupMenuItem(
                    value: idea.map,
                    child: _menuDetails(
                      context,
                      name: idea.map.name,
                      details: [_raidSummary(idea)],
                    ),
                  ),
              ],
              child: const _OtherIdeasLabel(),
            ),
        ],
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
