import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'runtime_artwork_download.dart';
import 'runtime_artwork_failure.dart';
import 'runtime_artwork_plan.dart';
import 'runtime_artwork_prepare.dart';
import 'runtime_artwork_store.dart';

/// The current stage of one map's explicit installation.
enum RuntimeArtworkStage { queued, downloading, preparing, ready, failed }

/// A playback-independent progress update for one supported map.
typedef RuntimeArtworkProgress = ({
  String mapId,
  RuntimeArtworkStage stage,
  String? message,
});

/// Whether a requested install settled, found a competing writer, or stopped.
enum RuntimeArtworkRun { complete, busy, stopped }

/// The settled status, existing stop message and safe failure details.
final class RuntimeArtworkInstallResult {
  RuntimeArtworkInstallResult._(
    this.status,
    this.message,
    List<RuntimeArtworkFailure> failures,
    this.primaryFailure,
  ) : failures = List.unmodifiable(failures);

  /// Whether this run completed, was busy, or stopped.
  final RuntimeArtworkRun status;

  /// The existing player-facing stop message, if any.
  final String? message;

  /// Failures in this run, including separately reported cleanup errors.
  final List<RuntimeArtworkFailure> failures;

  /// The failure that stopped the run or the latest map failure.
  final RuntimeArtworkFailure? primaryFailure;

  @override
  String toString() => '${status.name}: $failures';
}

/// Installs release-pinned artwork independently of the app shell.
class RuntimeArtworkInstaller {
  RuntimeArtworkInstaller(
    this._store,
    this._client, {
    this.runDeadline = const Duration(minutes: 20),
    this._downloadRunLimit = runtimeArtworkRunLimit,
  });

  final RuntimeArtworkStore _store;
  final http.Client _client;
  final int _downloadRunLimit;

  /// A run-wide hang guard, independent of the individual request timeout.
  final Duration runDeadline;

  Future<RuntimeArtworkInstallResult>? _active;
  RuntimeArtworkDownloader? _download;
  RuntimeArtworkPreparation? _worker;
  RuntimeArtworkWriter? _writer;
  String? _stopMessage;

  /// Installs missing current maps and leaves earlier verified files untouched.
  ///
  /// [onReady] observes a finished, already visible commit or a verified current
  /// map installed by another run. It returns a step if the consumer cannot
  /// open the map. A repeated action shares the in-flight run.
  /// Failure attribution is captured at the operation, separately from cleanup,
  /// without changing stop/continue classification or the player-facing text.
  Future<RuntimeArtworkInstallResult> install(
    RuntimeArtworkPlan plan, {
    void Function(RuntimeArtworkProgress)? onProgress,
    FutureOr<RuntimeArtworkStep?> Function(String mapId)? onReady,
  }) {
    if (_active case final current?) return current;
    _stopMessage = null;
    return _active = _run(plan, onProgress, onReady).whenComplete(() {
      _active = null;
    });
  }

  /// Stops transfers and preparation, letting an already-started commit finish.
  void cancel() => _stop('Artwork installation stopped.');

  void _stop(String reason) {
    _stopMessage ??= reason;
    _download?.cancel();
    _worker?.cancel();
    _writer?.stopRenameRetries();
  }

  void _checkActive() {
    if (_stopMessage case final message?) {
      throw RuntimeArtworkDownloadStopped(message);
    }
  }

  Future<RuntimeArtworkInstallResult> _run(
    RuntimeArtworkPlan plan,
    void Function(RuntimeArtworkProgress)? progress,
    FutureOr<RuntimeArtworkStep?> Function(String)? ready,
  ) async {
    RuntimeArtworkWriter? writer;
    final failures = <RuntimeArtworkFailure>[];
    RuntimeArtworkFailure? primary;
    var step = RuntimeArtworkStep.lease;
    String? mapId;
    String? message;
    var status = RuntimeArtworkRun.complete;
    var cleanupMaskedWork = false;
    var interruptedStorage = false;
    RuntimeArtworkFailure? deadlineFailure;
    final deadline = Timer(runDeadline, () {
      if (_stopMessage == null) {
        deadlineFailure = RuntimeArtworkFailure(step, mapId: mapId);
      }
      _stop('Artwork installation timed out.');
    });

    void addFailure(RuntimeArtworkFailure failure, {bool secondary = false}) {
      failures.add(failure);
      if (!secondary || primary == null) primary = failure;
    }

    Exception cause(Exception error) =>
        error is RuntimeArtworkOperationException ? error.cause : error;
    void record(Exception error, {bool secondary = false}) {
      if (error is RuntimeArtworkOperationException) {
        final earlier = error.earlierFailure;
        if (earlier != null) addFailure(earlier, secondary: secondary);
        addFailure(error.failure, secondary: secondary || earlier != null);
      } else {
        addFailure(
          RuntimeArtworkFailure.fromError(step, error, mapId: mapId),
          secondary: secondary,
        );
      }
    }

    void stage(
      RuntimeArtworkMap map,
      RuntimeArtworkStage value, [
      String? text,
    ]) => progress?.call((mapId: map.id, stage: value, message: text));

    Future<void> reportReady(RuntimeArtworkMap map) async {
      step = RuntimeArtworkStep.handoff;
      final failedStep = await ready?.call(map.id);
      if (failedStep != null) {
        addFailure(RuntimeArtworkFailure(failedStep, mapId: map.id));
      }
      stage(map, RuntimeArtworkStage.ready);
    }

    Future<void> run() async {
      writer = _writer = await _store.tryLockWriter();
      final activeWriter = writer;
      if (activeWriter == null) {
        status = RuntimeArtworkRun.busy;
        return;
      }
      _checkActive();
      final pending = <RuntimeArtworkMap>[];
      for (final map in plan.maps.values) {
        mapId = map.id;
        step = RuntimeArtworkStep.verifying;
        final existing = await _store.resolve(map);
        step = RuntimeArtworkStep.lease;
        await existing.generation?.close();
        _checkActive();
        if (existing.availability == RuntimeArtworkAvailability.current) {
          await reportReady(map);
        } else {
          stage(map, RuntimeArtworkStage.queued);
          pending.add(map);
        }
      }
      if (pending.isEmpty) return;
      mapId = null;
      step = RuntimeArtworkStep.storagePreparation;
      await activeWriter.prepare(plan);
      final downloader = _download = RuntimeArtworkDownloader(
        _client,
        runLimit: _downloadRunLimit,
      );
      for (final map in pending) {
        mapId = map.id;
        step = RuntimeArtworkStep.downloading;
        _checkActive();
        try {
          step = RuntimeArtworkStep.lease;
          activeWriter.checkRetention(map.id);
          step = RuntimeArtworkStep.downloading;
          await downloader.acquire(
            map.sources.values.map(
              (source) => plan.sourcesByHash[source.sha256]!,
            ),
            cached: (source) => _at(
              RuntimeArtworkStep.cacheRead,
              map.id,
              () => activeWriter.contains(source),
            ),
            save: (source, bytes) => _at(
              RuntimeArtworkStep.cacheWrite,
              map.id,
              () => activeWriter.save(source, bytes),
            ),
            onDownloading: () => stage(map, RuntimeArtworkStage.downloading),
            onInterruptedFailure: (error) {
              if (cause(error) is FileSystemException) {
                record(error);
                interruptedStorage = true;
              }
            },
          );
          _checkActive();
          step = RuntimeArtworkStep.preparing;
          stage(map, RuntimeArtworkStage.preparing);
          final temporary = await activeWriter.stage();
          Exception? workError;
          try {
            _checkActive();
            final worker = _worker = RuntimeArtworkPreparation(
              map: map,
              metadata: plan.metadata,
              cache: _store.cacheDirectory,
              stage: temporary,
              vectorFormat: plan.vectorFormat,
              onInterruptedFailure: (error) {
                if (cause(error) is FileSystemException) {
                  record(error);
                  interruptedStorage = true;
                }
              },
            );
            final verified = await worker.result;
            _worker = null;
            _checkActive();
            step = RuntimeArtworkStep.publishing;
            await activeWriter.publish(
              temporary,
              map,
              verified,
              release: plan.version,
            );
          } on RuntimeArtworkPreparationStopped {
            _checkActive();
            rethrow;
          } on Exception catch (error) {
            workError = error;
            rethrow;
          } finally {
            _worker = null;
            try {
              if (await temporary.exists()) {
                await temporary.delete(recursive: true);
              }
            } on FileSystemException catch (error) {
              if (workError != null &&
                  cause(workError) is! RuntimeArtworkDownloadStopped) {
                record(workError);
                cleanupMaskedWork = true;
              }
              cleanupMaskedWork |= interruptedStorage;
              if (deadlineFailure case final timedOut?) {
                addFailure(timedOut, secondary: cleanupMaskedWork);
                deadlineFailure = null;
                cleanupMaskedWork = true;
              }
              throw RuntimeArtworkOperationException(
                RuntimeArtworkStep.cleanup,
                error,
                mapId: map.id,
              );
            }
          }
        } on Exception catch (error) {
          final original = cause(error);
          if (original is RuntimeArtworkDownloadStopped ||
              original is FileSystemException) {
            rethrow;
          }
          _checkActive();
          record(error);
          stage(map, RuntimeArtworkStage.failed, original.toString());
          continue;
        }
        await reportReady(map);
      }
      _checkActive();
    }

    try {
      await run();
    } on Exception catch (error) {
      status = RuntimeArtworkRun.stopped;
      final original = cause(error);
      if (original is RuntimeArtworkDownloadStopped) {
        if (deadlineFailure case final timedOut?) {
          addFailure(timedOut, secondary: interruptedStorage);
        } else if (_stopMessage == null) {
          record(error);
        }
        message = _stopMessage ?? original.message;
      } else if (original is FileSystemException) {
        record(error, secondary: cleanupMaskedWork);
        message =
            _stopMessage ?? 'Could not use map storage: ${original.message}.';
      } else {
        record(error);
        message = 'Map artwork could not be installed.';
      }
    } finally {
      deadline.cancel();
      _download = null;
      _writer = null;
      try {
        await writer?.close();
      } on Exception catch (error) {
        status = RuntimeArtworkRun.stopped;
        step = RuntimeArtworkStep.lease;
        mapId = null;
        record(error, secondary: true);
        message = 'Map artwork could not be installed.';
      }
    }
    return RuntimeArtworkInstallResult._(status, message, failures, primary);
  }
}

Future<T> _at<T>(
  RuntimeArtworkStep step,
  String mapId,
  Future<T> Function() work,
) async {
  try {
    return await work();
  } on Exception catch (error) {
    throw RuntimeArtworkOperationException(step, error, mapId: mapId);
  }
}
