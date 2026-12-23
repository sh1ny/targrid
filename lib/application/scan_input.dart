/// Ordered, held full-frame screenshot input for offline and future scanner
/// consumers.
library;

import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;

import '../data/vision/inspection_evidence.dart';
import '../data/vision/scan_image.dart';
import '../data/vision/vision_image.dart';
import '../data/vision/vision_job.dart';
import '../domain/catalog.dart';
import '../domain/title_matching.dart';
import 'recognition_matcher.dart';
import 'scan_coordinator.dart';
import 'screenshot_intake.dart';

/// Failure code carried by [ScanDecodeFailedFrame].
///
/// Kept separate from `ScanFailureCode` so live scanner failure labels remain
/// unchanged.
enum ScanInputFailureCode {
  /// The encoded screenshot could not be decoded into a valid [VisionImage].
  imageDecodeFailed,
}

/// One ordered screenshot delivery scoped to a single asynchronous consumer.
///
/// The producing [ScanInput] owns the underlying read hold and releases it
/// once in `finally` after the consumer finishes or is abandoned.
sealed class ScanFrame {
  const ScanFrame({required this.arrivalId, required this.modifiedAtUtc});

  /// Monotonically assigned delivery identifier within this input.
  final int arrivalId;

  /// Original file modification time normalized to UTC.
  final DateTime modifiedAtUtc;
}

/// A decoded full-resolution screenshot ready for recognition.
final class ScanImageFrame extends ScanFrame {
  /// Creates a decoded frame carrying an owned [image].
  const ScanImageFrame({
    required super.arrivalId,
    required super.modifiedAtUtc,
    required this.image,
  });

  /// The decoded, caller-owned BGRX image at native resolution.
  final VisionImage image;
}

/// A delivery whose encoded bytes could not be decoded into a valid image.
final class ScanDecodeFailedFrame extends ScanFrame {
  /// Creates a decode-failure frame.
  const ScanDecodeFailedFrame({
    required super.arrivalId,
    required super.modifiedAtUtc,
    required this.reason,
    this.code = ScanInputFailureCode.imageDecodeFailed,
  });

  /// The failure classification for this frame.
  final ScanInputFailureCode code;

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
    required this.id,
    required this.modifiedAtUtc,
    required this.bytes,
    required this.hold,
    required this.epoch,
  });

  final int id;
  final DateTime modifiedAtUtc;
  final Uint8List bytes;
  final ScreenshotReadHold hold;
  final int epoch;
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
/// before the folder binds, retains each arrival's read hold during the
/// synchronous event callback, decodes only the queued head, and releases
/// every hold once in `finally` on completion, failure, rebind abandonment, or
/// close. Only ordered events survive the raw listener rebind check: an
/// earlier raw arrival listener can synchronously switch folders before
/// intake checks the folder revision, so subscribing only to the ordered event
/// stream ensures stale arrivals are never retained or stamped with a newer
/// epoch.
final class IntakeScanInput implements ScanInput {
  /// Creates an adapter over [intake] using [decode] for off-isolate decoding.
  IntakeScanInput({required this._intake, this._decode = decodeScanImageOffUi});

  final ScreenshotIntake _intake;
  final ScanImageDecoder _decode;
  final Queue<_QueuedArrival> _queue = Queue<_QueuedArrival>();

  StreamSubscription<ScreenshotIntakeEvent>? _eventsSub;

  Future<void> Function(ScanFrame frame, int epoch)? _dispatchFrame;
  Future<void>? _drainFuture;
  Future<void>? _closing;

  int _nextArrivalId = 0;
  int _epoch = 0;
  bool _started = false;
  bool _closed = false;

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
    _dispatchFrame = (frame, epoch) async {
      try {
        final result = await consume(frame);
        if (epoch == _epoch && !_closed) {
          onResult?.call(frame, result);
        }
      } on Object catch (error, stackTrace) {
        if (epoch == _epoch && !_closed) {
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
      _queue.addLast(
        _QueuedArrival(
          id: ++_nextArrivalId,
          modifiedAtUtc: arrival.modifiedAt.toUtc(),
          bytes: arrival.bytes,
          hold: hold,
          epoch: _epoch,
        ),
      );
    } on Object {
      hold.release();
      rethrow;
    }
    _ensureDraining();
  }

  void _invalidateBinding() {
    _epoch++;
    _discardQueued();
  }

  void _discardQueued() {
    while (_queue.isNotEmpty) {
      _queue.removeFirst().releaseOnce();
    }
  }

  void _ensureDraining() {
    if (_drainFuture != null || _closed || _queue.isEmpty) return;
    _drainFuture = _runDrain();
  }

  Future<void> _runDrain() async {
    try {
      while (_queue.isNotEmpty && !_closed) {
        final entry = _queue.removeFirst();
        if (entry.epoch != _epoch || _closed) {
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
          if (entry.epoch != _epoch || _closed) {
            continue;
          }
          final frame = switch (decoded) {
            ScanImageDecoded(:final image) => ScanImageFrame(
              arrivalId: entry.id,
              modifiedAtUtc: entry.modifiedAtUtc,
              image: image,
            ),
            ScanImageDecodeFailed(:final reason) => ScanDecodeFailedFrame(
              arrivalId: entry.id,
              modifiedAtUtc: entry.modifiedAtUtc,
              reason: reason,
            ),
          };
          final dispatch = _dispatchFrame;
          if (dispatch != null) {
            await dispatch(frame, entry.epoch);
          }
        } finally {
          entry.releaseOnce();
        }
      }
    } finally {
      _drainFuture = null;
      if (!_closed && _queue.isNotEmpty) {
        _ensureDraining();
      }
    }
  }

  @override
  Future<void> close() => _closing ??= _close();

  Future<void> _close() async {
    _closed = true;
    _epoch++;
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

/// Offline recognition outcome for one [ScanFrame] delivery.
///
/// Every variant carries the delivery's [arrivalId] and [modifiedAtUtc]. Only
/// [ScreenshotScanAccepted] carries an accepted catalog item ID.
sealed class ScreenshotScanOutcome {
  const ScreenshotScanOutcome({
    required this.arrivalId,
    required this.modifiedAtUtc,
  });

  /// Monotonically assigned delivery identifier from the [ScanInput].
  final int arrivalId;

  /// Source file modification time in UTC.
  final DateTime modifiedAtUtc;
}

/// One intact inspect window matched a single catalog item.
final class ScreenshotScanAccepted extends ScreenshotScanOutcome {
  /// Creates an accepted outcome.
  const ScreenshotScanAccepted({
    required super.arrivalId,
    required super.modifiedAtUtc,
    required this.itemId,
    required this.outcome,
    required this.recognition,
  });

  /// The accepted catalog item ID.
  final String itemId;

  /// The matcher acceptance carrying the winning evidence and title details.
  final OutcomeAccepted<InspectionEvidence> outcome;

  /// The full-frame recognition result that produced the winning evidence.
  final InspectionRecognised recognition;
}

/// Recognition ran on the frame, and the matcher rejected it (for example no
/// inspect window, unreadable text, or an intact catalog name tie).
final class ScreenshotScanMatchRejected extends ScreenshotScanOutcome {
  /// Creates a matcher-rejected outcome.
  const ScreenshotScanMatchRejected({
    required super.arrivalId,
    required super.modifiedAtUtc,
    required this.outcome,
    required this.recognition,
  });

  /// The matcher rejection reason and supporting details.
  final OutcomeRejected<InspectionEvidence> outcome;

  /// The full-frame recognition result handed to the matcher.
  final InspectionRecognised recognition;
}

/// Recognition refused the frame before matching (scale out of range, peak
/// overflow, multiple inspect windows, or an incomplete title).
final class ScreenshotScanJobRejected extends ScreenshotScanOutcome {
  /// Creates a job-rejected outcome.
  const ScreenshotScanJobRejected({
    required super.arrivalId,
    required super.modifiedAtUtc,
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
    required super.arrivalId,
    required super.modifiedAtUtc,
    required this.reason,
    this.code = ScanInputFailureCode.imageDecodeFailed,
  });

  /// The scan-input failure code.
  final ScanInputFailureCode code;

  /// Diagnostic reason why decoding failed.
  final String reason;
}

/// The vision worker failed, timed out, exited, or rejected the submission.
final class ScreenshotScanWorkerFailed extends ScreenshotScanOutcome {
  /// Creates a typed worker-failure outcome.
  const ScreenshotScanWorkerFailed({
    required super.arrivalId,
    required super.modifiedAtUtc,
    required this.failure,
    this.answer,
  });

  /// The typed failure reported by the vision port.
  final ScanFailure failure;

  /// The raw vision answer, when a submission was attempted.
  final VisionAnswer<InspectionRecognition>? answer;
}

/// Matcher callback matching [matchRecognitionOffUi].
typedef ScreenshotRecognitionMatcher =
    Future<RecognitionOutcome<InspectionEvidence>> Function(
      TitleMatchIndex index, {
      required InspectionRecognition? targeted,
      InspectionRecognition? fullClient,
      required GameMode mode,
    });

/// Processes one [ScanFrame] through [vision] and [index] under screenshot
/// policy, forwarding job refusals and worker failures without calling the
/// matcher.
Future<ScreenshotScanOutcome> processScreenshotFrame(
  ScanFrame frame, {
  required ScanVisionPort vision,
  required TitleMatchIndex index,
  required GameMode mode,
  ScreenshotRecognitionMatcher match = matchScreenshotRecognitionOffUi,
}) async {
  switch (frame) {
    case ScanDecodeFailedFrame(:final reason, :final code):
      return ScreenshotScanDecodeFailed(
        arrivalId: frame.arrivalId,
        modifiedAtUtc: frame.modifiedAtUtc,
        code: code,
        reason: reason,
      );
    case ScanImageFrame(:final image):
      if (vision.state == ScanWorkerState.unavailable) {
        return ScreenshotScanWorkerFailed(
          arrivalId: frame.arrivalId,
          modifiedAtUtc: frame.modifiedAtUtc,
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
      switch (answer) {
        case VisionDelivered(:final result):
          switch (result) {
            case InspectionRejected(:final reason):
              return ScreenshotScanJobRejected(
                arrivalId: frame.arrivalId,
                modifiedAtUtc: frame.modifiedAtUtc,
                reason: reason,
                recognition: result,
              );
            case InspectionRecognised():
              final outcome = await match(
                index,
                targeted: null,
                fullClient: result,
                mode: mode,
              );
              return switch (outcome) {
                OutcomeAccepted(:final match) => ScreenshotScanAccepted(
                  arrivalId: frame.arrivalId,
                  modifiedAtUtc: frame.modifiedAtUtc,
                  itemId: match.bestId!,
                  outcome: outcome,
                  recognition: result,
                ),
                OutcomeRejected() => ScreenshotScanMatchRejected(
                  arrivalId: frame.arrivalId,
                  modifiedAtUtc: frame.modifiedAtUtc,
                  outcome: outcome,
                  recognition: result,
                ),
              };
          }
        default:
          return ScreenshotScanWorkerFailed(
            arrivalId: frame.arrivalId,
            modifiedAtUtc: frame.modifiedAtUtc,
            failure: scanFailureFromVision(answer)!,
            answer: answer,
          );
      }
  }
}
