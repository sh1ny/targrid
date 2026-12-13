import 'dart:collection';

import 'package:targrid_progress/targrid_progress.dart';

import '../domain/catalog.dart';
import '../domain/local_progress.dart';
import 'quest_checklist.dart';

/// The mutually exclusive groups in Quests List.
enum QuestStatusGroup {
  /// Entry is confirmed by the availability gates.
  availableNow,

  /// Progress records the quest as started.
  active,

  /// Entry is blocked or cannot be confirmed.
  locked,

  /// Progress records a finish or a failure not known to be restartable.
  done,
}

/// The state word and ring shown together for a quest.
enum QuestDisplayState {
  /// Entry is confirmed.
  available('Available'),

  /// The quest is started.
  active('Active'),

  /// An entry gate failed or could not be checked.
  locked('Locked'),

  /// The quest is recorded finished.
  done('Done'),

  /// The quest is recorded failed and not known to be restartable.
  failed('Failed');

  const QuestDisplayState(this.word);

  /// The word paired with the ring.
  final String word;
}

/// Shared facts for one quest in the current mode.
final class QuestReadState {
  const QuestReadState._({
    required this.task,
    required this.group,
    required this.displayState,
    required this.recordedState,
    required this.source,
    required this.availability,
    required this.kappa,
    required this.lightkeeper,
    required this.loyalty,
  });

  /// The catalog record that supplied the quest's facts.
  final CatalogTask task;

  /// The sole group for the quest, distinct from its recorded state.
  final QuestStatusGroup group;

  /// The displayed state, or null when no current check is possible.
  final QuestDisplayState? displayState;

  /// The winning recorded state, if known.
  final ProgressTaskStatus? recordedState;

  /// The origin of the recorded state, absent for unset or unreadable state.
  final ProgressSource? source;

  /// The shared M11 result, or null when current progress cannot be evaluated.
  final TaskAvailability? availability;

  /// Whether this quest is required for Kappa.
  final QuestGoalMembership kappa;

  /// Whether this quest is required for Lightkeeper.
  final QuestGoalMembership lightkeeper;

  /// The assigning trader's current and next loyalty, if known.
  final TraderLoyaltyProgress? loyalty;
}

/// Recorded completions out of the quest's listed objectives.
typedef QuestObjectiveSummary = ({int done, int total});

/// The projected facts and current edit admission for a displayed quest.
typedef QuestStateDetails = ({
  QuestReadState state,
  String? editDisabledReason,
});

/// Quest status and loyalty derived from one mode's current publication.
///
/// Unreadable progress is never substituted with an empty snapshot for the
/// evaluator. An actual empty publication still uses the normal entry gates.
final class QuestStateProjection {
  QuestStateProjection._(
    this.byId,
    this.traders,
    this.loyaltyByTrader,
    this.unavailableReason,
    this._winners,
  );

  /// Creates a projection, or returns null for an unusable quest catalog.
  ///
  /// [winners] contains the joined winners of the current wipe, or is null
  /// when no current read is available. The keys, not the events' original
  /// targets, carry the joined quest identities.
  static QuestStateProjection? build({
    required ProgressCatalog catalog,
    required GameMode mode,
    required Map<ProgressTarget, ProgressEvent>? winners,
    String? unavailableReason,
  }) {
    final ruleMode = switch (mode) {
      GameMode.pvp => ProgressMode.regular,
      GameMode.pve => ProgressMode.pve,
      GameMode.seasonal => ProgressMode.seasonal,
      GameMode.unknown => null,
    };
    if (ruleMode == null || catalog.tasks.length != catalog.tasksById.length) {
      return null;
    }
    final progress = winners == null ? null : _playerProgress(winners);
    final gates = progress == null
        ? null
        : evaluateTasks(catalog, ruleMode, progress);
    final traders = {
      for (final trader in catalog.traders ?? const <CatalogTraderLevels>[])
        trader.id: trader,
    };
    final loyalty = {
      for (final trader in traders.values)
        trader.id: traderLoyaltyProgress(
          trader,
          progress?.traderLoyalty[trader.id],
        ),
    };
    final byId = <String, QuestReadState>{};
    for (final (i, task) in catalog.tasks.indexed) {
      final event =
          winners?[ProgressTarget(
            kind: ProgressEntityKind.task,
            id: task.id,
            field: ProgressField.state,
          )];
      final recorded = switch (event?.value) {
        ProgressTaskState(:final value) => value,
        _ => null,
      };
      final gate = gates?[i];
      final group = switch (gate) {
        TaskAvailability(started: true) => QuestStatusGroup.active,
        TaskAvailability(status: AvailabilityStatus.done) =>
          QuestStatusGroup.done,
        TaskAvailability(finishNow: QuestFinishNow.finishable) =>
          QuestStatusGroup.availableNow,
        _ => QuestStatusGroup.locked,
      };
      final display = switch (group) {
        QuestStatusGroup.active => QuestDisplayState.active,
        QuestStatusGroup.done =>
          recorded == ProgressTaskStatus.failed
              ? QuestDisplayState.failed
              : QuestDisplayState.done,
        QuestStatusGroup.availableNow => QuestDisplayState.available,
        QuestStatusGroup.locked =>
          gate == null ? null : QuestDisplayState.locked,
      };
      byId[task.id] = QuestReadState._(
        task: task,
        group: group,
        displayState: display,
        recordedState: recorded,
        source: recorded == null ? null : event!.source,
        availability: gate,
        kappa: questGoalMembership(task.kappaRequired),
        lightkeeper: questGoalMembership(
          task.lightkeeperRequired,
          hasRequirements: catalog.hasLightkeeperRequirements,
        ),
        loyalty: loyalty[task.traderId],
      );
    }
    return QuestStateProjection._(
      UnmodifiableMapView(byId),
      UnmodifiableMapView(traders),
      UnmodifiableMapView(loyalty),
      winners == null
          ? unavailableReason ?? 'Quest progress is unavailable.'
          : null,
      winners,
    );
  }

  /// The projected quests, in catalog order.
  final Map<String, QuestReadState> byId;

  /// Known traders, in catalog order.
  final Map<String, CatalogTraderLevels> traders;

  /// Recorded loyalty and next level requirements by trader.
  final Map<String, TraderLoyaltyProgress> loyaltyByTrader;

  /// Why no current progress could be evaluated, if applicable.
  final String? unavailableReason;

  final Map<ProgressTarget, ProgressEvent>? _winners;
  late final _objectiveSummaries = <String, QuestObjectiveSummary?>{};

  /// Reads only the objective facts recorded in this projection's current wipe.
  QuestObjectiveReadout objectiveProgress(TaskObjective objective) =>
      readQuestObjective(objective, _winners);

  /// Returns a count only if at least one listed objective has recorded progress.
  ///
  /// Quest state does not imply objective completion. The summary is read on
  /// demand and retained only for this publication.
  QuestObjectiveSummary? objectiveSummary(CatalogTask task) {
    if (_winners?.isNotEmpty != true || task.objectives.isEmpty) return null;
    return _objectiveSummaries.putIfAbsent(task.id, () {
      var done = 0;
      var recorded = false;
      for (final objective in task.objectives) {
        switch (objectiveProgress(objective).done) {
          case true:
            done++;
            recorded = true;
          case false:
            recorded = true;
          case null:
            break;
        }
      }
      return recorded ? (done: done, total: task.objectives.length) : null;
    });
  }
}

PlayerProgress _playerProgress(Map<ProgressTarget, ProgressEvent> winners) {
  final taskStates = <String, TaskProgressState>{};
  final loyalty = <String, int>{};
  int? level;
  PlayerFaction? faction;
  String? edition;
  for (final MapEntry(key: target, value: event) in winners.entries) {
    switch ((target.kind, target.field, event.value)) {
      case (
        ProgressEntityKind.task,
        ProgressField.state,
        ProgressTaskState(:final value),
      ):
        taskStates[target.id] = switch (value) {
          ProgressTaskStatus.started => TaskProgressState.started,
          ProgressTaskStatus.finished => TaskProgressState.finished,
          ProgressTaskStatus.failed => TaskProgressState.failed,
        };
      case (
        ProgressEntityKind.trader,
        ProgressField.loyalty,
        ProgressInteger(:final value),
      ):
        loyalty[target.id] = value;
      case (
        ProgressEntityKind.player,
        ProgressField.level,
        ProgressInteger(:final value),
      ):
        level = value;
      case (
        ProgressEntityKind.player,
        ProgressField.faction,
        ProgressText(:final value),
      ):
        faction = switch (value.toUpperCase()) {
          'BEAR' => PlayerFaction.bear,
          'USEC' => PlayerFaction.usec,
          _ => null,
        };
      case (
        ProgressEntityKind.player,
        ProgressField.edition,
        ProgressText(:final value),
      ):
        edition = value;
      default:
        break;
    }
  }
  return PlayerProgress(
    taskStates: taskStates,
    traderLoyalty: loyalty,
    level: level,
    faction: faction,
    edition: edition,
  );
}
