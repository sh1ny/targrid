import 'package:material_ui/material_ui.dart';

import '../../application/screenshot_cleanup_controller.dart';
import '../../domain/number_text.dart';
import 'preference_control.dart';

/// The opt-in raid screenshot cleanup switch and its latest result.
class ScreenshotCleanupSettings extends StatelessWidget {
  const ScreenshotCleanupSettings({
    super.key,
    required this.saved,
    required this.onSave,
    this.cleanup,
  });

  final bool saved;
  final Future<bool> Function(bool) onSave;

  /// The owner of the last cleanup result, when wired by the app.
  final ScreenshotCleanupController? cleanup;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([?cleanup]),
    builder: (context, _) {
      final result = cleanup?.lastResult;
      return PreferenceToggle(
        name: "Delete a raid's screenshots after it ends",
        explanation: 'Moves game screenshots to the Recycle Bin for raids Targrid saw start.',
        saved: saved,
        onSave: onSave,
        note: result == null ? null : _resultLine(result),
      );
    },
  );
}

String _resultLine(ScreenshotCleanupResult result) {
  final lines = <String>[];
  if (result.folderUnreadable) {
    lines.add('The screenshot folder could not be read.');
  } else if (result.claimFailed) {
    lines.add('Cleanup could not be recorded. No screenshots were moved.');
  } else if (result.noScreenshots) {
    lines.add('The last raid had no screenshots to move.');
  } else {
    lines.add(
      'Moved ${formatCount(result.moved)} ${_screenshots(result.moved)} from the last raid to the Recycle Bin.',
    );
    if (result.notMoved > 0) {
      lines.add(
        '${formatCount(result.notMoved)} could not be moved and are still in the folder.',
      );
    }
    if (result.unconfirmed > 0) {
      lines.add(
        '${formatCount(result.unconfirmed)} could not be confirmed as moved.',
      );
    }
  }
  if (result.unavailable) {
    lines.add(
      'Cleanup is unavailable for this run. Restart Targrid to try again.',
    );
  }
  if (result.skippedRaids > 0) {
    lines.add(
      result.skippedRaids == 1
          ? 'A raid was skipped because too many cleanups were waiting.'
          : '${formatCount(result.skippedRaids)} raids were skipped because too many cleanups were waiting.',
    );
  }
  return lines.join(' ');
}

String _screenshots(int count) => count == 1 ? 'screenshot' : 'screenshots';
