import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/screenshot_cleanup_controller.dart';
import '../../data/game_folder_picker.dart';
import '../../data/game_folder_probe.dart';
import '../ember/ember_tokens.dart';
import '../ember/theme_access.dart';
import '../labels.dart';
import 'commit_field.dart';
import 'game_folder_checks.dart';
import 'preference_control.dart';
import 'raid_timer_input.dart';
import 'screenshot_cleanup_settings.dart';

/// The game folder, log following and raid screenshot cleanup preferences.
class GameFilesSettings extends StatelessWidget {
  const GameFilesSettings({
    super.key,
    required this.checks,
    required this.logs,
    required this.screenshots,
    required this.readLogs,
    required this.readScreenshots,
    required this.followLogs,
    required this.cleanUp,
    required this.setLogs,
    required this.setScreenshots,
    required this.setFollowLogs,
    required this.setCleanUp,
    this.cleanup,
  });

  final GameFolderChecks checks;
  final String logs;
  final String screenshots;
  final String Function() readLogs;
  final String Function() readScreenshots;
  final bool followLogs;
  final bool cleanUp;
  final Future<bool> Function(String) setLogs;
  final Future<bool> Function(String) setScreenshots;
  final Future<bool> Function(bool) setFollowLogs;
  final Future<bool> Function(bool) setCleanUp;
  final ScreenshotCleanupController? cleanup;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: checks,
    builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FolderRow(
          kind: GameFolderKind.logs,
          label: 'Game log folder',
          view: checks.view(GameFolderKind.logs),
          saved: logs,
          readSaved: readLogs,
          save: setLogs,
        ),
        _FolderRow(
          kind: GameFolderKind.screenshots,
          label: 'Screenshot folder',
          view: checks.view(GameFolderKind.screenshots),
          saved: screenshots,
          readSaved: readScreenshots,
          save: setScreenshots,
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
    ),
  );
}

class _FolderRow extends StatefulWidget {
  const _FolderRow({
    required this.kind,
    required this.label,
    required this.view,
    required this.saved,
    required this.readSaved,
    required this.save,
  });

  final GameFolderKind kind;
  final String label;
  final GameFolderView view;
  final String saved;
  final String Function() readSaved;
  final Future<bool> Function(String) save;

  @override
  State<_FolderRow> createState() => _FolderRowState();
}

class _FolderRowState extends State<_FolderRow> {
  final _submission = CommitFieldSubmission();
  var _typing = false;
  var _busy = false;
  String? _error;

  Future<void> _afterDraftSaved(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (await _submission.submit() && mounted) await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _change({bool automatic = false}) => _afterDraftSaved(() async {
    try {
      final before = widget.readSaved();
      final path = automatic ? '' : await pickGameFolder();
      if (!mounted || path == null || widget.readSaved() != before) return;
      if (!await widget.save(path)) _error = notSavedMessage;
    } on PlatformException {
      _error = 'Could not open the folder chooser. Type a path instead.';
    } on MissingPluginException {
      _error = 'Could not open the folder chooser. Type a path instead.';
    }
  });

  Future<void> _togglePathField() async {
    if (_typing) {
      await _afterDraftSaved(() async => _typing = false);
    } else {
      setState(() => _typing = true);
    }
  }

  String _foundAge(DateTime newest, String file) {
    final age = settingsAge(newest, DateTime.now());
    return 'Found · newest $file ${age == 'just now' ? age : '$age ago'}';
  }

  @override
  Widget build(BuildContext context) {
    final ember = context.ember;
    final (:path, :check) = widget.view;
    final logs = widget.kind == GameFolderKind.logs;
    final problem =
        check.status == GameFolderStatus.missing ||
        check.status == GameFolderStatus.unreadable;
    final status = switch (check) {
      (status: GameFolderStatus.checking, newest: _) => 'Checking…',
      (status: GameFolderStatus.missing, newest: _) => 'Folder not found',
      (status: GameFolderStatus.unreadable, newest: _) =>
        'Could not read folder',
      (status: GameFolderStatus.found, newest: null) =>
        logs ? 'Found · no logs yet' : 'Found · no screenshots yet',
      (status: GameFolderStatus.found, newest: final newest?) => _foundAge(
        newest,
        logs ? 'log' : 'screenshot',
      ),
    };
    return DecoratedBox(
      key: ValueKey('game-folder-${widget.kind.name}'),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: ember.hairline)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: EmberSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: EmberSpace.xs,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: EmberSpace.lg,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: EmberSpace.xs,
                    children: [
                      Text(
                        widget.label,
                        style: EmberType.control.copyWith(color: ember.ink),
                      ),
                      if (path != null && path.isNotEmpty)
                        Tooltip(
                          message: path,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: ember.panel,
                              border: Border.all(color: ember.hairline),
                              borderRadius: BorderRadius.circular(
                                EmberRadius.s,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              child: Text(
                                path,
                                style: EmberType.label.copyWith(
                                  color: ember.inkSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      Text(
                        status,
                        style: EmberType.label.copyWith(
                          color: problem ? ember.warnInk : ember.inkTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: _busy ? null : _change,
                  child: const Text('Change'),
                ),
              ],
            ),
            Wrap(
              spacing: EmberSpace.sm,
              children: [
                TextButton(
                  key: ValueKey('type-folder-${widget.kind.name}'),
                  onPressed: _busy ? null : _togglePathField,
                  child: Text(_typing ? 'Hide path field' : 'Type a path'),
                ),
                if (widget.saved.isNotEmpty)
                  TextButton(
                    onPressed: _busy ? null : () => _change(automatic: true),
                    child: const Text('Use automatic'),
                  ),
              ],
            ),
            if (_typing)
              CommitField(
                label: widget.label,
                submission: _submission,
                value: widget.saved,
                onCommit: (text) async =>
                    await widget.save(text.trim()) ? null : notSavedMessage,
              ),
            if (_error case final error?)
              Text(error, style: EmberType.label.copyWith(color: ember.errInk)),
          ],
        ),
      ),
    );
  }
}
