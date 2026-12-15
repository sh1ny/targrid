import 'package:targrid/domain/catalog.dart';
import 'package:targrid_progress/targrid_progress.dart';

const collectorQuestId = 'collector-quest';
const collectorItemA = 'collector-item-a';
const collectorItemB = 'collector-item-b';

TaskObjective collectorHandIn(
  String item, {
  String? objectiveId,
  bool? optional = false,
  num? count = 1,
  List<String>? alternatives,
}) => TaskObjective(
  id: objectiveId ?? '$item-hand-in',
  type: ObjectiveType.giveItem,
  optional: optional,
  count: count,
  facts: ItemFacts(itemIds: alternatives ?? [item], foundInRaid: true),
);

CatalogItem collectorItem(String id, String name) => CatalogItem(
  id: id,
  name: name,
  normalizedName: id,
  noFlea: true,
  iconLink: 'https://assets.tarkov.dev/$id.webp',
  sellOffers: const [CashOffer(traderId: 'fence', currency: 'RUB', price: 250)],
);

CatalogSnapshot collectorSnapshot({
  GameMode mode = GameMode.pvp,
  List<CatalogItem>? items,
  List<TaskObjective>? objectives,
  List<CatalogTask> otherTasks = const [],
  bool includeCollector = true,
}) {
  final inventory =
      items ??
      [
        collectorItem(collectorItemA, 'Alpha token'),
        collectorItem(collectorItemB, 'Beta token'),
      ];
  final handIns =
      objectives ?? [for (final item in inventory) collectorHandIn(item.id)];
  return CatalogSnapshot(
    mode: mode,
    revision: 'collector-fixture',
    observedAt: DateTime(2026, 11, 13, 11),
    items: {for (final item in inventory) item.id: item},
    traders: const {'fence': CatalogTrader(id: 'fence', name: 'Fence')},
    progressCatalog: ProgressCatalog(
      traders: [
        CatalogTraderLevels(id: 'fence', name: 'Fence', levels: [0, 1]),
      ],
      stations: const [],
      tasks: [
        if (includeCollector)
          CatalogTask(
            id: collectorQuestId,
            name: 'Collector',
            normalizedName: 'collector',
            traderId: 'fence',
            kappaRequired: true,
            lightkeeperRequired: false,
            objectives: handIns,
          ),
        ...otherTasks,
      ],
    ),
    requirements: [
      if (includeCollector)
        for (final objective in handIns)
          if (objective.facts case ItemFacts(:final itemIds?))
            ItemRequirement(
              kind: RequirementKind.task,
              sourceId: collectorQuestId,
              sourceName: 'Collector',
              id: objective.id,
              itemIds: itemIds,
              progressIds: [objective.id],
              completionId: objective.id,
              count: objective.count,
              foundInRaid: true,
              gate: RequirementGate(minPlayerLevel: 1),
            ),
    ],
  );
}
