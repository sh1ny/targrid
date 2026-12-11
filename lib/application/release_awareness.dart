import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/release_awareness_store.dart';
import '../domain/semver.dart';

/// Coordinates the optional daily check independently of the visible frame.
final class ReleaseAwareness extends ChangeNotifier {
  /// Reads committed consent from [optedIn] when [consentChanges] notifies.
  ReleaseAwareness({
    required this._store,
    required this._consentChanges,
    required this._optedIn,
    required String appVersion,
    required this._clock,
    required this._latestTag,
  }) : _installed = _stampedVersion(appVersion);

  static const _day = Duration(days: 1);
  final ReleaseAwarenessStore _store;
  final Listenable _consentChanges;
  final bool Function() _optedIn;
  final SemVer? _installed;
  final DateTime Function() _clock;
  final Future<String?> Function(Future<void>) _latestTag;
  bool _enabled = false;
  bool _ready = false;
  bool _closed = false;
  int _consentEpoch = 0;
  String? _available;
  Timer? _timer;
  Future<void>? _opening;
  Future<void>? _checking;
  Future<void>? _closing;
  Completer<void>? _cancel;

  static SemVer? _stampedVersion(String text) {
    final version = SemVer.tryParse(text);
    if (version == null ||
        version.build.length != 1 ||
        int.tryParse(version.build.single) == null) {
      return null;
    }
    return version;
  }

  /// The verified newer stable tag, visible only with consent.
  String? get availableTag => _enabled ? _available : null;

  /// Starts after Settings loads, without delaying startup for I/O.
  void start() {
    if (_closed || _opening != null || _installed == null) return;
    _enabled = _optedIn();
    _consentChanges.addListener(_consentChanged);
    _opening = _open();
  }

  Future<void> _open() async {
    try {
      final saved = await _store.read();
      if (!_closed) _publishTag(saved.verifiedTag);
    } catch (error) {
      debugPrint('Release profile was not readable.');
    }
    if (_closed) return;
    _ready = true;
    _schedule();
  }

  void _consentChanged() {
    final enabled = _optedIn();
    if (enabled == _enabled) return;
    final before = availableTag;
    _enabled = enabled;
    ++_consentEpoch;
    _timer?.cancel();
    _cancelRequest();
    if (availableTag != before) notifyListeners();
    _schedule();
  }

  void _cancelRequest() {
    final cancel = _cancel;
    if (cancel != null && !cancel.isCompleted) cancel.complete();
  }

  void _publishTag(String? tag) {
    final before = availableTag;
    final version = tag == null ? null : SemVer.tryParseStableTag(tag);
    _available = version != null && version.compareTo(_installed!) > 0
        ? tag
        : null;
    if (availableTag != before) notifyListeners();
  }

  void _schedule([DateTime? nextAt]) {
    if (!_ready || _closed || !_enabled || _checking != null) return;
    final wait = nextAt?.difference(_clock());
    _timer?.cancel();
    if (wait != null && wait > Duration.zero) {
      _timer = Timer(wait, _schedule);
      return;
    }
    final epoch = _consentEpoch;
    _checking = _check(epoch).then((next) {
      _checking = null;
      if (_consentEpoch != epoch) {
        _schedule();
      } else if (next != null) {
        _schedule(next);
      }
    });
  }

  bool _isCurrent(int epoch) => !_closed && _enabled && _consentEpoch == epoch;

  Future<DateTime?> _check(int epoch) async {
    final now = _clock().toUtc();
    var next = now.add(_day);
    try {
      final reservation = await _store.reserve(now);
      if (!_isCurrent(epoch) || !reservation.claimed) return reservation.nextAt;
      next = reservation.nextAt!;
      final cancel = _cancel = Completer<void>();
      final tag = await Future.any<String?>([
        _latestTag(cancel.future),
        cancel.future.then((_) => null),
      ]);
      if (!_isCurrent(epoch) ||
          tag == null ||
          SemVer.tryParseStableTag(tag) == null)
        return next;
      final committed = await _store.saveVerifiedTag(now, tag);
      if (committed && _isCurrent(epoch)) _publishTag(tag);
    } catch (_) {
      debugPrint('Release check did not complete.');
    } finally {
      _cancel = null;
    }
    return next;
  }

  /// Cancels pending checks and drains started database work before disposal.
  Future<void> close() => _closing ??= _close();

  Future<void> _close() async {
    _closed = true;
    if (_opening != null) _consentChanges.removeListener(_consentChanged);
    _timer?.cancel();
    _cancelRequest();
    await _opening;
    await _checking;
    dispose();
  }
}
