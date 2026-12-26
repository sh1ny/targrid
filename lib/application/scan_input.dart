/// Ordered, held full-frame screenshot input for offline and future scanner
/// consumers.
library;

import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';

import 'package:flutter/foundation.dart'
    show ValueListenable, ValueNotifier, visibleForTesting;

import '../data/vision/inspection_evidence.dart';
import '../data/vision/scan_image.dart';
import '../data/vision/vision_image.dart';
import '../data/vision/vision_job.dart';
import '../domain/catalog.dart';
import '../domain/title_matching.dart';
import 'recognition_matcher.dart';
import 'scan_epoch.dart';
import 'scan_result.dart';
import 'screenshot_intake.dart';

/// Shared clock and epoch context for one screenshot scan run.
///
/// Admission, stage timing, decision, and publication all read from the same
/// [utcNow], [elapsedMicros], and [readEpoch] callbacks so save-delay and
/// stage durations share one origin.
final class ScanRunContext {
  /// Creates a run context with explicit wall-clock, monotonic, and epoch
  /// readers.
  const ScanRunContext({
    required this.utcNow,
    required this.elapsedMicros,
    required this.readEpoch,
  });

  /// Creates a live run context backed by UTC wall time, one running
  /// [Stopwatch], and [readEpoch].
  factory ScanRunContext.live({
    required ScanEpoch Function() readEpoch,
    DateTime Function()? utcNow,
  }) {
    final stopwatch = Stopwatch()..start();
    return ScanRunContext(
      utcNow: utcNow ?? _defaultUtcNow,
      elapsedMicros: () => stopwatch.elapsedMicroseconds,
      readEpoch: readEpoch,
    );
  }

  static DateTime _defaultUtcNow() => DateTime.now().toUtc();

  /// Returns the current UTC wall-clock time.
  final DateTime Function() utcNow;

  /// Returns monotonically increasing microseconds since this run started.
  final int Function() elapsedMicros;

  /// Returns the current scan epoch (mode transition and map session).
  final ScanEpoch Function() readEpoch;
}

/// Immutable admission stamp captured when a screenshot enters a [ScanInput].
///
/// Receipt precedes queueing and survives a change of [ScanEpoch]: a queued or
/// active delivery keeps its original [epoch], [receivedAtUtc], and
/// [receivedElapsedMicros] even if the mode or map session advances before
/// decoding or matching finishes.
final class ScanReceipt {
  /// Creates an admission receipt.
  ///
  /// Both [modifiedAtUtc] and [receivedAtUtc] are normalized to UTC.
  ScanReceipt({
    required this.arrivalId,
    required DateTime modifiedAtUtc,
    required DateTime receivedAtUtc,
    required this.receivedElapsedMicros,
    required this.epoch,
  }) : modifiedAtUtc = modifiedAtUtc.toUtc(),
       receivedAtUtc = receivedAtUtc.toUtc();

  /// Monotonically assigned delivery identifier within this input.
  final int arrivalId;

  /// Original file modification time normalized to UTC.
  final DateTime modifiedAtUtc;

  /// Wall-clock UTC time when the arrival was admitted.
  final DateTime receivedAtUtc;

  /// Monotonic elapsed microseconds on the run's clock when the arrival was
  /// admitted.
  final int receivedElapsedMicros;

  /// Scan epoch active when the arrival was admitted.
  final ScanEpoch epoch;

  @override
  bool operator ==(Object other) =>
      other is ScanReceipt &&
      other.arrivalId == arrivalId &&
      other.modifiedAtUtc == modifiedAtUtc &&
      other.receivedAtUtc == receivedAtUtc &&
      other.receivedElapsedMicros == receivedElapsedMicros &&
      other.epoch == epoch;

  @override
  int get hashCode => Object.hash(
    arrivalId,
    modifiedAtUtc,
    receivedAtUtc,
    receivedElapsedMicros,
    epoch,
  );

  @override
  String toString() =>
      'ScanReceipt(#$arrivalId, saved=$modifiedAtUtc, '
      'received=$receivedAtUtc, elapsedUs=$receivedElapsedMicros, $epoch)';
}

/// One ordered screenshot delivery scoped to a single asynchronous consumer.
///
/// The producing [ScanInput] owns the underlying read hold and releases it
/// once in `finally` after the consumer finishes or is abandoned.
sealed class ScanFrame {
  const ScanFrame({required this.receipt, required this.runContext});

  /// Immutable admission receipt captured before queueing or decoding.
  final ScanReceipt receipt;

  /// Shared clock and epoch context for this delivery's run.
  ///
  /// Stays on the application side and is never sent to the vision worker.
  final ScanRunContext runContext;

  /// Monotonically assigned delivery identifier within this input.
  int get arrivalId => receipt.arrivalId;

  /// Original file modification time normalized to UTC.
  DateTime get modifiedAtUtc => receipt.modifiedAtUtc;
}

/// A decoded full-resolution screenshot ready for recognition.
final class ScanImageFrame extends ScanFrame {
  /// Creates a decoded frame carrying an owned [image].
  const ScanImageFrame({
    required super.receipt,
    required super.runContext,
    required this.image,
  });

  /// The decoded, caller-owned BGRX image at native resolution.
  final VisionImage image;
}

/// A delivery whose encoded bytes could not be decoded into a valid image.
final class ScanDecodeFailedFrame extends ScanFrame {
  /// Creates a decode-failure frame.
  const ScanDecodeFailedFrame({
    required super.receipt,
    required super.runContext,
    required this.reason,
    this.code = ScanFailureCode.imageDecodeFailed,
  });

  /// The failure classification for this frame.
  final ScanFailureCode code;

  /// Diagnostic reason why decoding failed.
  final String reason;
}

/// Ordered source of owned full-resolution [ScanFrame] deliveries.
abstract interface class ScanInput {
  /// Starts delivering frames serially to [consume].
  ///
  /// For live intake adapters, subscription occurs synchronously before
  /// returning so callers can subscribe before binding the folder. When
  /// [consume] completes while the delivery's binding is still current,
  /// [onResult] is called with the returned value. Errors from [consume] are
  /// routed to [onError] (when current) and never stall later deliveries.
  Future<void> start<R>({
    required Future<R> Function(ScanFrame frame) consume,
    void Function(ScanFrame frame, R result)? onResult,
    void Function(ScanFrame frame, Object error, StackTrace stackTrace)?
    onError,
  });

  /// Stops delivering new frames, abandons queued work (releasing each hold
  /// without decoding), and drains any active consumer before completing.
  Future<void> close();
}

final class _QueuedArrival {
  _QueuedArrival({
    required this.receipt,
    required this.bytes,
    required this.hold,
    required this.bindingGeneration,
  });

  final ScanReceipt receipt;
  final Uint8List bytes;
  final ScreenshotReadHold hold;

  /// Folder-binding generation at admission, independent of [ScanReceipt.epoch].
  final int bindingGeneration;
  bool _released = false;

  void releaseOnce() {
    if (_released) return;
    _released = true;
    hold.release();
  }
}

/// Adapts [ScreenshotIntake] arrivals into serial, held [ScanFrame] deliveries.
///
/// Subscribes synchronously once to [ScreenshotIntake.events] in [start]
/// before the folder binds, retains each arrival's read hold and stamps its
/// [ScanReceipt] during the synchronous event callback, decodes only the queued
/// head, and releases every hold once in `finally` on completion, failure,
/// rebind abandonment, or close. Only ordered events survive the raw listener
/// rebind check: an earlier raw arrival listener can synchronously switch
/// folders before intake checks the folder revision, so subscribing only to
/// the ordered event stream ensures stale arrivals are never retained or
/// stamped with a newer binding generation.
///
/// The internal folder-binding generation tracks folder rebinds and close, and
/// is independent of [ScanEpoch]: a mode or map-session change does not
/// invalidate or relabel queued work.
final class IntakeScanInput implements ScanInput {
  /// Creates an adapter over [intake] using [runContext] for all admission and
  /// stage clock readings and [decode] for off-isolate decoding.
  IntakeScanInput({
    required this._intake,
    required this._runContext,
    this._decode = decodeScanImageOffUi,
  });

  final ScreenshotIntake _intake;
  final ScanRunContext _runContext;
  final ScanImageDecoder _decode;
  final Queue<_QueuedArrival> _queue = Queue<_QueuedArrival>();

  StreamSubscription<ScreenshotIntakeEvent>? _eventsSub;

  Future<void> Function(ScanFrame frame, int bindingGeneration)? _dispatchFrame;
  Future<void>? _drainFuture;
  Future<void>? _closing;
  final ValueNotifier<bool> _isBusy = ValueNotifier<bool>(false);

  int _nextArrivalId = 0;

  /// Folder-binding generation incremented on rebind and close, distinct from
  /// [ScanEpoch].
  int _bindingGeneration = 0;
  bool _started = false;
  bool _closed = false;

  /// The active consumer drain future, or `null` when idle.
  ///
  /// Passed to [ScreenshotIntake.attachScanConsumerPacing] so the watcher waits
  /// before reading the next eligible file while this consumer is busy.
  Future<void>? get activeDrain => _drainFuture;

  /// Whether this adapter has an active or queued screenshot delivery.
  ValueListenable<bool> get isBusy => _isBusy;

  void _updateBusy() {
    final next = !_closed && (_drainFuture != null || _queue.isNotEmpty);
    if (_isBusy.value != next) _isBusy.value = next;
  }

  /// Encoded payload bytes currently waiting in the queue behind the active
  /// head, summed on demand for offline qualification measurement.
  ///
  /// Excludes the active head (already popped for decode or consumption) and
  /// measures encoded payload only, not process RSS or a memory cap.
  @visibleForTesting
  int get pendingEncodedBytes {
    var total = 0;
    for (final entry in _queue) {
      total += entry.bytes.lengthInBytes;
    }
    return total;
  }

  @override
  Future<void> start<R>({
    required Future<R> Function(ScanFrame frame) consume,
    void Function(ScanFrame frame, R result)? onResult,
    void Function(ScanFrame frame, Object error, StackTrace stackTrace)?
    onError,
  }) {
    if (_closed) {
      throw StateError('Cannot start a closed IntakeScanInput.');
    }
    if (_started) {
      throw StateError('IntakeScanInput has already started.');
    }
    _started = true;
    _dispatchFrame = (frame, bindingGeneration) async {
      try {
        final result = await consume(frame);
        if (bindingGeneration == _bindingGeneration && !_closed) {
          onResult?.call(frame, result);
        }
      } on Object catch (error, stackTrace) {
        if (bindingGeneration == _bindingGeneration && !_closed) {
          onError?.call(frame, error, stackTrace);
        }
      }
    };

    // Subscribe synchronously once before returning so callers can bind
    // afterwards and receive arrivals and binding changes in one order.
    _eventsSub = _intake.events.listen(_onEvent);
    return Future<void>.value();
  }

  void _onEvent(ScreenshotIntakeEvent event) {
    if (_closed) return;
    switch (event) {
      case ScreenshotIntakeArrival(:final arrival):
        _onArrival(arrival);
      case ScreenshotIntakeBindingChanged():
        _invalidateBinding();
      case ScreenshotIntakeBaseline() || ScreenshotIntakeScanEnded():
        break;
    }
  }

  void _onArrival(ScreenshotArrival arrival) {
    if (_closed) return;
    final hold = arrival.retain();
    try {
      final receipt = ScanReceipt(
        arrivalId: ++_nextArrivalId,
        modifiedAtUtc: arrival.modifiedAt,
        receivedAtUtc: _runContext.utcNow(),
        receivedElapsedMicros: _runContext.elapsedMicros(),
        epoch: _runContext.readEpoch(),
      );
      _queue.addLast(
        _QueuedArrival(
          receipt: receipt,
          bytes: arrival.bytes,
          hold: hold,
          bindingGeneration: _bindingGeneration,
        ),
      );
    } on Object {
      hold.release();
      rethrow;
    }
    _ensureDraining();
  }

  void _invalidateBinding() {
    _bindingGeneration++;
    _discardQueued();
  }

  void _discardQueued() {
    while (_queue.isNotEmpty) {
      _queue.removeFirst().releaseOnce();
    }
  }

  void _ensureDraining() {
    if (_drainFuture != null || _closed || _queue.isEmpty) {
      _updateBusy();
      return;
    }
    _drainFuture = _runDrain();
    _updateBusy();
  }

  Future<void> _runDrain() async {
    try {
      while (_queue.isNotEmpty && !_closed) {
        final entry = _queue.removeFirst();
        if (entry.bindingGeneration != _bindingGeneration || _closed) {
          entry.releaseOnce();
          continue;
        }
        try {
          ScanImageDecodeResult decoded;
          try {
            decoded = await _decode(entry.bytes);
          } on Object catch (error) {
            decoded = ScanImageDecodeFailed(error.toString());
          }
          if (entry.bindingGeneration != _bindingGeneration || _closed) {
            continue;
          }
          final frame = switch (decoded) {
            ScanImageDecoded(:final image) => ScanImageFrame(
              receipt: entry.receipt,
              runContext: _runContext,
              image: image,
            ),
            ScanImageDecodeFailed(:final reason) => ScanDecodeFailedFrame(
              receipt: entry.receipt,
              runContext: _runContext,
              reason: reason,
            ),
          };
          final dispatch = _dispatchFrame;
          if (dispatch != null) {
            await dispatch(frame, entry.bindingGeneration);
          }
        } finally {
          entry.releaseOnce();
        }
      }
    } finally {
      _drainFuture = null;
      if (!_closed && _queue.isNotEmpty) {
        _ensureDraining();
      } else {
        _updateBusy();
      }
    }
  }

  @override
  Future<void> close() => _closing ??= _close();

  Future<void> _close() async {
    _closed = true;
    _bindingGeneration++;
    _updateBusy();
    await _eventsSub?.cancel();
    _eventsSub = null;
    _discardQueued();
    final active = _drainFuture;
    if (active != null) {
      await active;
    }
    _discardQueued();
  }
}

/// Monotonic stage timestamps captured during [processScreenshotFrame] on the
/// run's single elapsed-microsecond clock.
///
/// Any stage that was not reached is `null`.
final class ScreenshotStageStamps {
  /// Creates stage stamps.
  const ScreenshotStageStamps({
    this.visionElapsedMicros,
    this.matchingElapsedMicros,
  });

  /// Elapsed microseconds when the vision reply arrived (delivered or failed
  /// after submission), or `null` when vision was not called.
  final int? visionElapsedMicros;

  /// Elapsed microseconds when matching completed (including a returned
  /// `matcherFailed` outcome), or `null` when matching was not called.
  final int? matchingElapsedMicros;

  @override
  bool operator ==(Object other) =>
      other is ScreenshotStageStamps &&
      other.visionElapsedMicros == visionElapsedMicros &&
      other.matchingElapsedMicros == matchingElapsedMicros;

  @override
  int get hashCode => Object.hash(visionElapsedMicros, matchingElapsedMicros);
}

/// Offline recognition outcome for one [ScanFrame] delivery.
///
/// Every variant carries the delivery's [receipt] and [stageStamps]. Only
/// [ScreenshotScanAccepted] carries an accepted catalog item ID.
sealed class ScreenshotScanOutcome {
  const ScreenshotScanOutcome({
    required this.receipt,
    this.stageStamps = const ScreenshotStageStamps(),
  });

  /// Immutable admission receipt from the producing [ScanInput].
  final ScanReceipt receipt;

  /// Monotonic stage timestamps captured during processing.
  final ScreenshotStageStamps stageStamps;

  /// Monotonically assigned delivery identifier from the [ScanInput].
  int get arrivalId => receipt.arrivalId;

  /// Source file modification time in UTC.
  DateTime get modifiedAtUtc => receipt.modifiedAtUtc;
}

/// One intact inspect window matched a single catalog item.
final class ScreenshotScanAccepted extends ScreenshotScanOutcome {
  /// Creates an accepted outcome.
  const ScreenshotScanAccepted({
    required super.receipt,
    super.stageStamps,
    required this.itemId,
    required this.outcome,
    required this.recognition,
    this.catalogMode,
    this.catalogRevision,
  });

  /// The accepted catalog item ID.
  final String itemId;

  /// The matcher acceptance carrying the winning evidence and title details.
  final OutcomeAccepted<InspectionEvidence> outcome;

  /// The full-frame recognition result that produced the winning evidence.
  final InspectionRecognised recognition;

  /// Game mode of the catalog index used during matching.
  final GameMode? catalogMode;

  /// Revision of the catalog index used during matching.
  final String? catalogRevision;
}

/// Recognition ran on the frame, and the matcher rejected it (for example no
/// inspect window, unreadable text, or an intact catalog name tie).
final class ScreenshotScanMatchRejected extends ScreenshotScanOutcome {
  /// Creates a matcher-rejected outcome.
  const ScreenshotScanMatchRejected({
    required super.receipt,
    super.stageStamps,
    required this.outcome,
    required this.recognition,
    this.catalogMode,
    this.catalogRevision,
  });

  /// The matcher rejection reason and supporting details.
  final OutcomeRejected<InspectionEvidence> outcome;

  /// The full-frame recognition result handed to the matcher.
  final InspectionRecognised recognition;

  /// Game mode of the catalog index used during matching, or `null` when
  /// matching did not use an index.
  final GameMode? catalogMode;

  /// Revision of the catalog index used during matching, or `null` when
  /// matching did not use an index.
  final String? catalogRevision;
}

/// Recognition found inspect-window evidence, but no catalog index was
/// available to match against.
final class ScreenshotScanCatalogUnavailable extends ScreenshotScanOutcome {
  /// Creates a missing-catalog outcome.
  const ScreenshotScanCatalogUnavailable({
    required super.receipt,
    super.stageStamps,
    required this.recognition,
  });

  /// The full-frame recognition result with non-empty evidence.
  final InspectionRecognised recognition;
}

/// Recognition refused the frame before matching (scale out of range, peak
/// overflow, multiple inspect windows, or an incomplete title).
final class ScreenshotScanJobRejected extends ScreenshotScanOutcome {
  /// Creates a job-rejected outcome.
  const ScreenshotScanJobRejected({
    required super.receipt,
    super.stageStamps,
    required this.reason,
    required this.recognition,
  });

  /// Exact refusal reason reported by the recognition job.
  final InspectionRejection reason;

  /// The rejected recognition result.
  final InspectionRejected recognition;
}

/// The input bytes could not be decoded into a valid [VisionImage].
final class ScreenshotScanDecodeFailed extends ScreenshotScanOutcome {
  /// Creates a decode-failure outcome.
  const ScreenshotScanDecodeFailed({
    required super.receipt,
    super.stageStamps,
    required this.reason,
    this.code = ScanFailureCode.imageDecodeFailed,
  });

  /// The scan failure code.
  final ScanFailureCode code;

  /// Diagnostic reason why decoding failed.
  final String reason;
}

/// The vision worker failed, timed out, exited, or rejected the submission.
final class ScreenshotScanWorkerFailed extends ScreenshotScanOutcome {
  /// Creates a typed worker-failure outcome.
  const ScreenshotScanWorkerFailed({
    required super.receipt,
    super.stageStamps,
    required this.failure,
    this.answer,
  });

  /// The typed failure reported by the vision port.
  final ScanFailure failure;

  /// The raw vision answer, when a submission was attempted.
  final VisionAnswer<InspectionRecognition>? answer;
}

/// Matcher callback matching [matchScreenshotRecognitionOffUi].
typedef ScreenshotRecognitionMatcher =
    Future<RecognitionOutcome<InspectionEvidence>> Function(
      TitleMatchIndex index, {
      required InspectionRecognition? targeted,
      InspectionRecognition? fullClient,
      required GameMode mode,
    });

/// Catalog index and game mode resolved at matching entry.
typedef ScreenshotCatalogEntry = ({TitleMatchIndex? index, GameMode mode});

/// Resolves the current catalog index and mode when matching begins.
typedef ScreenshotCatalogResolver = FutureOr<ScreenshotCatalogEntry> Function();

/// Processes one [ScanFrame] through [vision] and [resolveCatalog] under
/// screenshot policy, forwarding job refusals and worker failures without
/// calling the matcher.
///
/// Decode failure takes precedence over [startupFailure] and reader state.
/// [resolveCatalog] runs only after recognition returns non-empty evidence.
/// When the resolved index is `null`, recognised empty evidence returns
/// `noMarker`, while non-empty evidence returns
/// [ScreenshotScanCatalogUnavailable] without calling [match]. Unexpected
/// matcher throws return `matcherFailed` with single-entry evidence retained.
/// Reads [ScanRunContext.elapsedMicros] from `frame.runContext` immediately
/// when the vision reply returns (including submitted failures) and when
/// matching completes (including a returned or thrown `matcherFailed`).
Future<ScreenshotScanOutcome> processScreenshotFrame(
  ScanFrame frame, {
  required ScanImageReader? vision,
  ScanFailure? startupFailure,
  required ScreenshotCatalogResolver resolveCatalog,
  ScreenshotRecognitionMatcher match = matchScreenshotRecognitionOffUi,
}) async {
  final elapsedMicros = frame.runContext.elapsedMicros;
  switch (frame) {
    case ScanDecodeFailedFrame(:final reason, :final code):
      return ScreenshotScanDecodeFailed(
        receipt: frame.receipt,
        code: code,
        reason: reason,
      );
    case ScanImageFrame(:final image):
      if (startupFailure != null) {
        return ScreenshotScanWorkerFailed(
          receipt: frame.receipt,
          failure: startupFailure,
        );
      }
      if (vision == null) {
        return ScreenshotScanWorkerFailed(
          receipt: frame.receipt,
          failure: const ScanFailure(
            ScanFailureCode.visionUnavailable,
            'Vision worker is unavailable.',
          ),
        );
      }
      if (vision.state == ScanWorkerState.unavailable) {
        return ScreenshotScanWorkerFailed(
          receipt: frame.receipt,
          failure:
              vision.unavailableReason ??
              const ScanFailure(
                ScanFailureCode.visionUnavailable,
                'Vision worker is unavailable.',
              ),
        );
      }
      final answer = await vision.submitImage(
        image,
        InspectionRequest(
          kind: InspectionFrameKind.fullClient,
          clientWidth: image.width,
          clientHeight: image.height,
          screenshotPolicy: true,
        ),
      );
      final visionStamp = elapsedMicros();
      switch (answer) {
        case VisionDelivered(:final result):
          switch (result) {
            case InspectionRejected(:final reason):
              return ScreenshotScanJobRejected(
                receipt: frame.receipt,
                stageStamps: ScreenshotStageStamps(
                  visionElapsedMicros: visionStamp,
                ),
                reason: reason,
                recognition: result,
              );
            case InspectionRecognised():
              if (result.evidence.isEmpty) {
                return ScreenshotScanMatchRejected(
                  receipt: frame.receipt,
                  stageStamps: ScreenshotStageStamps(
                    visionElapsedMicros: visionStamp,
                  ),
                  outcome: const OutcomeRejected<InspectionEvidence>(
                    OutcomeRejectReason.noMarker,
                  ),
                  recognition: result,
                );
              }
              final catalog = await resolveCatalog();
              final index = catalog.index;
              if (index == null) {
                return ScreenshotScanCatalogUnavailable(
                  receipt: frame.receipt,
                  stageStamps: ScreenshotStageStamps(
                    visionElapsedMicros: visionStamp,
                  ),
                  recognition: result,
                );
              }
              final catalogMode = index.mode;
              final catalogRevision = index.revision;
              RecognitionOutcome<InspectionEvidence> outcome;
              try {
                outcome = await match(
                  index,
                  targeted: null,
                  fullClient: result,
                  mode: catalog.mode,
                );
              } on Object {
                outcome = OutcomeRejected<InspectionEvidence>(
                  OutcomeRejectReason.matcherFailed,
                  evidence: result.evidence.length == 1
                      ? result.evidence.single
                      : null,
                );
              }
              final matchStamp = elapsedMicros();
              final stamps = ScreenshotStageStamps(
                visionElapsedMicros: visionStamp,
                matchingElapsedMicros: matchStamp,
              );
              return switch (outcome) {
                OutcomeAccepted(:final match) => ScreenshotScanAccepted(
                  receipt: frame.receipt,
                  stageStamps: stamps,
                  itemId: match.bestId!,
                  outcome: outcome,
                  recognition: result,
                  catalogMode: catalogMode,
                  catalogRevision: catalogRevision,
                ),
                OutcomeRejected() => ScreenshotScanMatchRejected(
                  receipt: frame.receipt,
                  stageStamps: stamps,
                  outcome: outcome,
                  recognition: result,
                  catalogMode: catalogMode,
                  catalogRevision: catalogRevision,
                ),
              };
          }
        default:
          return ScreenshotScanWorkerFailed(
            receipt: frame.receipt,
            stageStamps: ScreenshotStageStamps(
              visionElapsedMicros: visionStamp,
            ),
            failure: scanFailureFromVision(answer)!,
            answer: answer,
          );
      }
  }
}
