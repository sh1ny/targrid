import 'dart:collection';

import 'package:targrid_progress/targrid_progress.dart';

import '../domain/catalog.dart';
import '../domain/local_progress.dart';
import 'quest_checklist.dart';

/// The item and its required Collector hand-in objective.
typedef CollectorCatalogItem = ({CatalogItem item, TaskObjective objective});

/// The exact one-tick-per-item checklist for the effective mode.
final class CollectorCatalog {
  CollectorCatalog._(this.quest, this.byItem);

  /// Returns no list if the catalog cannot explain every required hand-in.
  static CollectorCatalog? read(
    ProgressCatalog? catalog,
    Map<String, CatalogItem> items,
  ) {
    if (catalog == null) return null;
    CatalogTask? collector;
    for (final task in catalog.tasks) {
      if (task.normalizedName != 'collector') continue;
      if (collector != null) return null;
      collector = task;
    }
    if (collector == null) return null;

    final byItem = <String, CollectorCatalogItem>{};
    for (final objective in collector.objectives) {
      if (objective.optional == true) continue;
      final itemId = switch (objective.facts) {
        ItemFacts(itemIds: [final itemId]) => itemId,
        _ => null,
      };
      final item = items[itemId];
      if (objective.type != ObjectiveType.giveItem ||
          objective.count != 1 ||
          item == null ||
          byItem.containsKey(item.id)) {
        return null;
      }
      byItem[item.id] = (item: item, objective: objective);
    }
    return byItem.isEmpty
        ? null
        : CollectorCatalog._(collector, UnmodifiableMapView(byItem));
  }

  /// The quest that supplied the required hand-ins.
  final CatalogTask quest;

  /// The hand-in rows by catalog item ID.
  final Map<String, CollectorCatalogItem> byItem;
}

/// The player's found mark, which is not an objective or an advice fact.
ProgressTarget collectorFoundTarget(String itemId) => ProgressTarget(
  kind: ProgressEntityKind.collectorItem,
  id: itemId,
  field: ProgressField.found,
);

/// Reads the hand-in record without inferring completion from a found mark.
bool? readCollectorHandIn(
  CollectorCatalogItem entry,
  Map<ProgressTarget, ProgressEvent>? winners,
) => entry.objective.isShared
    ? null
    : readQuestObjective(entry.objective, winners).done;
