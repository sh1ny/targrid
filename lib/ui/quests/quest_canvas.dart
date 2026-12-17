import 'package:material_ui/material_ui.dart';
import 'package:targrid_progress/targrid_progress.dart'
    show CatalogTraderLevels;

import '../../application/picture_cache.dart';
import '../../application/quest_state_projection.dart';
import '../../application/quest_tree_controller.dart';
import '../../application/quest_view_input.dart';
import '../ember/blackgrid_tokens.dart';
import '../ember/ember_icon.dart';
import '../ember/ember_tokens.dart';
import '../ember/theme_access.dart';
import '../trader_badge.dart';
import 'quest_tree_layout.dart';
import 'quest_visuals.dart';

/// The cached painted routes of one width-independent chain layout.
class QuestEdgePaths {
  /// Builds paths only when the chain layout changes, not on progress updates.
  QuestEdgePaths(List<QuestRoutedEdge> edges) {
    var remaining = 16384;
    _routes = [];
    for (final route in edges) {
      final edge = _PaintedEdge(route, remaining);
      remaining -= edge.pieces;
      _routes.add(edge);
    }
  }

  late final List<_PaintedEdge> _routes;
}

class _PaintedEdge {
  _PaintedEdge(this.route, int remaining) {
    final segments = route.segments;
    final path = Path()
      ..moveTo(segments.first.start.dx, segments.first.start.dy);
    for (final segment in segments) {
      switch (segment) {
        case QuestCubicSegment(:final control1, :final control2, :final end):
          path.cubicTo(
            control1.dx,
            control1.dy,
            control2.dx,
            control2.dy,
            end.dx,
            end.dy,
          );
        case QuestStraightSegment(:final end):
          path.lineTo(end.dx, end.dy);
      }
    }
    final dashed = route.edge.dashed
        ? boundedQuestDashes(path, on: 5, off: 4, limit: remaining)
        : null;
    stroke = dashed?.path ?? path;
    pieces = dashed?.pieces ?? 0;
    final a = route.arrow;
    arrow = Path()
      ..moveTo(a.tip.dx, a.tip.dy)
      ..lineTo(a.upper.dx, a.upper.dy)
      ..lineTo(a.lower.dx, a.lower.dy)
      ..close();
  }

  late final int pieces;

  final QuestRoutedEdge route;
  late final Path stroke;
  late final Path arrow;
}

/// Paints the dotted viewport background independently of graph size and zoom.
class QuestGraphBackground extends CustomPainter {
  /// Creates a background in the current Ember room.
  const QuestGraphBackground(this.colors);

  /// The current canvas and hairline roles.
  final EmberColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = colors.canvas);
    final dot = Paint()..color = colors.hairlineStrong;
    for (var y = 11.0; y < size.height; y += 22) {
      for (var x = 11.0; x < size.width; x += 22) {
        canvas.drawCircle(Offset(x, y), .65, dot);
      }
    }
  }

  @override
  bool shouldRepaint(QuestGraphBackground oldDelegate) =>
      oldDelegate.colors != colors;
}

/// Draws only dependency lines and arrowheads, behind the actual node widgets.
class QuestGraphEdges extends CustomPainter {
  /// Creates a painter over cached routes.
  QuestGraphEdges(this.paths, this.controller, this.colors)
    : super(repaint: controller);

  /// The paths built from the current chain geometry.
  final QuestEdgePaths paths;

  /// Supplies the selected path and reward dimming.
  final QuestTreeController controller;

  /// The active theme's line roles.
  final EmberColors colors;

  /// The routed geometry, with the same paths the painter consumes.
  Iterable<QuestRoutedEdge> get routes =>
      paths._routes.map((edge) => edge.route);

  /// The width of a painted route in the current selection.
  double strokeWidth(QuestViewEdge edge) => _marked(edge) ? 2 : 1.5;

  bool _marked(QuestViewEdge edge) =>
      controller.onPath(edge.from) && controller.onPath(edge.to);

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()..style = PaintingStyle.stroke;
    final fill = Paint();
    for (final path in paths._routes) {
      final edge = path.route.edge;
      final marked = _marked(edge);
      var color = marked ? colors.accent : colors.hairlineStrong;
      if (controller.edgeDimmed(edge)) {
        color = color.withValues(
          alpha: color.a * (controller.selectedId == null ? .45 : .65),
        );
      }
      pen
        ..strokeWidth = marked ? 2 : 1.5
        ..color = color;
      canvas.drawPath(path.stroke, pen);
      canvas.drawPath(path.arrow, fill..color = color);
    }
  }

  @override
  bool shouldRepaint(QuestGraphEdges oldDelegate) =>
      oldDelegate.paths != paths ||
      oldDelegate.controller != controller ||
      oldDelegate.colors != colors;
}

/// One drawn quest, including the optional owner and reward badge.
class QuestCanvasNode extends StatefulWidget {
  /// Creates a node using the screen's shared graph focus and gestures.
  const QuestCanvasNode({
    super.key,
    required this.name,
    required this.trader,
    required this.state,
    required this.owner,
    required this.pictures,
    required this.detail,
    this.fullLockReason,
    required this.lockedBorder,
    required this.selected,
    required this.onPath,
    required this.focused,
    required this.dimmed,
    required this.saving,
    required this.notSaved,
    required this.reward,
    required this.rewardLabel,
    required this.onSelect,
    required this.onDetails,
    required this.onMenu,
  });

  /// The task label, also used for its tooltip.
  final String name;

  /// A trader label only for external nodes.
  final String? trader;

  /// The shared display state, absent if current progress cannot be read.
  final QuestDisplayState? state;

  /// The trader record, if identified in the current catalog.
  final CatalogTraderLevels? owner;

  /// The shared cache for the optional trader portrait.
  final PictureCache? pictures;

  /// The compact lock reason, or recorded objective progress if unlocked.
  final String? detail;

  /// The full lock reason for the tooltip and accessibility hint.
  final String? fullLockReason;

  /// The dashed border shared by nodes of this size.
  final Path lockedBorder;

  /// Whether this is the selected quest.
  final bool selected;

  /// Whether this quest belongs to the selected path.
  final bool onPath;

  /// Whether the graph has keyboard focus on this node.
  final bool focused;

  /// Whether the active highlight makes this node recede.
  final bool dimmed;

  /// Whether the task register is being edited.
  final bool saving;

  /// Whether the last Quests edit was not saved in the active scope.
  final bool notSaved;

  /// The optional filter badge text.
  final String? reward;

  /// The badge's separate accessible label.
  final String? rewardLabel;

  /// Selects the quest without opening details.
  final VoidCallback onSelect;

  /// Selects the quest and opens its inspector.
  final VoidCallback onDetails;

  /// Opens the quest menu at the pointer.
  final ValueChanged<TapDownDetails> onMenu;

  @override
  State<QuestCanvasNode> createState() => _QuestCanvasNodeState();
}

class _QuestCanvasNodeState extends State<QuestCanvasNode> {
  var _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.ember;
    final display = widget.state ?? QuestDisplayState.locked;
    final finished = display == QuestDisplayState.done;
    final failed = display == QuestDisplayState.failed;
    final locked = display == QuestDisplayState.locked;
    final border = failed
        ? colors.errInk
        : widget.onPath
        ? colors.accentLine
        : finished
        ? colors.hairline
        : colors.hairlineStrong;
    final surface = widget.selected
        ? colors.accentSoft
        : _hover
        ? colors.hover
        : locked
        ? colors.canvas
        : finished
        ? colors.panel
        : colors.raised;
    final dimmed = widget.dimmed;
    final fill = dimmed
        ? Color.alphaBlend(surface.withValues(alpha: .55), colors.canvas)
        : surface;
    final color = dimmed && !failed
        ? border.withValues(alpha: border.a * .55)
        : border;
    final feedback = widget.saving
        ? 'Saving…'
        : widget.notSaved
        ? 'Not saved'
        : null;
    final trader = widget.trader;
    final tag = widget.reward;
    final meta = EmberType.label.copyWith(
      color: dimmed ? colors.inkTertiary : colors.inkSecondary,
    );
    final trailing = [?trader, ?widget.detail].join(' · ');
    final label = [widget.name, ?trader, display.word, ?feedback].join(', ');
    return Semantics(
      key: widget.key is ValueKey<String>
          ? ValueKey('${(widget.key! as ValueKey<String>).value}-semantics')
          : null,
      container: true,
      explicitChildNodes: true,
      label: label,
      hint: widget.fullLockReason ?? widget.detail,
      selected: widget.selected,
      button: true,
      onTap: widget.onSelect,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          excludeFromSemantics: true,
          behavior: HitTestBehavior.opaque,
          onTap: widget.onSelect,
          onDoubleTap: widget.onDetails,
          onSecondaryTapDown: widget.onMenu,
          child: CustomPaint(
            foregroundPainter: widget.focused
                ? _FocusOutline(colors.focus)
                : null,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(EmberRadius.m),
              child: ColoredBox(
                color: fill,
                child: CustomPaint(
                  painter: QuestBorder(
                    color: color,
                    radius: EmberRadius.m,
                    dashed: locked,
                    dashedGeometry: widget.lockedBorder,
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (widget.selected)
                        Positioned(
                          top: 0,
                          bottom: 0,
                          left: 0,
                          width: 3,
                          child: ColoredBox(color: colors.accent),
                        ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Row(
                          children: [
                            if (widget.owner case final owner?)
                              ExcludeSemantics(
                                child: TraderBadge(
                                  name: owner.name,
                                  trader: owner,
                                  cache: widget.pictures,
                                  state: widget.state,
                                ),
                              )
                            else
                              const SizedBox(
                                width: 28,
                                child: EmberIcon(EmberGlyph.quests, size: 16),
                              ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Tooltip(
                                message: [
                                  widget.name,
                                  ?feedback,
                                  display.word,
                                  ?trader,
                                  ?(widget.fullLockReason ?? widget.detail),
                                ].join(' · '),
                                excludeFromSemantics: true,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: ExcludeSemantics(
                                            child: Text(
                                              widget.name,
                                              key: const ValueKey(
                                                'quest-node-label',
                                              ),
                                              style: questNodeLabelStyle
                                                  .copyWith(
                                                    color: finished || dimmed
                                                        ? colors.inkTertiary
                                                        : colors.ink,
                                                  ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ),
                                        if (failed)
                                          ExcludeSemantics(
                                            child: EmberIcon(
                                              EmberGlyph.close,
                                              size: 14,
                                              color: colors.errInk,
                                            ),
                                          ),
                                        if (tag != null)
                                          ConstrainedBox(
                                            constraints: const BoxConstraints(
                                              maxWidth: 76,
                                            ),
                                            child: Semantics(
                                              container: true,
                                              excludeSemantics: true,
                                              label: widget.rewardLabel,
                                              child: _Badge(tag),
                                            ),
                                          ),
                                      ],
                                    ),
                                    ExcludeSemantics(
                                      child: Row(
                                        children: [
                                          if (feedback != null)
                                            Text(
                                              '$feedback · ',
                                              style: meta.copyWith(
                                                color: widget.notSaved
                                                    ? colors.errInk
                                                    : null,
                                              ),
                                            ),
                                          Text(display.word, style: meta),
                                          if (trailing.isNotEmpty)
                                            Expanded(
                                              child: Text(
                                                ' · $trailing',
                                                style: meta,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.ember;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.raised,
        border: Border.all(color: c.hairlineStrong),
        borderRadius: BorderRadius.circular(EmberRadius.s),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            EmberIcon(EmberGlyph.box, color: c.inkSecondary, size: 11),
            const SizedBox(width: 3),
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: BlackgridType.label.copyWith(color: c.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FocusOutline extends CustomPainter {
  const _FocusOutline(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & size).inflate(3),
        const Radius.circular(EmberRadius.m + 3),
      ),
      Paint()
        ..color = color
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_FocusOutline oldDelegate) => oldDelegate.color != color;
}
