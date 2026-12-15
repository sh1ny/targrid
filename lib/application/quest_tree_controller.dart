import 'dart:collection';

import 'package:targrid_progress/targrid_progress.dart';
import 'package:flutter/foundation.dart';

import '../domain/catalog.dart';
import '../domain/local_progress.dart';
import '../domain/number_text.dart';
import 'catalog_controller.dart';
import 'local_progress_access.dart';
import 'manual_progress_controller.dart';
import 'quest_state_projection.dart';
import 'quest_view_input.dart';

/// Whether the Quests area has a graph to display.
sealed class QuestAreaState {
  const QuestAreaState._();
}

/// No effective game mode has been chosen.
final class QuestNoMode extends QuestAreaState {
  const QuestNoMode() : super._();
}

/// The effective mode is waiting for its first catalog.
final class QuestLoading extends QuestAreaState {
  const QuestLoading() : super._();
}

/// No tasks are present in the effective mode's catalog.
final class QuestNoData extends QuestAreaState {
  const QuestNoData() : super._();
}

/// The prerequisites in this catalog cannot be drawn.
final class QuestInvalid extends QuestAreaState {
  /// Creates an error with a player-readable cause.
  const QuestInvalid(this.cause) : super._();

  /// The first reason the graph cannot be built.
  final String cause;
}

/// The effective mode has a usable graph.
final class QuestReady extends QuestAreaState {
  const QuestReady() : super._();
}

/// A trader chip, or the Other chip when its ID is null.
typedef QuestTrader = ({String? id, String name, int questCount});

/// Up to eight matches of each kind and the two independent truncation flags.
typedef QuestSearchResults = ({
  List<CatalogTask> quests,
  List<CatalogItem> items,
  bool moreQuests,
  bool moreItems,
});

/// When an item grant is received.
enum QuestRewardPhase {
  /// When the quest is accepted.
  start,

  /// When the quest is handed in.
  finish,
}

/// One known grant of the filtered item, with a possibly unknown quantity.
typedef QuestRewardGrant = ({QuestRewardPhase phase, int? quantity});

/// All grants that make a quest count as one reward match.
final class QuestRewardMatch {
  QuestRewardMatch._(this.quest, this.grants, int? total)
    : badge = total == null ? '×?' : '×${formatCount(total)}';

  /// The quest granting the filtered item.
  final CatalogTask quest;

  /// The matching grant rows, start first, retaining unknown quantities.
  final List<QuestRewardGrant> grants;

  /// The summed quantity, or `×?` if any row is unknown.
  final String badge;

  /// Describes each grant separately for the filter badge's accessible label.
  String accessibleLabel(String item) {
    final entries = grants.map((grant) {
      final quantity = grant.quantity;
      final amount = quantity == null
          ? 'amount unknown'
          : formatCount(quantity);
      return '$amount on ${grant.phase.name}';
    });
    return 'Rewards $item: ${entries.join(', ')}';
  }
}

/// A one-time request to reveal a quest after the pane lays out.
final class QuestScrollRequest {
  QuestScrollRequest._(
    this.questId, {
    this.firstReward = false,
    this.focus = false,
  });

  /// Whether this explicit jump also transfers keyboard focus to the graph.
  final bool focus;

  /// The quest to reveal, or null for the first local reward match.
  final String? questId;

  /// Whether geometry should choose the first local reward match.
  final bool firstReward;
}

/// The exact operation that can be repeated after a Mark or Clear failure.
final class QuestRetry {
  QuestRetry._(this.questId, this.state, this.scope);

  /// The register that could not be changed.
  final String questId;

  /// The value to try again, or null for Clear.
  final ProgressTaskStatus? state;

  /// The failed operation's mode, wipe and epoch, never the active one.
  final WriteScope scope;
}

/// A failure message for the action's toast, with Retry only for Mark or Clear.
final class QuestEditNotice {
  QuestEditNotice._(this.message, [this.retry]);

  /// The failure text with the action and quest name.
  final String message;

  /// The original operation if it can be retried.
  final QuestRetry? retry;
}

/// The graph scope within the Tree tab.
enum QuestTreeScope {
  wholeTrader('Whole trader'),
  aroundSelected('Around selected'),
  kappaPath('Kappa path');

  const QuestTreeScope(this.label);

  /// The toolbar label and narrowed graph heading.
  final String label;
}

/// Owns the Quests area's graph and the view shared with its inspector.
///
/// Trader, selection, focus and reward filter are kept per mode for this
/// session and are never persisted. Writes go only through
/// [ManualProgressController].
final class QuestTreeController extends ChangeNotifier {
  /// Observes the effective catalog and recorded progress.
  QuestTreeController({required this.progress}) {
    progress.addListener(_sync);
    _sync();
  }

  /// The single authority for displayed progress and quest state edits.
  final ManualProgressController progress;

  final _sessions = <GameMode, _QuestSession>{};
  final _failed = <(WriteScope, String), String>{};
  CatalogSnapshot? _snapshot;
  CatalogStatus? _status;
  ProgressCatalog? _source;
  QuestGraph? _graph;
  QuestRewardIndex? _rewards;
  Set<String> _rewardItemIds = const {};
  Map<String?, QuestViewInput> _views = const {};
  Map<String, int> _catalogOrder = const {};
  (String?, QuestViewInput)? _around;
  QuestViewInput? _kappa;
  int _unknownKappaOutside = 0;
  bool _kappaPathIncomplete = false;
  Map<String?, QuestTrader> _chips = const {};
  List<QuestTrader> _traders = const [];
  late WriteScope _writeScope;
  var _mode = GameMode.unknown;
  var _projectionCurrent = false;
  var _disposed = false;
  QuestAreaState _areaState = const QuestNoMode();
  String? _graphError;
  QuestUnlockPath? _path;
  (String, QuestUnlockPath)? _detailsPath;
  Set<String> _pathIds = const {};
  Map<String, QuestRewardMatch> _matches = const {};
  Map<String?, List<QuestRewardMatch>> _matchesByTrader = const {};
  QuestScrollRequest? _scrollRequest;
  (ProgressCatalog?, WriteScope, Map<ProgressTarget, ProgressEvent>?, String?)?
  _projectedInput;
  QuestStateProjection? _questStates;

  /// The effective game mode in the area.
  GameMode get mode => _mode;

  /// Whether a catalog read is in flight for the area.
  bool get catalogLoading => _status == CatalogStatus.loading;

  /// Why the graph is unavailable, or ready if it can be drawn.
  QuestAreaState get areaState => _areaState;

  /// The identity of the current task catalog, used to retire open menus.
  ProgressCatalog? get catalogIdentity => _source;

  /// The active mode and wipe for a new progress write.
  WriteScope get writeScope => _writeScope;

  /// Whether recorded values are safe to display for the shown wipe.
  bool get projectionCurrent => _projectionCurrent;

  _QuestSession? get _session =>
      _areaState is QuestReady ? _sessions[_mode] : null;

  /// Chips in catalog order, with Other last when needed.
  List<QuestTrader> get traders => _traders;

  /// The chip whose quests are shown.
  QuestTrader? get currentTrader => _session?.trader;

  /// The current scope within Tree.
  QuestTreeScope get treeScope =>
      _session?.treeScope ?? QuestTreeScope.wholeTrader;

  /// The center of the drawn Around selected graph, even while a menu is open.
  String? get drawnAroundCenter {
    final session = _session;
    return session?.menuCenter?.center ?? session?.center;
  }

  /// The normalized drawing input for the current Tree scope.
  QuestViewInput? get view {
    final state = _session;
    if (state == null) return null;
    return switch (state.treeScope) {
      QuestTreeScope.wholeTrader => _views[state.trader!.id],
      QuestTreeScope.aroundSelected => _aroundView(drawnAroundCenter),
      QuestTreeScope.kappaPath => _kappaView(),
    };
  }

  /// The selected quest when drawn, independently of the remembered center.
  String? get selectedId {
    final id = _session?.center;
    return id != null && view?.contains(id) == true ? id : null;
  }

  /// Whether there is a selection or an off-view center to clear.
  bool get hasRememberedCenter => _session?.center != null;

  /// Unknown flags omitted from Kappa path.
  int get unknownKappaOutside {
    _kappaView();
    return _unknownKappaOutside;
  }

  /// Whether a shown Kappa task has an unknown prerequisite list.
  bool get kappaPathIncomplete {
    _kappaView();
    return _kappaPathIncomplete;
  }

  /// Whether to identify this node's trader in writing.
  bool showsNodeTrader(String id) =>
      treeScope != QuestTreeScope.wholeTrader || view?.isExternal(id) == true;

  QuestViewInput _aroundView(String? center) {
    final cached = _around;
    if (cached != null && cached.$1 == center) return cached.$2;
    final ids = <String>{};
    if (center != null) {
      ids
        ..add(center)
        ..addAll(_graph!.unlockPath(center)!.taskIds)
        ..addAll(directUnlocks(center).map((edge) => edge.dependentTaskId));
    }
    final result = QuestViewInput.fromSelection(ids, _source!, _catalogOrder);
    _around = (center, result);
    return result;
  }

  QuestViewInput _kappaView() {
    if (_kappa case final cached?) return cached;
    final catalog = _source!;
    final ids = <String>{};
    final stack = <CatalogTask>[
      for (final task in catalog.tasks)
        if (questGoalMembership(task.kappaRequired) ==
            QuestGoalMembership.required)
          task,
    ];
    while (stack.isNotEmpty) {
      final task = stack.removeLast();
      if (!ids.add(task.id)) continue;
      final rows = task.prerequisites;
      if (rows == null) {
        _kappaPathIncomplete = true;
        continue;
      }
      for (final row in rows) {
        stack.add(catalog.tasksById[row.taskId]!);
      }
    }
    _unknownKappaOutside = catalog.tasks
        .where((task) => task.kappaRequired == null && !ids.contains(task.id))
        .length;
    return _kappa = QuestViewInput.fromSelection(ids, catalog, _catalogOrder);
  }

  /// The node with remembered keyboard focus, if any.
  String? get focusedId => _session?.focused;

  /// The full known path into the selected quest, across all traders.
  QuestUnlockPath? get unlockPath => _path;

  /// Returns a path for a List selection without changing Tree's selection.
  QuestUnlockPath? unlockPathFor(String id) {
    final graph = _graph;
    if (graph == null) return null;
    if (id == selectedId) return _path;
    final cached = _detailsPath;
    if (cached != null && cached.$1 == id) return cached.$2;
    final next = graph.unlockPath(id);
    if (next != null) _detailsPath = (id, next);
    return next;
  }

  /// The reward item being filtered, if any.
  String? get rewardItemId => _session?.reward;

  /// All rewarding quests, keyed by quest ID.
  Map<String, QuestRewardMatch> get rewardMatches => _matches;

  /// The rewarding quests grouped in trader chip order.
  Map<String?, List<QuestRewardMatch>> get rewardMatchesByTrader =>
      _matchesByTrader;

  /// The latest scroll request, or null to keep the existing scroll offsets.
  QuestScrollRequest? get scrollRequest => _scrollRequest;

  /// Returns the catalog quest with [id], if the area is ready.
  CatalogTask? task(String id) =>
      _areaState is QuestReady ? _source?.tasksById[id] : null;

  /// Returns an item label, or the explicit label for missing item data.
  String itemName(String id) =>
      _snapshot?.items[id]?.name ?? 'Item not in item data';

  /// Returns the known trader, if the catalog lists the quest's owner.
  QuestTrader? owningTrader(CatalogTask quest) {
    final raw = quest.traderId;
    return raw == null ? null : _chips[raw];
  }

  /// Returns the current catalog's portrait record for a known trader ID.
  CatalogTraderLevels? catalogTrader(String? id) => id == null
      ? null
      : _source?.traders?.where((trader) => trader.id == id).firstOrNull;

  /// Returns the graph rows immediately unlocked by [id].
  List<QuestDependency> directUnlocks(String id) =>
      _graph?.directUnlocks(id) ?? const [];

  /// Returns the number of local reward matches on a trader chip.
  int matchCount(String? traderId) => _matchesByTrader[traderId]?.length ?? 0;

  /// Whether the selection path includes this quest, including its endpoint.
  bool onPath(String id) => _pathIds.contains(id);

  /// Whether the node should recede under the path or reward filter.
  bool nodeDimmed(String id) => selectedId != null
      ? !_pathIds.contains(id) && !_nearUnlocks.contains(id)
      : rewardItemId != null && !_matches.containsKey(id);

  /// Whether the edge should recede under the path or reward filter.
  bool edgeDimmed(QuestViewEdge edge) =>
      nodeDimmed(edge.from) || nodeDimmed(edge.to);

  Set<String> _nearUnlocks = const {};

  /// Changes only the graph scope, retaining the chosen Whole trader.
  void chooseTreeScope(QuestTreeScope scope) {
    final state = _session;
    if (state == null || state.treeScope == scope) return;
    state.treeScope = scope;
    state.menuCenter = null;
    _refreshVisibleSelection(state);
  }

  void _refreshVisibleSelection(
    _QuestSession state, {
    bool preferReward = false,
  }) {
    final selected = selectedId;
    state.focused = selected;
    _updatePath(state);
    _scrollRequest = state.reward != null && (preferReward || selected == null)
        ? _rewardScroll(state.trader!.id)
        : selected == null
        ? null
        : QuestScrollRequest._(selected);
    notifyListeners();
  }

  /// Opens a trader chip while keeping a selection still drawn there.
  void switchTrader(String? id) {
    final state = _session;
    final trader = _chips[id];
    if (state == null ||
        trader == null ||
        (state.trader == trader && treeScope == QuestTreeScope.wholeTrader)) {
      return;
    }
    state.trader = trader;
    state.treeScope = QuestTreeScope.wholeTrader;
    state.menuCenter = null;
    _refreshVisibleSelection(state, preferReward: true);
  }

  /// Selects a drawn quest, or clears selection while leaving focus in place.
  void selectQuest(String? id, {bool holdMenuAnchor = false}) {
    final state = _session;
    if (state == null || (id != null && view?.contains(id) != true)) return;
    final sameSelection =
        id == state.center && (id == null || id == state.focused);
    if (sameSelection && !holdMenuAnchor) return;
    final around = treeScope == QuestTreeScope.aroundSelected;
    final drawnCenter = state.menuCenter?.center ?? state.center;
    state.menuCenter =
        around && holdMenuAnchor && drawnCenter != null && id != drawnCenter
        ? (center: drawnCenter, token: Object())
        : null;
    state.center = id;
    if (id != null) state.focused = id;
    _updatePath(state);
    if (around && !holdMenuAnchor) {
      _scrollRequest = id == null ? null : QuestScrollRequest._(id);
    }
    notifyListeners();
  }

  /// The identity of the menu currently holding Around selected's geometry.
  Object? get treeMenuAnchor => _session?.menuCenter?.token;

  /// Applies a deferred recenter only for the menu that owns [anchor].
  void releaseTreeMenuAnchor(Object anchor) {
    final state = _session;
    if (_disposed || state == null || state.menuCenter?.token != anchor) return;
    state.menuCenter = null;
    _refreshVisibleSelection(state);
  }

  /// Remembers a drawn node as the graph's keyboard focus.
  void focusQuest(String id) {
    final state = _session;
    if (state == null || id == state.focused || view?.contains(id) != true) {
      return;
    }
    state.focused = id;
    notifyListeners();
  }

  /// Jumps to a quest without clearing the filter.
  void openQuest(String id) => _jumpToQuest(id, clearFilter: false);

  /// Opens Whole trader for the requested quest's owner.
  void openInTrader(String id) =>
      _jumpToQuest(id, clearFilter: false, wholeTrader: true);

  /// Picks a quest search result, clearing any reward filter.
  void chooseQuest(String id) => _jumpToQuest(id, clearFilter: true);

  void _jumpToQuest(
    String id, {
    required bool clearFilter,
    bool wholeTrader = false,
  }) {
    final state = _session;
    final quest = task(id);
    if (state == null || quest == null) return;
    if (wholeTrader ||
        (treeScope == QuestTreeScope.kappaPath && view?.contains(id) != true)) {
      state.treeScope = QuestTreeScope.wholeTrader;
    }
    state.menuCenter = null;
    state.trader = owningTrader(quest) ?? _chips[null]!;
    state.center = id;
    state.focused = id;
    if (clearFilter && state.reward != null) {
      state.reward = null;
      _updateMatches(state);
    }
    _updatePath(state);
    _scrollRequest = QuestScrollRequest._(id, focus: true);
    notifyListeners();
  }

  /// Filters by a rewarded item, keeping any current quest selected.
  void chooseReward(String id) {
    final state = _session;
    if (state == null || !_rewardItemIds.contains(id)) return;
    if (state.reward != id) {
      state.reward = id;
      _updateMatches(state);
    }
    _scrollRequest = _rewardScroll(state.trader!.id);
    notifyListeners();
  }

  /// Clears only the reward filter, leaving selection and focus in place.
  void clearRewardFilter() {
    final state = _session;
    if (state == null || state.reward == null) return;
    state.reward = null;
    _updateMatches(state);
    _scrollRequest = null;
    notifyListeners();
  }

  /// Finds quests by name and rewarded items by name or short name.
  QuestSearchResults search(String query) {
    const limit = 8;
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty || _areaState is! QuestReady) {
      return const (quests: [], items: [], moreQuests: false, moreItems: false);
    }
    final matchingQuests = progress.searchTasks(needle);
    final matchingItems = <CatalogItem>[];
    final items = _snapshot?.items;
    var moreItems = false;
    if (items != null) {
      for (final id in _rewardItemIds) {
        final item = items[id];
        if (item == null ||
            (!item.name.toLowerCase().contains(needle) &&
                item.shortName?.toLowerCase().contains(needle) != true)) {
          continue;
        }
        if (matchingItems.length == limit) {
          moreItems = true;
          break;
        }
        matchingItems.add(item);
      }
    }
    return (
      quests: matchingQuests.length > limit
          ? List.unmodifiable(matchingQuests.take(limit))
          : matchingQuests,
      items: UnmodifiableListView(matchingItems),
      moreQuests: matchingQuests.length > limit,
      moreItems: moreItems,
    );
  }

  /// The state and gate reasons for quests in the current effective catalog.
  QuestStateProjection? get questStates {
    final winners = _projectionCurrent ? progress.winners : null;
    final unavailable = winners != null
        ? null
        : progress.progressUnavailableReason ?? 'Quest progress is updating.';
    final input = (_source, _writeScope, winners, unavailable);
    if (_projectedInput != input) {
      _projectedInput = input;
      final catalog = _source;
      _questStates = catalog == null
          ? null
          : QuestStateProjection.build(
              catalog: catalog,
              mode: _mode,
              winners: winners,
              unavailableReason: unavailable,
            );
    }
    return _questStates;
  }

  /// The shared quest readout and whether its state can be edited now.
  QuestStateDetails? questState(String id) {
    final state = questStates?.byId[id];
    if (state == null) return null;
    return (
      state: state,
      editDisabledReason:
          progress.disabledReason ??
          (!_projectionCurrent ? 'Progress is updating.' : null) ??
          (saving(id) ? 'Saving…' : null),
    );
  }

  /// Reads a recorded state only from a current progress projection.
  ProgressTaskStatus? recordedState(String id) => _projectionCurrent
      ? switch (progress.value(_target(id))) {
          ProgressTaskState(value: final state) => state,
          _ => null,
        }
      : null;

  /// Whether a progress edit for this quest is still running.
  bool saving(String id) => progress.pending(_target(id));

  /// The last failed Quests Mark or Clear for this quest and active scope.
  String? saveFailure(String id) => _failed[(_writeScope, id)];

  /// Captures a displayed Undo or Redo, if there is a manual winner in scope.
  ShownChange? shownChange(String id, ProgressWriteFence fence) {
    if (!_projectionCurrent || fence.scope != _writeScope) return null;
    final event = progress.winners[_target(id)];
    if (event == null ||
        event.source != ProgressSource.manual ||
        event.scope.mode != fence.mode ||
        event.scope.cycleId != fence.cycleId) {
      return null;
    }
    return ShownChange(
      fence: fence,
      eventId: event.eventId,
      undo: event.undoOf == null,
      questAlias: progress.questAliasForTarget(_target(id)),
    );
  }

  /// Marks or clears a quest in the scope captured by its displayed control.
  Future<QuestEditNotice?> setState(
    String id,
    ProgressTaskStatus? state, {
    required ProgressWriteFence fence,
  }) => _setState(id, state, fence, retry: false);

  /// Repeats exactly the failed operation, not one against the current wipe.
  Future<QuestEditNotice?> retrySave(QuestRetry retry) => _setState(
    retry.questId,
    retry.state,
    progress.writeFence(retry.scope),
    retry: true,
  );

  Future<QuestEditNotice?> _setState(
    String id,
    ProgressTaskStatus? state,
    ProgressWriteFence fence, {
    required bool retry,
  }) async {
    final quest = _editableCatalogTask(id);
    if (quest == null) return null;
    final outcome = await progress.setTaskState(
      id,
      state,
      fence: fence,
      retry: retry,
    );
    if (_disposed) return null;
    switch (outcome) {
      case ProgressWritten(:final scope):
        _clearFailure(id, scope, fence.modeEpoch);
      case ProgressWriteFailed(:final message, :final scope):
        if (scope != _writeScope) return null;
        _failed[(scope, id)] = message;
        notifyListeners();
        return QuestEditNotice._(
          "Couldn't save ${quest.name}: $message",
          QuestRetry._(id, state, scope),
        );
      case ProgressWriteDropped():
        break;
    }
    return null;
  }

  /// Compensates or reapplies the exact manual record the control displayed.
  Future<QuestEditNotice?> undoOrRedo(String id, ShownChange shown) async {
    final quest = _editableCatalogTask(id);
    if (quest == null) return null;
    final outcome = await progress.undoOrRedo(_target(id), shown: shown);
    if (_disposed) return null;
    switch (outcome) {
      case ProgressWritten(:final scope):
        _clearFailure(id, scope, shown.fence.modeEpoch);
      case ProgressWriteFailed(:final message, :final scope):
        if (scope != _writeScope) return null;
        final action = shown.undo ? 'undo' : 'redo';
        return QuestEditNotice._("Couldn't $action ${quest.name}: $message");
      case ProgressWriteDropped():
        break;
    }
    return null;
  }

  CatalogTask? _editableCatalogTask(String id) {
    final source = _source;
    if (source == null || source.tasks.length != source.tasksById.length) {
      return null;
    }
    return source.tasksById[id];
  }

  void _clearFailure(String id, ProgressScope scope, int epoch) {
    final write = (mode: scope.mode, cycleId: scope.cycleId, modeEpoch: epoch);
    if (_failed.remove((write, id)) != null) notifyListeners();
  }

  static ProgressTarget _target(String id) => ProgressTarget(
    kind: ProgressEntityKind.task,
    id: id,
    field: ProgressField.state,
  );

  void _sync() {
    final mode = progress.mode;
    final source = progress.progressCatalog;
    final rebuild = mode != _mode || !identical(_source, source);
    if (mode != _mode) _sessions[_mode]?.menuCenter = null;
    _mode = mode;
    _snapshot = progress.catalog.snapshot;
    _status = progress.catalog.status;
    _projectionCurrent = progress.projectionCurrent;
    final scope = progress.writeScope;
    if (_failed.isNotEmpty && _writeScope != scope) _failed.clear();
    _writeScope = scope;
    if (rebuild) {
      _source = source;
      _rebuild(source);
    }
    _areaState = switch ((mode, source, _graphError, _status)) {
      (GameMode.unknown, _, _, _) => const QuestNoMode(),
      (_, null, _, CatalogStatus.loading) => const QuestLoading(),
      (_, _, final String error, _) => QuestInvalid(error),
      _ => _graph == null ? const QuestNoData() : const QuestReady(),
    };
    if (rebuild) {
      _scrollRequest = null;
      if (_areaState is QuestReady) {
        final state = _sessions.putIfAbsent(mode, _QuestSession.new);
        _prune(state);
        _updatePath(state);
        _updateMatches(state);
      } else {
        _path = null;
        _pathIds = const {};
        _nearUnlocks = const {};
        _matches = const {};
        _matchesByTrader = const {};
      }
    }
    notifyListeners();
  }

  void _rebuild(ProgressCatalog? source) {
    _graph = null;
    _detailsPath = null;
    _graphError = null;
    _rewards = null;
    _rewardItemIds = const {};
    _chips = const {};
    _traders = const [];
    _views = const {};
    _around = null;
    _kappa = null;
    _unknownKappaOutside = 0;
    _kappaPathIncomplete = false;
    if (source == null || source.tasks.isEmpty) return;

    final QuestGraph graph;
    try {
      graph = QuestGraph(source);
    } on QuestGraphFailure catch (error) {
      _graphError = switch (error) {
        QuestGraphDuplicateId() => 'Two quests share one ID.',
        QuestGraphUnresolvedPrerequisite() =>
          "A quest needs a quest that isn't in this data.",
        QuestGraphCycle() => 'The prerequisite list loops back on itself.',
      };
      return;
    }
    _graph = graph;
    _rewards = QuestRewardIndex(source);
    final listed = {
      for (final trader in source.traders ?? const <CatalogTraderLevels>[])
        trader.id: trader,
    };
    final groups = <String?, Set<String?>>{};
    final counts = <String?, int>{};
    final order = <String, int>{};
    final items = <String>{};
    for (final (i, quest) in source.tasks.indexed) {
      final raw = quest.traderId;
      final key = listed.containsKey(raw) ? raw : null;
      (groups[key] ??= {}).add(raw);
      counts.update(key, (count) => count + 1, ifAbsent: () => 1);
      order[quest.id] = i;
      for (final grant
          in quest.startItemRewards ?? const <CatalogItemReward>[]) {
        items.add(grant.itemId);
      }
      for (final grant
          in quest.finishItemRewards ?? const <CatalogItemReward>[]) {
        items.add(grant.itemId);
      }
    }
    _catalogOrder = order;
    _rewardItemIds = items;
    _chips = {
      for (final trader in listed.values)
        if (counts[trader.id] case final count?)
          trader.id: (id: trader.id, name: trader.name, questCount: count),
      if (counts[null] case final count?)
        null: (id: null, name: 'Other', questCount: count),
    };
    _traders = List.unmodifiable(_chips.values);
    _views = {
      for (final MapEntry(:key, :value) in groups.entries)
        key: QuestViewInput.fromTraderGroups(
          value.map(graph.forTrader),
          catalogOrder: order,
        ),
    };
  }

  void _prune(_QuestSession state) {
    final previous = state.trader;
    state.trader =
        (previous == null ? null : _chips[previous.id]) ?? _traders.first;
    state.menuCenter = null;
    if (state.center case final center?
        when !_source!.tasksById.containsKey(center)) {
      state.center = null;
    }
    final drawn = view!;
    if (state.focused case final focused? when !drawn.contains(focused)) {
      state.focused = null;
    }
    if (state.reward case final reward? when !_rewardItemIds.contains(reward)) {
      state.reward = null;
    }
  }

  void _updatePath(_QuestSession state) {
    if (selectedId case final id?) {
      _path = _graph!.unlockPath(id);
      _pathIds = {id, ..._path!.taskIds};
      _nearUnlocks = state.treeScope == QuestTreeScope.aroundSelected
          ? {for (final edge in directUnlocks(id)) edge.dependentTaskId}
          : const {};
    } else {
      _path = null;
      _pathIds = const {};
      _nearUnlocks = const {};
    }
  }

  void _updateMatches(_QuestSession state) {
    final id = state.reward;
    if (id == null) {
      _matches = const {};
      _matchesByTrader = const {};
      return;
    }
    final matches = <String, QuestRewardMatch>{};
    final byTrader = <String?, List<QuestRewardMatch>>{};
    for (final quest in _rewards!.questsRewarding(id)) {
      final grants = <QuestRewardGrant>[];
      var sum = 0;
      var unknown = false;
      void add(List<CatalogItemReward>? rows, QuestRewardPhase phase) {
        if (rows == null) return;
        for (final row in rows) {
          if (row.itemId != id) continue;
          final quantity = row.quantity;
          grants.add((phase: phase, quantity: quantity));
          if (quantity == null) {
            unknown = true;
          } else {
            sum += quantity;
          }
        }
      }

      add(quest.startItemRewards, QuestRewardPhase.start);
      add(quest.finishItemRewards, QuestRewardPhase.finish);
      final match = QuestRewardMatch._(
        quest,
        UnmodifiableListView(grants),
        unknown ? null : sum,
      );
      matches[quest.id] = match;
      (byTrader[owningTrader(quest)?.id] ??= []).add(match);
    }
    _matches = UnmodifiableMapView(matches);
    _matchesByTrader = UnmodifiableMapView({
      for (final trader in _traders)
        if (byTrader[trader.id] case final matches?)
          trader.id: UnmodifiableListView(matches),
    });
  }

  QuestScrollRequest? _rewardScroll(String? trader) =>
      (treeScope == QuestTreeScope.wholeTrader
          ? matchCount(trader) != 0
          : view!.orderedIds.any(_matches.containsKey))
      ? QuestScrollRequest._(null, firstReward: true)
      : null;

  @override
  void dispose() {
    _disposed = true;
    progress.removeListener(_sync);
    super.dispose();
  }
}

final class _QuestSession {
  QuestTrader? trader;
  QuestTreeScope treeScope = QuestTreeScope.wholeTrader;
  String? center;
  ({String center, Object token})? menuCenter;
  String? focused;
  String? reward;
}
