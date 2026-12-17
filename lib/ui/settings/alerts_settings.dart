import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../application/alerts_controller.dart';
import '../../domain/alerts.dart';
import '../ember/ember_compact_controls.dart';
import '../ember/ember_tokens.dart';
import '../ember/theme_access.dart';
import 'preference_control.dart';
import 'settings_row.dart';

/// The rows of the Settings page's Alerts section: one voice, speed and volume
/// for every spoken alert, then a switch, a sound and a test button for each of
/// the eight alerts.
///
/// Keeps only view state: pending choices, slider drafts and row messages.
/// Without [alerts], the preference controls still save, but playback and
/// dialog actions are disabled.
class AlertsSettings extends StatefulWidget {
  const AlertsSettings({
    super.key,
    required this.preferences,
    required this.setOn,
    required this.setSound,
    required this.setVoice,
    required this.setSpeed,
    required this.setVolume,
    this.alerts,
  });

  final AlertSettings preferences;
  final Future<bool> Function(AlertKind, bool) setOn;
  final Future<String?> Function(AlertKind, AlertSound) setSound;
  final Future<bool> Function(String?) setVoice;
  final Future<bool> Function(int) setSpeed;
  final Future<bool> Function(int) setVolume;

  /// The controller behind the test, preview, voice and file buttons, or
  /// `null` while none is wired.
  final AlertsController? alerts;

  @override
  State<AlertsSettings> createState() => _AlertsSettingsState();
}

class _AlertsSettingsState extends State<AlertsSettings> {
  final _changingSound = <AlertKind>{};

  /// The refusal of the last file choice or sound change, by alert.
  final Map<AlertKind, String> _soundMessages = {};

  /// The speed or volume under the thumb while it moves, `null` when still.
  double? _speedDraft;
  double? _volumeDraft;

  @override
  void initState() {
    super.initState();
    unawaited(widget.alerts?.refreshVoices());
  }

  @override
  void didUpdateWidget(AlertsSettings old) {
    super.didUpdateWidget(old);
    if (old.alerts != widget.alerts) unawaited(widget.alerts?.refreshVoices());
  }

  Future<void> _changeSound(
    AlertKind kind,
    Future<String?> Function() change,
  ) async {
    if (_changingSound.contains(kind)) return;
    setState(() => _changingSound.add(kind));
    final message = await change();
    if (!mounted) return;
    setState(() {
      _changingSound.remove(kind);
      if (message == null) {
        _soundMessages.remove(kind);
      } else {
        _soundMessages[kind] = message;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([?widget.alerts]),
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ..._voiceRows(context),
          ..._speakingRows(context),
          if (widget.alerts?.lastFailure case final failure?)
            _line(
              context,
              failure,
              const Key('alerts-last-failure'),
              error: true,
            ),
          for (final kind in AlertKind.values) ..._alertRows(context, kind),
        ],
      ),
    );
  }

  Widget _line(
    BuildContext context,
    String text,
    Key key, {
    bool error = false,
  }) {
    final ember = context.ember;
    return Padding(
      key: key,
      padding: const EdgeInsets.only(bottom: EmberSpace.sm),
      child: Text(
        text,
        style: EmberType.label.copyWith(
          color: error ? ember.errInk : ember.inkTertiary,
        ),
      ),
    );
  }

  List<Widget> _voiceRows(BuildContext context) {
    final alerts = widget.alerts;
    final voices = alerts?.voices ?? const [];
    return [
      PreferenceControl<String?>(
        saved: widget.preferences.voice,
        onSave: widget.setVoice,
        builder: (voice, edit, error) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SettingsRow(
              name: 'Voice',
              explanation: 'One voice for every spoken alert.',
              trailing: SizedBox(
                width: 320,
                child: Wrap(
                  spacing: EmberSpace.sm,
                  runSpacing: EmberSpace.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 200,
                      child: EmberPillSelect<String?>(
                        tooltip: 'Choose a voice',
                        key: const Key('alert-voice'),
                        isExpanded: true,
                        value: voices.any((item) => item.id == voice)
                            ? voice
                            : null,
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Windows default'),
                          ),
                          for (final voice in voices)
                            DropdownMenuItem<String?>(
                              value: voice.id,
                              child: Text(voice.name),
                            ),
                        ],
                        onChanged: edit,
                      ),
                    ),
                    OutlinedButton(
                      key: const Key('alert-voice-preview'),
                      onPressed: alerts?.previewVoice,
                      child: const Text('Preview'),
                    ),
                    TextButton(
                      key: const Key('alert-more-voices'),
                      onPressed: alerts == null
                          ? null
                          : () => unawaited(alerts.openVoiceSettings()),
                      child: const Text('Get more voices'),
                    ),
                  ],
                ),
              ),
            ),
            if (error != null)
              _line(
                context,
                error,
                const Key('alert-save-failure-voice'),
                error: true,
              ),
          ],
        ),
      ),
      if (alerts != null && alerts.voicesUnavailable)
        _line(
          context,
          'Voice list unavailable. Spoken alerts use the Windows default voice.',
          const Key('alert-voice-unavailable'),
        ),
      if (alerts?.voiceNote case final note?)
        _line(context, note, const Key('alert-voice-note'), error: true),
    ];
  }

  List<Widget> _speakingRows(BuildContext context) => [
    _slider(
      context,
      row: 'speed',
      name: 'Speed',
      explanation: 'How fast the voice speaks, from slowest to fastest.',
      saved: widget.preferences.speed,
      draft: _speedDraft,
      min: AlertSettings.minSpeed,
      max: AlertSettings.maxSpeed,
      label: (value) => value > 0 ? '+$value' : '$value',
      onDrag: (value) => setState(() => _speedDraft = value),
      onSave: widget.setSpeed,
    ),
    _slider(
      context,
      row: 'volume',
      name: 'Volume',
      explanation: 'How loud alerts play, including sound files.',
      saved: widget.preferences.volume,
      draft: _volumeDraft,
      min: AlertSettings.minVolume,
      max: AlertSettings.maxVolume,
      label: (value) => '$value%',
      onDrag: (value) => setState(() => _volumeDraft = value),
      onSave: widget.setVolume,
    ),
  ];

  Widget _slider(
    BuildContext context, {
    required String row,
    required String name,
    required String explanation,
    required int saved,
    required double? draft,
    required int min,
    required int max,
    required String Function(int) label,
    required ValueChanged<double?> onDrag,
    required Future<bool> Function(int) onSave,
  }) => PreferenceControl<int>(
    key: ValueKey(row),
    saved: saved,
    onSave: onSave,
    builder: (pending, edit, error) {
      final value = draft ?? pending.toDouble();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SettingsRow(
            name: name,
            explanation: explanation,
            trailing: SizedBox(
              width: 320,
              child: Row(
                children: [
                  Expanded(
                    child: Slider(
                      key: Key('alert-$row'),
                      min: min.toDouble(),
                      max: max.toDouble(),
                      divisions: max - min,
                      value: value.clamp(min.toDouble(), max.toDouble()),
                      label: label(value.round()),
                      activeColor: context.ember.inkSecondary,
                      inactiveColor: context.ember.hairlineStrong,
                      semanticFormatterCallback: (value) =>
                          label(value.round()),
                      onChanged: onDrag,
                      onChangeEnd: (value) {
                        onDrag(null);
                        edit(value.round());
                      },
                    ),
                  ),
                  SizedBox(
                    width: 48,
                    child: Text(
                      label(value.round()),
                      textAlign: TextAlign.end,
                      style: EmberType.body.copyWith(color: context.ember.ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (error != null)
            _line(context, error, Key('alert-save-failure-$row'), error: true),
        ],
      );
    },
  );

  List<Widget> _alertRows(BuildContext context, AlertKind kind) {
    final ember = context.ember;
    final alerts = widget.alerts;
    final item = widget.preferences.itemFor(kind);
    final changingSound = _changingSound.contains(kind);
    final problem = alerts?.rowProblem(kind) ?? _soundMessages[kind];
    final note = switch (kind) {
      // One note for both reminders, under the second.
      AlertKind.airFilterOff => (
        alerts?.airFilterNote,
        const Key('alerts-air-filter-note'),
      ),
      AlertKind.questItems => (
        alerts?.questItemsNote,
        const Key('alerts-quest-items-note'),
      ),
      _ => (null, null),
    };
    final (soundLabel, onSpeech) = switch (item.sound) {
      SpeechSound() => ('Windows speech', false),
      FileSound(:final path) => (_fileName(path), true),
    };
    return [
      PreferenceControl<bool>(
        key: ValueKey(kind),
        saved: item.on,
        onSave: (on) => widget.setOn(kind, on),
        builder: (on, edit, error) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SettingsRow.toggle(
              key: Key('alert-row-${kind.id}'),
              name: kind.line,
              explanation: _explanation(kind),
              value: on,
              onChanged: edit,
            ),
            if (error != null)
              _line(
                context,
                error,
                Key('alert-save-failure-${kind.id}'),
                error: true,
              ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: EmberSpace.sm),
        child: Wrap(
          spacing: EmberSpace.sm,
          runSpacing: EmberSpace.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              soundLabel,
              key: Key('alert-sound-${kind.id}'),
              style: EmberType.label.copyWith(color: ember.inkSecondary),
            ),
            OutlinedButton(
              key: Key('alert-choose-${kind.id}'),
              onPressed: alerts == null || changingSound
                  ? null
                  : () => unawaited(
                      _changeSound(kind, () => alerts.pickSoundFile(kind)),
                    ),
              child: Text(onSpeech ? 'Change file' : 'Choose file'),
            ),
            if (onSpeech)
              TextButton(
                key: Key('alert-speech-${kind.id}'),
                onPressed: changingSound
                    ? null
                    : () => unawaited(
                        _changeSound(
                          kind,
                          () => widget.setSound(kind, const SpeechSound()),
                        ),
                      ),
                child: const Text('Use speech'),
              ),
            OutlinedButton(
              key: Key('alert-test-${kind.id}'),
              onPressed: alerts == null ? null : () => alerts.test(kind),
              child: const Text('Test'),
            ),
          ],
        ),
      ),
      if (problem != null)
        _line(context, problem, Key('alert-problem-${kind.id}'), error: true),
      if (note case (final text?, final key?)) _line(context, text, key),
    ];
  }

  String _explanation(AlertKind kind) => switch (kind) {
    AlertKind.matchFound => 'When you join the server of a found match.',
    AlertKind.raidStarting => 'When the raid countdown starts.',
    AlertKind.runThroughOver =>
      'When the run-through countdown of a PMC raid ends.',
    AlertKind.scavReady => 'When the scav cooldown ends outside a raid.',
    AlertKind.airFilterOn => 'A reminder to switch the air filter on.',
    AlertKind.airFilterOff => 'A reminder to switch the air filter off.',
    AlertKind.questItems => 'A reminder to bring quest items for the map.',
    AlertKind.failedTasks => 'A reminder to restart a failed task.',
  };
}

/// The file name of [path], for either kind of separator.
String _fileName(String path) {
  final cut = path.lastIndexOf(RegExp(r'[\\/]'));
  return cut < 0 ? path : path.substring(cut + 1);
}
