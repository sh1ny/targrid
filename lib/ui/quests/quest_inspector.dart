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
import '../ember/ember_icon.dart';
import '../ember/ember_segments.dart';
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
    final onKappaPath =
        !forList &&
        shownView == QuestView.tree &&
        q.treeScope == QuestTreeScope.kappaPath;
    final metadata = [
      trader?.name ?? 'Other trader',
      if (map != null) map.name,
      if (task.minPlayerLevel case final level?) 'level ${formatCount(level)}',
    ].join(' · ');
    final availability = state.availability;
    final loyaltyBlocks =
        state.group == QuestStatusGroup.locked &&
        availability != null &&
        (availability.checked.any(
              (reason) =>
                  reason is LoyaltyTooLow && reason.traderId == task.traderId,
            ) ||
            availability.unchecked.any(
              (reason) =>
                  reason is LoyaltyUnset && reason.traderId == task.traderId,
            ));

    return [
      QuestCatalogPicture(
        key: const ValueKey('quest-inspector-picture'),
        task: task,
        cache: pictures,
      ),
      const SizedBox(height: 8),
      Text(task.name, style: EmberType.title),
      const SizedBox(height: 4),
      Row(
        spacing: 8,
        children: [
          if (trader != null)
            TraderBadge(
              name: trader.name,
              trader: trader,
              cache: pictures,
              state: state.displayState,
            ),
          Flexible(child: _Note(metadata)),
          if (state.kappa == QuestGoalMembership.required)
            Tooltip(
              message: 'Needed for Kappa',
              excludeFromSemantics: true,
              child: Semantics(
                label: 'Needed for Kappa',
                excludeSemantics: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    EmberIcon(
                      EmberGlyph.star,
                      size: 12,
                      color: context.ember.inkTertiary,
                    ),
                    const _Note('Kappa'),
                  ],
                ),
              ),
            ),
        ],
      ),
      if (state.loyalty?.next case final next? when loyaltyBlocks)
        _Note(
          'Loyalty level ${formatCount(next.level)} needs '
          'player level ${next.playerLevel == null ? 'unknown' : formatCount(next.playerLevel!)} '
          'and standing ${next.uncheckedStanding?.toStringAsFixed(2) ?? 'unknown'} (unchecked).',
        ),
      if (onKappaPath ||
          state.kappa == QuestGoalMembership.unchecked ||
          state.lightkeeper != QuestGoalMembership.notRequired) ...[
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            if (state.kappa == QuestGoalMembership.unchecked ||
                (onKappaPath && state.kappa == QuestGoalMembership.notRequired))
              _Flag('Kappa', state.kappa, kappaPath: onKappaPath),
            if (onKappaPath ||
                state.lightkeeper != QuestGoalMembership.notRequired)
              _Flag('Lightkeeper', state.lightkeeper),
          ],
        ),
      ],
      if (task.objectives.isNotEmpty)
        _objectives(context, task, q.questStates!),
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Wrap(
          key: const ValueKey('quest-inspector-navigation'),
          spacing: 6,
          runSpacing: 4,
          children: [
            if ((forList && path != null) ||
                (!forList && trader != null && q.showsNodeTrader(task.id)))
              OutlinedButton(
                style: _navigationStyle,
                onPressed: () => (forList
                    ? onOpenQuest
                    : onOpenOwningTrader ?? q.openInTrader)(task.id),
                child: Text(
                  forList ? 'Open in Tree' : "Open in ${trader!.name}'s quests",
                ),
              ),
            if ((forList, onOpenInList) case (false, final action?))
              OutlinedButton(
                style: _navigationStyle,
                onPressed: () => action(task.id, scope, shownView),
                child: const Text('Open in List'),
              ),
            if (map != null)
              OutlinedButton(
                key: const ValueKey('quest-inspector-map'),
                style: _navigationStyle,
                onPressed: () => onOpenMap(map.id),
                child: Text('Map · ${map.name}'),
              ),
          ],
        ),
      ),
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

  Widget _objectives(
    BuildContext context,
    CatalogTask task,
    QuestStateProjection projection,
  ) {
    final rows = <Widget>[];
    final summary = projection.objectiveSummary(task);
    final readable = projection.unavailableReason == null;
    final colors = context.ember;
    final extent = MediaQuery.textScalerOf(context)
        .scale(30)
        .clamp(30.0, double.infinity);
    var unrecorded = 0;
    for (final objective in task.objectives) {
      final readout = projection.objectiveProgress(objective);
      final description =
          objective.description ?? 'Objective description not known';
      final done = readout.done == true;
      if (readable && readout.done == null) unrecorded++;
      final label = switch (readout.done) {
        true => 'Complete',
        false => 'Incomplete',
        null => readable ? 'Progress not recorded' : 'Progress unavailable',
      };
      rows.add(
        ConstrainedBox(
          key: ValueKey('quest-inspector-objective-${objective.id}'),
          constraints: BoxConstraints(minHeight: extent),
          child: Row(
            spacing: 8,
            children: [
              Semantics(
                container: true,
                label: label,
                child: CustomPaint(
                  foregroundPainter: QuestBorder(
                    color: done ? colors.inkSecondary : colors.hairlineStrong,
                    radius: EmberRadius.s,
                    dashed: readout.done == null,
                  ),
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: done ? colors.inkSecondary : null,
                      borderRadius: BorderRadius.circular(EmberRadius.s),
                    ),
                    child: done
                        ? EmberIcon(
                            EmberGlyph.check,
                            size: 12,
                            color: colors.canvas,
                          )
                        : null,
                  ),
                ),
              ),
              Expanded(
                child: Tooltip(
                  message: description,
                  excludeFromSemantics: true,
                  child: Text(
                    description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: EmberType.body.copyWith(
                      color: done ? colors.inkTertiary : colors.ink,
                      decoration: done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
              ),
              if ((readout.count, readout.target) case (
                final count?,
                final target?,
              ))
                _DetailTag('${formatCount(count)} of ${formatCount(target)}'),
              if (objective.optional == true) const _DetailTag('Optional'),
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
      children: [
        if (unrecorded > 0)
          _Note(
            'Progress not recorded for ${formatCount(unrecorded)} '
            'of ${formatCount(task.objectives.length)}',
          ),
        ...rows,
      ],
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

final _navigationStyle = OutlinedButton.styleFrom(
  minimumSize: const Size(0, 26),
  padding: const EdgeInsets.symmetric(horizontal: 8),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
);

class _DetailTag extends StatelessWidget {
  const _DetailTag(this.label, {this.detail});

  final String label;
  final String? detail;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.ember.panel,
      borderRadius: BorderRadius.circular(EmberRadius.s),
      border: Border.all(color: context.ember.hairline),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      child: detail == null
          ? _Note(label)
          : Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                Flexible(child: _Note(label)),
                _Note(detail!),
              ],
            ),
    ),
  );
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
              child: EmberSegments<ProgressTaskStatus>(
                options: [
                  for (final value in questEditStates)
                    (
                      value: value,
                      label: Text(questStateWord(value)),
                      key: null,
                      focus: null,
                    ),
                ],
                selected: selected.isEmpty ? null : selected.single,
                onChanged: disabled == null
                    ? (choice) {
                        if (!selected.contains(choice)) mark(choice);
                      }
                    : null,
              ),
            ),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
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
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final row in rows)
              _DetailTag(itemName(row.itemId), detail: _quantity(row.quantity)),
          ],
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
