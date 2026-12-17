import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../application/manual_progress_controller.dart';
import '../application/picture_cache.dart';
import '../application/quest_checklist.dart';
import '../application/quest_state_projection.dart' show QuestDisplayState;
import '../domain/catalog.dart' show GameMode;
import '../domain/number_text.dart';
import 'ember/ember_compact_controls.dart';
import 'ember/ember_icon.dart';
import 'ember/ember_tokens.dart';
import 'ember/theme_access.dart';
import 'ember/view_states.dart';
import 'trader_badge.dart';

/// Whether the selected map can provide objective membership.
enum QuestMapInventory {
  /// Metadata is loading.
  loading,

  /// The map list could not be opened.
  failed,

  /// The selected map is not in the loaded pack.
  unsupported,

  /// The map and its marker inventory are bound.
  ready,
}

/// The selected map's objectives from started quests in the effective mode.
///
/// The checklist attaches [controller] only while mounted and uses the
/// inspector's own scroll view.
class QuestsSection extends StatefulWidget {
  /// Creates the section over [controller].
  const QuestsSection({
    super.key,
    required this.controller,
    required this.objectivesByTask,
    required this.inventory,
    this.pictures,
  });

  /// The shared cache for shown trader portraits.
  final PictureCache? pictures;

  /// The shared projection and actions for local manual progress.
  final ManualProgressController controller;

  /// The objective IDs carried by the current map's markers, by task ID.
  final Map<String, Set<String>> objectivesByTask;

  /// The metadata state independently of the map picture.
  final QuestMapInventory inventory;

  @override
  State<QuestsSection> createState() => _QuestsSectionState();
}

class _QuestsSectionState extends State<QuestsSection> {
  @override
  void initState() {
    super.initState();
    _attach(widget.controller);
  }

  void _attach(ManualProgressController controller) {
    controller.addListener(_changed);
    controller.attach();
  }

  void _detach(ManualProgressController controller) {
    controller.removeListener(_changed);
    controller.detach();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant QuestsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _detach(oldWidget.controller);
      _attach(widget.controller);
    }
  }

  @override
  void dispose() {
    _detach(widget.controller);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    if (controller.mode == GameMode.unknown) {
      return const EmberEmptyState(
        panel: true,
        glyph: EmberGlyph.quests,
        title: 'Choose a game mode',
        instruction: 'Use the mode control in the top bar.',
      );
    }
    if (controller.progressUnavailableReason case final reason?) {
      return EmberStateBanner(
        title: reason,
        message: 'Check Local progress in Settings.',
        tone: EmberBannerTone.warning,
      );
    }
    if (!controller.projectionCurrent) {
      return const EmberLoadingState(
        label: 'Loading local progress…',
        rowHeight: _taskBlockHeight,
        picture: true,
      );
    }
    if (controller.progressCatalog == null) {
      return const EmberEmptyState(
        panel: true,
        glyph: EmberGlyph.quests,
        title: 'Quest data is not available yet.',
        instruction: 'Refresh item data in Settings to see quests.',
      );
    }
    final checklist = controller.questChecklist(
      objectivesByTask: widget.objectivesByTask,
    );
    if (!checklist.hasStartedTasks) {
      return const EmberEmptyState(
        panel: true,
        glyph: EmberGlyph.quests,
        title: 'No quest is started.',
        instruction: 'Accept a quest in game, or set it in Settings under Your progress.',
      );
    }
    switch (widget.inventory) {
      case QuestMapInventory.loading:
        return const EmberLoadingState(
          label: 'Loading map data…',
          rowHeight: _taskBlockHeight,
          picture: true,
        );
      case QuestMapInventory.failed:
        return const EmberStateBanner(
          title: 'Map data could not be opened',
          message: 'Restart Targrid to load the map list again.',
          tone: EmberBannerTone.error,
        );
      case QuestMapInventory.unsupported:
        return const EmberEmptyState(
          panel: true,
          glyph: EmberGlyph.map,
          title: 'Map data is unavailable',
          instruction: 'Choose a supported map to see its objectives.',
        );
      case QuestMapInventory.ready:
        if (checklist.tasks.isEmpty) {
          return const EmberEmptyState(
            panel: true,
            glyph: EmberGlyph.quests,
            title: 'No quest objectives on this map',
            instruction: 'Choose another map to see its objectives.',
          );
        }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, task) in checklist.tasks.indexed)
          _TaskBlock(
            key: ValueKey('quest-task-${task.id}'),
            controller: controller,
            task: task,
            pictures: widget.pictures,
            first: index == 0,
          ),
      ],
    );
  }
}

// Baseline for one objective and a trader badge. Extra objectives and
// wrapped text make a loaded block taller without clipping its content.
const _taskBlockHeight = 72.0;

class _TaskBlock extends StatelessWidget {
  const _TaskBlock({
    super.key,
    required this.controller,
    required this.task,
    required this.pictures,
    required this.first,
  });

  final ManualProgressController controller;
  final QuestTask task;
  final PictureCache? pictures;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final ember = context.ember;
    final trader = task.trader;
    return Container(
      constraints: const BoxConstraints(minHeight: _taskBlockHeight),
      padding: EdgeInsets.only(
        top: first ? 0 : EmberSpace.md,
        bottom: EmberSpace.xs,
      ),
      decoration: first
          ? null
          : BoxDecoration(
              border: Border(top: BorderSide(color: ember.hairline)),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            spacing: 8,
            children: [
              if (trader != null)
                TraderBadge(
                  name: trader.name,
                  trader: trader,
                  cache: pictures,
                  state: QuestDisplayState.active,
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.name,
                      style: EmberType.uiHeading.copyWith(color: ember.ink),
                    ),
                    Wrap(
                      spacing: EmberSpace.xs,
                      children: [
                        if (trader != null)
                          Text(
                            trader.name,
                            style: EmberType.label.copyWith(
                              color: ember.inkTertiary,
                            ),
                          ),
                        Text(
                          'Started',
                          style: EmberType.label.copyWith(
                            color: ember.inkTertiary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: EmberSpace.xs),
          for (final objective in task.objectives)
            _ObjectiveRow(
              key: ValueKey('quest-objective-${task.id}-${objective.id}'),
              controller: controller,
              taskId: task.id,
              objective: objective,
            ),
        ],
      ),
    );
  }
}

class _ObjectiveRow extends StatelessWidget {
  const _ObjectiveRow({
    super.key,
    required this.controller,
    required this.taskId,
    required this.objective,
  });

  final ManualProgressController controller;
  final String taskId;
  final QuestObjective objective;

  String get _suffix => '$taskId-${objective.id}';

  @override
  Widget build(BuildContext context) {
    final ember = context.ember;
    final label = EmberType.label.copyWith(color: ember.inkTertiary);
    final target = controller.objectiveTarget(objective.id);
    final pending = target != null && controller.pending(target);
    final ready =
        target != null && !pending && controller.disabledReason == null;
    final done = objective.done;
    final goal = objective.target;
    final goalText = goal == null ? null : formatCount(goal);
    final action = target == null ? null : controller.actionLabel(target);
    final failure = target == null ? null : controller.failure(target);
    final shared = objective.sharedWith;
    final id = objective.id;
    final description = Text(
      objective.description,
      style: EmberType.body.copyWith(
        color: done ? ember.inkSecondary : ember.ink,
      ),
    );
    final Widget? counter = goalText == null
        ? null
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              EmberCompactIconButton(
                key: ValueKey('quest-minus-$_suffix'),
                glyph: EmberGlyph.minus,
                label: 'One less',
                onPressed: controller.canStepObjective(id, -1)
                    ? () => unawaited(controller.stepObjectiveCount(id, -1))
                    : null,
              ),
              Flexible(
                child: Text(
                  '${formatCount(objective.count)}/$goalText',
                  textAlign: TextAlign.center,
                  style: EmberType.body.copyWith(color: ember.ink),
                ),
              ),
              EmberCompactIconButton(
                key: ValueKey('quest-plus-$_suffix'),
                glyph: EmberGlyph.plus,
                label: 'One more',
                onPressed: controller.canStepObjective(id, 1)
                    ? () => unawaited(controller.stepObjectiveCount(id, 1))
                    : null,
              ),
            ],
          );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          key: ValueKey('quest-tick-$_suffix'),
          tooltip: goalText != null
              ? 'Set to $goalText'
              : done
              ? 'Mark not done'
              : 'Mark done',
          style: IconButton.styleFrom(
            padding: EdgeInsets.zero,
            fixedSize: const Size.square(28),
            minimumSize: const Size.square(28),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.standard,
          ),
          onPressed: ready && !(goal != null && done)
              ? () => unawaited(controller.setObjectiveComplete(id, !done))
              : null,
          icon: Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: done ? ember.ok.withValues(alpha: .1) : null,
              border: Border.all(color: done ? ember.ok : ember.inkSecondary),
              borderRadius: BorderRadius.circular(4),
            ),
            child: done
                ? EmberIcon(EmberGlyph.check, size: 12, color: ember.ok)
                : null,
          ),
        ),
        const SizedBox(width: EmberSpace.sm),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: EmberSpace.xs),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (counter == null)
                  description
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final inlineWidth = MediaQuery.textScalerOf(context)
                          .scale(156);
                      if (constraints.maxWidth < inlineWidth) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [description, counter],
                        );
                      }
                      return Row(
                        spacing: EmberSpace.sm,
                        children: [
                          Expanded(child: description),
                          Flexible(child: counter),
                        ],
                      );
                    },
                  ),
                Wrap(
                  spacing: EmberSpace.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (objective.optional) Text('Optional', style: label),
                    if (pending) Text('Saving…', style: label),
                    if (action != null && target != null)
                      TextButton(
                        key: ValueKey('quest-undo-$_suffix'),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          minimumSize: const Size(0, EmberSize.control),
                          padding: const EdgeInsets.symmetric(
                            horizontal: EmberSpace.sm,
                          ),
                        ),
                        onPressed: ready
                            ? () => unawaited(controller.undoOrRedo(target))
                            : null,
                        child: Text(action),
                      ),
                  ],
                ),
                if (shared.isNotEmpty)
                  Text(
                    'Shared with ${shared.map((task) => task.name).join(', ')}',
                    style: label,
                  ),
                if (failure != null)
                  Text(
                    failure,
                    style: EmberType.label.copyWith(color: ember.errInk),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
