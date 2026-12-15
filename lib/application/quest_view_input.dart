import 'dart:collection';

import 'package:targrid_progress/targrid_progress.dart';

/// The normalized local quests, external prerequisites and links of one view.
final class QuestViewInput {
  QuestViewInput._(
    this.localIds,
    this.externalIds,
    this.edges,
    this.orderedIds,
    this._local,
    this._external,
  );

  /// Merges one listed trader group or all raw groups belonging to Other.
  ///
  /// [catalogOrder] gives the position of every quest in the catalog.
  factory QuestViewInput.fromTraderGroups(
    Iterable<TraderQuestGraph> groups, {
    required Map<String, int> catalogOrder,
  }) {
    final local = <String>{};
    final external = <String>{};
    final pairs = <(String, String), List<List<TaskStatus>?>>{};
    for (final group in groups) {
      for (final quest in group.localTasks) {
        local.add(quest.id);
      }
      for (final quest in group.externalPrerequisites) {
        external.add(quest.id);
      }
      for (final edge in group.edges) {
        final pair = (edge.requirement.taskId, edge.dependentTaskId);
        (pairs[pair] ??= []).add(edge.requirement.statuses);
      }
    }
    return QuestViewInput._normalize(local, external, pairs, catalogOrder);
  }

  /// Builds the induced graph of the given IDs in catalog order.
  factory QuestViewInput.fromSelection(
    Set<String> ids,
    ProgressCatalog catalog,
    Map<String, int> catalogOrder,
  ) {
    final pairs = <(String, String), List<List<TaskStatus>?>>{};
    for (final id in ids) {
      final task = catalog.tasksById[id]!;
      for (final row in task.prerequisites ?? const <TaskPrerequisite>[]) {
        if (ids.contains(row.taskId)) {
          (pairs[(row.taskId, id)] ??= []).add(row.statuses);
        }
      }
    }
    return QuestViewInput._normalize(ids, {}, pairs, catalogOrder);
  }

  factory QuestViewInput._normalize(
    Set<String> local,
    Set<String> external,
    Map<(String, String), List<List<TaskStatus>?>> pairs,
    Map<String, int> catalogOrder,
  ) {
    external.removeAll(local);
    final order = [...local, ...external]
      ..sort((a, b) => catalogOrder[a]!.compareTo(catalogOrder[b]!));
    return QuestViewInput._(
      List.unmodifiable(order.where(local.contains)),
      List.unmodifiable(order.where(external.contains)),
      UnmodifiableListView([
        for (final MapEntry(key: (from, to), value: rows) in pairs.entries)
          QuestViewEdge._(from, to, UnmodifiableListView(rows)),
      ]),
      UnmodifiableListView(order),
      local,
      external,
    );
  }

  /// The view's own quests, in catalog order.
  final List<String> localIds;

  /// The prerequisites from other views, in catalog order.
  final List<String> externalIds;

  /// The distinct ordered pairs of prerequisite and dependent.
  final List<QuestViewEdge> edges;

  /// The local and external quest IDs together, in catalog order.
  final List<String> orderedIds;

  final Set<String> _local;
  final Set<String> _external;

  /// Whether [id] belongs to the view as a local or external quest.
  bool contains(String id) => _local.contains(id) || _external.contains(id);

  /// Whether [id] belongs to a different view.
  bool isExternal(String id) => _external.contains(id);
}

/// One prerequisite pair and all of its original status rows.
final class QuestViewEdge {
  QuestViewEdge._(this.from, this.to, this.statusRows)
    : dashed = statusRows.every(_dashedRow);

  /// The prerequisite quest.
  final String from;

  /// The quest that needs the prerequisite.
  final String to;

  /// The accepted statuses from each row, retaining unknown lists.
  final List<List<TaskStatus>?> statusRows;

  /// Whether every row accepts a known status but never finished.
  final bool dashed;
}

bool _dashedRow(List<TaskStatus>? statuses) {
  if (statuses == null) return false;
  var known = false;
  for (final status in statuses) {
    if (status == TaskStatus.complete) return false;
    if (status != TaskStatus.unknown) known = true;
  }
  return known;
}
