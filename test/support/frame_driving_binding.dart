import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// A test binding whose [runAsync] pumps frames while its work waits.
///
/// `test/ui/flutter_test_config.dart` installs it for every test file under
/// `test/ui`, the plain `test` files there included. Widget tests elsewhere
/// call [runAsyncWithFrames] instead. The binding is not installed for all of
/// `test/`: creating it gives a file an HTTP override that answers 400 and an
/// asset handler, and plain `test` files outside `test/ui` keep the stock
/// environment they never asked to change.
///
/// A mounted widget starts app work, such as a local progress read or the
/// quest map lookup, in the fake-async test zone. That work only continues
/// when a frame is pumped. The stock [runAsync] pumps no frames, so a callback
/// that waits on such work never completes, and every later [runAsync] in the
/// file is refused as reentrant. The app's queues stay as they are: the test
/// harness, not the app, drives frames for work started in the test zone.
///
/// Every [runAsync] here goes through the same admission as
/// [runAsyncWithFrames]: one call at a time per binding, held by the
/// [TestLifetime] of the test that made it, so an admission whose test has
/// ended blocks nothing. A widget test that
/// must not see a frame while its callback waits lives outside `test/ui`, calls
/// the stock `tester.runAsync`, and is named with its reason in the allow list
/// of `test/tool/run_async_guard_test.dart`. There is no separate no-frames
/// entry point with an admission of its own.
class FrameDrivingTestBinding extends AutomatedTestWidgetsFlutterBinding {
  @override
  Future<T?> runAsync<T>(Future<T> Function() callback) {
    final lifetime = currentTestLifetime(this);
    return admitFrameDriving(
      this,
      lifetime,
      () => driveWithFrames(
        callback,
        inRealZone: super.runAsync,
        pump: pump,
        mayPump: () => !guardedTesterCallOpen,
        testIsCurrent: () => !lifetime.ended,
      ),
    );
  }
}

/// Runs [callback] in the real async zone and pumps frames while it waits.
///
/// This is `tester.runAsync` for work that can wait on something a mounted
/// widget started in the fake-async test zone. Under
/// [FrameDrivingTestBinding] it is the same call; under another binding it
/// drives frames the same way, as [driveWithFrames] describes, and its
/// lifetime ends with a tear-down it adds to the test.
///
/// Widget tests and shared widget helpers outside `test/ui` call this, never
/// `tester.runAsync` directly; `test/tool/run_async_guard_test.dart` checks it.
/// A test that needs the stock call is listed in that guard's allow list with
/// the reason it needs it.
/// It refuses a call made in the same test before the previous one completed.
///
/// Under another binding its windows are stock `runAsync` calls. Between two
/// windows the stock check would admit a stock `tester.runAsync`, which only
/// a file on the guard's allow list can make; the allow list does not keep
/// that call apart from a frame-driving one.
Future<T?> runAsyncWithFrames<T>(
  WidgetTester tester,
  Future<T> Function() callback,
) => switch (tester.binding) {
  final FrameDrivingTestBinding binding => binding.runAsync(callback),
  final binding => () {
    final lifetime = currentTestLifetime(binding);
    return admitFrameDriving(
      binding,
      lifetime,
      () => driveWithFrames(
        callback,
        inRealZone: binding.runAsync,
        pump: binding.pump,
        mayPump: () => !guardedTesterCallOpen,
        testIsCurrent: () => !lifetime.ended,
      ),
    );
  }(),
};

/// The span of one test, during which its frame-driving calls may pump.
///
/// It ends in a tear-down that the test's first frame-driving call adds, on
/// every binding. A call keeps the lifetime it started in. Once that
/// lifetime has ended the call pumps no more frames, never completes, no
/// longer blocks the next test's calls, never clears the next test's
/// admission when it completes, and drops its callback's late result or
/// error.
final class TestLifetime {
  bool _ended = false;

  /// Whether the test this lifetime belongs to has ended.
  bool get ended => _ended;

  /// Ends the lifetime; the binding or the test's tear-down calls it.
  @visibleForTesting
  void end() => _ended = true;
}

final _lifetimes = Expando<TestLifetime>('runAsyncWithFrames lifetime');

/// The lifetime of the test now running on [binding].
///
/// The first frame-driving call of a test creates it and adds a tear-down
/// that ends it. A call made by a later tear-down of the same test starts a
/// new lifetime, which a tear-down added then ends; test_api runs a tear-down
/// added while tear-downs run.
///
/// The next test is admitted at once, and its first window is not refused by
/// the stock check, because of three orderings: test_api waits one real
/// event-loop turn after the previous test's tear-downs before the next
/// body; the stock `runAsync` clears its in-flight task as soon as its
/// callback completes; and each window schedules its closing timer before
/// `work()` returns, while no window opens once its lifetime has ended. No
/// test here detects a change to the first two: recheck them on a
/// flutter_test or test_api upgrade.
@visibleForTesting
TestLifetime currentTestLifetime(TestWidgetsFlutterBinding binding) {
  final current = _lifetimes[binding];
  if (current != null && !current.ended) return current;
  final lifetime = TestLifetime();
  addTearDown(lifetime.end);
  _lifetimes[binding] = lifetime;
  return lifetime;
}

/// Runs [callback] like the stock `runAsync` and pumps frames while it waits.
///
/// [inRealZone] is the stock `runAsync`: each call runs its work in the real
/// zone and completes when that work does. The callback starts in the first
/// such window, exactly where the stock call starts it, and that window closes
/// when the callback completes or after one real event-loop turn, whichever is
/// first. A callback that completes within that turn sees no frame.
///
/// Otherwise each round pumps one frame with [pump] and then gives the real
/// event loop one turn, until the callback completes. A round pumps no frame
/// while [mayPump] is false, which is while a guarded tester call the callback
/// made, such as `tester.pump`, is still running.
///
/// The driver cannot tell when its own frame resumes the callback. A callback
/// that awaits something the frame completes, such as work a mounted widget
/// started or a post-frame callback, can resume while the driver's pump still
/// holds its guard. A guarded tester call it makes in that step, such as
/// `tester.pump`, then fails with a guarded function conflict: a reported
/// error, not a hang. Pump after the call instead, or after a real-zone
/// `await` such as `Future(() {})`, by which time that guard has closed.
///
/// [testIsCurrent] is checked before each pump and each window. Once the test
/// that started the call has ended, for example after it timed out, the call
/// stops and never completes, and a later result of the callback is dropped.
/// The body of a timed-out test that awaits the call therefore never resumes,
/// so it cannot make another call that would start a lifetime the next test
/// then inherits.
///
/// Stopping the driver does not cancel [callback]. A callback that drives the
/// tester itself, such as one that pumps after a real-zone `await`, can still
/// do so after its test has ended, and the next test can then see its
/// effects. A timed-out test leaves such a callback, and so does a caller
/// that does not await the call: await every frame-driving call, since
/// nothing detects one left behind.
///
/// An error from [callback] while its test runs goes to [onError], by default
/// [FlutterError.reportError] with the stock call's library, context and
/// hint on whether it was caught synchronously or asynchronously, and
/// the call then completes with `null`, as the stock call does. An error that
/// arrives after the test ended is dropped, so it is never reported against
/// the next test, and the call does not complete.
@visibleForTesting
Future<T?> driveWithFrames<T>(
  Future<T> Function() callback, {
  required Future<void> Function(Future<void> Function() work) inRealZone,
  required Future<void> Function() pump,
  required bool Function() mayPump,
  required bool Function() testIsCurrent,
  void Function(FlutterErrorDetails details) onError = FlutterError.reportError,
}) async {
  var done = false;
  T? value;
  await inRealZone(() {
    var caughtSynchronously = false;
    Future<T> started;
    try {
      started = callback();
    } catch (error, stack) {
      caughtSynchronously = true;
      started = Future<T>.error(error, stack);
    }
    final work = started
        .then<void>(
          (result) => value = result,
          onError: (Object error, StackTrace stack) {
            if (!testIsCurrent()) return;
            onError(
              FlutterErrorDetails(
                exception: error,
                stack: stack,
                library: 'Flutter test framework',
                context: ErrorDescription('while running async test code'),
                informationCollector: () => [
                  ErrorHint(
                    caughtSynchronously
                        ? 'The exception was caught synchronously.'
                        : 'The exception was caught asynchronously.',
                  ),
                ],
              ),
            );
          },
        )
        .whenComplete(() => done = true);
    return Future.any([work, Future<void>(() {})]);
  });
  while (!done) {
    if (!testIsCurrent()) return Completer<T?>().future;
    if (mayPump()) await pump();
    if (!testIsCurrent()) return Completer<T?>().future;
    await inRealZone(() => Future<void>(() {}));
  }
  return testIsCurrent() ? value : Completer<T?>().future;
}

/// The admission each binding's in-flight frame-driving call holds.
final _admissions = Expando<_Admission>('runAsyncWithFrames admission');

final class _Admission {
  _Admission(this.lifetime);

  final TestLifetime lifetime;
}

/// Admits one frame-driving call at a time per test on [binding], as the
/// stock `runAsync` does, and runs [drive] for it.
///
/// A call still in flight from a test whose [lifetime] has ended does not
/// block the next test, and when it completes it does not clear the newer
/// call's admission. A refused call fails the test like the stock call.
@visibleForTesting
Future<T?> admitFrameDriving<T>(
  Object binding,
  TestLifetime lifetime,
  Future<T?> Function() drive,
) {
  final held = _admissions[binding];
  if (held != null && !held.lifetime.ended) {
    fail(
      'Reentrant call to runAsync() denied.\n'
      'runAsync() was called, then before its future completed, it was '
      'called again. You must wait for the first returned future to complete '
      'before calling runAsync() again.',
    );
  }
  final admission = _Admission(lifetime);
  _admissions[binding] = admission;
  return drive().whenComplete(() {
    if (identical(_admissions[binding], admission)) _admissions[binding] = null;
  });
}

/// Whether a guarded tester call has started and not yet finished.
///
/// [TestAsyncUtils] has no query for its open scopes; its check that every
/// scope is closed throws when one is open. A test pins both answers, so a
/// flutter_test change to that check fails it at once instead of leaving
/// every driver unable to pump.
@visibleForTesting
bool get guardedTesterCallOpen {
  try {
    TestAsyncUtils.verifyAllScopesClosed();
    return false;
  } on FlutterError {
    return true;
  }
}
