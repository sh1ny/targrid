import 'package:material_ui/material_ui.dart';

import '../../domain/map_shortcuts.dart';
import '../ember/ember_tokens.dart';
import '../ember/theme_access.dart';
import 'preference_control.dart';
import 'settings_row.dart';

/// The six Map binding controls in Settings, backed by committed preferences.
class ShortcutsSettings extends StatelessWidget {
  const ShortcutsSettings({
    super.key,
    required this.bindings,
    required this.save,
  });

  /// The app's current committed bindings.
  final MapShortcuts bindings;

  /// Sets a single binding, or returns the message for a refused edit.
  final Future<String?> Function(MapShortcut action, String key) save;

  static final _options = [
    for (final key in MapShortcuts.choices)
      DropdownMenuItem(value: key, child: Text(key)),
  ];

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final action in MapShortcut.values)
        PreferenceControl<String>.withMessage(
          key: ValueKey(action),
          saved: bindings[action],
          onSave: (key) => save(action, key),
          builder: (value, edit, error) => SettingsRow(
            name: action.label,
            explanation: switch (action) {
              MapShortcut.jumpToPlayer => 'Centre the map on your position.',
              MapShortcut.fitMap => 'Fit the whole map in the view.',
              MapShortcut.floorUp => 'Step up one floor.',
              MapShortcut.floorDown => 'Step down one floor.',
              MapShortcut.toggleAutoFloor =>
                'Turn automatic floor following on or off.',
              MapShortcut.focusFloorRail =>
                'Move keyboard focus to the floor rail.',
            },
            trailing: SizedBox(
              width: MediaQuery.textScalerOf(context)
                  .scale(120)
                  .clamp(120, 210)
                  .toDouble(),
              child: Semantics(
                label: action.label,
                child: DropdownButton<String>(
                  key: ValueKey('shortcut-${action.name}'),
                  style: EmberType.control.copyWith(color: context.ember.ink),
                  isExpanded: true,
                  value: value,
                  items: _options,
                  onChanged: (key) {
                    if (key != null) edit(key);
                  },
                ),
              ),
            ),
            message: error,
          ),
        ),
    ],
  );
}
