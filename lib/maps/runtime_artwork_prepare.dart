import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'artwork_output_closure.dart';
import 'artwork_prepare.dart';
import 'live_map_normalizer.dart' show canonicalJson;
import 'prepared_map.dart' show preparedVectorCodecFormat;
import 'runtime_artwork_cache.dart';
import 'runtime_artwork_failure.dart';
import 'runtime_artwork_plan.dart';

/// The verified artwork inventory of a complete unpublished map.
typedef VerifiedRuntimeArtwork = ({
  Map<String, String> outputs,
  Map<String, String> canonicalSources,
});

/// Prepares one map in [stage] using only verified files in [cache].
///
/// Run this entry point in a disposable isolate. A successful result grants
/// publication eligibility; on failure the caller must discard [stage].
Future<VerifiedRuntimeArtwork> prepareRuntimeArtwork({
  required RuntimeArtworkMap map,
  required List<dynamic> metadata,
  required Directory cache,
  required Directory stage,
  required int vectorFormat,
  Future<void> Function()? checkpoint,
  Future<void> Function(File, Uint8List)? writeStageFile,
}) async {
  if (vectorFormat != preparedVectorCodecFormat) {
    throw const FormatException('Unsupported artwork vector format');
  }
  final sources = RuntimeArtworkCache(cache);
  final witnesses = <String, ArtworkInput>{};
  final canonicalSources = <String, String>{};
  final outputs = <String, String>{};
  var remaining = runtimeArtworkRunLimit;
  final preparer = MapArtworkPreparer(
    read: (path) async {
      final source = map.sources[path];
      if (source == null) {
        throw FormatException('Unplanned artwork input: $path');
      }
      final hash = source.sha256;
      if (witnesses[hash] case final verified?) return verified;
      final checked = await sources.read(source, checkpoint: checkpoint);
      if (checkpoint != null) await checkpoint();
      if (checked.sha256 != hash) canonicalSources[hash] = checked.sha256;
      final input = (bytes: checked.bytes, originalSha256: hash);
      if (map.outputs.containsKey(emptyTileWitnessPath(hash))) {
        witnesses[hash] = input;
      }
      return input;
    },
    write: (path, bytes) async {
      if (checkpoint != null) await checkpoint();
      if (!map.outputs.containsKey(path) || outputs.containsKey(path)) {
        throw FormatException('Unplanned artwork output: $path');
      }
      if (bytes.length > remaining) {
        throw const FormatException('Artwork scratch limit reached');
      }
      remaining -= bytes.length;
      if (path.endsWith('.vec') &&
          vectorPayloadFormat(bytes, path) != vectorFormat) {
        throw FormatException('Unsupported vector format at $path');
      }
      outputs[path] = sha256.convert(bytes).toString();
      final file = File('${stage.path}/$path');
      if (checkpoint != null) await checkpoint();
      await file.parent.create(recursive: true);
      if (checkpoint != null) await checkpoint();
      if (writeStageFile == null) {
        await file.writeAsBytes(bytes, flush: true);
      } else {
        await writeStageFile(file, bytes);
      }
      if (checkpoint != null) await checkpoint();
    },
  );
  final prepared = await preparer.prepare(
    map.calibration,
    metadata,
    svgSource: map.svgRecord,
  );
  if (checkpoint != null) await checkpoint();
  try {
    verifyRuntimeArtworkCandidate(
      map,
      scene: {
        ...prepared.record,
        'markers': map.record['markers'],
        'labels': map.record['labels'],
      },
      outputs: outputs,
      canonicalSources: canonicalSources,
      vectorFormat: vectorFormat,
    );
  } on Exception catch (error) {
    throw RuntimeArtworkOperationException(
      RuntimeArtworkStep.verifying,
      error,
      mapId: map.id,
    );
  }
  return (outputs: outputs, canonicalSources: canonicalSources);
}

/// Checks that a candidate uses exactly the release's scene and output oracle.
///
/// [canonicalSources] identifies source file hashes that admitted canonical
/// bytes. An exact-source PNG is not permitted to substitute canonical output.
void verifyRuntimeArtworkCandidate(
  RuntimeArtworkMap map, {
  required Map<String, dynamic> scene,
  required Map<String, String> outputs,
  required Map<String, String> canonicalSources,
  required int vectorFormat,
}) {
  if (vectorFormat != preparedVectorCodecFormat ||
      scene.length != map.record.length ||
      map.record.entries.any(
        (entry) =>
            !scene.containsKey(entry.key) ||
            (!identical(scene[entry.key], entry.value) &&
                canonicalJson(scene[entry.key]) != canonicalJson(entry.value)),
      )) {
    throw FormatException(
      '${map.id}: artwork scene or codec differs from the release',
    );
  }
  ArtworkOutputClosure.verifyExact(
    map.outputs,
    outputs,
    canonicalSources: canonicalSources,
  );
}

/// An intentional stop of the preparation worker, not a map failure.
final class RuntimeArtworkPreparationStopped implements Exception {
  /// Creates the worker's cancellation signal.
  const RuntimeArtworkPreparationStopped();
}

/// An owned preparation isolate whose result settles only after its exit.
class RuntimeArtworkPreparation {
  /// Starts the worker. A sendable [writeStageFile] may control writes in tests.
  RuntimeArtworkPreparation({
    required RuntimeArtworkMap map,
    required List<dynamic> metadata,
    required Directory cache,
    required Directory stage,
    required int vectorFormat,
    void Function(Exception)? onFailure,
    Future<void> Function(File, Uint8List)? writeStageFile,
  }) {
    result = _run(
      map,
      metadata,
      cache.path,
      stage.path,
      vectorFormat,
      onFailure,
      writeStageFile,
    );
  }

  /// The verified output or the failure observed before worker exit.
  late final Future<VerifiedRuntimeArtwork> result;
  SendPort? _control;
  bool _cancelled = false;

  /// Stops an unpublished candidate; await [result] before deleting its files.
  /// Never kill a worker while it may hold an open file, even on a timeout.
  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    _control?.send(true);
  }

  Future<VerifiedRuntimeArtwork> _run(
    RuntimeArtworkMap map,
    List<dynamic> metadata,
    String cache,
    String stage,
    int vectorFormat,
    void Function(Exception)? onFailure,
    Future<void> Function(File, Uint8List)? writeStageFile,
  ) async {
    final events = ReceivePort();
    try {
      await Isolate.spawn(
        _prepareWorker,
        (
          events.sendPort,
          map,
          metadata,
          cache,
          stage,
          vectorFormat,
          writeStageFile,
        ),
        onExit: events.sendPort,
        onError: events.sendPort,
        debugName: 'Prepare map ${map.id}',
      );
      VerifiedRuntimeArtwork? verified;
      (Exception, String)? failure;
      await for (final event in events) {
        if (event == null) break;
        if (event is SendPort) {
          _control = event;
          event.send(_cancelled);
        }
        if (event is VerifiedRuntimeArtwork) verified = event;
        if (event case (Exception error, String _)) {
          failure = event;
          onFailure?.call(error);
        }
        if (event case [final String message, final String stack]) {
          final error = FormatException(message);
          failure = (error, stack);
          onFailure?.call(error);
        }
      }
      if (_cancelled) {
        throw const RuntimeArtworkPreparationStopped();
      }
      if (failure case (final error, final stack)) {
        Error.throwWithStackTrace(error, StackTrace.fromString(stack));
      }
      return verified ??
          (throw const FormatException(
            'Artwork preparation ended without an output',
          ));
    } finally {
      events.close();
      _control = null;
    }
  }
}

Future<void> _prepareWorker(
  (
    SendPort,
    RuntimeArtworkMap,
    List<dynamic>,
    String,
    String,
    int,
    Future<void> Function(File, Uint8List)?,
  )
  request,
) async {
  final (reply, map, metadata, cache, stage, vectorFormat, writeStageFile) =
      request;
  final control = ReceivePort();
  final started = Completer<void>();
  var stopped = false;
  control.listen((message) {
    stopped = message as bool;
    if (!started.isCompleted) started.complete();
  });
  reply.send(control.sendPort);

  void checkStopped() {
    if (stopped) throw const RuntimeArtworkPreparationStopped();
  }

  Future<void> checkpoint() async {
    // Let queued isolate messages run even between synchronous processing steps.
    await Future<void>(() {});
    checkStopped();
  }

  try {
    await started.future;
    checkStopped();
    final verified = await prepareRuntimeArtwork(
      map: map,
      metadata: metadata,
      cache: Directory(cache),
      stage: Directory(stage),
      vectorFormat: vectorFormat,
      checkpoint: checkpoint,
      writeStageFile: writeStageFile,
    );
    await checkpoint();
    reply.send(verified);
  } on RuntimeArtworkPreparationStopped {
    // Intentional stop; only the real exit settles the caller.
  } on Exception catch (error, stack) {
    reply.send((error, stack.toString()));
  } finally {
    control.close();
  }
}
