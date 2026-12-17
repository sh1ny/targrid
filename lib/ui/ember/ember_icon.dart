import 'package:flutter/widgets.dart';
import 'package:vector_graphics/vector_graphics.dart';

import 'ember_glyph.dart';
import 'theme_access.dart';

export 'ember_glyph.dart';

/// Paints a decorative Targrid glyph in the surrounding control's ink.
class EmberIcon extends StatelessWidget {
  /// Draws [glyph] in a square of [size] logical pixels.
  const EmberIcon(this.glyph, {super.key, this.size = 16, this.color});

  /// The approved shape to draw.
  final EmberGlyph glyph;

  /// The side length in logical pixels.
  final double size;

  /// An override for the enclosing control's icon color.
  final Color? color;

  @override
  Widget build(BuildContext context) => VectorGraphic(
    loader: AssetBytesLoader('assets/ui_icons/${glyph.name}.svg.vec'),
    width: size,
    height: size,
    colorFilter: ColorFilter.mode(
      color ?? IconTheme.of(context).color ?? context.ember.inkSecondary,
      BlendMode.srcIn,
    ),
    excludeFromSemantics: true,
  );
}
