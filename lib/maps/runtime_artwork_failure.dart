import 'dart:io';

/// The operation that failed during a map artwork install.
enum RuntimeArtworkStep {
  planLoading,
  lease,
  verifying,
  storagePreparation,
  downloading,
  cacheRead,
  cacheWrite,
  preparing,
  publishing,
  cleanup,
  handoff,
}

/// A path-free failure suitable for app diagnostics and test output.
final class RuntimeArtworkFailure {
  /// Creates a record without retaining the original exception.
  const RuntimeArtworkFailure(this.step, {this.mapId, this.osCode});

  /// Extracts only the operating system code from a typed exception.
  factory RuntimeArtworkFailure.fromError(
    RuntimeArtworkStep step,
    Exception error, {
    String? mapId,
  }) => RuntimeArtworkFailure(
    step,
    mapId: mapId,
    osCode: switch (error) {
      FileSystemException(:final osError) ||
      SocketException(:final osError) => osError?.errorCode,
      OSError(:final errorCode) => errorCode,
      _ => null,
    },
  );

  /// The failed operation.
  final RuntimeArtworkStep step;

  /// The admitted map ID, if the operation was scoped to a map.
  final String? mapId;

  /// The numeric code supplied by the operating system, if any.
  final int? osCode;

  @override
  String toString() => [
    if (mapId != null) 'map=$mapId',
    'step=${step.name}',
    if (osCode != null) 'osCode=$osCode',
  ].join(' ');
}

/// Carries narrower operation context without changing error classification.
final class RuntimeArtworkOperationException implements Exception {
  /// Wraps an error at the operation that produced it.
  RuntimeArtworkOperationException(
    RuntimeArtworkStep step,
    this.cause, {
    String? mapId,
    this.earlierFailure,
  }) : failure = RuntimeArtworkFailure.fromError(step, cause, mapId: mapId);

  /// The original exception for stop/continue decisions and existing messages.
  final Exception cause;

  /// The safe failure data.
  final RuntimeArtworkFailure failure;

  /// An earlier refusal replaced by this exception during cleanup.
  final RuntimeArtworkFailure? earlierFailure;
}
