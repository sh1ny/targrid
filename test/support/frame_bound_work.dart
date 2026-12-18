import 'dart:async';

/// Completes on the next real event-loop turn, from outside the test zone.
///
/// Work in the fake-async test zone that awaits it can only go on after a
/// frame or a flush runs the test zone's microtasks. This is an ordering
/// signal, not a wait for time to pass.
///
/// The forced-order holds in `test_zone_holds.dart` depend on it crossing a
/// real turn. A future that completes within the same microtask flush leaves
/// nothing waiting for a frame, and the tests that use the holds would then
/// pass on the stock binding too.
Future<void> nextRealTurn() {
  final turn = Completer<void>();
  Zone.root.run(() => Timer.run(turn.complete));
  return turn.future;
}

/// Work that only a frame can finish.
///
/// Create it in the fake-async test zone. It waits for [nextRealTurn], so
/// [done] continues in the test zone after a real event arrives, and only a
/// frame then runs it: the shape of a read a mounted widget started.
final class FrameBoundWork {
  /// Starts the work in the current zone.
  FrameBoundWork() : done = nextRealTurn().then((_) => 'done');

  /// Completes with `'done'` once a frame has run after the real turn.
  final Future<String> done;
}
