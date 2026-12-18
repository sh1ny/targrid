import 'dart:async';

import 'package:flutter/scheduler.dart';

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
/// Create it in the fake-async test zone. It waits for [nextRealTurn], then
/// schedules a frame and finishes in that frame's post-frame callback: the
/// shape of a read a mounted widget started. A flush of the test zone's
/// microtasks, which each stock `runAsync` call ends with, does not finish
/// it; only a pumped frame does.
final class FrameBoundWork {
  /// Starts the work in the current zone.
  FrameBoundWork() : done = nextRealTurn().then((_) => _afterNextFrame());

  static Future<String> _afterNextFrame() {
    final frame = Completer<String>();
    SchedulerBinding.instance
      ..addPostFrameCallback((_) => frame.complete('done'))
      ..scheduleFrame();
    return frame.future;
  }

  /// Completes with `'done'` once a frame has run after the real turn.
  final Future<String> done;
}
