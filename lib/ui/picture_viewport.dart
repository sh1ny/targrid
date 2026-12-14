import 'package:flutter/rendering.dart' show PaintingContext, RenderProxyBox;
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Reconciles picture visibility after scrolling or surface layout.
class PictureViewport extends StatefulWidget {
  /// Wraps a surface outside its scrollable, if any.
  const PictureViewport({super.key, required this.child});

  /// The surface containing picture consumers.
  final Widget child;

  @override
  State<PictureViewport> createState() => _PictureViewportState();
}

class _PictureViewportState extends State<PictureViewport> {
  final _consumers = <VoidCallback>{};
  bool _scheduled = false;

  void _schedule() {
    if (_scheduled || _consumers.isEmpty) return;
    _scheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted) return;
      for (final reconcile in _consumers) {
        reconcile();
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

// A retained layer can move or be clipped without laying out or repainting its
// child. Observe composition once for the surface, not once per picture.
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

  final _PictureViewportState viewport;

  @override
  bool updateShouldNotify(_ViewportScope oldWidget) =>
      !identical(viewport, oldWidget.viewport);
}

/// Observes whether a picture's frame is shown and intersects its paint clips.
///
/// Under [PictureViewport], scrolling reconciles existing consumers together.
/// Elsewhere it reconciles once after layout or if inputs change.
mixin PictureVisibility<T extends StatefulWidget> on State<T> {
  _PictureViewportState? _viewport;
  late final VoidCallback _reconciler = _reconcile;
  bool _shown = false;
  bool _scheduled = false;

  /// Whether this consumer has a picture it can request.
  bool get tracksPicture;

  /// Applies the current clip and visibility result to the consumer.
  void reconcilePictureVisibility(bool visible);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _shown = Visibility.of(context);
    final viewport = context
        .dependOnInheritedWidgetOfExactType<_ViewportScope>()
        ?.viewport;
    if (!identical(_viewport, viewport)) {
      _viewport?._consumers.remove(_reconciler);
      _viewport = viewport;
    }
    updatePictureTracking();
  }

  /// Rechecks visibility after changing picture inputs.
  void updatePictureTracking() {
    if (!_shown || !tracksPicture) {
      _viewport?._consumers.remove(_reconciler);
      reconcilePictureVisibility(false);
    } else if (_viewport case final viewport?) {
      viewport._consumers.add(_reconciler);
      viewport._schedule();
    } else if (!_scheduled) {
      _scheduled = true;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        _scheduled = false;
        if (mounted) _reconcile();
      });
    }
  }

  void _reconcile() =>
      reconcilePictureVisibility(_shown && tracksPicture && _intersectsClips());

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

  @override
  void dispose() {
    _viewport?._consumers.remove(_reconciler);
    super.dispose();
  }
}

/// Builds a picture consumer only when its fixed-size frame is shown.
class ShownPicture extends StatefulWidget {
  /// The frame keeps [size] with or without the picture.
  const ShownPicture({super.key, required this.size, required this.child});

  /// The square picture frame's logical size.
  final double size;

  /// The consumer to mount while the picture is visible.
  final Widget child;

  @override
  State<ShownPicture> createState() => _ShownPictureState();
}

class _ShownPictureState extends State<ShownPicture>
    with PictureVisibility<ShownPicture> {
  bool _visible = false;

  @override
  bool get tracksPicture => true;

  @override
  void reconcilePictureVisibility(bool visible) {
    if (_visible != visible) setState(() => _visible = visible);
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: widget.size,
    child: _visible ? widget.child : null,
  );
}
