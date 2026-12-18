import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_bound_work.dart';
import '../support/frame_driving_binding.dart';

void main() {
  testWidgets('test/ui runs with the frame-driving binding', (tester) async {
    expect(tester.binding, isA<FrameDrivingTestBinding>());
  });

  testWidgets('runAsync finishes work only a frame can finish', (tester) async {
    final work = FrameBoundWork();

    final result = await tester.runAsync(() => work.done);

    expect(result, 'done');
  });

  testWidgets('a callback done within one real turn sees no frame', (
    tester,
  ) async {
    var frames = 0;
    final binding = tester.binding;
    void expectFrame() {
      binding.addPostFrameCallback((_) => frames++);
      binding.scheduleFrame();
    }

    expectFrame();
    expect(await tester.runAsync(() async => 3), 3);
    expect(frames, 0);

    final work = FrameBoundWork();
    expect(await tester.runAsync(() => work.done), 'done');
    expect(frames, 1);
  });

  testWidgets('a callback done on its first real turn sees no frame', (
    tester,
  ) async {
    var frames = 0;
    tester.binding.addPostFrameCallback((_) => frames++);
    tester.binding.scheduleFrame();

    // The callback finishes on the event the real loop runs next, not in a
    // microtask: the first window has to last that whole turn.
    expect(await tester.runAsync(() => Future(() => 4)), 4);
    expect(frames, 0);
  });

  testWidgets('no frame is pumped while the callback holds a guarded call', (
    tester,
  ) async {
    var frames = 0;
    tester.binding.addPostFrameCallback((_) => frames++);
    tester.binding.scheduleFrame();
    final release = Completer<void>();

    final framesWhileHeld = await tester.runAsync(() async {
      final scope = TestAsyncUtils.guard<void>(() => release.future);
      // Each turn lets the driver decide whether to pump; the scope is open
      // through all of them.
      for (var turn = 0; turn < 3; turn++) {
        await Future<void>(() {});
      }
      final seen = frames;
      release.complete();
      await scope;
      return seen;
    });

    expect(framesWhileHeld, 0);
  });

  testWidgets('a callback that pumps by itself does not race the driver', (
    tester,
  ) async {
    await tester.pumpWidget(const SizedBox());

    await tester.runAsync(() async {
      await tester.pump();
      await Future<void>(() {});
      await tester.pump();
    });

    expect(tester.takeException(), isNull);
  });

  testWidgets('a second call while one is in flight is refused', (
    tester,
  ) async {
    await tester.runAsync(() async {
      expect(() => tester.runAsync(() async {}), throwsA(isA<TestFailure>()));
      expect(
        () => runAsyncWithFrames(tester, () async {}),
        throwsA(isA<TestFailure>()),
      );
    });

    expect(await tester.runAsync(() async => 1), 1);
  });

  testWidgets('a second call made between windows, during the frame the '
      'driver pumps, is refused and never starts', (tester) async {
    final first = Completer<void>();
    var secondStarted = false;
    Object? refusal;

    final result = await tester.runAsync(() async {
      SchedulerBinding.instance
        ..addPostFrameCallback((_) {
          try {
            unawaited(tester.runAsync(() async => secondStarted = true));
          } on TestFailure catch (failure) {
            refusal = failure;
          }
          first.complete();
        })
        ..scheduleFrame();
      await first.future;
      return 1;
    });

    expect(result, 1);
    expect(refusal, isA<TestFailure>());
    expect(secondStarted, isFalse);
  });

  testWidgets('an error is reported and the call completes with null', (
    tester,
  ) async {
    final error = StateError('callback failed');

    expect(await tester.runAsync<int>(() async => throw error), isNull);
    expect(tester.takeException(), same(error));
  });

  testWidgets("a test's lifetime ends in its tear-down", (tester) async {
    late final TestLifetime lifetime;
    // Added before the first call, so it runs after the lifetime's own
    // tear-down.
    addTearDown(() => expect(lifetime.ended, isTrue));

    lifetime = currentTestLifetime(tester.binding);

    expect(lifetime.ended, isFalse);
    expect(currentTestLifetime(tester.binding), same(lifetime));
  });
}
