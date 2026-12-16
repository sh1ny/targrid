import 'package:material_ui/material_ui.dart';

import 'ember_icon.dart';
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
    this.picture = false,
  });

  final String label;
  final double rowHeight;
  final int rows;

  /// Whether each final row has a leading picture.
  final bool picture;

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
          child: Row(
            spacing: 8,
            children: [
              if (picture) _block(context, width: 28, height: 28),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    for (final width in const [.72, .52, .34])
                      FractionallySizedBox(
                        widthFactor: width,
                        child: _block(context, height: 6),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

Widget _block(BuildContext context, {double? width, required double height}) =>
    DecoratedBox(
      decoration: BoxDecoration(
        color: context.ember.raised,
        borderRadius: BorderRadius.circular(EmberRadius.s),
      ),
      child: SizedBox(width: width, height: height),
    );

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
    this.connectionFailure = false,
  });

  final String title;
  final String message;
  final EmberBannerTone tone;
  final Widget? action;

  /// Whether to show a lost connection rather than the tone's generic glyph.
  final bool connectionFailure;

  @override
  Widget build(BuildContext context) {
    final colors = context.ember;
    final (fill, border, ink, glyph) = switch (tone) {
      EmberBannerTone.neutral => (
        colors.raised,
        colors.hairlineStrong,
        colors.ink,
        EmberGlyph.info,
      ),
      EmberBannerTone.warning => (
        colors.warnBg,
        colors.warnLine,
        colors.warnInk,
        EmberGlyph.warning,
      ),
      EmberBannerTone.error => (
        colors.errBg,
        colors.errLine,
        colors.errInk,
        EmberGlyph.error,
      ),
    };
    final text = EmberType.body.copyWith(
      color: ink,
      fontSize: 12.5,
      letterSpacing: 0,
    );
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: fill,
          border: Border.all(color: border),
          borderRadius: BorderRadius.circular(EmberRadius.l),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              EmberIcon(
                connectionFailure ? EmberGlyph.wifioff : glyph,
                color: ink,
              ),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: EmberSpace.xs,
                  children: [
                    Text(
                      title,
                      style: text.copyWith(fontWeight: FontWeight.w500),
                    ),
                    Text(message, style: text),
                    if (action case final button?)
                      OutlinedButtonTheme(
                        data: OutlinedButtonThemeData(
                          style:
                              OutlinedButton.styleFrom(
                                foregroundColor: ink,
                                side: BorderSide(color: ink),
                                shape: const StadiumBorder(),
                                minimumSize: const Size(0, 24),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                visualDensity: VisualDensity.standard,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                textStyle: EmberType.control.copyWith(
                                  letterSpacing: 0,
                                ),
                              ).copyWith(
                                side: WidgetStateProperty.resolveWith(
                                  (states) =>
                                      states.contains(WidgetState.focused)
                                      ? BorderSide(
                                          color: colors.focus,
                                          width: 2,
                                        )
                                      : BorderSide(
                                          color:
                                              states.contains(
                                                WidgetState.disabled,
                                              )
                                              ? border
                                              : ink,
                                        ),
                                ),
                              ),
                        ),
                        child: button,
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
}
