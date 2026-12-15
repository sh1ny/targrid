import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../application/collector_catalog.dart';
import '../../application/local_progress_access.dart';
import '../../application/manual_progress_controller.dart';
import '../../application/picture_cache.dart';
import '../../application/quest_checklist.dart';
import '../../domain/local_progress.dart';
import '../../domain/number_text.dart';
import '../ember/ember_tokens.dart';
import '../ember/theme_access.dart';
import '../item_icon.dart';
import '../picture_viewport.dart';

/// The current mode's Collector checklist inside the Kappa card.
class QuestCollectorProgress extends StatefulWidget {
  /// Uses the catalog's exact list, guarded local marks and existing viewport.
  const QuestCollectorProgress({
    super.key,
    required this.catalog,
    required this.progress,
    required this.scope,
    required this.finished,
    required this.multiColumn,
    required this.note,
    this.pictures,
  });

  /// The current list, or null if the catalog cannot supply exact items.
  final CollectorCatalog? catalog;

  /// Owns the current readback, write admission and guarded compensation.
  final ManualProgressController progress;

  /// The scope displayed by this build, not a read made at activation time.
  final WriteScope scope;

  /// Whether Collector itself is recorded finished in this scope.
  final bool finished;

  /// Whether the surrounding Progress layout has space for two columns.
  final bool multiColumn;

  /// The surrounding card's secondary text style.
  final TextStyle note;

  /// The shared cache for the displayed item icons.
  final PictureCache? pictures;

  @override
  State<QuestCollectorProgress> createState() => _QuestCollectorProgressState();
}

class _QuestCollectorProgressState extends State<QuestCollectorProgress> {
  final _toggleFocus = FocusNode();
  List<String>? _order;
  ({String itemId, String eventId, String? priorEventId})? _lastChange;

  @override
  void dispose() {
    _toggleFocus.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(QuestCollectorProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_order == null) return;
    final before = oldWidget.scope;
    final after = widget.scope;
    if (widget.finished ||
        before.mode != after.mode ||
        before.modeEpoch != after.modeEpoch ||
        (before.cycleId != null && before.cycleId != after.cycleId) ||
        !_sameList(oldWidget.catalog, widget.catalog)) {
      _close();
    }
  }

  void _close() {
    _order = null;
    _lastChange = null;
  }

  static bool _sameList(CollectorCatalog? before, CollectorCatalog? after) {
    if (identical(before, after)) return true;
    if (before == null ||
        after == null ||
        before.quest.id != after.quest.id ||
        before.byItem.length != after.byItem.length) {
      return false;
    }
    return before.byItem.entries.every(
      (entry) =>
          after.byItem[entry.key]?.objective.id == entry.value.objective.id,
    );
  }

  static bool _found(
    CollectorCatalogItem entry,
    Map<ProgressTarget, ProgressEvent>? winners,
  ) =>
      winners?[collectorFoundTarget(entry.item.id)]?.value ==
          const ProgressBoolean(true) ||
      readCollectorHandIn(entry, winners) == true;

  void _toggle(
    CollectorCatalog catalog,
    Map<ProgressTarget, ProgressEvent>? winners,
  ) {
    if (_order != null) {
      setState(_close);
      return;
    }
    if (winners == null) return;
    final rows =
        [
          for (final entry in catalog.byItem.values)
            (
              id: entry.item.id,
              name: entry.item.name.toLowerCase(),
              found: _found(entry, winners),
            ),
        ]..sort((a, b) {
          if (a.found != b.found) return a.found ? 1 : -1;
          final names = a.name.compareTo(b.name);
          return names == 0 ? a.id.compareTo(b.id) : names;
        });
    setState(() => _order = [for (final row in rows) row.id]);
  }

  Future<void> _recordChange(
    List<String> opening,
    String id,
    Future<ProgressWriteOutcome> write, {
    String? priorEventId,
  }) async {
    final outcome = await write;
    if (outcome is ProgressWritten && mounted && identical(opening, _order)) {
      setState(() {
        _lastChange = (
          itemId: id,
          eventId: outcome.event.eventId,
          priorEventId: priorEventId,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = widget.catalog;
    final note = widget.note;
    if (widget.finished) return Text('Collector finished', style: note);
    if (catalog == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Collector items found', style: EmberType.control),
          Text('Unavailable for this mode', style: note),
        ],
      );
    }

    final progress = widget.progress;
    final current = progress.projectionCurrent;
    final winners = current ? progress.winners : null;
    final count = winners == null
        ? 0
        : catalog.byItem.values.where((entry) => _found(entry, winners)).length;
    final caption = !current
        ? 'Unknown'
        : count == 0
        ? 'None marked yet'
        : '${formatCount(count)} of ${formatCount(catalog.byItem.length)}';
    final order = _order;
    final canToggle = order != null || current;
    final unavailable = canToggle
        ? null
        : progress.progressUnavailableReason ??
              'Local progress is still loading.';
    void toggle() => _toggle(catalog, winners);
    final colors = context.ember;
    final lastChange = _lastChange;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: EmberSpace.sm,
      children: [
        _CollectorControl(
          key: const ValueKey('collector-toggle'),
          label: 'Collector items found. $caption',
          focus: _toggleFocus,
          expanded: order != null,
          retainFocus: !canToggle,
          activate: canToggle ? toggle : null,
          hint: unavailable,
          child: OutlinedButton(
            focusNode: _toggleFocus,
            onPressed: toggle,
            style: canToggle
                ? null
                : OutlinedButton.styleFrom(
                    foregroundColor: colors.inkSecondary,
                    side: BorderSide(color: colors.hairline),
                  ),
            child: Row(
              spacing: EmberSpace.sm,
              children: [
                const Icon(Icons.inventory_2_outlined, size: 16),
                const Expanded(child: Text('Collector items found')),
                Expanded(
                  child: Text(caption, textAlign: TextAlign.end, style: note),
                ),
                Icon(
                  order == null ? Icons.expand_more : Icons.expand_less,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
        if (unavailable != null)
          ExcludeSemantics(
            child: Text('Unavailable: $unavailable', style: note),
          ),
        if (order != null) ...[
          Text(
            "Hand-ins are unknown unless you recorded them. "
            "The game logs don't include them.",
            style: note,
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final size = EmberType.control.fontSize!;
              final scale = MediaQuery.textScalerOf(context).scale(size) / size;
              final two =
                  widget.multiColumn && constraints.maxWidth >= 640 * scale;
              final width = two
                  ? (constraints.maxWidth - EmberSpace.sm) / 2
                  : constraints.maxWidth;
              final fence = progress.writeFence(widget.scope);
              return FocusTraversalGroup(
                policy: WidgetOrderTraversalPolicy(),
                child: Wrap(
                  spacing: EmberSpace.sm,
                  runSpacing: EmberSpace.xs,
                  children: [
                    for (final id in order)
                      SizedBox(
                        key: ValueKey('collector-row-$id'),
                        width: width,
                        child: _CollectorRow(
                          entry: catalog.byItem[id]!,
                          pictures: widget.pictures,
                          progress: progress,
                          fence: fence,
                          winners: winners,
                          note: note,
                          actionEventId: lastChange?.itemId == id
                              ? lastChange?.eventId
                              : null,
                          pendingActionEventId: lastChange?.itemId == id
                              ? lastChange?.priorEventId
                              : null,
                          recordChange: (write, {priorEventId}) => unawaited(
                            _recordChange(
                              order,
                              id,
                              write,
                              priorEventId: priorEventId,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _CollectorRow extends StatefulWidget {
  const _CollectorRow({
    required this.entry,
    required this.pictures,
    required this.progress,
    required this.fence,
    required this.winners,
    required this.note,
    required this.actionEventId,
    required this.pendingActionEventId,
    required this.recordChange,
  });

  final CollectorCatalogItem entry;
  final PictureCache? pictures;
  final ManualProgressController progress;
  final ProgressWriteFence fence;
  final Map<ProgressTarget, ProgressEvent>? winners;
  final TextStyle note;
  final String? actionEventId;
  final String? pendingActionEventId;
  final void Function(
    Future<ProgressWriteOutcome> write, {
    String? priorEventId,
  })
  recordChange;

  @override
  State<_CollectorRow> createState() => _CollectorRowState();
}

class _CollectorRowState extends State<_CollectorRow> {
  final _markFocus = FocusNode();
  final _actionFocus = FocusNode();

  @override
  void dispose() {
    _markFocus.dispose();
    _actionFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final item = entry.item;
    final id = item.id;
    final target = collectorFoundTarget(id);
    final progress = widget.progress;
    final winners = widget.winners;
    final mark = winners?[target];
    final handIn = readCollectorHandIn(entry, winners);
    final found = winners == null
        ? null
        : handIn == true || mark?.value == const ProgressBoolean(true);
    final showHandIn =
        handIn != null ||
        (entry.objective.isShared &&
            readQuestObjective(entry.objective, winners).done != null);
    final handInText = switch (handIn) {
      true => 'Hand-in: Recorded complete',
      false => 'Hand-in: Recorded incomplete',
      null => 'Hand-in: Unknown',
    };
    final usable = progress.disabledReason == null;
    final waiting =
        usable &&
        (progress.progressFirstWritePending ||
            progress.pending(target) ||
            (winners == null && progress.loading));
    final ready = usable && !waiting && winners != null;
    final canMark = ready && handIn != true;
    final pendingMark = waiting && handIn != true;
    final failure = winners == null ? null : progress.failure(target);
    final undo = mark?.undoOf == null;
    final action = undo ? 'Undo' : 'Redo';
    final actionLabel = '$action ${item.name} found mark';
    final showAction =
        mark != null &&
        (mark.eventId == widget.actionEventId ||
            (waiting && mark.eventId == widget.pendingActionEventId));
    final pictures = widget.pictures;
    final fence = widget.fence;
    const iconSize = 20.0;
    const rowHeight = 44.0;
    final colors = context.ember;
    void toggle() => widget.recordChange(
      progress.setCollectorFound(id, found == false, fence: fence),
    );
    void compensate(ProgressEvent event) => widget.recordChange(
      progress.undoOrRedo(
        target,
        shown: ShownChange(fence: fence, eventId: event.eventId, undo: undo),
      ),
      priorEventId: event.eventId,
    );
    return Material(
      color: colors.raised,
      borderRadius: BorderRadius.circular(EmberRadius.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _CollectorControl(
                  label: found == null
                      ? '${item.name}. Found: Unknown. $handInText'
                      : '${item.name}. $handInText',
                  focus: _markFocus,
                  checkbox: true,
                  checked: found,
                  retainFocus: pendingMark,
                  activate: canMark ? toggle : null,
                  child: CheckboxListTile(
                    focusNode: _markFocus,
                    value: found,
                    tristate: found == null,
                    onChanged: canMark
                        ? (_) => toggle()
                        : pendingMark
                        ? (_) {}
                        : null,
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: const EdgeInsets.only(left: EmberSpace.xs),
                    minTileHeight: rowHeight,
                    minVerticalPadding: EmberSpace.xs,
                    minLeadingWidth: 0,
                    horizontalTitleGap: EmberSpace.xs,
                    visualDensity: VisualDensity.standard,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(EmberRadius.m),
                    ),
                    title: Row(
                      spacing: EmberSpace.sm,
                      children: [
                        if (pictures != null && item.iconLink != null)
                          ShownPicture(
                            size: iconSize,
                            child: ItemIcon(
                              key: ValueKey(id),
                              cache: pictures,
                              itemId: id,
                              iconLink: item.iconLink,
                              size: iconSize,
                              color: colors.inkTertiary,
                            ),
                          )
                        else
                          Icon(
                            Icons.inventory_2_outlined,
                            size: iconSize,
                            color: colors.inkTertiary,
                          ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(item.name, style: EmberType.control),
                              if (showHandIn)
                                Text(handInText, style: widget.note),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: rowHeight,
                height: rowHeight,
                child: showAction
                    ? _CollectorControl(
                        label: actionLabel,
                        focus: _actionFocus,
                        retainFocus: waiting,
                        activate: ready ? () => compensate(mark) : null,
                        child: IconButton(
                          key: ValueKey('collector-undo-$id'),
                          tooltip: actionLabel,
                          iconSize: 18,
                          focusNode: _actionFocus,
                          onPressed: ready
                              ? () => compensate(mark)
                              : waiting
                              ? () {}
                              : null,
                          icon: Icon(undo ? Icons.undo : Icons.redo),
                        ),
                      )
                    : null,
              ),
            ],
          ),
          if (failure != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                EmberSpace.sm,
                0,
                EmberSpace.sm,
                EmberSpace.sm,
              ),
              child: Text(
                'Not saved: $failure',
                style: widget.note.copyWith(color: colors.errInk),
              ),
            ),
        ],
      ),
    );
  }
}

// Expose one named semantic action. A temporary guard disables activation
// without dropping the visual control's keyboard focus.
class _CollectorControl extends StatelessWidget {
  const _CollectorControl({
    super.key,
    required this.label,
    required this.focus,
    required this.activate,
    required this.child,
    this.retainFocus = false,
    this.checkbox = false,
    this.checked,
    this.expanded,
    this.hint,
  });

  final String label;
  final FocusNode focus;
  final bool checkbox;
  final bool? checked;
  final bool? expanded;
  final bool retainFocus;
  final String? hint;
  final VoidCallback? activate;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: focus,
    builder: (context, child) => Semantics(
      container: true,
      label: label,
      hint: hint,
      button: checkbox ? null : true,
      checked: checkbox ? checked ?? false : null,
      mixed: checkbox && checked == null ? true : null,
      expanded: expanded,
      focusable: activate != null || retainFocus,
      focused: focus.hasFocus,
      enabled: activate != null,
      onTap: activate,
      child: child,
    ),
    child: ExcludeSemantics(child: child),
  );
}
