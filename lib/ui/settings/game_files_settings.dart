import 'package:material_ui/material_ui.dart';

import '../../application/screenshot_cleanup_controller.dart';
import '../ember/ember_tokens.dart';
import 'commit_field.dart';
import 'preference_control.dart';
import 'raid_timer_input.dart';
import 'screenshot_cleanup_settings.dart';

/// The game folder, log following and raid screenshot cleanup preferences.
class GameFilesSettings extends StatelessWidget {
  const GameFilesSettings({
    super.key,
    required this.logs,
    required this.screenshots,
    required this.followLogs,
    required this.cleanUp,
    required this.setLogs,
    required this.setScreenshots,
    required this.setFollowLogs,
    required this.setCleanUp,
    this.cleanup,
  });

  final String logs;
  final String screenshots;
  final bool followLogs;
  final bool cleanUp;
  final Future<bool> Function(String) setLogs;
  final Future<bool> Function(String) setScreenshots;
  final Future<bool> Function(bool) setFollowLogs;
  final Future<bool> Function(bool) setCleanUp;
  final ScreenshotCleanupController? cleanup;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: EmberSpace.sm),
        child: CommitField(
          label: 'Game log folder',
          helper: "Leave empty to find the game's Logs folder automatically. Logs are watched even when Follow logs is off.",
          value: logs,
          onCommit: (text) async =>
              await setLogs(text.trim()) ? null : notSavedMessage,
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: EmberSpace.sm),
        child: CommitField(
          label: 'Screenshot folder',
          helper:
              r'Leave empty to use Documents\Escape from Tarkov\Screenshots.',
          value: screenshots,
          onCommit: (text) async =>
              await setScreenshots(text.trim()) ? null : notSavedMessage,
        ),
      ),
      ScreenshotCleanupSettings(
        saved: cleanUp,
        onSave: setCleanUp,
        cleanup: cleanup,
      ),
      PreferenceToggle(
        name: 'Follow logs',
        explanation: 'Use the map found in the game logs. Choosing a map yourself turns this off.',
        saved: followLogs,
        onSave: setFollowLogs,
      ),
    ],
  );
}
