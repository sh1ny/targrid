import 'dart:math' as math;

import 'package:flutter/rendering.dart' show PaintingContext, RenderProxyBox;
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid_progress/targrid_progress.dart';

import '../application/picture_cache.dart';
import '../application/quest_state_projection.dart' show QuestDisplayState;
import 'ember/ember_tokens.dart';
import 'ember/theme_access.dart';

/// Reconciles catalog picture leases after scrolling or surface layout.
class TraderPortraitViewport extends StatefulWidget {
  /// Wraps a surface outside its scrollable, if any.
  const TraderPortraitViewport({super.key, required this.child});

  /// The surface containing catalog picture consumers.
  final Widget child;

  @override
  State<TraderPortraitViewport> createState() => _TraderPortraitViewportState();
}

class _TraderPortraitViewportState extends State<TraderPortraitViewport> {
  final _consumers = <_VisiblePictureState<_VisibleCatalogPicture>>{};
  bool _scheduled = false;

  void _schedule() {
    if (_scheduled || _consumers.isEmpty) return;
    _scheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted) return;
      for (final consumer in _consumers) {
        consumer._reconcile();
      }
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) => _ViewportScope(
    viewport: this,
    child: _TrackComposition(onFrame: _schedule, child: widget.child),
  );
}

// A retained layer can move or be clipped without laying out or repainting
// its child. Observe composition once for the surface, not once per badge.
class _TrackComposition extends SingleChildRenderObjectWidget {
  const _TrackComposition({required this.onFrame, required super.child});

  final VoidCallback onFrame;

  @override
  _CompositionObserver createRenderObject(BuildContext context) =>
      _CompositionObserver(onFrame);

  @override
  void updateRenderObject(
    BuildContext context,
    _CompositionObserver renderObject,
  ) => renderObject.onFrame = onFrame;
}

class _CompositionObserver extends RenderProxyBox {
  _CompositionObserver(this.onFrame);

  VoidCallback onFrame;
  VoidCallback? _unsubscribe;

  @override
  void paint(PaintingContext context, Offset offset) {
    _unsubscribe?.call();
    _unsubscribe = context.addCompositionCallback((_) => onFrame());
    super.paint(context, offset);
  }

  @override
  void detach() {
    _unsubscribe?.call();
    _unsubscribe = null;
    super.detach();
  }
}

class _ViewportScope extends InheritedWidget {
  const _ViewportScope({required this.viewport, required super.child});

  final _TraderPortraitViewportState viewport;

  @override
  bool updateShouldNotify(_ViewportScope oldWidget) =>
      !identical(viewport, oldWidget.viewport);
}

abstract class _VisibleCatalogPicture extends StatefulWidget {
  const _VisibleCatalogPicture({super.key, this.cache});

  /// The cache from which the picture is leased while visible.
  final PictureCache? cache;

  String? get _id;
  String? get _link;

  PictureLease _acquire(PictureCache cache);
}

/// Shows an identified trader as initials or a catalog portrait.
///
/// The enclosing row supplies the written trader name and any state label.
/// Without a cache the badge is initials-only, including in the palette.
class TraderBadge extends _VisibleCatalogPicture {
  /// Creates a badge; [trader] and [cache] enable the portrait when shown.
  const TraderBadge({
    super.key,
    required this.name,
    this.trader,
    super.cache,
    this.state,
  });

  /// The trader name used for initials.
  final String name;

  /// The matching trader from the current catalog, if available.
  final CatalogTraderLevels? trader;

  /// The written state paired with this badge's ring, if known.
  final QuestDisplayState? state;

  @override
  String? get _id => trader?.id;

  @override
  String? get _link => trader?.portraitLink;

  @override
  PictureLease _acquire(PictureCache cache) => cache.acquireTrader(trader!);

  @override
  State<TraderBadge> createState() => _TraderBadgeState();
}

/// The selected quest's picture with a fixed placeholder frame.
class QuestCatalogPicture extends _VisibleCatalogPicture {
  /// Only a visible consumer with a catalog link can request a lease.
  const QuestCatalogPicture({super.key, required this.task, super.cache});

  /// The selected quest and its catalog link.
  final CatalogTask task;

  @override
  String get _id => task.id;

  @override
  String? get _link => task.pictureLink;

  @override
  PictureLease _acquire(PictureCache cache) => cache.acquireQuest(task);

  @override
  State<QuestCatalogPicture> createState() => _QuestCatalogPictureState();
}

abstract class _VisiblePictureState<T extends _VisibleCatalogPicture>
    extends State<T> {
  PictureLease? _lease;
  _TraderPortraitViewportState? _viewport;
  bool _shown = false;
  bool _scheduled = false;

  PictureView? get _picture => _lease?.value;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _shown = Visibility.of(context);
    final viewport = context
        .dependOnInheritedWidgetOfExactType<_ViewportScope>()
        ?.viewport;
    if (!identical(_viewport, viewport)) {
      _viewport?._consumers.remove(this);
      _viewport = viewport;
    }
    _syncRegistration();
  }

  @override
  void didUpdateWidget(T oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.cache, oldWidget.cache) ||
        widget._id != oldWidget._id ||
        widget._link != oldWidget._link) {
      _release();
      _syncRegistration();
    }
  }

  void _syncRegistration() {
    if (!_shown || widget.cache == null || widget._link == null) {
      _viewport?._consumers.remove(this);
      _release();
      return;
    }
    if (_viewport case final viewport?) {
      viewport._consumers.add(this);
      viewport._schedule();
    } else if (!_scheduled) {
      _scheduled = true;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        _scheduled = false;
        if (mounted) _reconcile();
      });
    }
  }

  // Bound work by the mounted badges on this surface, not by catalog size.
  bool _intersectsClips() {
    final box = context.findRenderObject();
    if (box is! RenderBox ||
        !box.attached ||
        !box.hasSize ||
        box.size.isEmpty) {
      return false;
    }
    for (
      RenderObject? child = box, parent = box.parent;
      child != null && parent != null;
      child = parent, parent = parent.parent
    ) {
      if (parent.describeApproximatePaintClip(child) case final clip?) {
        final rect = MatrixUtils.transformRect(
          box.getTransformTo(parent),
          Offset.zero & box.size,
        );
        if (!clip.overlaps(rect)) return false;
      }
    }
    return true;
  }

  void _reconcile() {
    final cache = widget.cache;
    if (!_shown ||
        cache == null ||
        widget._link == null ||
        !_intersectsClips()) {
      if (_lease != null) setState(_release);
    } else if (_lease == null) {
      final lease = widget._acquire(cache)..addListener(_pictureChanged);
      setState(() => _lease = lease);
    }
  }

  void _release() {
    final lease = _lease;
    _lease = null;
    lease?.removeListener(_pictureChanged);
    lease?.release();
  }

  void _pictureChanged() {
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted && _lease != null) setState(() {});
      });
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _viewport?._consumers.remove(this);
    _release();
    super.dispose();
  }
}

class _QuestCatalogPictureState
    extends _VisiblePictureState<QuestCatalogPicture> {
  @override
  Widget build(BuildContext context) {
    final colors = context.ember;
    final placeholder = Center(
      child: Icon(Icons.image_outlined, size: 20, color: colors.inkTertiary),
    );
    return AspectRatio(
      aspectRatio: 2,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(EmberRadius.l),
        child: ColoredBox(
          color: colors.raised,
          child: switch (_picture) {
            ReadyPicture(:final file) => LayoutBuilder(
              builder: (context, constraints) => Image.file(
                file,
                key: ValueKey(file.path),
                fit: BoxFit.cover,
                cacheWidth:
                    (constraints.maxWidth *
                            MediaQuery.devicePixelRatioOf(context))
                        .round(),
                frameBuilder: (_, child, frame, _) =>
                    frame == null ? placeholder : child,
                errorBuilder: (_, _, _) => placeholder,
              ),
            ),
            _ => placeholder,
          },
        ),
      ),
    );
  }
}

class _TraderBadgeState extends _VisiblePictureState<TraderBadge> {
  static final _word = RegExp(r'\S+');
  late String _initials = _initialsFor(widget.name);

  @override
  void didUpdateWidget(TraderBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.name != oldWidget.name) _initials = _initialsFor(widget.name);
  }

  static String _initialsFor(String name) => _word
      .allMatches(name)
      .take(2)
      .map((word) => word[0]!.characters.first)
      .join()
      .toUpperCase();

  @override
  Widget build(BuildContext context) {
    final colors = context.ember;
    final initials = Center(
      child: Text(
        _initials,
        maxLines: 1,
        overflow: TextOverflow.clip,
        style: EmberType.title.copyWith(
          color: colors.inkSecondary,
          fontSize: 11,
          height: 1,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
    final picture = switch (_picture) {
      ReadyPicture(:final file) => Image.file(
        file,
        key: ValueKey(file.path),
        fit: BoxFit.cover,
        cacheWidth: (26 * MediaQuery.devicePixelRatioOf(context)).round(),
        frameBuilder: (_, child, frame, _) => frame == null ? initials : child,
        errorBuilder: (_, _, _) => initials,
      ),
      _ => initials,
    };
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: 28,
        child: Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.raised,
                border: Border.all(color: colors.hairlineStrong),
              ),
              child: Padding(
                padding: const EdgeInsets.all(1),
                child: ClipOval(child: picture),
              ),
            ),
            if (widget.state case final state?)
              Positioned(
                right: -3,
                bottom: -3,
                child: QuestStateRing(
                  key: const ValueKey('trader-badge-ring'),
                  state: state,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The same quest-state indicator on a trader badge or in a legend.
class QuestStateRing extends StatelessWidget {
  /// Draws the indicator without replacing its accompanying state word.
  const QuestStateRing({super.key, required this.state});

  /// The state the adjacent label describes.
  final QuestDisplayState state;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(12),
    painter: _QuestRing(state, context.ember),
  );
}

class _QuestRing extends CustomPainter {
  const _QuestRing(this.state, this.colors);
  final QuestDisplayState state;
  final EmberColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final paint = Paint()..color = colors.canvas;
    canvas.drawCircle(center, 6, paint);
    switch (state) {
      case QuestDisplayState.available:
        final bounds = Rect.fromCircle(center: center, radius: 3.25);
        paint
          ..color = colors.ok
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5;
        for (var i = 0; i < 6; i++) {
          canvas.drawArc(bounds, i * math.pi / 3, .65, false, paint);
        }
      case QuestDisplayState.active:
        final bounds = Rect.fromCircle(center: center, radius: 3.25);
        paint.color = colors.ink;
        canvas.drawArc(bounds, -math.pi / 2, math.pi, true, paint);
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5;
        canvas.drawOval(bounds, paint);
      case QuestDisplayState.locked:
        canvas.drawCircle(center, 3.25, paint..color = colors.press);
        paint
          ..color = colors.inkTertiary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5;
        canvas.drawCircle(center, 3.25, paint);
      case QuestDisplayState.done:
        canvas.drawCircle(center, 4, paint..color = colors.ok);
      case QuestDisplayState.failed:
        canvas.drawCircle(center, 4, paint..color = colors.errInk);
    }
  }

  @override
  bool shouldRepaint(_QuestRing oldDelegate) =>
      state != oldDelegate.state || colors != oldDelegate.colors;
}
