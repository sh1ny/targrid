import '../maps/quest_map_lookup.dart';
import 'quest_state_projection.dart';

/// The first missing input for Next raid, or the state after both resolve.
enum QuestRaidStatus {
  /// The current progress read has not settled.
  checkingProgress,

  /// No current recorded progress is available.
  progressUnavailable,

  /// The current prepared inventory or identity join has not settled.
  checkingMaps,

  /// The current map identities could not be loaded.
  mapsUnavailable,

  /// Inputs are current; there may still be no eligible objective maps.
  ready,
}

/// The grouping and optional Map destination for one visible quest.
typedef QuestMapPlacement = ({QuestMap? map, bool multiple});

/// One map in Next raid, with distinct eligible quests by kind.
final class QuestRaidMap {
  QuestRaidMap._(this.map, this.active, this.pickups, this.pickupTraders);

  /// The prepared map to open without selecting any marker.
  final QuestMap map;

  /// The number of started quests with work on the map.
  final int active;

  /// The number of confirmed available quests with work on the map.
  final int pickups;

  /// The names of known pickup traders, in catalog order.
  final List<String> pickupTraders;

  /// The count used to rank distinct quests on this map.
  int get total => active + pickups;
}

/// Map placements, trader counts and global raid ranking for one publication.
final class QuestListPlan {
  QuestListPlan._(
    this._availableByTrader,
    this._questMaps, {
    required this.projection,
    required this.maps,
    required this.raidStatus,
    required this.raidMaps,
    required this.availableTotal,
  });

  /// Resolves each quest's known map facts and ranks eligible objective maps.
  ///
  /// Progress is checked before map readiness. An already usable publication
  /// remains usable while a refresh is checking either input in the background.
  static QuestListPlan build({
    required QuestStateProjection projection,
    required QuestMapIndex? maps,
    bool checkingProgress = false,
    bool checkingMaps = false,
  }) {
    final raidStatus = projection.unavailableReason != null
        ? (checkingProgress
              ? QuestRaidStatus.checkingProgress
              : QuestRaidStatus.progressUnavailable)
        : maps == null
        ? (checkingMaps
              ? QuestRaidStatus.checkingMaps
              : QuestRaidStatus.mapsUnavailable)
        : QuestRaidStatus.ready;
    final questMaps = <String, _QuestMaps>{};
    final ranks = <QuestMap, _RaidCounts>{};
    final availableByTrader = <String?, int>{};
    var availableTotal = 0;
    for (final row in projection.byId.values) {
      final task = row.task;
      final traderId = projection.traders.containsKey(task.traderId)
          ? task.traderId
          : null;
      if (row.group == QuestStatusGroup.availableNow) {
        availableTotal++;
        availableByTrader.update(
          traderId,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
      }
      if (maps == null) continue;
      final primary = maps.resolve(task.mapId);
      final active = row.group == QuestStatusGroup.active;
      final canRank =
          raidStatus == QuestRaidStatus.ready &&
          (active || row.group == QuestStatusGroup.availableNow);
      Set<QuestMap>? objectives;
      Set<QuestMap>? raid;
      for (final objective in task.objectives) {
        final ids = objective.mapIds;
        if (ids == null || ids.isEmpty) continue;
        final contributes =
            canRank &&
            objective.optional == false &&
            projection.objectiveProgress(objective).done != true;
        for (final id in ids) {
          final map = maps.resolve(id);
          if (map == null) continue;
          (objectives ??= {}).add(map);
          if (contributes) (raid ??= {}).add(map);
        }
      }
      if (primary != null || objectives != null) {
        questMaps[task.id] = (
          primary: primary,
          objectives: objectives ?? const {},
        );
      }
      if (raid == null) continue;
      for (final map in raid) {
        final rank = ranks.putIfAbsent(map, _RaidCounts.new);
        if (active) {
          rank.active++;
        } else {
          rank.pickups++;
          if (traderId != null) (rank.traderIds ??= {}).add(traderId);
        }
      }
    }
    return QuestListPlan._(
      availableByTrader,
      questMaps,
      projection: projection,
      maps: maps?.mapsInOrder ?? const [],
      raidStatus: raidStatus,
      raidMaps: ranks.isEmpty ? const [] : _ranked(maps!, ranks, projection),
      availableTotal: projection.unavailableReason == null
          ? availableTotal
          : null,
    );
  }

  /// The current quest ledger and availability projection used by this plan.
  final QuestStateProjection projection;

  /// The known options for the map filter, in stable pack order.
  final List<QuestMap> maps;

  /// The availability of the raid card inputs.
  final QuestRaidStatus raidStatus;

  /// The recommendation first, followed by every other ranked map.
  final List<QuestRaidMap> raidMaps;

  /// All confirmed available quests, or null until progress can be read.
  final int? availableTotal;

  final Map<String?, int> _availableByTrader;
  final Map<String, _QuestMaps> _questMaps;

  /// Confirmed available quests for [traderId], or Other when it is null.
  int? availableFor(String? traderId) =>
      availableTotal == null ? null : _availableByTrader[traderId] ?? 0;

  /// Whether [map] is the quest's primary or any explicit known objective map.
  bool matchesMap(String id, QuestMap map) {
    final known = _questMaps[id];
    return known != null &&
        (map == known.primary || known.objectives.contains(map));
  }

  /// Uses the selected map, primary map, or single known objective map in order.
  QuestMapPlacement placement(String id, {QuestMap? filteredMap}) {
    final known = _questMaps[id];
    if (known == null) return (map: null, multiple: false);
    if (filteredMap != null && matchesMap(id, filteredMap)) {
      return (map: filteredMap, multiple: false);
    }
    final primary = known.primary;
    if (primary != null) return (map: primary, multiple: false);
    if (known.objectives.length == 1) {
      return (map: known.objectives.single, multiple: false);
    }
    return (map: null, multiple: known.objectives.length > 1);
  }
}

typedef _QuestMaps = ({QuestMap? primary, Set<QuestMap> objectives});

final class _RaidCounts {
  int active = 0;
  int pickups = 0;
  Set<String>? traderIds;
}

List<QuestRaidMap> _ranked(
  QuestMapIndex maps,
  Map<QuestMap, _RaidCounts> counts,
  QuestStateProjection projection,
) {
  final ranked = [
    for (final (order, map) in maps.mapsInOrder.indexed)
      if (counts[map] case final count?)
        (
          order: order,
          row: QuestRaidMap._(
            map,
            count.active,
            count.pickups,
            List.unmodifiable([
              if (count.traderIds case final ids?)
                for (final trader in projection.traders.values)
                  if (ids.contains(trader.id)) trader.name,
            ]),
          ),
        ),
  ];
  ranked.sort((a, b) {
    final total = b.row.total.compareTo(a.row.total);
    if (total != 0) return total;
    final active = b.row.active.compareTo(a.row.active);
    return active != 0 ? active : a.order.compareTo(b.order);
  });
  return List.unmodifiable(ranked.map((entry) => entry.row));
}
