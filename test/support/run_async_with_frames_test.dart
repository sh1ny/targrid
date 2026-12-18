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
}
