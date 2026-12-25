import 'dart:async';

import 'package:targrid/application/scan_result.dart';
import 'package:targrid/data/vision/inspection_recognition.dart';
import 'package:targrid/data/vision/vision_image.dart';
import 'package:targrid/data/vision/vision_job.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/title_matching.dart';

/// An ordered record of what the fakes were asked to do.
typedef ScanEventLog = List<String>;

/// An append-only list whose entries can be awaited by index, so a test waits
/// for a call to arrive instead of sleeping.
final class CallLog<T> {
  final List<T> items = [];
  final List<(int, Completer<T>)> _waiters = [];

  int get length => items.length;

  T operator [](int index) => items[index];

  void add(T item) {
    items.add(item);
    for (final waiter in List.of(_waiters)) {
      if (items.length > waiter.$1) {
        _waiters.remove(waiter);
        waiter.$2.complete(items[waiter.$1]);
      }
    }
  }

  /// Completes with the entry at [index] once it exists.
  Future<T> at(int index) {
    if (items.length > index) return Future.value(items[index]);
    final done = Completer<T>();
    _waiters.add((index, done));
    return done.future;
  }
}

/// One owned image submitted to the fake vision service; the test answers it.
final class FakeVisionImageCall {
  FakeVisionImageCall(this.image, this.request);

  final VisionImage image;
  final InspectionRequest request;
  final Completer<VisionAnswer<InspectionRecognition>> _answer =
      Completer<VisionAnswer<InspectionRecognition>>();

  bool get isAnswered => _answer.isCompleted;

  /// Answers with [answer].
  void answer(VisionAnswer<InspectionRecognition> answer) {
    if (_answer.isCompleted) return;
    _answer.complete(answer);
  }

  /// Delivers [result] with the given worker stamps.
  void deliver(
    InspectionRecognition result, {
    int submitted = 0,
    int started = 0,
    int finished = 0,
  }) => answer(
    VisionDelivered<InspectionRecognition>(
      result,
      submittedQpc: submitted,
      startedQpc: started,
      finishedQpc: finished,
    ),
  );
}

/// One match request; the test completes it.
final class FakeMatchCall {
  FakeMatchCall({
    required this.index,
    required this.targeted,
    required this.fullClient,
    required this.mode,
  });

  final TitleMatchIndex index;
  final InspectionRecognition? targeted;
  final InspectionRecognition? fullClient;
  final GameMode mode;
  final Completer<RecognitionOutcome<InspectionEvidence>> _result =
      Completer<RecognitionOutcome<InspectionEvidence>>();

  bool get isCompleted => _result.isCompleted;

  /// Completes the match with [outcome].
  void complete(RecognitionOutcome<InspectionEvidence> outcome) =>
      _result.complete(outcome);
}

/// A hand-written matcher whose every request is held until completed.
final class FakeScanMatcher {
  final CallLog<FakeMatchCall> calls = CallLog<FakeMatchCall>();

  Future<RecognitionOutcome<InspectionEvidence>> call(
    TitleMatchIndex index, {
    required InspectionRecognition? targeted,
    InspectionRecognition? fullClient,
    required GameMode mode,
  }) {
    final entry = FakeMatchCall(
      index: index,
      targeted: targeted,
      fullClient: fullClient,
      mode: mode,
    );
    calls.add(entry);
    return entry._result.future;
  }
}

/// A hand-written [ScreenshotVisionPort]. `start` and `close` can be held.
///
/// Like the real service, closing while a start is held completes that start
/// with a failure, and a closed worker reports its exit. Submitted images wait
/// for the test to answer them; `invalidate` and `close` answer every waiting
/// request at once.
final class FakeScanVision implements ScreenshotVisionPort {
  FakeScanVision(this.events, {this.name = 'vision'});

  final ScanEventLog events;
  final String name;

  /// Result of `start` when no [startGate] holds it.
  ScanFailure? startResult;

  /// When set, `start` completes only when this does.
  Completer<ScanFailure?>? startGate;

  /// When set, `close` completes only when this does, with its value.
  /// Closing still releases a held start, as the real service does.
  Completer<ScanFailure?>? closeGate;

  /// Whether a held `close` is answered by an exit report.
  bool exitOnClose = true;

  /// Completes once `start` was called.
  final Completer<void> startEntered = Completer<void>();

  /// Every owned image submitted, in order.
  final CallLog<FakeVisionImageCall> imageCalls =
      CallLog<FakeVisionImageCall>();

  int startCalls = 0;
  int closeCalls = 0;
  int invalidations = 0;

  /// Whether `invalidate` answers the waiting requests at once. A test turns
  /// this off to keep an invalidated job running past the invalidation.
  bool answerOnInvalidate = true;
  ScanWorkerState _state = ScanWorkerState.idle;
  final Completer<void> _exit = Completer<void>();

  @override
  ScanFailure? unavailableReason;

  /// The worker exits by itself (a crash), with [reason].
  void crash(ScanFailure reason) {
    unavailableReason = reason;
    _state = ScanWorkerState.unavailable;
    if (!_exit.isCompleted) _exit.complete();
  }

  @override
  ScanWorkerState get state => _state;

  @override
  Future<void> get workerExit => _exit.future;

  @override
  Future<ScanFailure?> start() {
    startCalls++;
    events.add('$name.start');
    _state = ScanWorkerState.starting;
    if (!startEntered.isCompleted) startEntered.complete();
    final gate = startGate;
    if (gate != null) return gate.future;
    _state = ScanWorkerState.ready;
    return Future.value(startResult);
  }

  @override
  Future<VisionAnswer<InspectionRecognition>> submitImage(
    VisionImage image,
    InspectionRequest request,
  ) {
    final invalid = image.validate();
    if (invalid != null) {
      return Future.value(
        VisionInvalidInput<InspectionRecognition>(0, invalid.reason),
      );
    }
    events.add('$name.submitImage');
    final call = FakeVisionImageCall(image, request);
    imageCalls.add(call);
    return call._answer.future;
  }

  @override
  void invalidate() {
    invalidations++;
    events.add('$name.invalidate');
    if (!answerOnInvalidate) return;
    for (final call in imageCalls.items) {
      call.answer(const VisionInvalidated<InspectionRecognition>(0));
    }
  }

  @override
  Future<ScanFailure?> close() {
    closeCalls++;
    events.add('$name.close');
    _state = ScanWorkerState.closing;
    for (final call in imageCalls.items) {
      call.answer(const VisionClosed<InspectionRecognition>(0));
    }
    final gate = startGate;
    if (gate != null && !gate.isCompleted) {
      gate.complete(
        const ScanFailure(ScanFailureCode.visionStartFailed, 'Service closed.'),
      );
    }
    Future<ScanFailure?> finish() async {
      _state = ScanWorkerState.closed;
      if (exitOnClose && !_exit.isCompleted) _exit.complete();
      return null;
    }

    final hold = closeGate;
    if (hold == null) return finish();
    return hold.future.then((failure) async {
      await finish();
      return failure;
    });
  }
}
