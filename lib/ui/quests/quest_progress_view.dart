import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:targrid_progress/targrid_progress.dart';

import '../../application/manual_progress_controller.dart';
import '../../application/picture_cache.dart';
import '../../application/quest_state_projection.dart';
import '../../application/quest_tree_controller.dart';
import '../../domain/catalog.dart';
import '../../domain/local_progress.dart';
import '../../domain/number_text.dart';
import '../ember/blackgrid_tokens.dart';
import '../ember/ember_tokens.dart';
import '../ember/progress_bar.dart';
import '../ember/theme_access.dart';
import '../ember/view_states.dart';
import '../labels.dart';
import '../picture_viewport.dart';
import '../trader_badge.dart';
import 'quest_availability_text.dart';
import 'quest_collector_progress.dart';

/// The missing-input pane shared by the Tree and Progress views.
class QuestDataPlaceholder extends StatelessWidget {
  const QuestDataPlaceholder({
    super.key,
    required this.mode,
    required this.loading,
    required this.onOpenItemData,
    required this.rowHeight,
    this.picture = false,
  });

  final GameMode mode;
  final bool loading;
  final VoidCallback onOpenItemData;

  /// The height of the view's default loaded row or node.
  final double rowHeight;

  /// Whether the loaded rows show a portrait.
  final bool picture;

  @override
  Widget build(BuildContext context) => switch ((mode, loading)) {
    (GameMode.unknown, _) => const EmberEmptyState(
      icon: Icons.sports_esports_outlined,
      title: 'Choose a game mode',
      instruction: 'Use the mode control in the top bar.',
    ),
    (_, true) => Center(
      child: Padding(
        padding: const EdgeInsets.all(EmberSpace.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: EmberLoadingState(
            label: 'Loading quest data',
            rowHeight: rowHeight,
            picture: picture,
          ),
        ),
      ),
    ),
    _ => EmberEmptyState(
      icon: Icons.account_tree_outlined,
      title: 'No quest data for ${modeLabel(mode)} yet',
      instruction:
          'Refresh item data in Settings to get the quests for this mode.',
      action: OutlinedButton(
        onPressed: onOpenItemData,
        child: const Text('Open item data in Settings'),
      ),
    ),
  };
}

/// Warns that saved progress for [mode] is unreadable without hiding quest data.
class QuestProgressReadNotice extends StatelessWidget {
  const QuestProgressReadNotice({super.key, required this.mode});

  final GameMode mode;

  @override
  Widget build(BuildContext context) => EmberStateBanner(
    title: "Progress can't be read for ${modeLabel(mode)}",
    message: 'Check Local progress in Settings.',
    tone: EmberBannerTone.warning,
  );
}

/// Goals, Collector finds, manual Lightkeeper access and loyalty for the effective mode.
class QuestProgressView extends StatefulWidget {
  /// Creates the pane using the existing Quests progress projection.
  const QuestProgressView({
    super.key,
    required this.controller,
    required this.onOpenItemData,
    this.pictures,
  });

  /// Supplies the current catalog and recorded local progress.
  final QuestTreeController controller;

  /// The shared cache for shown item icons and trader portraits.
  final PictureCache? pictures;

  /// Opens the catalog settings when the mode has no quest data.
  final VoidCallback onOpenItemData;

  @override
  State<QuestProgressView> createState() => _QuestProgressViewState();
}

double _tableInset(double width) =>
    width >= 1000 ? EmberSpace.xl : EmberSpace.lg;

double _tableRowHeight(double tableWidth, double scale) =>
    (tableWidth < 530 * scale ? 65 : 46) * scale;

class _QuestProgressViewState extends State<QuestProgressView> {
  QuestStateProjection? _summaryInput;
  _KappaOpenCounts? _openCounts;

  bool _isFinished(String id) =>
      widget.controller.recordedState(id) == ProgressTaskStatus.finished;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final progress = controller.progress;
    final catalog = progress.progressCatalog;
    if (catalog == null) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return QuestDataPlaceholder(
            mode: progress.mode,
            loading: controller.catalogLoading,
            onOpenItemData: widget.onOpenItemData,
            rowHeight: _tableRowHeight(
              width - 2 * _tableInset(width),
              _tableScale(context),
            ),
            picture: true,
          );
        },
      );
    }

    final current = progress.projectionCurrent;
    final level = switch (current ? progress.value(playerLevelTarget) : null) {
      ProgressInteger(:final value) => 'Level ${formatCount(value)}',
      _ => 'Level: Unknown',
    };
    final projection = controller.questStates;
    if (!identical(_summaryInput, projection)) {
      _summaryInput = projection;
      _openCounts = _countOpenKappa(projection);
    }
    final goals = countQuestGoalProgress(
      catalog,
      isFinished: current ? _isFinished : null,
    );
    final traders = progress.traders;
    final unavailable = progress.progressUnavailableReason;
    final missingTraders =
        catalog.traders == null ||
        catalog.traders!.any((trader) => trader.levels == null);
    final note = BlackgridType.label.copyWith(
      color: context.ember.inkSecondary,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final inset = _tableInset(constraints.maxWidth);
        final scale = _tableScale(context);
        final tableWidth = constraints.maxWidth - 2 * inset;
        final standingWidth = tableWidth >= 820 * scale ? 112 * scale : null;
        final rowHeight = _tableRowHeight(tableWidth, scale);
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: inset),
          child: PictureViewport(
            child: CustomScrollView(
              key: const ValueKey('quest-progress-scroll'),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(1, inset, 1, EmberSpace.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: EmberSpace.sm,
                      children: [
                        if (unavailable != null)
                          QuestProgressReadNotice(mode: progress.mode)
                        else if (!current)
                          Text('Loading local progress…', style: note),
                        Row(
                          spacing: EmberSpace.sm,
                          children: [
                            const Expanded(
                              child: Text(
                                'Your progress',
                                style: EmberType.headline,
                              ),
                            ),
                            Flexible(
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: context.ember.raised,
                                    borderRadius: BorderRadius.circular(
                                      EmberRadius.s,
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: EmberSpace.sm,
                                      vertical: EmberSpace.xs,
                                    ),
                                    child: Text(level, style: note),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: EmberSpace.sm),
                        _GoalCards(
                          note: note,
                          kappa: goals.kappa,
                          openCounts: _openCounts,
                          lightkeeper: catalog.hasLightkeeperRequirements
                              ? goals.lightkeeper
                              : null,
                          progress: progress,
                          isFinished: _isFinished,
                          pictures: widget.pictures,
                        ),
                        const SizedBox(height: EmberSpace.sm),
                        const Text('Trader loyalty', style: EmberType.title),
                        if (traders.isNotEmpty)
                          Text(
                            "Standing is unchecked because the game logs don't record it.",
                            style: note,
                          ),
                        if (missingTraders)
                          Text(
                            'Some trader loyalty levels are not known',
                            style: note,
                          )
                        else if (traders.isEmpty)
                          Text(
                            'No traders with multiple loyalty levels',
                            style: note,
                          ),
                      ],
                    ),
                  ),
                ),
                // The rows must see the pinned header's overlap in their
                // viewport clip so TraderBadge releases fully covered images.
                if (traders.isNotEmpty) ...[
                  PinnedHeaderSliver(
                    child: _LoyaltyHeading(standingWidth: standingWidth),
                  ),
                  SliverFixedExtentList.builder(
                    itemExtent: rowHeight,
                    itemCount: traders.length,
                    itemBuilder: (context, index) {
                      final trader = traders[index];
                      return _Loyalty(
                        key: ValueKey('quest-progress-trader-${trader.id}'),
                        trader: trader,
                        pictures: widget.pictures,
                        loyalty: traderLoyaltyProgress(
                          trader,
                          current
                              ? _recordedLoyalty(progress, trader.id)
                              : null,
                        ),
                        standingWidth: standingWidth,
                      );
                    },
                  ),
                ],
                SliverToBoxAdapter(child: SizedBox(height: inset)),
              ],
            ),
          ),
        );
      },
    );
  }
}

int? _recordedLoyalty(ManualProgressController progress, String id) =>
    switch (progress.value(
      ProgressTarget(
        kind: ProgressEntityKind.trader,
        id: id,
        field: ProgressField.loyalty,
      ),
    )) {
      ProgressInteger(:final value) => value,
      _ => null,
    };

typedef _KappaOpenCounts = ({int available, int active, List<int> locks});

_KappaOpenCounts? _countOpenKappa(QuestStateProjection? projection) {
  if (projection == null || projection.unavailableReason != null) return null;
  var available = 0;
  var active = 0;
  final locks = List<int>.filled(QuestLockBucket.values.length, 0);
  for (final quest in projection.byId.values) {
    if (quest.kappa != QuestGoalMembership.required) continue;
    switch (quest.group) {
      case QuestStatusGroup.availableNow:
        available++;
      case QuestStatusGroup.active:
        active++;
      case QuestStatusGroup.locked:
        if (questPrimaryLockBucket(quest) case final bucket?) {
          locks[bucket.index]++;
        }
      case QuestStatusGroup.done:
        break;
    }
  }
  return (available: available, active: active, locks: locks);
}

class _KappaOpenWork extends StatelessWidget {
  const _KappaOpenWork(this.counts, this.note);

  final _KappaOpenCounts? counts;
  final TextStyle note;

  @override
  Widget build(BuildContext context) {
    final counts = this.counts;
    if (counts == null) return Text('Open quests: Unknown', style: note);
    final rows = [
      if (counts.available > 0)
        ('Available now', counts.available, Icons.bolt_outlined),
      if (counts.active > 0)
        ('Active', counts.active, Icons.play_circle_outline),
      for (final bucket in QuestLockBucket.values)
        if (counts.locks[bucket.index] > 0)
          (bucket.label, counts.locks[bucket.index], Icons.lock_outline),
    ];
    if (rows.isEmpty) return Text('No open listed quests', style: note);
    return Column(
      spacing: EmberSpace.xs,
      children: [
        for (final (label, amount, icon) in rows)
          Row(
            spacing: EmberSpace.sm,
            children: [
              Icon(icon, size: 14, color: context.ember.inkSecondary),
              Expanded(child: Text(label, style: EmberType.control)),
              Text(formatCount(amount), style: BlackgridType.control),
            ],
          ),
      ],
    );
  }
}

class _GoalCards extends StatelessWidget {
  const _GoalCards({
    required this.kappa,
    required this.openCounts,
    required this.lightkeeper,
    required this.progress,
    required this.isFinished,
    required this.pictures,
    required this.note,
  });

  final QuestGoalProgress kappa;
  final _KappaOpenCounts? openCounts;
  final QuestGoalProgress? lightkeeper;
  final ManualProgressController progress;
  final bool Function(String id) isFinished;
  final PictureCache? pictures;
  final TextStyle note;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= 1000;
      final flex = wide ? 1 : 0;
      final collector = progress.collectorCatalog;
      return Flex(
        direction: wide ? Axis.horizontal : Axis.vertical,
        crossAxisAlignment: wide
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.stretch,
        spacing: EmberSpace.lg,
        children: [
          Expanded(
            flex: flex,
            child: _Goal(
              key: const ValueKey('quest-progress-goal-Kappa'),
              name: 'Kappa',
              goal: kappa,
              note: note,
              questLabel: 'listed',
              detail: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: EmberSpace.sm,
                children: [
                  Text(
                    "This count excludes trader loyalty, player level and Collector's item hand-ins.",
                    style: note,
                  ),
                  _KappaOpenWork(openCounts, note),
                  QuestCollectorProgress(
                    catalog: collector,
                    progress: progress,
                    scope: progress.writeScope,
                    finished:
                        collector != null && isFinished(collector.quest.id),
                    multiColumn: wide,
                    note: note,
                    pictures: pictures,
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: flex,
            child: _Goal(
              key: const ValueKey('quest-progress-goal-Lightkeeper'),
              name: 'Lightkeeper',
              goal: lightkeeper,
              note: note,
              questLabel: 'required',
              detail: _LightkeeperAccess(progress, note),
            ),
          ),
        ],
      );
    },
  );
}

class _Goal extends StatelessWidget {
  const _Goal({
    super.key,
    required this.name,
    required this.goal,
    required this.note,
    required this.questLabel,
    required this.detail,
  });

  final String name;
  final QuestGoalProgress? goal;
  final TextStyle note;
  final String questLabel;
  final Widget detail;

  @override
  Widget build(BuildContext context) {
    final colors = context.ember;
    final value = goal;
    final questNoun = value?.flags.requiredCount == 1 ? 'quest' : 'quests';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.canvas,
        borderRadius: BorderRadius.circular(EmberRadius.m),
        border: Border.all(color: colors.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(EmberSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: EmberSpace.sm,
          children: [
            Text(name, style: EmberType.title),
            if (value case (:final flags, :final finishedCount)) ...[
              if (finishedCount != null && flags.requiredCount > 0) ...[
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: formatCount(finishedCount),
                        style: BlackgridType.heading.copyWith(
                          fontSize: 34,
                          height: 1,
                        ),
                      ),
                      TextSpan(
                        text:
                            ' of ${formatCount(flags.requiredCount)} $questLabel $questNoun finished',
                      ),
                    ],
                  ),
                  style: BlackgridType.control,
                ),
                ExcludeSemantics(
                  child: EmberProgressBar(
                    done: finishedCount,
                    total: flags.requiredCount,
                    label: name,
                    headline: true,
                    allowComplete: flags.uncheckedCount == 0,
                  ),
                ),
              ] else
                Text(
                  finishedCount == null
                      ? 'Finished quests unknown · ${formatCount(flags.requiredCount)} $questLabel $questNoun'
                      : '${formatCount(finishedCount)} of ${formatCount(flags.requiredCount)} $questLabel $questNoun finished',
                  style: BlackgridType.control,
                ),
              Text(
                '${formatCount(flags.uncheckedCount)} unchecked',
                style: note,
              ),
            ] else
              const Text(
                'Requirements unavailable for this mode',
                style: EmberType.control,
              ),
            detail,
          ],
        ),
      ),
    );
  }
}

class _LightkeeperAccess extends StatelessWidget {
  const _LightkeeperAccess(this.progress, this.note);

  final ManualProgressController progress;
  final TextStyle note;

  @override
  Widget build(BuildContext context) {
    const target = playerLightkeeperAccessTarget;
    final current = progress.projectionCurrent;
    final event = current ? progress.winners[target] : null;
    final value = event?.value;
    final ready =
        current &&
        progress.disabledReason == null &&
        !progress.progressFirstWritePending &&
        !progress.pending(target);
    final failure = current ? progress.failure(target) : null;
    final fence = progress.writeFence();
    final undo = event?.undoOf == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Material(
          type: MaterialType.transparency,
          child: CheckboxListTile(
            title: const Text(
              'I have Lightkeeper access',
              style: EmberType.control,
            ),
            subtitle: Text(
              !current
                  ? 'Access status unknown.'
                  : value is ProgressBoolean
                  ? 'Set by you. Targrid does not verify access.'
                  : 'Not set by you.',
              style: note,
            ),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            dense: true,
            value: value is ProgressBoolean && value.value,
            onChanged: ready
                ? (checked) => unawaited(
                    progress.setLightkeeperAccess(checked!, fence: fence),
                  )
                : null,
          ),
        ),
        if (event != null)
          OutlinedButton(
            onPressed: ready
                ? () => unawaited(
                    progress.undoOrRedo(
                      target,
                      shown: ShownChange(
                        fence: fence,
                        eventId: event.eventId,
                        undo: undo,
                      ),
                    ),
                  )
                : null,
            child: Text(undo ? 'Undo access change' : 'Redo access change'),
          ),
        if (failure != null)
          Text(
            'Not saved: $failure',
            style: note.copyWith(color: context.ember.errInk),
          ),
      ],
    );
  }
}

double _tableScale(BuildContext context) {
  final scaler = MediaQuery.textScalerOf(context);
  final body = EmberType.body.fontSize!;
  final label = EmberType.label.fontSize!;
  return math.max(
    1.0,
    math.max(scaler.scale(body) / body, scaler.scale(label) / label),
  );
}

class _LoyaltyHeading extends StatelessWidget {
  const _LoyaltyHeading({required this.standingWidth});

  final double? standingWidth;

  @override
  Widget build(BuildContext context) {
    final colors = context.ember;
    final style = EmberType.label.copyWith(color: colors.inkTertiary);
    Widget heading(String text, {bool right = false}) => Semantics(
      header: true,
      child: Text(
        text,
        textAlign: right ? TextAlign.right : TextAlign.start,
        style: style,
      ),
    );

    return DecoratedBox(
      key: const ValueKey('quest-progress-trader-heading'),
      decoration: BoxDecoration(
        color: colors.canvas,
        border: Border(bottom: BorderSide(color: colors.hairline)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 9),
        child: _LoyaltyCells(
          trader: heading('Trader'),
          level: heading('Level', right: true),
          standingWidth: standingWidth,
          standing: standingWidth == null
              ? null
              : heading('Standing', right: true),
          requirements: heading('Next level needs'),
        ),
      ),
    );
  }
}

class _LoyaltyCells extends StatelessWidget {
  const _LoyaltyCells({
    required this.trader,
    required this.level,
    required this.standingWidth,
    required this.standing,
    required this.requirements,
  });

  final Widget trader;
  final Widget level;
  final double? standingWidth;
  final Widget? standing;
  final Widget requirements;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        flex: standingWidth == null ? 12 : 3,
        child: Padding(
          padding: const EdgeInsets.only(left: 16, right: 8),
          child: trader,
        ),
      ),
      Expanded(
        flex: standingWidth == null ? 7 : 2,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: level,
        ),
      ),
      if (standingWidth case final width?)
        SizedBox(
          width: width,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: standing,
          ),
        ),
      Expanded(
        flex: standingWidth == null ? 21 : 4,
        child: Padding(
          padding: const EdgeInsets.only(left: 8, right: 16),
          child: requirements,
        ),
      ),
    ],
  );
}

class _Loyalty extends StatefulWidget {
  const _Loyalty({
    super.key,
    required this.trader,
    required this.pictures,
    required this.loyalty,
    required this.standingWidth,
  });

  final CatalogTraderLevels trader;
  final PictureCache? pictures;
  final TraderLoyaltyProgress loyalty;
  final double? standingWidth;

  @override
  State<_Loyalty> createState() => _LoyaltyState();
}

class _LoyaltyState extends State<_Loyalty> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final trader = widget.trader;
    final standingWidth = widget.standingWidth;
    final (:currentLevel, :next) = widget.loyalty;
    final levelText = currentLevel == null ? null : formatCount(currentLevel);
    final colors = context.ember;
    final body = EmberType.body.copyWith(color: colors.inkSecondary);
    final note = BlackgridType.label.copyWith(color: colors.inkTertiary);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _hovered ? colors.hover : colors.canvas,
          border: Border(bottom: BorderSide(color: colors.hairline)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 4, 0, 5),
          child: _LoyaltyCells(
            trader: Row(
              spacing: 8,
              children: [
                TraderBadge(
                  name: trader.name,
                  trader: trader,
                  cache: widget.pictures,
                ),
                Expanded(
                  child: Tooltip(
                    message: trader.name,
                    excludeFromSemantics: true,
                    child: Text(
                      trader.name,
                      style: body.copyWith(color: colors.ink),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textHeightBehavior: const TextHeightBehavior(
                        applyHeightToFirstAscent: false,
                        applyHeightToLastDescent: false,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            level: currentLevel == null
                ? Text(
                    'Unknown',
                    semanticsLabel: 'Loyalty level unknown',
                    textAlign: TextAlign.right,
                    style: body,
                  )
                : Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: _LoyaltyPips(
                          levels: trader.levels!,
                          current: currentLevel,
                        ),
                      ),
                      Text(
                        'LL$levelText',
                        semanticsLabel: 'Loyalty level $levelText',
                        style: body.copyWith(color: colors.ink),
                      ),
                    ],
                  ),
            standingWidth: standingWidth,
            standing: standingWidth != null && next != null
                ? Text('Unchecked', textAlign: TextAlign.right, style: note)
                : null,
            requirements: next != null
                ? _LoyaltyNeeds(
                    next: next,
                    body: body,
                    note: note,
                    showStanding: standingWidth != null,
                  )
                : currentLevel == null
                ? const SizedBox.shrink()
                : Text('No next loyalty level', style: note),
          ),
        ),
      ),
    );
  }
}

class _LoyaltyNeeds extends StatelessWidget {
  const _LoyaltyNeeds({
    required this.next,
    required this.body,
    required this.note,
    required this.showStanding,
  });

  final TraderLoyaltyTarget next;
  final TextStyle body;
  final TextStyle note;
  final bool showStanding;

  @override
  Widget build(BuildContext context) {
    final (:level, :playerLevel, :uncheckedStanding) = next;
    final rank = formatCount(level);
    final standing = uncheckedStanding?.toStringAsFixed(2) ?? 'Unknown';
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            Text(
              'LL$rank',
              semanticsLabel: 'Next loyalty level $rank',
              style: body,
            ),
            Text(
              'Player level: ${playerLevel == null ? 'Unknown' : formatCount(playerLevel)}',
              style: body,
            ),
          ],
        ),
        Text(
          'Standing: $standing${showStanding ? '' : ' · Unchecked'}',
          style: note,
        ),
      ],
    );
  }
}

class _LoyaltyPips extends StatelessWidget {
  const _LoyaltyPips({required this.levels, required this.current});

  final List<int> levels;
  final int current;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const pipWidth = 14.0;
      const gap = 3.0;
      if (levels.length * (pipWidth + gap) - gap > constraints.maxWidth) {
        return const SizedBox.shrink();
      }
      final colors = context.ember;
      final fill = current == levels.last ? colors.ok : colors.inkSecondary;
      return ExcludeSemantics(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          spacing: gap,
          children: [
            for (final level in levels)
              SizedBox(
                width: pipWidth,
                height: 6,
                child: DecoratedBox(
                  key: ValueKey('quest-progress-pip-$level'),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    color: level <= current ? fill : colors.press,
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}
