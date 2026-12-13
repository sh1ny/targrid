import 'package:material_ui/material_ui.dart';

import '../../domain/number_text.dart';
import 'theme_access.dart';

/// A determinate Ember bar with a written count for assistive technology.
///
/// Unknown counts or a missing positive total leave no painted meter or gap.
/// The caller describes unavailable progress in its visible text. The bar does
/// not decide whether a full count satisfies the caller's goal.
class EmberProgressBar extends StatelessWidget {
  /// Creates a compact (4 px) or headline (8 px) count-based bar.
  const EmberProgressBar({
    super.key,
    required this.done,
    required this.total,
    required this.label,
    this.headline = false,
    this.allowComplete = true,
  });

  /// The completed count, or null when it is unknown.
  final int? done;

  /// The total count, or null when it is unknown.
  final int? total;

  /// The name of the progress being measured, for assistive technology.
  final String label;

  /// Whether to draw the 8 px headline bar instead of the 4 px bar.
  final bool headline;

  /// Whether a full bar may use the completion color.
  final bool allowComplete;

  @override
  Widget build(BuildContext context) {
    final completed = done;
    final count = total;
    if (completed == null || count == null || count <= 0) {
      return Semantics(
        label: label,
        value: count == 0 ? 'No total to track' : 'Unknown',
        child: const SizedBox.shrink(),
      );
    }

    final colors = context.ember;
    final height = headline ? 8.0 : 4.0;
    final radius = BorderRadius.circular(height / 2);
    return Semantics(
      label: label,
      value: '${formatCount(completed)} of ${formatCount(count)}',
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: ClipRRect(
          borderRadius: radius,
          child: ColoredBox(
            color: colors.press,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: FractionallySizedBox(
                widthFactor: (completed / count).clamp(0, 1).toDouble(),
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    color: allowComplete && completed >= count
                        ? colors.ok
                        : colors.inkSecondary,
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
