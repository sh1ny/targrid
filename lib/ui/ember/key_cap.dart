import 'package:material_ui/material_ui.dart';

import 'ember_tokens.dart';
import 'theme_access.dart';

/// The key-cap treatment shared by search and shortcut rows.
class KeyCap extends StatelessWidget {
  const KeyCap(this.label, {super.key});

  /// The key or chord the player can press.
  final String label;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.ember.panel,
      border: Border.all(color: context.ember.hairlineStrong),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
      child: Text(
        label,
        maxLines: 1,
        style: EmberType.label.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: context.ember.inkTertiary,
        ),
      ),
    ),
  );
}
