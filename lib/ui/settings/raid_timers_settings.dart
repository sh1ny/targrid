import 'package:material_ui/material_ui.dart';

import '../../domain/catalog.dart';
import '../../domain/raid_timers.dart';
import '../../domain/settings.dart';
import '../ember/ember_tokens.dart';
import '../ember/theme_access.dart';
import '../labels.dart';
import 'commit_field.dart';
import 'preference_control.dart';
import 'raid_timer_input.dart';

/// The shown timers, run-through length and active mode's Fence reputation.
class RaidTimersSettings extends StatelessWidget {
  const RaidTimersSettings({
    super.key,
    required this.timers,
    required this.mode,
    required this.editTimers,
    required this.setReputation,
  });

  final RaidTimerSettings timers;
  final GameMode mode;
  final Future<bool> Function(RaidTimerSettings Function(RaidTimerSettings))
  editTimers;
  final Future<bool> Function(GameMode, double) setReputation;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PreferenceToggle(
        name: 'Show raid timers',
        explanation: 'Timers in the top bar, worked out from the game logs.',
        saved: timers.enabled,
        onSave: (on) => editTimers((current) => current.copyWith(enabled: on)),
      ),
      PreferenceToggle(
        name: 'Time in raid',
        explanation: 'How long the raid has run.',
        saved: timers.showTimeInRaid,
        onSave: (on) =>
            editTimers((current) => current.copyWith(showTimeInRaid: on)),
      ),
      PreferenceToggle(
        name: 'Run-through',
        explanation: 'The run-through countdown.',
        saved: timers.showRunThrough,
        onSave: (on) =>
            editTimers((current) => current.copyWith(showRunThrough: on)),
      ),
      PreferenceToggle(
        name: 'Scav cooldown',
        explanation: 'The time until you can play a scav again.',
        saved: timers.showScavCooldown,
        onSave: (on) =>
            editTimers((current) => current.copyWith(showScavCooldown: on)),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: EmberSpace.sm),
        child: CommitField(
          labelAbove: true,
          label: 'Run-through length (m:ss)',
          helper: 'From 1:00 to 30:00.',
          value: formatTimerSeconds(timers.runThroughSeconds),
          onCommit: (text) async {
            final seconds = parseRunThrough(text);
            if (seconds == null) return runThroughMessage;
            final saved = await editTimers(
              (current) => current.copyWith(runThroughSeconds: seconds),
            );
            return saved ? null : notSavedMessage;
          },
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: EmberSpace.sm),
        child: CommitField(
          labelAbove: true,
          // A draft belongs to this mode, even if its save has not landed.
          key: ValueKey(mode),
          label: 'Fence reputation',
          helper: mode == GameMode.unknown
              ? null
              : 'For ${modeLabel(mode)}, with two decimals. Used for the scav cooldown.',
          value: timers.fenceReputationFor(mode).toStringAsFixed(2),
          enabled: mode != GameMode.unknown,
          onCommit: (text) async {
            final reputation = parseReputation(text);
            if (reputation == null) return reputationMessage;
            final saved = await setReputation(mode, reputation);
            return saved ? null : notSavedMessage;
          },
        ),
      ),
      if (mode == GameMode.unknown)
        Text(
          'Choose a game mode first.',
          style: EmberType.label.copyWith(color: context.ember.inkTertiary),
        ),
    ],
  );
}
