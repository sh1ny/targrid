import 'package:material_ui/material_ui.dart';

import 'ember_tokens.dart';

/// A compact popup row with Ember's rounded ink response.
class EmberPopupMenuItem<T> extends PopupMenuItem<T> {
  const EmberPopupMenuItem({
    super.key,
    super.value,
    super.onTap,
    super.enabled,
    super.child,
    this.selected,
  }) : super(
         height: 30,
         padding: const EdgeInsets.symmetric(horizontal: EmberSpace.sm),
       );

  /// Whether this choice is current, or null for an action rather than a choice.
  final bool? selected;

  @override
  PopupMenuItemState<T, EmberPopupMenuItem<T>> createState() =>
      _EmberPopupMenuItemState<T>();
}

class _EmberPopupMenuItemState<T>
    extends PopupMenuItemState<T, EmberPopupMenuItem<T>> {
  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    borderRadius: BorderRadius.circular(EmberRadius.m),
    clipBehavior: Clip.antiAlias,
    child: super.build(context),
  );

  @override
  Widget buildSemantics({required Widget child}) => super.buildSemantics(
    child: Semantics(selected: widget.selected, child: child),
  );
}
