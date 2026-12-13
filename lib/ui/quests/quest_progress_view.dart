import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:targrid_progress/targrid_progress.dart';

import '../../application/manual_progress_controller.dart';
import '../../application/picture_cache.dart';
import '../../application/quest_tree_controller.dart';
import '../../domain/catalog.dart';
import '../../domain/local_progress.dart';
import '../../domain/number_text.dart';
import '../ember/blackgrid_tokens.dart';
import '../ember/ember_tokens.dart';
import '../ember/theme_access.dart';
import '../ember/view_states.dart';
import '../labels.dart';
import '../trader_badge.dart';

/// The missing-input pane shared by the Tree and Progress views.
class QuestDataPlaceholder extends StatelessWidget {
  const QuestDataPlaceholder({
    super.key,
    required this.mode,
    required this.loading,
    required this.onOpenItemData,
  });

  final GameMode mode;
  final bool loading;
  final VoidCallback onOpenItemData;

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
          child: const EmberLoadingState(
            label: 'Loading quest data',
            rowHeight: EmberSize.row,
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

/// Goal counts, manual Lightkeeper access and loyalty for the effective mode.
class QuestProgressView extends StatelessWidget {
  /// Creates the pane using the existing Quests progress projection.
  const QuestProgressView({
    super.key,
    required this.controller,
    required this.onOpenItemData,
    this.pictures,
  });

  /// Supplies the current catalog and recorded local progress.
  final QuestTreeController controller;

  /// The shared cache for shown trader portraits.
  final PictureCache? pictures;

  /// Opens the catalog settings when the mode has no quest data.
  final VoidCallback onOpenItemData;

  bool _isFinished(String id) =>
      controller.recordedState(id) == ProgressTaskStatus.finished;

  @override
  Widget build(BuildContext context) {
    final progress = controller.progress;
    final catalog = progress.progressCatalog;
    if (catalog == null) {
      return QuestDataPlaceholder(
        mode: progress.mode,
        loading: controller.catalogLoading,
        onOpenItemData: onOpenItemData,
      );
    }

    final current = progress.projectionCurrent;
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

    return TraderPortraitViewport(
      child: ListView.builder(
        key: const ValueKey('quest-progress-scroll'),
        padding: const EdgeInsets.all(14),
        itemCount: traders.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (unavailable != null) ...[
                  QuestProgressReadNotice(mode: progress.mode),
                  const SizedBox(height: EmberSpace.sm),
                ] else if (!current) ...[
                  Text('Loading local progress…', style: note),
                  const SizedBox(height: EmberSpace.sm),
                ],
                _Goal('Kappa', goals.kappa, note, questLabel: 'listed'),
                Text(
                  "This count excludes trader loyalty, player level and Collector's item hand-ins.",
                  style: note,
                ),
                const Divider(),
                _Goal(
                  'Lightkeeper',
                  catalog.hasLightkeeperRequirements ? goals.lightkeeper : null,
                  note,
                ),
                _LightkeeperAccess(progress, note),
                const Divider(),
                const Text('Trader loyalty', style: EmberType.title),
                if (missingTraders)
                  Text('Some trader loyalty levels are not known', style: note)
                else if (traders.isEmpty)
                  Text('No traders with multiple loyalty levels', style: note),
              ],
            );
          }
          final trader = traders[index - 1];
          return _Loyalty(
            key: ValueKey('quest-progress-trader-${trader.id}'),
            trader: trader,
            pictures: pictures,
            loyalty: traderLoyaltyProgress(
              trader,
              current ? _recordedLoyalty(progress, trader.id) : null,
            ),
            note: note,
          );
        },
      ),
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

class _Goal extends StatelessWidget {
  const _Goal(this.name, this.goal, this.note, {this.questLabel = 'required'});

  final String name;
  final QuestGoalProgress? goal;
  final TextStyle note;
  final String questLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, style: EmberType.title),
        const SizedBox(height: EmberSpace.xs),
        if (goal case (:final flags, :final finishedCount)) ...[
          Text(
            finishedCount == null
                ? 'Finished quests unknown · ${formatCount(flags.requiredCount)} $questLabel quests'
                : '${formatCount(finishedCount)} of ${formatCount(flags.requiredCount)} $questLabel quests finished',
            style: BlackgridType.control,
          ),
          Text('${formatCount(flags.uncheckedCount)} unchecked', style: note),
        ] else
          const Text(
            'Requirements unavailable for this mode',
            style: EmberType.control,
          ),
      ],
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
        current && progress.disabledReason == null && !progress.pending(target);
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

class _Loyalty extends StatelessWidget {
  const _Loyalty({
    super.key,
    required this.trader,
    required this.pictures,
    required this.loyalty,
    required this.note,
  });

  final CatalogTraderLevels trader;
  final PictureCache? pictures;
  final TraderLoyaltyProgress loyalty;
  final TextStyle note;

  @override
  Widget build(BuildContext context) {
    final (:currentLevel, :next) = loyalty;
    final standing = next?.uncheckedStanding?.toStringAsFixed(2);
    return Padding(
      padding: const EdgeInsets.only(top: EmberSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            spacing: 8,
            children: [
              TraderBadge(name: trader.name, trader: trader, cache: pictures),
              Flexible(child: Text(trader.name, style: EmberType.uiHeading)),
            ],
          ),
          Text('Current loyalty: ${currentLevel ?? 'Unknown'}', style: note),
          if (next != null) ...[
            Text('Next loyalty: ${next.level}', style: note),
            Text('Player level: ${next.playerLevel ?? 'Unknown'}', style: note),
            Text('Standing: ${standing ?? 'Unknown'} · Unchecked', style: note),
          ] else if (currentLevel != null)
            Text('No next loyalty level', style: note),
        ],
      ),
    );
  }
}
