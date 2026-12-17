import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid_progress/targrid_progress.dart';

import '../application/picture_cache.dart';
import '../application/quest_state_projection.dart' show QuestDisplayState;
import 'ember/ember_icon.dart';
import 'ember/ember_tokens.dart';
import 'ember/theme_access.dart';
import 'picture_viewport.dart';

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
    this.size = 28,
  });

  /// The trader name used for initials.
  final String name;

  /// The matching trader from the current catalog, if available.
  final CatalogTraderLevels? trader;

  /// The written state paired with this badge's ring, if known.
  final QuestDisplayState? state;

  /// The badge diameter, reduced only in compact controls.
  final double size;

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
    extends State<T>
    with PictureVisibility<T> {
  PictureLease? _lease;

  PictureView? get _picture => _lease?.value;

  @override
  bool get tracksPicture => widget.cache != null && widget._link != null;

  @override
  void didUpdateWidget(T oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.cache, oldWidget.cache) ||
        widget._id != oldWidget._id ||
        widget._link != oldWidget._link) {
      _release();
      updatePictureTracking();
    }
  }

  @override
  void reconcilePictureVisibility(bool visible) {
    if (!visible) {
      if (_lease != null) setState(_release);
    } else if (_lease == null) {
      final lease = widget._acquire(widget.cache!)
        ..addListener(_pictureChanged);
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
      child: EmberIcon(EmberGlyph.image, size: 20, color: colors.inkTertiary),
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
          fontSize: 11 * widget.size / 28,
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
        cacheWidth: ((widget.size - 2) * MediaQuery.devicePixelRatioOf(context))
            .round(),
        frameBuilder: (_, child, frame, _) => frame == null ? initials : child,
        errorBuilder: (_, _, _) => initials,
      ),
      _ => initials,
    };
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: widget.size,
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
