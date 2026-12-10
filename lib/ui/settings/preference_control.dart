import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'raid_timer_input.dart';
import 'settings_row.dart';

/// Shows a preference's latest pending edit without publishing it to the app.
class PreferenceControl<T> extends StatefulWidget {
  const PreferenceControl({
    super.key,
    required this.saved,
    required Future<bool> Function(T) onSave,
    required this.builder,
  }) : _onSave = onSave,
       _saveMessage = null;

  /// Shows the specific refusal returned by the preference's owner.
  const PreferenceControl.withMessage({
    super.key,
    required this.saved,
    required Future<String?> Function(T) onSave,
    required this.builder,
  }) : _onSave = null,
       _saveMessage = onSave;

  /// The value published by the owner after a successful save.
  final T saved;

  final Future<bool> Function(T)? _onSave;
  final Future<String?> Function(T)? _saveMessage;

  Future<String?> _save(T value) async {
    if (_saveMessage case final save?) return save(value);
    return await _onSave!(value) ? null : notSavedMessage;
  }

  /// Builds the row with the displayed value, submit callback and save error.
  final Widget Function(T, ValueChanged<T>, String?) builder;

  @override
  State<PreferenceControl<T>> createState() => _PreferenceControlState<T>();
}

class _PreferenceControlState<T> extends State<PreferenceControl<T>> {
  (T,)? _pending;
  int _revision = 0;
  String? _error;

  void _edit(T value) {
    final revision = ++_revision;
    setState(() => _pending = (value,));
    unawaited(_finish(revision, widget._save(value)));
  }

  Future<void> _finish(int revision, Future<String?> saving) async {
    final message = await saving;
    if (!mounted || revision != _revision) return;
    setState(() {
      _pending = null;
      _error = message;
    });
  }

  @override
  Widget build(BuildContext context) => widget.builder(
    switch (_pending) {
      (final value,) => value,
      null => widget.saved,
    },
    _edit,
    _error,
  );
}

/// A switch that displays its pending choice and saves each tap.
class PreferenceToggle extends StatelessWidget {
  const PreferenceToggle({
    super.key,
    required this.name,
    required this.explanation,
    required this.saved,
    required this.onSave,
    this.note,
  });

  final String name;
  final String explanation;
  final bool saved;
  final Future<bool> Function(bool) onSave;
  final String? note;

  @override
  Widget build(BuildContext context) => PreferenceControl<bool>(
    saved: saved,
    onSave: onSave,
    builder: (value, edit, error) => SettingsRow.toggle(
      name: name,
      explanation: explanation,
      value: value,
      onChanged: edit,
      message: switch ((error, note)) {
        (final failure?, final detail?) => '$failure\n$detail',
        _ => error ?? note,
      },
    ),
  );
}
