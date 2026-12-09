import 'package:material_ui/material_ui.dart';

import 'ember_tokens.dart';
import 'theme_access.dart';

/// Explains why a view is empty and what the player can do next.
class EmberEmptyState extends StatelessWidget {
  const EmberEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.instruction,
    this.panel = false,
    this.action,
  });

  final IconData icon;
  final String title;
  final String instruction;

  /// Whether this view uses the compact form below 400 logical pixels.
  final bool panel;
  final Widget? action;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final compact = panel && constraints.maxWidth < 400;
      final colors = context.ember;
      final align = compact ? Alignment.centerLeft : Alignment.center;
      final textAlign = compact ? TextAlign.left : TextAlign.center;
      return Align(
        alignment: align,
        child: Padding(
          padding: const EdgeInsets.all(EmberSpace.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: compact
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            spacing: EmberSpace.sm,
            children: [
              if (!compact)
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.raised,
                  ),
                  child: Icon(
                    icon,
                    size: EmberSize.icon,
                    color: colors.inkSecondary,
                  ),
                ),
              Text(
                title,
                textAlign: textAlign,
                style: EmberType.uiHeading.copyWith(color: colors.ink),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: Text(
                  instruction,
                  textAlign: textAlign,
                  style: EmberType.body.copyWith(
                    fontSize: 12.5,
                    color: colors.inkTertiary,
                  ),
                ),
              ),
              ?action,
            ],
          ),
        ),
      );
    },
  );
}

/// A loading label and a fixed number of still placeholders for incoming rows.
class EmberLoadingState extends StatelessWidget {
  const EmberLoadingState({
    super.key,
    required this.label,
    required this.rowHeight,
    this.rows = 3,
  });

  final String label;
  final double rowHeight;
  final int rows;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        label,
        style: EmberType.uiHeading.copyWith(color: context.ember.ink),
      ),
      const SizedBox(height: EmberSpace.sm),
      for (var index = 0; index < rows; index++)
        SizedBox(
          height: rowHeight,
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: index.isEven ? .72 : .52,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.ember.raised,
                  borderRadius: BorderRadius.circular(EmberRadius.s),
                ),
                child: const SizedBox(height: EmberSpace.md),
              ),
            ),
          ),
        ),
    ],
  );
}

/// The Ember color roles for an inline view state.
enum EmberBannerTone { neutral, warning, error }

/// Shows an inline status or failure without covering the content underneath.
class EmberStateBanner extends StatelessWidget {
  const EmberStateBanner({
    super.key,
    required this.title,
    required this.message,
    required this.tone,
    this.action,
  });

  final String title;
  final String message;
  final EmberBannerTone tone;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.ember;
    final (fill, border, ink) = switch (tone) {
      EmberBannerTone.neutral => (
        colors.raised,
        colors.hairlineStrong,
        colors.ink,
      ),
      EmberBannerTone.warning => (
        colors.warnBg,
        colors.warnLine,
        colors.warnInk,
      ),
      EmberBannerTone.error => (colors.errBg, colors.errLine, colors.errInk),
    };
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: fill,
          border: Border.all(color: border),
          borderRadius: BorderRadius.circular(EmberRadius.l),
        ),
        child: Padding(
          padding: const EdgeInsets.all(EmberSpace.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            spacing: EmberSpace.xs,
            children: [
              Text(title, style: EmberType.uiHeading.copyWith(color: ink)),
              Text(message, style: EmberType.body.copyWith(color: ink)),
              ?action,
            ],
          ),
        ),
      ),
    );
  }
}
