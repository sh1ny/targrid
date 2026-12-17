import 'dart:async';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../maps/map_artwork_assets.dart';
import '../maps/prepared_map.dart';
import '../maps/runtime_artwork_failure.dart';
import '../maps/runtime_artwork_install.dart';
import '../maps/runtime_artwork_plan.dart';
import '../maps/runtime_artwork_store.dart';

/// Binds verified artwork to the map view.
///
/// The callback runs synchronously when the record or scene becomes current,
/// before Map notifies listeners. The future settles after the handoff.
typedef ArtworkMapBinding = Future<bool> Function(
  PreparedMap map,
  VoidCallback onBound,
);

/// The bound source, saved verification and independent install progress.
typedef RuntimeMapArtworkStatus = ({
  RuntimeArtworkAvailability availability,
  bool checkingSaved,
  bool rejectedLocal,
  bool keptPrevious,
  RuntimeArtworkProgress? progress,
});

class _MapArtworkState {
  RuntimeArtworkGeneration? bound;
  RuntimeArtworkAvailability availability =
      RuntimeArtworkAvailability.unavailable;
  RuntimeArtworkProgress? progress;
  bool resolved = false;
  bool rejectedLocal = false;
  bool keptPrevious = false;
}

/// Owns per-map artwork status, resolved generations and their keyed reads.
///
/// A pending offer can supply bytes but cannot replace the bound status until
/// Map accepts it. The prior owner lease stays alive through the handoff.
class RuntimeMapArtworkController extends ChangeNotifier {
  RuntimeMapArtworkController({
    required this._store,
    required this._installer,
    Future<RuntimeArtworkPlan> Function()? loadPlan,
  }) : _loadPlan = loadPlan ?? _loadReleasePlan;

  final RuntimeArtworkStore _store;
  final RuntimeArtworkInstaller _installer;
  final Future<RuntimeArtworkPlan> Function() _loadPlan;
  final _generations = <(String, String), RuntimeArtworkGeneration>{};
  final _maps = <String, _MapArtworkState>{};
  ArtworkMapBinding? _bind;
  Future<RuntimeArtworkPlan>? _plan;
  Future<void>? _opening;
  Future<void>? _running;
  String? _message;
  RuntimeArtworkFailure? _lastInstallFailure;

  /// The latest install failure selected from the records sent to diagnostics.
  RuntimeArtworkFailure? get lastInstallFailure => _lastInstallFailure;
  bool _checkingSaved = false;
  bool _installStopped = false;
  bool _offeredPrompt = false;
  bool _closed = false;

  /// Whether an explicit install action is currently running.
  bool get installing => _running != null;

  /// Whether an explicit install failed and its action should offer retry.
  bool get canRetry =>
      _installStopped ||
      _maps.values.any(
        (state) => state.progress?.stage == RuntimeArtworkStage.failed,
      );

  /// An install-wide refusal or profile preference write failure.
  String? get message => _message;

  /// The single status used by both Map and Maps in Settings.
  RuntimeMapArtworkStatus statusFor(String mapId) {
    final state = _maps[mapId];
    return (
      availability:
          state?.availability ?? RuntimeArtworkAvailability.unavailable,
      checkingSaved: _checkingSaved && state?.resolved != true,
      rejectedLocal: state?.rejectedLocal ?? false,
      keptPrevious: state?.keptPrevious ?? false,
      progress: state?.progress,
    );
  }

  /// Whether this exact record can draw from a bound source.
  bool canDraw(PreparedMapPack pack, PreparedMap? map) =>
      canDrawBundledMap(pack, map) ||
      (map != null && identical(_maps[map.id]?.bound?.map, map));

  /// Resolves published local maps without requesting any artwork.
  Future<void> open(ArtworkMapBinding bind) {
    if (_closed) return Future.value();
    _bind ??= bind;
    return _opening ??= _open();
  }

  Future<void> _open() async {
    if (_closed) return;
    _checkingSaved = true;
    _notify();
    try {
      if (!await _store.hasLocalArtwork()) return;
      final plan = await _releasePlan();
      for (final id in plan.maps.keys) {
        if (_closed) return;
        await _resolve(plan, id);
      }
    } on Exception {
      _message = 'Saved map artwork could not be opened.';
    } finally {
      _checkingSaved = false;
      _notify();
    }
  }

  Future<RuntimeArtworkPlan> _releasePlan() => _plan ??= _loadPlan();

  /// Returns true once when this profile has no saved prompt response.
  Future<bool> shouldOfferDownload() async {
    if (_offeredPrompt || _closed) return false;
    _offeredPrompt = true;
    try {
      return !await _store.promptSeen() && !_closed;
    } on Exception {
      _message = 'Could not read the map download choice.';
      _notify();
      return false;
    }
  }

  /// Saves the prompt response; postponement never starts network work.
  Future<bool> rememberPrompt() async {
    if (_closed) return false;
    try {
      await _store.rememberPrompt();
      return !_closed;
    } on Exception {
      _message = 'Could not save your map download choice.';
      _notify();
      return false;
    }
  }

  /// Starts or joins the current explicit artwork install.
  Future<void> install() {
    if (_closed) return Future.value();
    if (_running case final work?) return work;
    final pending = _install().whenComplete(() {
      _running = null;
      _notify();
    });
    _running = pending;
    _notify();
    return pending;
  }

  Future<void> _install() async {
    _message = null;
    _installStopped = false;
    for (final state in _maps.values) {
      state.progress = null;
    }
    var loadingPlan = false;
    try {
      await _opening;
      if (_closed) return;
      loadingPlan = true;
      final plan = await _releasePlan();
      loadingPlan = false;
      if (_closed) return;
      final run = await _installer.install(
        plan,
        onProgress: (progress) {
          final state = _state(progress.mapId);
          if (progress.stage == RuntimeArtworkStage.ready &&
              state.progress?.stage == RuntimeArtworkStage.failed) {
            return;
          }
          state.progress = progress;
          _notify();
        },
        onReady: (id) => _resolve(plan, id, expectCurrent: true),
      );
      if (run.failure case final failure?) {
        _recordInstallFailure(failure);
      }
      _installStopped = run.status == RuntimeArtworkRun.stopped;
      _message = switch (run.status) {
        RuntimeArtworkRun.complete => null,
        RuntimeArtworkRun.busy => 'Another Targrid window is downloading maps. When it finishes, use Download maps again or restart Targrid to use them.',
        RuntimeArtworkRun.stopped =>
          run.message ?? 'Artwork installation stopped.',
      };
      for (final state in _maps.values) {
        final stage = state.progress?.stage;
        if (stage != RuntimeArtworkStage.ready &&
            stage != RuntimeArtworkStage.failed) {
          state.progress = null;
        }
      }
    } on Exception catch (error) {
      if (loadingPlan) {
        final failure = RuntimeArtworkFailure.fromError(
          RuntimeArtworkStep.planLoading,
          error,
        );
        _recordInstallFailure(failure);
      }
      _installStopped = true;
      _message = 'Map artwork could not be installed.';
    }
  }

  void _recordInstallFailure(RuntimeArtworkFailure failure) {
    _lastInstallFailure = failure;
    debugPrint('Map artwork install failure: $failure');
  }

  Future<RuntimeArtworkStep?> _resolve(
    RuntimeArtworkPlan plan,
    String id, {
    bool expectCurrent = false,
  }) async {
    if (_closed) return null;
    final choice = await _store.resolve(plan.maps[id]!);
    final generation = choice.generation;
    if (_closed) {
      await generation?.close();
      return null;
    }
    final status = _state(id);
    final previous = status.bound;
    status.rejectedLocal = choice.rejectedLocal;
    status.keptPrevious =
        previous != null && choice.rejectedLocal && generation == null;
    if (generation == null) {
      status.resolved = true;
      if (expectCurrent) _failedHandoff(status, id);
      _notify();
      return expectCurrent ? RuntimeArtworkStep.verifying : null;
    }

    final key = (id, generation.identity);
    final offer = _generations.putIfAbsent(key, () => generation);
    if (!identical(offer, generation)) await generation.close();
    if (_closed) return null;
    var accepted = false;
    try {
      await _bind?.call(offer.map, () {
        if (_closed) return;
        accepted = true;
        status.bound = offer;
        status.availability = choice.availability;
        status.resolved = true;
      });
    } finally {
      if (accepted && previous != null && !identical(previous, offer)) {
        await _retire(previous);
      } else if (!accepted && !identical(previous, offer)) {
        await _retire(offer);
      }
    }
    if (_closed) return null;
    final failed =
        !accepted ||
        (expectCurrent &&
            choice.availability != RuntimeArtworkAvailability.current);
    if (failed) {
      _failedHandoff(
        status,
        id,
        savedVerification: accepted && choice.rejectedLocal,
      );
    }
    _notify();
    if (!expectCurrent || !failed) return null;
    return accepted ? RuntimeArtworkStep.verifying : RuntimeArtworkStep.handoff;
  }

  _MapArtworkState _state(String id) =>
      _maps.putIfAbsent(id, _MapArtworkState.new);

  void _failedHandoff(
    _MapArtworkState state,
    String id, {
    bool savedVerification = false,
  }) {
    state.progress = (
      mapId: id,
      stage: RuntimeArtworkStage.failed,
      message: savedVerification
          ? null
          : 'Could not open downloaded map artwork.',
    );
  }

  /// Reads local artwork only through its verified generation key and lease.
  ///
  /// An invalid or retired local key never falls back to [bundle]. Non-local
  /// paths use the configured bundle reader.
  Future<ByteData> readAsset(String path, MapArtworkAssetReader bundle) async {
    final key = localArtworkKey(path);
    if (key == null) return bundle(path);
    final owner = _generations[(key.mapId, key.identity)];
    if (_closed || owner == null) {
      throw const FormatException('Local artwork lease is no longer available');
    }
    return ByteData.sublistView(await owner.readAsset(key.relative));
  }

  Future<void> _retire(RuntimeArtworkGeneration generation) async {
    _generations.remove((generation.map.id, generation.identity));
    await generation.close();
  }

  void _notify() {
    if (!_closed) notifyListeners();
  }

  /// Drains the install before releasing its HTTP and profile dependencies.
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _installer.cancel();
    try {
      await _opening;
      await _running;
    } finally {
      await Future.wait([
        for (final source in _generations.values) source.close(),
      ]);
      _generations.clear();
      _maps.clear();
      dispose();
    }
  }
}

// AssetBundle stays on the UI isolate; only checked control documents are
// transferred, and the large JSON decode and plan construction run off it.
Future<RuntimeArtworkPlan> _loadReleasePlan() async {
  final requests = ReceivePort();
  final receive = requests.sendPort;
  final subscription = requests.listen((request) async {
    if (request case (final String path, final SendPort reply)) {
      try {
        final bytes = await rootBundle.load(path);
        reply.send(
          TransferableTypedData.fromList([Uint8List.sublistView(bytes)]),
        );
      } catch (_) {
        reply.send(null);
      }
    }
  });
  try {
    return await _buildPlanOffUi(receive);
  } finally {
    await subscription.cancel();
    requests.close();
  }
}

Future<RuntimeArtworkPlan> _buildPlanOffUi(SendPort parent) => Isolate.run(
  () => RuntimeArtworkPlan.load((path) async {
    final reply = ReceivePort();
    parent.send((path, reply.sendPort));
    final response = await reply.first;
    if (response is TransferableTypedData) {
      return response.materialize().asUint8List();
    }
    throw FormatException('Unavailable artwork control asset $path');
  }),
);
