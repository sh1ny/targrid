import 'package:material_ui/material_ui.dart';

import 'ember_tokens.dart';
import 'theme_access.dart';

/// One labeled choice in an [EmberSegments] track.
typedef EmberSegment<T> = ({T value, Widget label, Key? key, FocusNode? focus});

/// A pill track for mutually exclusive choices, with no internal selection.
class EmberSegments<T> extends StatelessWidget {
  /// Displays [selected], or no selection when it is null.
  const EmberSegments({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  /// Horizontal padding on each side of an option.
  static const optionPadding = 12.0;

  /// Distance between adjacent options.
  static const gap = 2.0;

  /// Space on each side of the options, including the track border.
  static const inset = 3.0;

  /// Options in keyboard and visual order.
  final Iterable<EmberSegment<T>> options;

  /// The currently chosen value.
  final T? selected;

  /// Selects an option. A null callback disables the group.
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.ember;
    final seated = Theme.of(context).brightness == Brightness.dark
        ? EmberShadows.seatedDark
        : EmberShadows.seatedLight;
    const pill = BorderRadius.all(Radius.circular(EmberRadius.pill));
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.raised,
          border: Border.all(color: c.hairline),
          borderRadius: pill,
        ),
        child: Padding(
          padding: const EdgeInsets.all(inset),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: gap,
            children: [
              for (final option in options)
                MergeSemantics(
                  child: Semantics(
                    selected: option.value == selected,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: pill,
                        boxShadow: option.value == selected ? seated : null,
                      ),
                      child: TextButton(
                        key: option.key,
                        focusNode: option.focus,
                        onPressed: onChanged == null
                            ? null
                            : () => onChanged!(option.value),
                        style:
                            TextButton.styleFrom(
                              textStyle: EmberType.control.copyWith(
                                letterSpacing: 0,
                              ),
                              foregroundColor: option.value == selected
                                  ? c.ink
                                  : c.inkSecondary,
                              disabledForegroundColor: c.inkTertiary,
                              backgroundColor: option.value == selected
                                  ? c.segmentOn
                                  : null,
                              padding: const EdgeInsets.symmetric(
                                horizontal: optionPadding,
                              ),
                              minimumSize: const Size(0, 24),
                              visualDensity: VisualDensity.standard,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: const StadiumBorder(),
                            ).copyWith(
                              side: WidgetStateProperty.resolveWith(
                                (states) => states.contains(WidgetState.focused)
                                    ? BorderSide(color: c.focus, width: 2)
                                    : BorderSide.none,
                              ),
                            ),
                        child: option.label,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
