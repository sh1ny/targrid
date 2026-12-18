import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

import 'frame_bound_work.dart';
import 'frame_driving_binding.dart';

/// These tests run on the stock binding: this file is outside `test/ui`.
void main() {
  testWidgets(
    'the stock runAsync never finishes work only a frame can finish',
    (tester) async {
      expect(tester.binding, isNot(isA<FrameDrivingTestBinding>()));
      final work = FrameBoundWork();

      final result = await tester.runAsync(() {
        // Two real turns are a bound, not a wait: without a frame the work
        // cannot finish at all, so the marker always wins.
        return Future.any([work.done, Future(() => Future(() => 'no frame'))]);
      });

      expect(result, 'no frame');
      expect(await runAsyncWithFrames(tester, () => work.done), 'done');
    },
  );

  testWidgets('runAsyncWithFrames finishes it on the stock binding', (
    tester,
  ) async {
    final work = FrameBoundWork();

    final result = await runAsyncWithFrames(tester, () => work.done);

    expect(result, 'done');
  });

  testWidgets('runAsyncWithFrames refuses a call while one is in flight', (
    tester,
  ) async {
    await runAsyncWithFrames(tester, () async {
      expect(
        () => runAsyncWithFrames(tester, () async {}),
        throwsA(isA<TestFailure>()),
      );
      await Future<void>(() {});
    });

    expect(await runAsyncWithFrames(tester, () async => 2), 2);
  });

  testWidgets('runAsyncWithFrames refuses a second call made between '
      'windows, during the frame it pumps', (tester) async {
    final first = Completer<void>();
    var secondStarted = false;
    Object? refusal;

    final result = await runAsyncWithFrames(tester, () async {
      SchedulerBinding.instance
        ..addPostFrameCallback((_) {
          try {
            unawaited(
              runAsyncWithFrames(tester, () async => secondStarted = true),
            );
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

  testWidgets('runAsyncWithFrames is refused while a stock call runs', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await expectLater(
        runAsyncWithFrames(tester, () async {}),
        throwsA(isA<TestFailure>()),
      );
    });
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

  testWidgets('a call stops once the lifetime it registered has ended: it '
      'pumps no frame, drops its late error and blocks no new call', (
    tester,
  ) async {
    final binding = tester.binding;
    var counting = true;
    var frames = 0;
    addTearDown(() => counting = false);
    // Each counted frame schedules the next, so every pump draws one.
    binding.addPersistentFrameCallback((_) {
      if (!counting) return;
      frames++;
      binding.scheduleFrame();
    });
    binding.scheduleFrame();
    final stranded = Completer<int>();
    final ready = Completer<void>();

    unawaited(
      runAsyncWithFrames<int>(tester, () async {
        // Its first window closes on the turn after this one, and the test
        // body, queued here, resumes in that flush before the driver does.
        await Future<void>(() {});
        ready.complete();
        return stranded.future;
      }),
    );
    await ready.future;
    currentTestLifetime(binding).end();

    expect(await runAsyncWithFrames(tester, () async => 2), 2);
    // A pump the stranded driver had already started when its test ended
    // may still finish its frame; none starts after this point.
    final framesAtEnd = frames;
    stranded.completeError(StateError('late'));
    expect(await runAsyncWithFrames(tester, () => Future(() => 3)), 3);

    expect(frames, framesAtEnd);
    expect(tester.takeException(), isNull);
  });
}
