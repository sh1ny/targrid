import 'package:material_ui/material_ui.dart';

import 'ember_icon.dart';
import 'ember_popup_menu_item.dart';
import 'ember_tokens.dart';
import 'theme_access.dart';

/// A 24 px filter chip, as a toggle or the face of a popup trigger.
class EmberChip extends StatelessWidget {
  /// Creates an interactive filter chip.
  const EmberChip({
    super.key,
    required this.label,
    this.leading,
    this.selected = false,
    required this.onPressed,
  }) : _faceOnly = false,
       enabled = true,
       disclosure = false;

  /// Creates the face of a chip whose popup owns input and focus.
  const EmberChip.popup({
    super.key,
    required this.label,
    this.leading,
    this.selected = false,
    this.enabled = true,
    this.disclosure = false,
  }) : _faceOnly = true,
       onPressed = null;

  /// The visible label.
  final String label;

  /// The optional portrait or glyph before the label.
  final Widget? leading;

  /// Whether this filter is active.
  final bool selected;

  /// Whether the popup can open.
  final bool enabled;

  /// Whether to show a chevron after the label.
  final bool disclosure;

  /// The action that toggles the filter.
  final VoidCallback? onPressed;
  final bool _faceOnly;

  @override
  Widget build(BuildContext context) {
    final c = context.ember;
    final ink = !enabled
        ? c.inkTertiary
        : selected
        ? c.accentText
        : c.inkSecondary;
    final body = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        ?leading,
        Flexible(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        if (disclosure) EmberIcon(EmberGlyph.down, size: 12, color: ink),
      ],
    );
    final border = BorderSide(
      color: selected ? c.accentLine : c.hairlineStrong,
    );
    if (_faceOnly) {
      return _PopupFace(
        fill: selected ? c.accentSoft : null,
        border: border,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 22),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Align(
              widthFactor: 1,
              heightFactor: 1,
              child: DefaultTextStyle(
                style: EmberType.label.copyWith(color: ink, letterSpacing: 0),
                child: IconTheme.merge(
                  data: IconThemeData(color: ink),
                  child: body,
                ),
              ),
            ),
          ),
        ),
      );
    }
    return MergeSemantics(
      child: Semantics(
        toggled: selected,
        child: OutlinedButton(
          onPressed: onPressed,
          style:
              OutlinedButton.styleFrom(
                minimumSize: const Size(0, 24),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                foregroundColor: ink,
                backgroundColor: selected ? c.accentSoft : null,
                side: border,
                shape: const StadiumBorder(),
                visualDensity: VisualDensity.standard,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: EmberType.label.copyWith(letterSpacing: 0),
              ).copyWith(
                side: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.focused)
                      ? BorderSide(color: c.focus, width: 2)
                      : border,
                ),
              ),
          child: body,
        ),
      ),
    );
  }
}

class _PopupFace extends StatelessWidget {
  const _PopupFace({
    required this.fill,
    required this.border,
    required this.child,
  });

  final Color? fill;
  final BorderSide border;
  final Widget child;

  @override
  Widget build(BuildContext context) => Ink(
    decoration: ShapeDecoration(color: fill, shape: const StadiumBorder()),
    child: DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: ShapeDecoration(
        shape: StadiumBorder(
          side: Focus.of(context).hasPrimaryFocus
              ? BorderSide(color: context.ember.focus, width: 2)
              : border,
        ),
      ),
      child: Padding(padding: const EdgeInsets.all(1), child: child),
    ),
  );
}

/// A 28 px pill that opens the shared Ember popup menu.
class EmberPillSelect<T> extends StatelessWidget {
  /// Builds a picker; a null [onChanged] disables it.
  const EmberPillSelect({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.hint,
    this.label,
    required this.tooltip,
    this.isExpanded = false,
  });

  /// The options and their menu labels, in order.
  final List<DropdownMenuItem<T>> items;

  /// The selected value, including a selectable null if present in [items].
  final T? value;

  /// The callback for a deliberate choice, not for dismissal.
  final ValueChanged<T?>? onChanged;

  /// A label when there is no matching option.
  final Widget? hint;

  /// Replaces the selected option's menu label in the trigger.
  final Widget? label;

  /// The accessible purpose of the picker.
  final String tooltip;

  /// Whether the trigger uses the full available width.
  final bool isExpanded;

  @override
  Widget build(BuildContext context) {
    final c = context.ember;
    final index = items.indexWhere((item) => item.value == value);
    final active = onChanged != null && items.any((item) => item.enabled);
    final shown =
        label ??
        (index < 0 ? hint : items[index].child) ??
        const SizedBox.shrink();
    final ink = active ? c.ink : c.inkTertiary;
    return PopupMenuButton<({T? choice})>(
      tooltip: tooltip,
      borderRadius: const BorderRadius.all(Radius.circular(99)),
      enabled: active,
      position: PopupMenuPosition.under,
      padding: EdgeInsets.zero,
      initialValue: index < 0 ? null : (choice: value),
      onSelected: (result) => onChanged?.call(result.choice),
      itemBuilder: (context) => [
        for (final (i, item) in items.indexed)
          EmberPopupMenuItem(
            value: (choice: item.value),
            enabled: item.enabled,
            selected: i == index,
            focusOnOpen: i == index,
            child: Row(
              spacing: 6,
              children: [
                SizedBox(
                  width: 14,
                  child: i == index
                      ? const EmberIcon(EmberGlyph.check, size: 14)
                      : null,
                ),
                Expanded(child: item.child),
              ],
            ),
          ),
      ],
      child: _PopupFace(
        fill: c.raised,
        border: BorderSide(color: c.hairlineStrong),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 26),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Align(
              widthFactor: isExpanded ? null : 1,
              heightFactor: 1,
              child: DefaultTextStyle(
                style: EmberType.control.copyWith(letterSpacing: 0, color: ink),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                child: Row(
                  mainAxisSize: isExpanded
                      ? MainAxisSize.max
                      : MainAxisSize.min,
                  spacing: 6,
                  children: [
                    if (isExpanded)
                      Expanded(child: shown)
                    else
                      Flexible(child: shown),
                    EmberIcon(EmberGlyph.down, size: 14, color: ink),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A 28 px icon action with a full-cell hit target and a tooltip.
class EmberCompactIconButton extends StatelessWidget {
  /// Creates a compact action, disabled when [onPressed] is null.
  const EmberCompactIconButton({
    super.key,
    required this.glyph,
    required this.label,
    required this.onPressed,
  });

  /// The line icon shown on the button.
  final EmberGlyph glyph;

  /// The tooltip and accessible action name.
  final String label;

  /// The action, or null when unavailable.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onPressed,
    style:
        IconButton.styleFrom(
          padding: EdgeInsets.zero,
          fixedSize: const Size.square(28),
          minimumSize: const Size.square(28),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.standard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(EmberRadius.m),
          ),
        ).copyWith(
          side: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.focused)
                ? BorderSide(color: context.ember.focus, width: 2)
                : BorderSide.none,
          ),
        ),
    icon: EmberIcon(glyph),
  );
}
