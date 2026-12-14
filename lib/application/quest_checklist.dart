import 'package:targrid_progress/targrid_progress.dart';

import '../domain/local_progress.dart';
import '../domain/objective_progress.dart';

/// The register a counter objective's count is recorded in.
ProgressTarget objectiveCountRegister(String objectiveId) => ProgressTarget(
  kind: ProgressEntityKind.objective,
  id: objectiveId,
  field: ProgressField.count,
);

/// The register an objective's completion is recorded in.
ProgressTarget objectiveCompleteRegister(String objectiveId) => ProgressTarget(
  kind: ProgressEntityKind.objective,
  id: objectiveId,
  field: ProgressField.complete,
);

/// Recorded objective completion and count, with a known counter target.
typedef QuestObjectiveReadout = ({bool? done, int? count, int? target});

/// Reads the objective registers without turning missing values into zero.
QuestObjectiveReadout readQuestObjective(
  TaskObjective objective,
  Map<ProgressTarget, ProgressEvent>? winners,
) {
  final target = objectiveCounterTarget(objective);
  final count = target == null || winners == null
      ? null
      : _recordedCount(winners, objective.id);
  final complete =
      switch (winners?[objectiveCompleteRegister(objective.id)]?.value) {
        ProgressBoolean(:final value) => value,
        _ => null,
      };
  return (
    target: target,
    count: count,
    done: complete == null && count == null
        ? null
        : objectiveDone(
            objective,
            complete: complete ?? false,
            count: count ?? 0,
          ),
  );
}

/// A task named only by its identity and display name.
final class QuestTaskRef {
  /// Creates a task reference.
  const QuestTaskRef({required this.id, required this.name});

  /// The task ID.
  final String id;

  /// The task's display name.
  final String name;
}

/// One objective of a started task with its recorded progress.
final class QuestObjective {
  /// Creates an objective row.
  const QuestObjective({
    required this.id,
    required this.description,
    required this.optional,
    required this.target,
    required this.count,
    required this.done,
    required this.sharedWith,
  });

  /// The objective ID.
  final String id;

  /// The English description, or the objective type when it has none.
  final String description;

  /// Whether the objective is optional.
  final bool optional;

  /// The target count of a counter objective, or `null` for any other.
  final int? target;

  /// The recorded count, 0 when none is recorded or for a non-counter.
  final int count;

  /// Whether the objective is complete or its count reached the target.
  final bool done;

  /// The other tasks of the catalog that list this shared objective.
  final List<QuestTaskRef> sharedWith;

  /// Whether the objective has a target count over 1.
  bool get isCounter => target != null;
}

/// A started task and its objectives.
final class QuestTask {
  /// Creates a task row.
  const QuestTask({
    required this.id,
    required this.name,
    required this.trader,
    required this.objectives,
  });

  /// The task ID.
  final String id;

  /// The task's display name.
  final String name;

  /// The assigning trader's catalog record, matched by ID.
  final CatalogTraderLevels? trader;

  /// The assigning trader's name, or `null` when unknown.
  String? get traderName => trader?.name;

  /// The objectives in catalog order.
  final List<QuestObjective> objectives;
}

/// The started tasks with objectives on the selected map, ordered for display.
final class QuestChecklist {
  /// Creates a checklist from ordered tasks and the mode's started state.
  const QuestChecklist(this.tasks, {this.hasStartedTasks = false});

  /// The empty checklist.
  static const empty = QuestChecklist([]);

  /// Tasks with matching objectives, ordered by trader and task name.
  final List<QuestTask> tasks;

  /// Whether the active wipe has any known started task, even on another map.
  final bool hasStartedTasks;
}

/// The quest markers' view of progress: which tasks are started and which
/// objectives are done.
final class QuestMarkerFilter {
  /// Creates a filter from copies of the given sets.
  QuestMarkerFilter({
    required Set<String> startedTaskIds,
    required Set<String> doneObjectiveIds,
  }) : startedTaskIds = Set.unmodifiable(startedTaskIds),
       doneObjectiveIds = Set.unmodifiable(doneObjectiveIds);

  /// IDs of tasks whose current state is started, listed in the catalog or not.
  final Set<String> startedTaskIds;

  /// IDs of objectives whose completion or count says they are done.
  final Set<String> doneObjectiveIds;

  @override
  bool operator ==(Object other) =>
      other is QuestMarkerFilter &&
      startedTaskIds.length == other.startedTaskIds.length &&
      doneObjectiveIds.length == other.doneObjectiveIds.length &&
      startedTaskIds.containsAll(other.startedTaskIds) &&
      doneObjectiveIds.containsAll(other.doneObjectiveIds);

  @override
  int get hashCode =>
      Object.hash(startedTaskIds.length, doneObjectiveIds.length);
}

bool _isStarted(Map<ProgressTarget, ProgressEvent> winners, String taskId) =>
    winners[ProgressTarget(
          kind: ProgressEntityKind.task,
          id: taskId,
          field: ProgressField.state,
        )]
        ?.value ==
    const ProgressTaskState(ProgressTaskStatus.started);

int? _recordedCount(Map<ProgressTarget, ProgressEvent> winners, String id) =>
    switch (winners[objectiveCountRegister(id)]?.value) {
      ProgressInteger(:final value) => value,
      _ => null,
    };

/// Derives the map checklist from the mode's catalog and winners.
///
/// [objectivesByTask] contains task-scoped objective IDs from the map's
/// inventory. Started IDs missing from [catalog] are not shown.
QuestChecklist buildQuestChecklist({
  required ProgressCatalog? catalog,
  required Map<ProgressTarget, ProgressEvent> winners,
  required Map<String, Set<String>> objectivesByTask,
}) {
  if (catalog == null) return QuestChecklist.empty;
  late final tradersById = <String, CatalogTraderLevels>{
    for (final trader in catalog.traders ?? const <CatalogTraderLevels>[])
      trader.id: trader,
  };
  late final sharedTasks = _indexSharedTasks(catalog);
  final tasks = <QuestTask>[];
  var hasStartedTasks = false;
  for (final task in catalog.tasks) {
    if (!_isStarted(winners, task.id)) continue;
    hasStartedTasks = true;
    final mapObjectives = objectivesByTask[task.id];
    if (mapObjectives == null) continue;
    List<QuestObjective>? rows;
    for (final objective in task.objectives) {
      if (!mapObjectives.contains(objective.id)) continue;
      (rows ??= []).add(
        _objectiveRow(
          objective,
          task.id,
          winners,
          catalog.sharedObjectiveIds.contains(objective.id)
              ? sharedTasks[objective.id]
              : null,
        ),
      );
    }
    if (rows == null) continue;
    tasks.add(
      QuestTask(
        id: task.id,
        name: task.name,
        trader: tradersById[task.traderId],
        objectives: List.unmodifiable(rows),
      ),
    );
  }
  int byTrader(QuestTask a, QuestTask b) {
    final aTrader = a.traderName, bTrader = b.traderName;
    if (aTrader != bTrader) {
      if (aTrader == null) return 1;
      if (bTrader == null) return -1;
      final compared = _compareText(aTrader, bTrader);
      if (compared != 0) return compared;
    }
    return _compareText(a.name, b.name);
  }

  tasks.sort(byTrader);
  return QuestChecklist(
    List.unmodifiable(tasks),
    hasStartedTasks: hasStartedTasks,
  );
}

Map<String, List<QuestTaskRef>> _indexSharedTasks(ProgressCatalog catalog) {
  final listing = <String, List<QuestTaskRef>>{};
  for (final task in catalog.tasks) {
    for (final objective in task.objectives) {
      if (!catalog.sharedObjectiveIds.contains(objective.id)) continue;
      (listing[objective.id] ??= []).add(
        QuestTaskRef(id: task.id, name: task.name),
      );
    }
  }
  return listing;
}

QuestObjective _objectiveRow(
  TaskObjective objective,
  String taskId,
  Map<ProgressTarget, ProgressEvent> winners,
  List<QuestTaskRef>? listing,
) {
  final readout = readQuestObjective(objective, winners);
  return QuestObjective(
    id: objective.id,
    description:
        objective.description ?? objective.rawType ?? objective.type.name,
    optional: objective.optional ?? false,
    target: readout.target,
    count: readout.count ?? 0,
    done: readout.done ?? false,
    sharedWith: List.unmodifiable([
      for (final ref in listing ?? const <QuestTaskRef>[])
        if (ref.id != taskId) ref,
    ]),
  );
}

int _compareText(String a, String b) {
  final folded = a.toLowerCase().compareTo(b.toLowerCase());
  return folded != 0 ? folded : a.compareTo(b);
}

/// Derives the quest marker filter, or `null` when no task is started.
///
/// Without the mode's [catalog] an objective is done only by a recorded
/// completion, since its target count is unknown.
QuestMarkerFilter? buildQuestMarkerFilter({
  required ProgressCatalog? catalog,
  required Map<ProgressTarget, ProgressEvent> winners,
}) {
  final started = <String>{};
  final done = <String>{};
  for (final MapEntry(key: target, value: event) in winners.entries) {
    switch ((target.kind, target.field, event.value)) {
      case (
        ProgressEntityKind.task,
        ProgressField.state,
        ProgressTaskState(value: ProgressTaskStatus.started),
      ):
        started.add(target.id);
      case (
        ProgressEntityKind.objective,
        ProgressField.complete,
        ProgressBoolean(value: true),
      ):
        done.add(target.id);
      default:
    }
  }
  if (started.isEmpty) return null;
  if (catalog != null) {
    for (final task in catalog.tasks) {
      for (final objective in task.objectives) {
        if (objectiveDone(
          objective,
          complete: done.contains(objective.id),
          count: _recordedCount(winners, objective.id) ?? 0,
        )) {
          done.add(objective.id);
        }
      }
    }
  }
  return QuestMarkerFilter(startedTaskIds: started, doneObjectiveIds: done);
}
