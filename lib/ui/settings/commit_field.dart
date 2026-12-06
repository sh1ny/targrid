import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Lets a parent ask every [CommitField] under a [SettingsFlushScope] to
/// commit its pending text.
///
/// A field commits on the done action and on losing focus. Unmounting a field
/// removes its focus listener, so a page that closes while a field still holds
/// typed text calls [flush] first.
class SettingsFlushController {
  final _fields = <_CommitFieldState>{};

  /// Submits all pending text to the Settings writer before waiting.
  ///
  /// A caller may unmount the fields as soon as this returns. The writer
  /// saves the claimed edits in order, even after the fields are gone.
  Future<void> flush() async {
    final running = [for (final field in _fields) ?field._inFlight];
    final pending = [for (final field in _fields) ?field._takePending()];
    await Future.wait([...running, for (final submit in pending) submit()]);
  }
}

/// Connects the [CommitField]s below it to a [SettingsFlushController].
class SettingsFlushScope extends InheritedWidget {
  /// Creates a scope that registers its descendants' fields with [controller].
  const SettingsFlushScope({
    super.key,
    required this.controller,
    required super.child,
  });

  /// The controller that flushes the fields below this scope.
  final SettingsFlushController controller;

  /// The controller of the nearest scope above [context], or `null` for none.
  static SettingsFlushController? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<SettingsFlushScope>()
      ?.controller;

  @override
  bool updateShouldNotify(SettingsFlushScope old) =>
      controller != old.controller;
}

/// A text field that commits on the keyboard's done action and when it loses
/// focus.
///
/// [onCommit] completes with an error message to show under the field, or
/// `null` when the text was saved. A refused or unsaved edit keeps the typed
/// text, so the field never shows a value as saved when it was not. The field
/// follows [value] after an accepted edit, unless there is a newer draft.
/// While a commit is pending, submit text that differs from that submission,
/// even if it equals the last saved value. Older results leave newer drafts
/// alone.
///
/// Inside a [SettingsFlushScope] the field also commits when the scope's
/// controller flushes.
class CommitField extends StatefulWidget {
  /// Creates a field labelled [label] that shows [value] and commits through
  /// [onCommit].
  const CommitField({
    super.key,
    required this.label,
    required this.value,
    required this.onCommit,
    this.helper,
    this.enabled = true,
  });

  /// The floating label of the field.
  final String label;

  /// Help text under the field while there is no error.
  final String? helper;

  /// The saved value the field shows and follows.
  final String value;

  /// Whether the field takes input and commits.
  final bool enabled;

  /// Saves the typed text and completes with an error message, or `null`.
  final Future<String?> Function(String text) onCommit;

  @override
  State<CommitField> createState() => _CommitFieldState();
}

class _CommitFieldState extends State<CommitField> {
  late final controller = TextEditingController(text: widget.value);
  final focus = FocusNode();
  SettingsFlushController? _scope;
  String? error;

  /// The text whose commit is in flight, or `null` when none is.
  String? _saving;

  int _submission = 0;
  bool _editing = false;

  /// The latest commit still running, or `null` when none is.
  Future<void>? _inFlight;

  @override
  void initState() {
    super.initState();
    focus.addListener(_onFocus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = SettingsFlushScope.maybeOf(context);
    if (scope == _scope) return;
    _scope?._fields.remove(this);
    _scope = scope?.._fields.add(this);
  }

  @override
  void didUpdateWidget(CommitField old) {
    super.didUpdateWidget(old);
    if (widget.value != old.value && _saving == null && !_editing) {
      controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _scope?._fields.remove(this);
    focus.removeListener(_onFocus);
    focus.dispose();
    controller.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (!focus.hasFocus) unawaited(commit());
  }

  /// Commits text that differs from the latest submitted or saved value.
  Future<void> commit() => _takePending()?.call() ?? Future.value();

  /// Claims the typed text and returns the function that commits it, or `null`
  /// when there is nothing to commit.
  ///
  /// The returned function works after the field is unmounted.
  Future<void> Function()? _takePending() {
    if (!mounted || !widget.enabled) return null;
    final text = controller.text;
    final pending = _saving;
    if (pending == null ? text.trim() == widget.value : text == pending) {
      if (pending == null) {
        _editing = false;
        if (error != null) setState(() => error = null);
      }
      return null;
    }
    _saving = text;
    final submission = ++_submission;
    final onCommit = widget.onCommit;
    return () {
      return _inFlight = () async {
        final String? result;
        try {
          result = await onCommit(text);
        } finally {
          if (submission == _submission) {
            _saving = null;
            _inFlight = null;
          }
        }
        if (!mounted || submission != _submission || controller.text != text) {
          return;
        }
        if (result == null) _editing = false;
        setState(() => error = result);
      }();
    };
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    focusNode: focus,
    enabled: widget.enabled,
    onChanged: (_) {
      _editing = true;
      if (error != null) setState(() => error = null);
    },
    onSubmitted: (_) => unawaited(commit()),
    decoration: InputDecoration(
      labelText: widget.label,
      helperText: widget.helper,
      errorText: error,
    ),
  );
}
