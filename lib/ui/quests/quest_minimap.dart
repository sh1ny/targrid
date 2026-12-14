part of 'quests_screen.dart';

const _minimapSize = Size(168, 92);
const _minimapStrip = 188.0;
const _minimapPaneThreshold = 1080.0;

class _QuestMinimap extends StatelessWidget {
  const _QuestMinimap({
    required this.chain,
    required this.grid,
    required this.extent,
    required this.viewport,
    required this.horizontal,
    required this.vertical,
  });

  final QuestChainLayout chain;
  final QuestStandaloneLayout grid;
  final Size extent;
  final Size viewport;
  final ScrollController horizontal;
  final ScrollController vertical;

  @override
  Widget build(BuildContext context) {
    final colors = context.ember;
    final scale = math.min(
      (_minimapSize.width - 16) / extent.width,
      (_minimapSize.height - 16) / extent.height,
    );
    final origin = Offset(
      (_minimapSize.width - extent.width * scale) / 2,
      (_minimapSize.height - extent.height * scale) / 2,
    );
    return ExcludeSemantics(
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.panel,
            border: Border.all(color: colors.hairlineStrong),
            borderRadius: BorderRadius.circular(EmberRadius.m),
          ),
          child: SizedBox.fromSize(
            key: const ValueKey('quest-minimap'),
            size: _minimapSize,
            child: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: CustomPaint(
                    painter: _MinimapNodes(
                      chain,
                      grid,
                      origin,
                      scale,
                      colors.inkTertiary,
                    ),
                  ),
                ),
                RepaintBoundary(
                  child: CustomPaint(
                    painter: _MinimapViewport(
                      horizontal,
                      vertical,
                      origin,
                      scale,
                      viewport,
                      colors.inkSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MinimapNodes extends CustomPainter {
  _MinimapNodes(this.chain, this.grid, this.origin, this.scale, this.color);
  final QuestChainLayout chain;
  final QuestStandaloneLayout grid;
  final Offset origin;
  final double scale;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(scale);
    final brush = Paint()..color = color.withValues(alpha: .55);
    for (final rect in chain.nodes.values) {
      canvas.drawRect(rect, brush);
    }
    for (final rect in grid.nodes.values) {
      canvas.drawRect(rect, brush);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MinimapNodes old) =>
      chain != old.chain ||
      grid != old.grid ||
      origin != old.origin ||
      scale != old.scale ||
      color != old.color;
}

class _MinimapViewport extends CustomPainter {
  _MinimapViewport(
    this.horizontal,
    this.vertical,
    this.origin,
    this.scale,
    this.viewport,
    this.color,
  ) : super(repaint: Listenable.merge([horizontal, vertical]));
  final ScrollController horizontal;
  final ScrollController vertical;
  final Offset origin;
  final double scale;
  final Color color;
  final Size viewport;

  @override
  void paint(Canvas canvas, Size size) {
    if (!horizontal.hasClients || !vertical.hasClients) return;
    final x = horizontal.position;
    final y = vertical.position;
    if (!x.hasContentDimensions || !y.hasContentDimensions) return;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          origin.dx + x.pixels * scale,
          origin.dy + y.pixels * scale,
          viewport.width * scale,
          viewport.height * scale,
        ),
        const Radius.circular(2),
      ),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_MinimapViewport old) =>
      horizontal != old.horizontal ||
      vertical != old.vertical ||
      origin != old.origin ||
      scale != old.scale ||
      viewport != old.viewport ||
      color != old.color;
}
