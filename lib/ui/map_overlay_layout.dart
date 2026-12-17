part of 'map_workspace.dart';

enum _MapOverlay {
  picker,
  rail,
  item,
  review,
  note,
  actions,
  credit,
  pin,
  popup,
  toast,
}

typedef _BubbleLayout = ({Offset anchor, Size minimum});
typedef _BubbleOutcome = ({bool placed, bool displaced});
typedef _OverlayMetrics = ({
  double itemMinimum,
  double reviewMinimum,
  double noteMinimum,
  _BubbleLayout? bubble,
});

class _MapOverlayData extends ContainerBoxParentData<RenderBox> {
  _MapOverlay? slot;
  bool hidden = false;
}

class _MapSlot extends ParentDataWidget<_MapOverlayData> {
  _MapSlot(this.slot, {required Widget child})
    : super(
        key: ValueKey(slot),
        child: FocusTraversalOrder(
          order: NumericFocusOrder(slot.index.toDouble()),
          child: child,
        ),
      );
  final _MapOverlay slot;

  @override
  Type get debugTypicalAncestorWidgetClass => _MapOverlayStack;

  @override
  void applyParentData(RenderObject renderObject) {
    final data = renderObject.parentData! as _MapOverlayData;
    if (data.slot == slot) return;
    data.slot = slot;
    renderObject.parent?.markNeedsLayout();
  }
}

class _MapOverlayStack extends MultiChildRenderObjectWidget {
  const _MapOverlayStack({
    super.key,
    required this.metrics,
    required this.onBubble,
    required super.children,
  });
  final _OverlayMetrics metrics;
  final ValueChanged<_BubbleOutcome> onBubble;

  @override
  _RenderMapOverlay createRenderObject(BuildContext context) =>
      _RenderMapOverlay(metrics, onBubble);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderMapOverlay renderObject,
  ) {
    renderObject
      ..metrics = metrics
      ..onBubble = onBubble;
    if (renderObject._previousOutcome case final previous?) onBubble(previous);
  }
}

/// Measures the actual overlays before placing either kind of float. The rail
/// can be laid out a second time when the answer stack pushes it down.
class _RenderMapOverlay extends RenderBox
    with ContainerRenderObjectMixin<RenderBox, _MapOverlayData> {
  _RenderMapOverlay(this._metrics, this.onBubble);
  _OverlayMetrics _metrics;
  ValueChanged<_BubbleOutcome> onBubble;
  Rect? _bubbleBounds;
  _BubbleOutcome? _previousOutcome;
  static const _gap = 8.0;

  set metrics(_OverlayMetrics metrics) {
    if (_metrics == metrics) return;
    _metrics = metrics;
    markNeedsLayout();
  }

  _MapOverlayData _data(RenderObject child) =>
      child.parentData! as _MapOverlayData;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _MapOverlayData) {
      child.parentData = _MapOverlayData();
    }
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void performLayout() {
    size = constraints.biggest;
    final slots = <_MapOverlay, RenderBox>{};
    for (var child = firstChild; child != null; child = childAfter(child)) {
      final data = _data(child);
      data.hidden = false;
      slots[data.slot!] = child;
    }

    Size measure(_MapOverlay slot, BoxConstraints constraints) {
      final child = slots[slot];
      if (child == null) return Size.zero;
      child.layout(constraints, parentUsesSize: true);
      return child.size;
    }

    Rect place(_MapOverlay slot, double left, double top) {
      final child = slots[slot];
      if (child == null) return Rect.zero;
      final offset = Offset(left, top);
      _data(child).offset = offset;
      return offset & child.size;
    }

    final actionWidth = math.min(size.width, _actionColumnWidth);
    final actionsX = math.max(0.0, size.width - _actionInset - actionWidth);
    final left = BoxConstraints(
      maxWidth: math.max(0, actionsX - _overlayInset),
    );
    final topWidth = BoxConstraints(
      maxWidth: math.max(0, size.width - 2 * _overlayInset),
    );
    final picker = measure(_MapOverlay.picker, topWidth);
    final actions = measure(
      _MapOverlay.actions,
      BoxConstraints.tightFor(width: actionWidth)
          .copyWith(maxHeight: math.max(0, size.height - 2 * _actionInset)),
    );
    final actionsRect = place(
      _MapOverlay.actions,
      actionsX,
      size.height - _actionInset - actions.height,
    );
    final credit = measure(_MapOverlay.credit, left);
    final creditTop = size.height - _overlayInset + 4 - credit.height;
    final creditRect = place(_MapOverlay.credit, _overlayInset, creditTop);
    final pin = measure(_MapOverlay.pin, left);
    final pinTop =
        math.min(size.height - _overlayInset, creditTop - _gap) - pin.height;
    final pinRect = place(_MapOverlay.pin, _overlayInset, pinTop);
    final bottom = slots.containsKey(_MapOverlay.pin)
        ? pinTop
        : slots.containsKey(_MapOverlay.credit)
        ? creditTop
        : size.height - _overlayInset;
    ({Rect left, Rect stack}) placeTop({required bool withNote}) {
      var columnsTop = _overlayInset;
      var railY = columnsTop + picker.height + 6;
      Size measureRail() => measure(
        _MapOverlay.rail,
        topWidth.copyWith(maxHeight: math.max(0, bottom - railY - _gap)),
      );
      final minimum = math.max(
        math.max(_metrics.itemMinimum, _metrics.reviewMinimum),
        withNote ? _metrics.noteMinimum : 0,
      );
      final bandEnd = size.width - _overlayInset;
      double bandWidthFor(double left) =>
          math.min(600, math.max(0, bandEnd - left));
      // Narrow panes can choose the top row without probing the rail twice.
      final definitelyTopRow =
          bandWidthFor(_overlayInset + picker.width + 12) < minimum;
      var rail = definitelyTopRow ? Size.zero : measureRail();
      final bandStart = _overlayInset + math.max(picker.width, rail.width) + 12;
      final bandWidth = bandWidthFor(bandStart);
      final topRow = bandWidth < minimum;
      final cardWidth = topRow
          ? math.min(600.0, math.max(0.0, size.width - 2 * _answerInset))
          : bandWidth;
      final cardX = topRow
          ? (size.width - cardWidth) / 2
          : (bandStart + bandEnd - cardWidth) / 2;
      var cardY = _answerInset;
      var stack = Rect.zero;
      for (final slot in const [
        _MapOverlay.item,
        _MapOverlay.review,
        _MapOverlay.note,
      ]) {
        if (slot == _MapOverlay.note && !withNote) continue;
        if (!slots.containsKey(slot)) continue;
        final card = measure(slot, BoxConstraints.tightFor(width: cardWidth));
        final rect = place(slot, cardX, cardY);
        stack = stack.isEmpty ? rect : stack.expandToInclude(rect);
        cardY += card.height + _answerStackGap;
      }
      if (topRow && !stack.isEmpty) {
        columnsTop = cardY;
        railY = columnsTop + picker.height + 6;
        rail = measureRail();
      }
      final pickerRect = place(_MapOverlay.picker, _overlayInset, columnsTop);
      final railRect = place(_MapOverlay.rail, _overlayInset, railY);
      final leftRect = rail.isEmpty
          ? pickerRect
          : pickerRect.expandToInclude(railRect);
      return (left: leftRect, stack: stack);
    }

    final hasNote = slots.containsKey(_MapOverlay.note);
    final columns = placeTop(withNote: hasNote && _metrics.bubble == null);
    final bottomStack = pinRect.isEmpty
        ? creditRect
        : creditRect.isEmpty
        ? pinRect
        : creditRect.expandToInclude(pinRect);
    final toast = measure(_MapOverlay.toast, left);
    var toastY = size.height - _overlayInset - toast.height;
    final toastX = (size.width - toast.width) / 2;
    if (bottomStack.overlaps(Offset(toastX, toastY) & toast)) {
      toastY = bottomStack.top - toast.height - _gap;
    }
    if (actionsRect.overlaps(Offset(toastX, toastY) & toast)) {
      toastY = actionsRect.top - toast.height - _gap;
    }
    final toastRect = place(_MapOverlay.toast, toastX, toastY);

    var placed = false;
    var displaced = false;
    _bubbleBounds = null;
    if (_metrics.bubble case final bubble?) {
      final bounds = (Offset.zero & size).deflate(_gap);
      final sides = [columns.left, actionsRect, toastRect];
      var free = _nearestRegion(bounds, bubble, [
        ...sides,
        columns.stack,
        bottomStack,
      ]);
      if (free == null) {
        free = _nearestRegion(bounds, bubble, sides);
        displaced = free != null;
      }
      if (free == null) {
        measure(_MapOverlay.popup, BoxConstraints.tight(Size.zero));
        _data(slots[_MapOverlay.popup]!).hidden = true;
        if (hasNote) placeTop(withNote: true);
      } else {
        if (slots[_MapOverlay.note] case final note?) {
          measure(_MapOverlay.note, BoxConstraints.tight(Size.zero));
          _data(note).hidden = true;
        }
        const anchorGap = 10.0;
        final above = bubble.anchor.dy - anchorGap - free.top;
        final below = free.bottom - bubble.anchor.dy - anchorGap;
        final side = math.max(above, below);
        final limit = side < bubble.minimum.height
            ? free.height
            : math.min(side, free.height);
        final card = measure(
          _MapOverlay.popup,
          BoxConstraints(
            maxWidth: math.min(360, free.width),
            maxHeight: math.min(480, limit),
          ),
        );
        final x = (bubble.anchor.dx - card.width / 2).clamp(
          free.left,
          free.right - card.width,
        );
        final aboveTop = bubble.anchor.dy - anchorGap - card.height;
        final preferredY = aboveTop >= free.top
            ? aboveTop
            : bubble.anchor.dy + anchorGap;
        _bubbleBounds = place(
          _MapOverlay.popup,
          x,
          preferredY.clamp(free.top, free.bottom - card.height),
        );
        placed = true;
      }
    }
    if (displaced) {
      for (final slot in const [
        _MapOverlay.item,
        _MapOverlay.review,
        _MapOverlay.pin,
        _MapOverlay.credit,
      ]) {
        if (slots[slot] case final child?) _data(child).hidden = true;
      }
    }
    final outcome = (placed: placed, displaced: displaced);
    if (_previousOutcome != outcome) {
      _previousOutcome = outcome;
      markNeedsSemanticsUpdate();
    }
    onBubble(outcome);
  }

  /// Enumerates maximal free regions induced by the inflated obstacle edges.
  /// Only rectangles large enough for the measured card header are eligible.
  Rect? _nearestRegion(
    Rect bounds,
    _BubbleLayout bubble,
    List<Rect> obstacles,
  ) {
    if (bounds.width < bubble.minimum.width ||
        bounds.height < bubble.minimum.height) {
      return null;
    }
    final blocked = [
      for (final r in obstacles)
        if (!r.isEmpty && r.inflate(_gap).overlaps(bounds))
          r.inflate(_gap).intersect(bounds),
    ]..sort((a, b) => a.top.compareTo(b.top));
    final edges = {
      bounds.left,
      bounds.right,
      for (final r in blocked) ...[r.left, r.right],
    }.toList()..sort();
    Rect? best;
    var bestDistance = double.infinity;
    var bestArea = 0.0;
    void consider(double left, double top, double right, double bottom) {
      if (bottom - top < bubble.minimum.height) return;
      final anchor = bubble.anchor;
      final distance =
          (anchor -
                  Offset(
                    anchor.dx.clamp(left, right),
                    anchor.dy.clamp(top, bottom),
                  ))
              .distanceSquared;
      final area = (right - left) * (bottom - top);
      if (distance < bestDistance ||
          (distance == bestDistance && area > bestArea)) {
        bestDistance = distance;
        bestArea = area;
        best = Rect.fromLTRB(left, top, right, bottom);
      }
    }

    for (var start = 0; start < edges.length - 1; start++) {
      for (var end = start + 1; end < edges.length; end++) {
        final l = edges[start];
        final r = edges[end];
        if (r - l < bubble.minimum.width) continue;
        var y = bounds.top;
        for (final obstacle in blocked) {
          if (obstacle.left >= r || obstacle.right <= l) continue;
          consider(l, y, r, obstacle.top);
          y = math.max(y, obstacle.bottom);
        }
        consider(l, y, r, bounds.bottom);
      }
    }
    return best;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    for (var child = firstChild; child != null; child = childAfter(child)) {
      final data = _data(child);
      if (data.hidden) continue;
      final rect = _bubbleBounds;
      if (data.slot == _MapOverlay.popup && rect != null) {
        paintMarkerTether(
          context.canvas,
          _metrics.bubble!.anchor + offset,
          rect.shift(offset),
        );
      }
      context.paintChild(child, offset + data.offset);
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (var child = lastChild; child != null; child = childBefore(child)) {
      final data = _data(child);
      if (data.hidden) continue;
      final target = child;
      if (result.addWithPaintOffset(
        offset: data.offset,
        position: position,
        hitTest: (result, at) => target.hitTest(result, position: at),
      )) {
        return true;
      }
    }
    return false;
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final offset = _data(child).offset;
    transform.translateByDouble(offset.dx, offset.dy, 0, 1);
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    visitChildren((child) {
      if (!_data(child).hidden) visitor(child);
    });
  }
}
