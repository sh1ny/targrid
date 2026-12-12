import 'package:flutter/foundation.dart';

import '../domain/catalog.dart';
import '../domain/progress_facts.dart';
import 'progress_reader.dart';
import 'raid_timers_controller.dart';

/// The applied mode's raw progress facts and status for advice and timers.
class ProgressAuthority extends ChangeNotifier
    implements RaidTimerProgressSource {
  /// Observes only the reader's advice publication.
  ProgressAuthority(this._reader) {
    _last = _advice;
    _reader.addListener(_changed);
  }

  final ProgressReader _reader;
  late (GameMode, ProgressAuthorityStatus, ProgressFacts?) _last;

  (GameMode, ProgressAuthorityStatus, ProgressFacts?) get _advice {
    final state = _reader.state;
    return (state.mode, state.adviceStatus, state.facts);
  }

  @override
  GameMode get mode => _reader.state.mode;

  /// Whether progress for [mode] is loading, local or unavailable.
  ProgressAuthorityStatus get status => _reader.state.adviceStatus;

  @override
  ProgressFacts? get facts => _reader.state.facts;

  void _changed() {
    final next = _advice;
    if (next == _last) return;
    _last = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _reader.removeListener(_changed);
    super.dispose();
  }
}
