import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/quest_corrections.dart';
import '../domain/catalog.dart';
import '../domain/local_progress.dart';
import '../domain/local_progress_store.dart';
import '../domain/progress_facts.dart';
import '../domain/quest_state_aliases.dart';
import 'catalog_controller.dart';
import 'local_progress_access.dart';

/// Whether advice holds readable facts for the applied mode.
enum ProgressAuthorityStatus {
  /// The first read has not finished, or the store is still opening.
  loading,

  /// Facts for the mode's local progress are available.
  local,

  /// The mode is unknown or its progress cannot be read.
  unavailable,
}

/// The current mode's catalog publication, without copying its contents.
typedef ProgressCatalogBundle = ({
  CatalogStatus status,
  CatalogSnapshot? snapshot,
  QuestCatalogView? quests,
});

/// The result and order of a read, including one whose data was discarded.
typedef ProgressReadCompletion = ({
  int number,
  GameMode mode,
  bool manualSuccess,
});

/// One publication of the applied mode's catalog and local progress.
///
/// [ProgressReader] ties completion and validity to the applied mode and wipe.
/// Retained winners are not current for Manual unless `manualCurrent` is true.
typedef ProgressReadState = ({
  GameMode mode,
  int modeEpoch,
  String? activeCycleId,
  ProgressCatalogBundle catalog,
  LocalProgressSnapshot? raw,
  Map<ProgressTarget, ProgressEvent> joined,
  ProgressAuthorityStatus adviceStatus,
  ProgressFacts? facts,
  bool loaded,
  bool loadFailed,
  bool wipeUnavailable,
  bool manualLoading,
  bool manualHasProjection,
  bool manualCurrent,
  bool manualReadFailed,
  ProgressReadCompletion? completion,
});

typedef _Read = ({
  GameMode mode,
  int generation,
  int manualEpoch,
  int number,
  String? activeCycleId,
  bool advice,
  bool manual,
});

/// Reads the active wipe for `catalog.mode` through one ordered progress queue.
///
/// Results from another mode, wipe, or availability generation never become
/// current. Advice uses raw facts and does not react to Manual-only refreshes.
/// Quest consumers combine the matching catalog with joined winners. This
/// reader does not classify quests or calculate goal or loyalty summaries.
final class ProgressReader extends ChangeNotifier {
  /// Starts observing the applied catalog and queued local progress.
  ProgressReader({
    required this._access,
    required ProgressCatalogSource catalog,
  }) : _catalog = catalog,
       _mode = catalog.mode {
    _bundle = _catalogBundle();
    _captureAccess();
    _adviceStatus = _blocked
        ? ProgressAuthorityStatus.unavailable
        : ProgressAuthorityStatus.loading;
    _access.addListener(_onAccess);
    _catalog.addListener(_onCatalog);
    _request(advice: true);
    _publish(notify: false);
  }

  final LocalProgressAccess _access;
  final ProgressCatalogSource _catalog;
  GameMode _mode;
  int _modeEpoch = 0;
  int _generation = 0;
  late int _revision;
  late bool _loaded;
  String? _loadError;
  late bool _wipeUnavailable;
  String? _activeCycleId;
  late ProgressCatalogBundle _bundle;
  LocalProgressSnapshot? _raw;
  Map<ProgressTarget, ProgressEvent> _joined = const {};
  late ProgressAuthorityStatus _adviceStatus;
  ProgressFacts? _facts;

  bool _manualAttached = false;
  int _manualEpoch = 0;
  bool _manualLoading = false;
  bool _manualHasProjection = false;
  int? _manualGeneration;
  bool _manualReadFailed = false;
  bool _pendingAdvice = false;
  bool _pendingManual = false;
  bool _disposed = false;
  _Read? _flight;
  int _readsStarted = 0;
  ProgressReadCompletion? _completion;
  late ProgressReadState _state;

  /// The latest coherent publication.
  ProgressReadState get state => _state;

  /// The last read start number, or zero before the first read.
  int get readsStarted => _readsStarted;

  /// Whether a read has been admitted and has not completed yet.
  bool get reading => _flight != null;

  /// Whether the current mode can admit a read.
  bool get canRead => !_blocked && _loaded;

  /// Changes whether the Manual view takes part in reads.
  void setManualAttached(bool value) {
    if (_manualAttached == value) return;
    _manualAttached = value;
    _manualEpoch++;
    if (value) {
      _request(manual: true);
    } else {
      _pendingManual = false;
      _manualLoading = false;
      _manualHasProjection = false;
      _manualGeneration = null;
    }
    _publish(notify: false);
  }

  /// Requests a read for an attached Manual view without refreshing advice.
  void refreshManual() {
    if (!_manualAttached) return;
    _request(manual: true);
    _publish();
  }

  bool get _blocked =>
      _mode == GameMode.unknown || _loadError != null || _wipeUnavailable;

  void _captureAccess() {
    _revision = _access.progressRevision;
    _loaded = _access.loaded;
    _loadError = _access.loadError;
    _wipeUnavailable = _access.unavailableModes.contains(_mode);
    _activeCycleId = _access.wipes[_mode]?.cycleId;
  }

  ProgressCatalogBundle _catalogBundle() {
    final snapshot = _catalog.snapshot;
    final matching = _mode != GameMode.unknown && snapshot?.mode == _mode;
    return (
      status: _catalog.status,
      snapshot: matching ? snapshot : null,
      quests: matching ? _catalog.questView : null,
    );
  }

  void _join() {
    final raw = _raw?.winners ?? const <ProgressTarget, ProgressEvent>{};
    _joined = (_bundle.quests?.aliases ?? const QuestStateAliases.empty())
        .project(raw);
  }

  void _onCatalog() {
    final next = _catalog.mode;
    final previous = _bundle;
    final switched = next != _mode;
    if (switched) {
      _mode = next;
      _modeEpoch++;
      _generation++;
      _captureAccess();
      _raw = null;
      _facts = null;
      _adviceStatus = _blocked
          ? ProgressAuthorityStatus.unavailable
          : ProgressAuthorityStatus.loading;
      _manualHasProjection = false;
      _manualReadFailed = false;
      _manualLoading = false;
      _pendingAdvice = false;
      _pendingManual = false;
    }
    _bundle = _catalogBundle();
    final catalogChanged =
        !identical(previous.snapshot, _bundle.snapshot) ||
        !identical(previous.quests, _bundle.quests);
    if (switched || catalogChanged) {
      _join();
      _request(advice: switched, manual: _manualAttached);
    }
    if (switched || catalogChanged || previous.status != _bundle.status) {
      _publish();
    }
  }

  void _onAccess() {
    final wasBlocked = _blocked;
    final wasLoaded = _loaded;
    final lastError = _loadError;
    final lastRevision = _revision;
    final lastCycle = _activeCycleId;
    _captureAccess();
    if (wasLoaded == _loaded &&
        wasBlocked == _blocked &&
        lastError == _loadError &&
        lastRevision == _revision &&
        lastCycle == _activeCycleId) {
      return;
    }
    if (wasBlocked != _blocked || (wasLoaded && !_loaded)) {
      _generation++;
      _facts = null;
      _adviceStatus = _blocked
          ? ProgressAuthorityStatus.unavailable
          : ProgressAuthorityStatus.loading;
    }
    _request(advice: true, manual: _manualAttached);
    _publish();
  }

  void _request({bool advice = false, bool manual = false}) {
    if (!canRead) {
      _pendingAdvice = false;
      _pendingManual = false;
      _manualLoading = false;
      return;
    }
    _pendingAdvice |= advice;
    _pendingManual |= manual;
    _start();
  }

  void _start() {
    if (_flight != null || (!_pendingAdvice && !_pendingManual)) return;
    final read = (
      mode: _mode,
      generation: _generation,
      manualEpoch: _manualEpoch,
      number: ++_readsStarted,
      activeCycleId: _activeCycleId,
      advice: _pendingAdvice,
      manual: _pendingManual,
    );
    _flight = read;
    _manualLoading = read.manual;
    _pendingAdvice = false;
    _pendingManual = false;
    unawaited(_read(read));
  }

  Future<void> _read(_Read read) async {
    ProgressResult<LocalProgressSnapshot> result;
    // Await even a synchronously thrown adapter failure before publishing.
    try {
      result = await Future.sync(() => _access.readCurrent(read.mode));
    } catch (error) {
      debugPrint('Local progress read threw: $error');
      result = const ProgressFailure(ProgressInvalidInput('read threw'));
    }
    if (_disposed) return;
    _flight = null;
    final current = read.generation == _generation && canRead;
    final manual = current && read.manual && read.manualEpoch == _manualEpoch;
    var manualSuccess = false;
    if (current) {
      switch (result) {
        case ProgressSuccess<LocalProgressSnapshot>(:final value):
          final scope = value.scope;
          if (scope?.cycleId == _activeCycleId &&
              (scope == null || scope.mode == _mode)) {
            _raw = value;
            _join();
            if (read.advice) {
              _facts = ProgressFacts.fromWinners(read.mode, value.winners);
              _adviceStatus = ProgressAuthorityStatus.local;
            }
            if (manual) {
              _manualHasProjection = true;
              _manualGeneration = _generation;
              _manualReadFailed = false;
              manualSuccess = true;
            }
          }
        case ProgressFailure<LocalProgressSnapshot>()
            when read.activeCycleId == _activeCycleId:
          if (read.advice) {
            _facts = null;
            _adviceStatus = ProgressAuthorityStatus.unavailable;
          }
          if (manual) _manualReadFailed = true;
        case ProgressFailure<LocalProgressSnapshot>():
          break;
      }
    }
    _manualLoading = false;
    _completion = (
      number: read.number,
      mode: read.mode,
      manualSuccess: manualSuccess,
    );
    _start();
    _publish();
  }

  void _publish({bool notify = true}) {
    _state = (
      mode: _mode,
      modeEpoch: _modeEpoch,
      activeCycleId: _activeCycleId,
      catalog: _bundle,
      raw: _raw,
      joined: _joined,
      adviceStatus: _adviceStatus,
      facts: _facts,
      loaded: _loaded,
      loadFailed: _loadError != null,
      wipeUnavailable: _wipeUnavailable,
      manualLoading: _manualLoading || _pendingManual,
      manualHasProjection: _manualHasProjection,
      manualCurrent:
          _manualHasProjection &&
          _manualGeneration == _generation &&
          canRead &&
          !_manualReadFailed &&
          _raw?.scope?.cycleId == _activeCycleId,
      manualReadFailed: _manualReadFailed,
      completion: _completion,
    );
    if (notify) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _access.removeListener(_onAccess);
    _catalog.removeListener(_onCatalog);
    super.dispose();
  }
}
