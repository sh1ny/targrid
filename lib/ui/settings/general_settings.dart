import 'package:material_ui/material_ui.dart';

import '../../domain/catalog.dart';
import '../../domain/settings.dart';
import '../ember/ember_segments.dart';
import '../ember/ember_tokens.dart';
import '../labels.dart';
import '../ember/theme_access.dart';
import 'preference_control.dart';
import 'settings_row.dart';

/// The theme, active mode, version and update choice in Settings.
class GeneralSettings extends StatelessWidget {
  const GeneralSettings({
    super.key,
    required this.theme,
    required this.mode,
    required this.savedMode,
    required this.version,
    required this.checkForUpdates,
    required this.setCheckForUpdates,
    required this.setTheme,
    required this.setMode,
  });

  final ThemeChoice theme;
  final GameMode mode;

  /// The persisted mode that can be cleared independently of the active mode.
  final GameMode savedMode;
  final String version;

  /// Whether this profile has opted in to update checks.
  final bool checkForUpdates;

  /// Saves the update-check preference.
  final Future<bool> Function(bool) setCheckForUpdates;
  final Future<bool> Function(ThemeChoice) setTheme;
  final Future<bool> Function(GameMode) setMode;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PreferenceControl<ThemeChoice>(
        saved: theme,
        onSave: setTheme,
        builder: (value, edit, error) => SettingsRow(
          name: 'Theme',
          explanation: 'System follows the Windows light or dark setting.',
          message: error,
          trailing: EmberSegments<ThemeChoice>(
            options: const [
              (
                value: ThemeChoice.system,
                label: Text('System'),
                key: null,
                focus: null,
              ),
              (
                value: ThemeChoice.dark,
                label: Text('Dark'),
                key: null,
                focus: null,
              ),
              (
                value: ThemeChoice.light,
                label: Text('Light'),
                key: null,
                focus: null,
              ),
            ],
            selected: value,
            onChanged: (choice) {
              if (choice != value) edit(choice);
            },
          ),
        ),
      ),
      PreferenceControl<GameMode>(
        saved: mode,
        onSave: setMode,
        builder: (value, edit, error) => SettingsRow(
          name: 'Game mode',
          explanation:
              'Your choice stays until the game reports its mode again.',
          message: error,
          trailing: Wrap(
            spacing: EmberSpace.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              EmberSegments<GameMode>(
                options: [
                  for (final mode in [
                    GameMode.pvp,
                    GameMode.pve,
                    GameMode.seasonal,
                  ])
                    (
                      value: mode,
                      label: Text(modeLabel(mode)),
                      key: null,
                      focus: null,
                    ),
                ],
                selected: value == GameMode.unknown ? null : value,
                onChanged: edit,
              ),
              TextButton(
                onPressed: savedMode == GameMode.unknown && value == mode
                    ? null
                    : () => edit(GameMode.unknown),
                child: const Text('Use game log'),
              ),
            ],
          ),
        ),
      ),
      SettingsRow(
        name: 'Version',
        explanation: 'The version of Targrid you are running.',
        trailing: Text(
          version,
          style: EmberType.body.copyWith(color: context.ember.ink),
        ),
      ),
      PreferenceToggle(
        key: const Key('check-for-updates-switch'),
        name: 'Check for updates',
        explanation:
            'Checks GitHub daily but never downloads or installs updates.',
        saved: checkForUpdates,
        onSave: setCheckForUpdates,
      ),
    ],
  );
}
