import 'package:flutter/foundation.dart';
import 'package:targrid_progress/targrid_progress.dart';

import '../domain/catalog.dart';
import '../maps/prepared_map.dart';
import '../maps/quest_map_lookup.dart';
import 'local_progress_access.dart' show WriteScope;
import 'quest_list_plan.dart';
import 'quest_state_projection.dart';
import 'quest_tree_controller.dart';

/// A trader filter; `id: null` with `all: false` is Other.
typedef QuestTraderFilter = ({String? id, bool all});

/// The filter that leaves the assigning trader unrestricted.
const QuestTraderFilter allQuestTraders = (id: null, all: true);

/// The filter for quests without a known trader.
const QuestTraderFilter otherQuestTraders = (id: null, all: false);

/// A filter removal that restores rows in the selected status.
enum QuestListRecovery { kappa, map, trader, all }

/// An admitted List destination, valid only during the shell's handoff.
final class QuestListReveal {
  QuestListReveal._(this.questId, this._scope, this._group, this._isCurrent);

  /// The exact row to reveal and focus.
  final String questId;
  final WriteScope _scope;
  final QuestStatusGroup _group;
  final bool Function() _isCurrent;
}

/// Session-only List controls, independent of the selected trader or Tree node.
final class QuestListSession extends ChangeNotifier {
  /// Uses the shared quest state and owns the supplied or bundled map lookup.
  QuestListSession({required this.quests, QuestMapLookup? mapLookup})
    : _maps = mapLookup ?? QuestMapLookup() {
    quests.addListener(_changed);
    _maps.addListener(_changed);
  }

  /// The current-mode catalog, progress and optional graph.
  final QuestTreeController quests;
  final QuestMapLookup _maps;
  final _byMode = <GameMode, _Controls>{};
  bool _inventoryLoading = true;
  (QuestStateProjection?, QuestMapIndex?, bool, bool)? _planKey;
  QuestListPlan? _plan;
  (QuestListPlan?, QuestTraderFilter, QuestMap?, bool)? _rowsKey;
  List<List<QuestReadState>> _byGroup = const [];
  QuestListReveal? _reveal;

  /// The admitted destination if its scope, filters and shell still match.
  QuestListReveal? get reveal {
    final request = _reveal;
    if (request == null) return null;
    final current = plan;
    final row = current?.projection.byId[request.questId];
    final filter = map;
    if (!request._isCurrent() ||
        quests.writeScope != request._scope ||
        _controls.selected != request.questId ||
        status != request._group ||
        current == null ||
        row == null ||
        row.group != request._group ||
        !_matchesTrader(current, row, trader) ||
        !_matchesKappa(row, kappaOnly) ||
        (filter != null && !current.matchesMap(row.task.id, filter))) {
      _reveal = null;
      return null;
    }
    return request;
  }

  /// Selects the quest and changes only controls that would hide its row.
  bool openQuestInList(
    String id,
    WriteScope scope, {
    required bool Function() isCurrent,
  }) {
    if (quests.writeScope != scope) return false;
    final current = plan;
    final row = current?.projection.byId[id];
    if (current == null || row == null) return false;
    final controls = _controls;
    if (!_matchesTrader(current, row, trader)) {
      controls.trader = allQuestTraders;
    }
    if (!_matchesKappa(row, kappaOnly)) controls.kappaOnly = false;
    if (controls.mapId != null) {
      final filter = map;
      if (filter == null || !current.matchesMap(id, filter)) {
        controls.mapId = null;
      }
    }
    controls.status = row.group;
    controls.selected = id;
    _reveal = QuestListReveal._(id, scope, row.group, isCurrent);
    _changed();
    return true;
  }

  /// Cancels a pending handoff, optionally only for [request].
  void cancelReveal([QuestListReveal? request]) {
    if (request == null || identical(request, _reveal)) _reveal = null;
  }

  _Controls get _controls => _byMode.putIfAbsent(quests.mode, _Controls.new);

  /// Updates the prepared inventory without reading artwork or position data.
  Future<void> updateMapInventory(
    PreparedMapPack? pack, {
    required bool loading,
  }) {
    final changed = _inventoryLoading != loading;
    _inventoryLoading = loading;
    final ready = _maps.update(pack);
    if (changed) _changed();
    return ready;
  }

  /// The plan for the current inputs, independent of the List's filters.
  QuestListPlan? get plan {
    final projection = quests.questStates;
    final maps = _maps.current;
    final checkingProgress =
        projection?.unavailableReason != null &&
        (quests.progress.loading ||
            quests.progress.progressUnavailableReason == null);
    final checkingMaps = maps == null && (_inventoryLoading || _maps.loading);
    final key = (projection, maps, checkingProgress, checkingMaps);
    if (key != _planKey) {
      _planKey = key;
      _plan = projection == null || projection.byId.isEmpty
          ? null
          : QuestListPlan.build(
              projection: projection,
              maps: maps,
              checkingProgress: checkingProgress,
              checkingMaps: checkingMaps,
            );
    }
    return _plan;
  }

  /// The active trader filter, scoped to the mode.
  QuestTraderFilter get trader {
    final saved = _controls.trader;
    if (saved.id case final id?
        when plan?.projection.traders.containsKey(id) != true) {
      if (plan != null) _controls.trader = allQuestTraders;
      return allQuestTraders;
    }
    return saved;
  }

  /// The chosen map when it still resolves in the current inventory.
  QuestMap? get map {
    final selected = _controls.mapId;
    if (selected == null) return null;
    final resolved = _maps.current?.mapsInOrder
        .where((map) => map.id == selected)
        .firstOrNull;
    if (_maps.current != null && resolved == null) _controls.mapId = null;
    return resolved;
  }

  /// The shown status tab, independent for each mode.
  QuestStatusGroup get status => _controls.status;

  /// Whether to include only quests confirmed required for Kappa.
  bool get kappaOnly => _controls.kappaOnly;

  /// Whether to arrange the visible rows under a map heading.
  bool get groupByMap => _controls.groupByMap;

  /// The selected catalog quest, if it still exists in the effective mode.
  QuestReadState? get selection {
    final current = plan;
    final selected = _controls.selected;
    if (current == null || selected == null) return null;
    final row = current.projection.byId[selected];
    if (row == null) _controls.selected = null;
    return row;
  }

  /// Changes the status without changing the selected quest.
  void selectStatus(QuestStatusGroup status) {
    cancelReveal();
    _controls.status = status;
    _changed();
  }

  /// Filters List and the status counts to a trader or all traders.
  void selectTrader(QuestTraderFilter trader) {
    cancelReveal();
    _controls.trader = trader;
    _changed();
  }

  /// Filters to a known map, or clears the map filter.
  void selectMap(QuestMap? map) {
    cancelReveal();
    _controls.mapId = map?.id;
    _changed();
  }

  /// Toggles the confirmed Kappa filter.
  void setKappaOnly(bool value) {
    cancelReveal();
    _controls.kappaOnly = value;
    _changed();
  }

  /// Toggles the map headings for the same filtered quests.
  void setGroupByMap(bool value) {
    cancelReveal();
    _controls.groupByMap = value;
    _changed();
  }

  /// Selects the quest for the shared inspector without changing Tree state.
  void selectQuest(String id) {
    if (plan?.projection.byId.containsKey(id) != true) return;
    cancelReveal();
    _controls.selected = id;
    _changed();
  }

  /// The visible rows of the selected status, in original catalog order.
  List<QuestReadState> get rows => _rowsFor(status);

  /// Finds the first relaxation that restores rows without changing status.
  QuestListRecovery? get emptyRecovery {
    final current = plan;
    if (current == null || rows.isNotEmpty) return null;
    final selectedStatus = status;
    final selectedTrader = trader;
    final selectedMap = map;
    final onlyKappa = kappaOnly;
    var hasStatus = false;
    var withoutMap = false;
    var withoutTrader = false;
    for (final row in current.projection.byId.values) {
      if (row.group != selectedStatus) continue;
      hasStatus = true;
      final traderMatches = _matchesTrader(current, row, selectedTrader);
      final kappaMatches = _matchesKappa(row, onlyKappa);
      final mapMatches =
          selectedMap == null || current.matchesMap(row.task.id, selectedMap);
      if (onlyKappa && traderMatches && mapMatches) {
        return QuestListRecovery.kappa;
      }
      withoutMap |= selectedMap != null && traderMatches && kappaMatches;
      withoutTrader |= !selectedTrader.all && kappaMatches && mapMatches;
    }
    if (withoutMap) return QuestListRecovery.map;
    if (withoutTrader) return QuestListRecovery.trader;
    return hasStatus ? QuestListRecovery.all : null;
  }

  /// Applies the offered recovery if it is still current.
  void recoverEmpty(QuestListRecovery recovery) {
    if (emptyRecovery != recovery) return;
    cancelReveal();
    final controls = _controls;
    switch (recovery) {
      case QuestListRecovery.kappa:
        controls.kappaOnly = false;
      case QuestListRecovery.map:
        controls.mapId = null;
      case QuestListRecovery.trader:
        controls.trader = allQuestTraders;
      case QuestListRecovery.all:
        controls
          ..kappaOnly = false
          ..mapId = null
          ..trader = allQuestTraders;
    }
    _changed();
  }

  /// Number of quests in [group] under the current filters.
  int count(QuestStatusGroup group) => _rowsFor(group).length;

  List<QuestReadState> _rowsFor(QuestStatusGroup group) {
    final plan = this.plan;
    if (plan == null) return const [];
    final filteredTrader = trader;
    final filteredMap = map;
    final kappa = kappaOnly;
    final key = (plan, filteredTrader, filteredMap, kappa);
    if (key != _rowsKey) {
      _rowsKey = key;
      final groups = List.generate(
        QuestStatusGroup.values.length,
        (_) => <QuestReadState>[],
      );
      for (final row in plan.projection.byId.values) {
        if (!_matchesTrader(plan, row, filteredTrader) ||
            !_matchesKappa(row, kappa)) {
          continue;
        }
        if (filteredMap != null && !plan.matchesMap(row.task.id, filteredMap)) {
          continue;
        }
        groups[row.group.index].add(row);
      }
      _byGroup = [for (final rows in groups) List.unmodifiable(rows)];
    }
    return _byGroup[group.index];
  }

  bool _matchesTrader(
    QuestListPlan plan,
    QuestReadState row,
    QuestTraderFilter filter,
  ) {
    final owner = row.task.traderId;
    return filter.all ||
        filter.id ==
            (plan.projection.traders.containsKey(owner) ? owner : null);
  }

  bool _matchesKappa(QuestReadState row, bool only) =>
      !only || row.kappa == QuestGoalMembership.required;

  void _changed() => notifyListeners();

  @override
  void dispose() {
    quests.removeListener(_changed);
    _maps.removeListener(_changed);
    _maps.dispose();
    super.dispose();
  }
}

final class _Controls {
  QuestTraderFilter trader = allQuestTraders;
  QuestStatusGroup status = QuestStatusGroup.availableNow;
  bool kappaOnly = false;
  bool groupByMap = true;
  String? mapId;
  String? selected;
}
