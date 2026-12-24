/// Shared scan result values and the narrow full-image vision contract.
///
/// Kept independent of native capture, trigger activation, pass timelines,
/// and concrete vision services so offline screenshot processing and future
/// screenshot-driven scans do not pull in the legacy coordinator graph.
library;

import '../data/vision/inspection_evidence.dart';
import '../data/vision/vision_image.dart';
import '../data/vision/vision_job.dart';
import '../domain/title_matching.dart';

/// Why a scan or a live scan activation could not deliver. The names are the
/// reasons used in the spec and in the timing log.
enum ScanFailureCode {
  /// The window is gone.
  targetGone,

  /// Another window became foreground.
  targetNotForeground,

  /// The window is minimised.
  targetMinimised,

  /// The window is not the game.
  wrongTarget,

  /// The region is outside the client area.
  roiOutsideClient,

  /// The captured rectangle exceeds the size bounds.
  captureTooLarge,

  /// The target changed during capture.
  targetChanged,

  /// Every captured byte was zero.
  blankCapture,

  /// Four capture frames were already live.
  frameBudgetExceeded,

  /// The native capture failed.
  captureFailed,

  /// Another capture was in progress.
  captureBusy,

  /// The capture missed its deadline.
  captureTimeout,

  /// The capture service is closed.
  captureClosed,

  /// The capture service cannot run.
  captureUnavailable,

  /// The capture service did not shut down within its drain.
  shutdownIncomplete,

  /// The mouse hook is already installed.
  alreadyStarted,

  /// The OS refused the mouse hook.
  triggerUnavailable,

  /// The mouse hook thread did not stop in time.
  stopTimedOut,

  /// A newer vision request replaced this one.
  visionSuperseded,

  /// The vision request was invalidated.
  visionInvalidated,

  /// The vision request missed its deadline.
  visionTimeout,

  /// The vision service was closed.
  visionClosed,

  /// The vision worker cannot run jobs.
  visionUnavailable,

  /// The request violated the vision buffer contract.
  visionInvalidInput,

  /// A vision template is not valid.
  visionInvalidTemplate,

  /// The recognition job threw.
  visionJobFailed,

  /// The recognition job ended with a runtime failure.
  visionFailed,

  /// The vision runtime could not be opened.
  visionRuntimeUnavailable,

  /// The vision worker could not start for another reason.
  visionStartFailed,

  /// The marker template file is missing or does not match the manifest.
  markerTemplateUnavailable,

  /// The marker template files do not describe a usable template.
  markerTemplateInvalid,

  /// The admitted screenshot image could not be decoded.
  imageDecodeFailed,
}

/// A failure the UI can show: a [code] and a readable [message].
final class ScanFailure {
  /// Creates a failure.
  const ScanFailure(this.code, this.message);

  /// The machine-readable reason.
  final ScanFailureCode code;

  /// A human-readable description.
  final String message;

  @override
  bool operator ==(Object other) =>
      other is ScanFailure && other.code == code && other.message == message;

  @override
  int get hashCode => Object.hash(code, message);

  @override
  String toString() => '${code.name}: $message';
}

/// Maps a vision answer to the failure it represents, or null when the job
/// delivered a result.
ScanFailure? scanFailureFromVision<R>(VisionAnswer<R> answer) =>
    switch (answer) {
      VisionDelivered() => null,
      VisionSuperseded() => const ScanFailure(
        ScanFailureCode.visionSuperseded,
        'The vision request was replaced by a newer one.',
      ),
      VisionInvalidated() => const ScanFailure(
        ScanFailureCode.visionInvalidated,
        'The vision request was invalidated.',
      ),
      VisionDeadlineExceeded() => const ScanFailure(
        ScanFailureCode.visionTimeout,
        'Vision did not answer within its deadline.',
      ),
      VisionClosed() => const ScanFailure(
        ScanFailureCode.visionClosed,
        'The vision service is closed.',
      ),
      VisionUnavailableAnswer(:final reason) => ScanFailure(
        ScanFailureCode.visionUnavailable,
        'Vision is unavailable: $reason',
      ),
      VisionInvalidInput(:final detail) => ScanFailure(
        ScanFailureCode.visionInvalidInput,
        detail.isEmpty
            ? 'The vision input was invalid.'
            : 'The vision input was invalid: $detail',
      ),
      VisionInvalidTemplate(:final name) => ScanFailure(
        ScanFailureCode.visionInvalidTemplate,
        'Vision template "$name" is invalid.',
      ),
      VisionJobFailed(:final description) => ScanFailure(
        ScanFailureCode.visionJobFailed,
        'The recognition job failed: $description',
      ),
      VisionFailureAnswer(:final failure) => ScanFailure(
        ScanFailureCode.visionFailed,
        failure.message,
      ),
    };

/// The raw code of a [ScanFailureCode], as written in the timing log and shown
/// in the scanner's Details.
extension ScanFailureCodeText on ScanFailureCode {
  /// The code text, unchanged from the enum value name.
  String get logCode => name;
}

/// The raw code of a [ScanRejectReason], as written in the timing log and shown
/// in the scanner's Details.
extension ScanRejectReasonText on ScanRejectReason {
  /// The code text, unchanged from the enum value name.
  String get logCode => name;
}

/// Why a scan was rejected: the ranked outcome's reason, or a pipeline reason.
enum ScanRejectReason {
  /// No marker evidence in either pass.
  noMarker,

  /// More than one inspect window was open in the screenshot.
  multipleWindows,

  /// The inspect window's item name strip was covered or cut off.
  incompleteName,

  /// The matcher itself failed.
  matcherFailed,

  /// See [TitleRejectReason.emptyCatalog].
  emptyCatalog,

  /// See [TitleRejectReason.titleTooShort].
  titleTooShort,

  /// See [TitleRejectReason.uiChrome].
  uiChrome,

  /// See [TitleRejectReason.belowSimilarity].
  belowSimilarity,

  /// See [TitleRejectReason.ambiguous].
  ambiguous,

  /// See [TitleRejectReason.catalogModeMismatch].
  catalogModeMismatch,

  /// No catalog index was available to match against (pipeline reason).
  catalogUnavailable;

  /// The reason that mirrors the outcome reason [reason].
  static ScanRejectReason fromOutcome(OutcomeRejectReason reason) =>
      switch (reason) {
        OutcomeRejectReason.noMarker => noMarker,
        OutcomeRejectReason.matcherFailed => matcherFailed,
        OutcomeRejectReason.emptyCatalog => emptyCatalog,
        OutcomeRejectReason.titleTooShort => titleTooShort,
        OutcomeRejectReason.uiChrome => uiChrome,
        OutcomeRejectReason.belowSimilarity => belowSimilarity,
        OutcomeRejectReason.ambiguous => ambiguous,
        OutcomeRejectReason.catalogModeMismatch => catalogModeMismatch,
      };
}

/// How a scan ended.
sealed class ScanEnd {
  const ScanEnd();

  /// The `end` value in the log line.
  String get logName;
}

/// A title was accepted as catalog item [itemId].
final class ScanAccepted extends ScanEnd {
  /// Creates an acceptance.
  const ScanAccepted({required this.itemId, required this.outcome});

  /// The accepted catalog ID.
  final String itemId;

  /// The ranked outcome, with its winning evidence.
  final OutcomeAccepted<InspectionEvidence> outcome;

  @override
  String get logName => 'accepted';
}

/// Nothing was accepted. The best candidate is in [outcome], labelled not
/// accepted.
final class ScanRejected extends ScanEnd {
  /// Creates a rejection.
  const ScanRejected({
    required this.reason,
    this.outcome,
    this.evidence,
    this.fallbackFailure,
  });

  /// Why nothing was accepted.
  final ScanRejectReason reason;

  /// The ranked outcome, or null for a pipeline rejection that had none
  /// (`catalogUnavailable`, `multipleWindows`, `incompleteName`, or
  /// job-level refusals).
  final OutcomeRejected<InspectionEvidence>? outcome;

  /// Bounded recognition evidence retained when matching could not run (for
  /// example `catalogUnavailable` on a single readable inspection).
  final InspectionEvidence? evidence;

  /// The bounded recognition evidence from [outcome] or [evidence].
  InspectionEvidence? get displayEvidence => outcome?.evidence ?? evidence;

  /// The fallback pass's failure when the fallback could not run to a result
  /// after a targeted rejection.
  final ScanFailure? fallbackFailure;

  @override
  String get logName => 'rejected';
}

/// The scan could not complete.
final class ScanFailed extends ScanEnd {
  /// Creates a failure end.
  const ScanFailed(this.failure, {this.targetedFailure});

  /// The failure that ended the scan (the fallback's when both passes failed).
  final ScanFailure failure;

  /// The targeted pass's failure when the fallback also failed.
  final ScanFailure? targetedFailure;

  @override
  String get logName => 'failed';
}

/// The scan was replaced by a newer trigger, a stop or a dispose.
///
/// Only the timing log uses this end. A superseded scan is logged but never
/// published, so no UI state ever holds a report with this end.
final class ScanSuperseded extends ScanEnd {
  /// Creates a superseded end.
  const ScanSuperseded();

  @override
  String get logName => 'superseded';
}

/// Where a worker behind a port is in its life.
enum ScanWorkerState {
  /// Constructed; no worker yet.
  idle,

  /// The worker is starting.
  starting,

  /// The worker is warm and has no request running.
  ready,

  /// A request is running.
  active,

  /// A request outlived its deadline and the worker has not replied yet.
  overrun,

  /// A close is draining the worker.
  closing,

  /// The worker is gone and the service was closed.
  closed,

  /// The worker cannot run jobs and is not respawned.
  unavailable,
}

/// Narrow image-facing vision contract shared by offline screenshot processing
/// and future screenshot-driven scans.
abstract interface class ScanImageReader {
  /// Submits an owned [image] for recognition without using native capture
  /// frames.
  Future<VisionAnswer<InspectionRecognition>> submitImage(
    VisionImage image,
    InspectionRequest request,
  );

  /// The worker's state.
  ScanWorkerState get state;

  /// Why the worker cannot run, or null.
  ScanFailure? get unavailableReason;
}

/// Lifecycle-managed owned-image vision port for screenshot scanning.
abstract interface class ScreenshotVisionPort implements ScanImageReader {
  /// Starts the worker; returns null on success or the typed failure.
  Future<ScanFailure?> start();

  /// Invalidates any in-flight or pending request.
  void invalidate();

  /// Closes the worker; returns null or [ScanFailureCode.shutdownIncomplete].
  Future<ScanFailure?> close();

  /// Completes when the worker exits.
  Future<void> get workerExit;
}
