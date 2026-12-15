import 'package:targrid_progress/targrid_progress.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../application/local_progress_access.dart' show WriteScope;
import '../../application/picture_cache.dart';
import '../../application/quest_list_session.dart';
import '../../application/quest_state_projection.dart';
import '../../application/quest_tree_controller.dart';
import '../../domain/local_progress.dart';
import '../../domain/number_text.dart';
import '../ember/blackgrid_tokens.dart';
import '../ember/ember_tokens.dart';
import '../ember/theme_access.dart';
import '../ember/view_states.dart';
import '../labels.dart';
import '../picture_viewport.dart';
import '../trader_badge.dart';
import 'quest_availability_text.dart';
import 'quest_edit_feedback.dart';
import 'quest_visuals.dart';
import 'quests_screen.dart' show QuestView;

/// The Quests area's selection or reward-filter details.
class QuestInspector extends StatelessWidget {
  /// Creates the panel over the screen's shared controller.
  const QuestInspector({
    super.key,
    required this.session,
    required this.view,
    required this.onOpenQuest,
    required this.onOpenMap,
    this.pictures,
    this.onOpenOwningTrader,
    this.onOpenInList,
  });

  /// Opens Whole trader for an inspector quest when supplied by the shell.
  final ValueChanged<String>? onOpenOwningTrader;

  /// Opens the shown quest in List if its inspector scope is still current.
  final void Function(String, WriteScope, QuestView)? onOpenInList;

  /// The source of List selection and the shared quest state.
  final QuestListSession session;

  /// The visible Quests view, which determines the inspector's selection.
  final ValueListenable<QuestView> view;

  QuestTreeController get _controller => session.quests;

  /// The shared cache for shown trader portraits.
  final PictureCache? pictures;

  /// Shows Tree and reveals the requested quest.
  final ValueChanged<String> onOpenQuest;

  /// Opens the resolved destination without targeting a quest marker.
  final ValueChanged<String> onOpenMap;

  @override
  Widget build(BuildContext context) => PictureViewport(
    child: ListenableBuilder(
      listenable: Listenable.merge([session, view]),
      builder: (context, _) {
        final controller = _controller;
        final forList = view.value == QuestView.list;
        final selected = controller.selectedId;
        final task = forList
            ? session.selection?.task
            : selected == null
            ? null
            : controller.task(selected);
        final item = forList ? null : controller.rewardItemId;
        return KeyedSubtree(
          key: ValueKey((controller.mode, forList, task?.id, item)),
          child: SingleChildScrollView(
            key: const ValueKey('quest-inspector'),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: switch ((task, item)) {
                (final CatalogTask task, _) => _details(
                  context,
                  task,
                  forList: forList,
                ),
                (_, final String item) => _rewardDetails(item),
                _ => [
                  EmberEmptyState(
                    panel: true,
                    icon: Icons.account_tree_outlined,
                    title: 'No quest selected',
                    instruction: forList
                        ? 'Choose a quest in List to see its details.'
                        : 'Choose a quest on the Tree to see its prerequisites and rewards.',
                  ),
                ],
              },
            ),
          ),
        );
      },
    ),
  );

  List<Widget> _details(
    BuildContext context,
    CatalogTask task, {
    required bool forList,
  }) {
    final q = _controller;
    final details = q.questState(task.id)!;
    final scope = q.writeScope;
    final shownView = view.value;
    final state = details.state;
    final trader = q.questStates!.traders[task.traderId];
    final path = forList ? q.unlockPathFor(task.id) : q.unlockPath;
    final map = session.plan
        ?.placement(task.id, filteredMap: forList ? session.map : null)
        .map;
    return [
      QuestCatalogPicture(
        key: const ValueKey('quest-inspector-picture'),
        task: task,
        cache: pictures,
      ),
      const SizedBox(height: 8),
      Text(task.name, style: EmberType.title),
      const SizedBox(height: 4),
      if (trader == null)
        const _Note('Other trader')
      else
        Row(
          spacing: 8,
          children: [
            TraderBadge(
              name: trader.name,
              trader: trader,
              cache: pictures,
              state: state.displayState,
            ),
            Flexible(
              child: _Note(switch (state.loyalty?.currentLevel) {
                final level? =>
                  '${trader.name} · Loyalty level ${formatCount(level)}',
                null => trader.name,
              }),
            ),
          ],
        ),
      if (state.loyalty?.next case final next?)
        _Note(
          'Loyalty level ${formatCount(next.level)} needs '
          'player level ${next.playerLevel == null ? 'unknown' : formatCount(next.playerLevel!)} '
          'and standing ${next.uncheckedStanding?.toStringAsFixed(2) ?? 'unknown'} (unchecked).',
        ),
      if (forList && path != null ||
          !forList && trader != null && q.showsNodeTrader(task.id))
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton(
            onPressed: () => (forList
                ? onOpenQuest
                : onOpenOwningTrader ?? q.openInTrader)(task.id),
            child: Text(
              forList ? 'Open in Tree' : "Open in ${trader!.name}'s quests",
            ),
          ),
        ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          _Flag(
            'Kappa',
            state.kappa,
            kappaPath:
                !forList &&
                view.value == QuestView.tree &&
                q.treeScope == QuestTreeScope.kappaPath,
          ),
          _Flag('Lightkeeper', state.lightkeeper),
          if ((forList, onOpenInList) case (false, final action?))
            OutlinedButton(
              onPressed: () => action(task.id, scope, shownView),
              child: const Text('Open in List'),
            ),
          if (map != null)
            OutlinedButton(
              key: const ValueKey('quest-inspector-map'),
              onPressed: () => onOpenMap(map.id),
              child: Text('Map · ${map.name}'),
            ),
        ],
      ),
      if (task.objectives.isNotEmpty) _objectives(task, q.questStates!),
      _Section(
        'State',
        key: const ValueKey('quest-inspector-state'),
        children: [_StateControls(q, details)],
      ),
      if (path == null)
        const _Section(
          'Unlock path',
          children: [_Note('The path and unlocks cannot be drawn.')],
        )
      else ...[
        _path(context, task, path, forList: forList),
        _unlocks(task),
      ],
      _Section(
        'Rewards',
        children: [
          _Phase(
            'On start',
            'Start rewards are not known',
            task.startItemRewards,
            q.itemName,
          ),
          const SizedBox(height: 8),
          _Phase(
            'On finish',
            'Finish rewards are not known',
            task.finishItemRewards,
            q.itemName,
          ),
        ],
      ),
    ];
  }

  Widget _objectives(CatalogTask task, QuestStateProjection projection) {
    final rows = <Widget>[];
    final summary = projection.objectiveSummary(task);
    for (final objective in task.objectives) {
      final readout = projection.objectiveProgress(objective);
      rows.add(
        Padding(
          key: ValueKey('quest-inspector-objective-${objective.id}'),
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Icon(
                readout.done == true
                    ? Icons.check_circle_outline
                    : Icons.radio_button_unchecked,
                size: 16,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 3,
                  children: [
                    Text(
                      objective.description ??
                          'Objective description not known',
                      style: EmberType.body,
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        if ((readout.count, readout.target) case (
                          final count?,
                          final target?,
                        ))
                          _Note(
                            '${formatCount(count)} of ${formatCount(target)}',
                          ),
                        if (readout.done == true)
                          const _Note('Complete')
                        else if (readout.done == null)
                          const _Note('Unknown')
                        else if (readout.count == null)
                          const _Note('Incomplete'),
                        if (objective.optional == true) const _Note('Optional'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
    return _Section(
      'Objectives',
      synopsis: summary == null
          ? null
          : '${formatCount(summary.done)} of ${formatCount(summary.total)} listed objectives complete',
      children: rows,
    );
  }

  Widget _path(
    BuildContext context,
    CatalogTask selected,
    QuestUnlockPath path, {
    required bool forList,
  }) {
    final q = _controller;
    final ids = path.taskIds;
    final checked = path.uncheckedTaskIds;
    final occursOnPath = forList ? {selected.id, ...ids}.contains : q.onPath;
    return _Section(
      'Unlock path',
      synopsis: ids.isEmpty
          ? null
          : '${formatCount(ids.length)} known quests before this one',
      children: [
        if (ids.isEmpty)
          _Note(
            checked.isEmpty
                ? 'Nothing; this quest has no prerequisite'
                : "This quest's prerequisites are not known.",
          ),
        for (final id in ids)
          _pathRow(q.task(id)!, selected, occursOnPath, forList: forList),
        if (ids.isNotEmpty && checked.isNotEmpty)
          CustomPaint(
            painter: QuestBorder(
              color: context.ember.hairlineStrong,
              radius: EmberRadius.s,
              dashed: true,
            ),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: _Note(
                'Prerequisites not known for: ${checked.map((id) => q.task(id)!.name).join(', ')}',
              ),
            ),
          ),
      ],
    );
  }

  Widget _pathRow(
    CatalogTask task,
    CatalogTask selected,
    bool Function(String) occursOnPath, {
    required bool forList,
  }) {
    final q = _controller;
    final trader = q.owningTrader(task);
    final elsewhere = forList
        ? trader?.id != q.owningTrader(selected)?.id
        : !q.view!.contains(task.id);
    final label = trader?.name ?? 'Other trader';
    final requirements = <(String, String?)>[
      for (final link in q.directUnlocks(task.id))
        if (occursOnPath(link.dependentTaskId))
          (
            q.task(link.dependentTaskId)!.name,
            _statuses(link.requirement.statuses),
          ),
    ];
    final first = requirements.first.$2;
    final needed = requirements.every((entry) => entry.$2 == first)
        ? (first == null ? 'status not known' : 'needed $first')
        : requirements
              .map(
                (entry) => entry.$2 == null
                    ? '${entry.$1}: status not known'
                    : '${entry.$1} needs it ${entry.$2}',
              )
              .join('; ');
    return _QuestRow(
      key: ValueKey('quest-inspector-path-${task.id}'),
      name: task.name,
      contextLabel: elsewhere
          ? "in ${trader == null ? 'Other' : label}'s quests"
          : task.traderId != selected.traderId
          ? label
          : null,
      state: q.recordedState(task.id),
      entryWord: q.questStates?.byId[task.id]?.displayState?.word,
      detail: needed,
      onPressed: () => onOpenQuest(task.id),
    );
  }

  Widget _unlocks(CatalogTask selected) {
    final q = _controller;
    final unlocks = q.directUnlocks(selected.id);
    return _Section(
      'Unlocks',
      children: [
        if (unlocks.isEmpty) const _Note('Nothing'),
        for (final edge in unlocks)
          _unlockRow(
            q.task(edge.dependentTaskId)!,
            selected,
            _statuses(edge.requirement.statuses),
          ),
      ],
    );
  }

  Widget _unlockRow(CatalogTask task, CatalogTask selected, String? statuses) =>
      _QuestRow(
        name: task.name,
        contextLabel: task.traderId != selected.traderId
            ? _controller.owningTrader(task)?.name ?? 'Other trader'
            : null,
        state: _controller.recordedState(task.id),
        detail: statuses == null ? 'status not known' : 'needs it $statuses',
        onPressed: () => onOpenQuest(task.id),
      );

  List<Widget> _rewardDetails(String item) {
    final q = _controller;
    return [
      Text(q.itemName(item), style: EmberType.title),
      const SizedBox(height: 4),
      _Note(
        'Rewarded by ${formatCount(q.rewardMatches.length)} quests in ${modeLabel(q.mode)}',
      ),
      for (final trader in q.traders)
        if (q.rewardMatchesByTrader[trader.id] case final matches?)
          _Section(
            trader.name,
            synopsis: formatCount(matches.length),
            children: [
              for (final match in matches)
                _QuestRow(
                  key: ValueKey('quest-inspector-reward-${match.quest.id}'),
                  name: match.quest.name,
                  state: q.recordedState(match.quest.id),
                  detail: match.grants
                      .map(
                        (entry) =>
                            '${entry.phase == QuestRewardPhase.start ? 'On start' : 'On finish'} · ${_quantity(entry.quantity)}',
                      )
                      .join('; '),
                  onPressed: () => onOpenQuest(match.quest.id),
                ),
            ],
          ),
      const SizedBox(height: 10),
      const _Note(
        'Start rewards come when the quest is accepted, finish rewards when it is handed in. Stock unlocks are not counted.',
      ),
    ];
  }
}

String? _statuses(List<TaskStatus>? statuses) {
  if (statuses == null) return null;
  final known = <String>{};
  for (final status in statuses) {
    switch (status) {
      case TaskStatus.complete:
        known.add('finished');
      case TaskStatus.active:
        known.add('active');
      case TaskStatus.failed:
        known.add('failed');
      case TaskStatus.unknown:
        break;
    }
  }
  return known.isEmpty ? null : known.join(' or ');
}

String _quantity(int? quantity) =>
    quantity == null ? 'amount unknown' : '×${formatCount(quantity)}';

class _StateControls extends StatelessWidget {
  const _StateControls(this.controller, this.details);

  final QuestTreeController controller;
  final QuestStateDetails details;

  @override
  Widget build(BuildContext context) {
    final q = controller;
    final colors = context.ember;
    final readout = details.state;
    final id = readout.task.id;
    final state = readout.recordedState;
    final fence = q.progress.writeFence();
    final shown = q.shownChange(id, fence);
    final disabled = details.editDisabledReason;
    final failure = q.saveFailure(id);
    final stone = TextStyle(color: colors.inkSecondary);
    final selected = state == null ? const <ProgressTaskStatus>{} : {state};
    final entryWord = questEntryWord(readout);
    void mark(ProgressTaskStatus? value) =>
        showQuestEditResult(context, q, q.setState(id, value, fence: fence));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (entryWord != null) Text(entryWord, style: EmberType.control),
        for (final reason in questLockReasons(q.questStates!, readout))
          _Note(reason),
        Row(
          children: [
            QuestStateGlyph(state),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                questRecordedSummary(readout),
                style: EmberType.control,
              ),
            ),
            if (q.saving(id)) const _Note('Saving…'),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              label: 'Set state',
              child: SegmentedButton<ProgressTaskStatus>(
                segments: [
                  for (final value in questEditStates)
                    ButtonSegment(
                      value: value,
                      label: Text(questStateWord(value)),
                    ),
                ],
                emptySelectionAllowed: true,
                showSelectedIcon: false,
                selected: selected,
                style: ButtonStyle(
                  textStyle: const WidgetStatePropertyAll(EmberType.label),
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  foregroundColor: WidgetStateProperty.resolveWith(
                    (state) => state.contains(WidgetState.disabled)
                        ? colors.inkTertiary
                        : colors.inkSecondary,
                  ),
                  backgroundColor: WidgetStateProperty.resolveWith(
                    (state) => state.contains(WidgetState.selected)
                        ? colors.segmentOn
                        : Colors.transparent,
                  ),
                ),
                onSelectionChanged: disabled == null
                    ? (picked) {
                        if (picked.isNotEmpty) mark(picked.single);
                      }
                    : null,
              ),
            ),
            OutlinedButton(
              onPressed: disabled == null && state != null
                  ? () => mark(null)
                  : null,
              child: const Text('Clear'),
            ),
            if (shown != null)
              OutlinedButton(
                onPressed: disabled == null
                    ? () => showQuestEditResult(
                        context,
                        q,
                        q.undoOrRedo(id, shown),
                      )
                    : null,
                child: Text(
                  shown.undo ? 'Undo last change' : 'Redo last change',
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          failure == null ? disabled ?? questEditHelp : 'Not saved: $failure',
          style: EmberType.label.merge(
            failure == null ? stone : TextStyle(color: colors.errInk),
          ),
        ),
      ],
    );
  }
}

class _QuestRow extends StatelessWidget {
  const _QuestRow({
    super.key,
    required this.name,
    this.contextLabel,
    required this.state,
    this.entryWord,
    required this.detail,
    required this.onPressed,
  });

  final String name;
  final String? contextLabel;
  final ProgressTaskStatus? state;
  final String? entryWord;
  final String detail;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(EmberRadius.s),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: QuestStateGlyph(state),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: EmberType.control),
                  Wrap(
                    spacing: 6,
                    runSpacing: 1,
                    children: [
                      if (contextLabel case final label?) _Note(label),
                      _Note(
                        state == null
                            ? entryWord ?? questStateWord(null)
                            : questStateWord(state),
                      ),
                      _Note(detail),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Phase extends StatelessWidget {
  const _Phase(this.phase, this.unchecked, this.grants, this.itemName);

  final String phase;
  final String unchecked;
  final List<CatalogItemReward>? grants;
  final String Function(String) itemName;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _Note(phase),
      const SizedBox(height: 3),
      if (grants case final rows?) ...[
        if (rows.isEmpty) const _Note('None'),
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Expanded(
                  child: Text(itemName(row.itemId), style: EmberType.control),
                ),
                const SizedBox(width: 8),
                _Note(_quantity(row.quantity)),
              ],
            ),
          ),
      ] else
        _Note(unchecked),
    ],
  );
}

class _Flag extends StatelessWidget {
  const _Flag(this.name, this.membership, {this.kappaPath = false});

  final String name;
  final QuestGoalMembership membership;
  final bool kappaPath;

  @override
  Widget build(BuildContext context) {
    final color = context.ember;
    final description = switch (membership) {
      QuestGoalMembership.required => 'required',
      QuestGoalMembership.notRequired =>
        kappaPath ? 'not itself marked for Kappa' : 'not required',
      QuestGoalMembership.unchecked => kappaPath ? 'Unknown' : 'not checked',
    };
    return CustomPaint(
      painter: QuestBorder(
        color: color.hairlineStrong,
        radius: EmberRadius.s,
        dashed: membership == QuestGoalMembership.unchecked,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        child: _Note('$name: $description'),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(
    this.heading, {
    super.key,
    this.synopsis,
    required this.children,
  });

  final String heading;
  final String? synopsis;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 11),
      const Divider(),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(heading, style: EmberType.uiHeading),
          if (synopsis case final text?) _Note(text),
        ],
      ),
      const SizedBox(height: 5),
      ...children,
    ],
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: BlackgridType.label.copyWith(color: context.ember.inkSecondary),
  );
}
