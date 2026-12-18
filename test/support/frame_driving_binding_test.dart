import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'frame_driving_binding.dart';

/// Drives [driveWithFrames] with fakes that record each step in [events].
final class _Rig {
  final events = <String>[];
  final errors = <FlutterErrorDetails>[];
  var testIsCurrent = true;
  var mayPump = true;

  /// Runs after each pump, with the number of pumps so far.
  void Function(int pumps)? afterPump;

  /// Runs after each real turn of the loop, with the number of turns so far.
  /// The first window, which starts the callback, is not counted.
  void Function(int turns)? afterTurn;

  Future<T?> drive<T>(Future<T> Function() callback) {
    var windows = 0;
    var pumps = 0;
    return driveWithFrames(
      callback,
      inRealZone: (work) {
        events.add('window');
        final turn = ++windows - 1;
        return work().whenComplete(() {
          if (turn > 0) afterTurn?.call(turn);
        });
      },
      pump: () async {
        events.add('pump');
        afterPump?.call(++pumps);
      },
      mayPump: () => mayPump,
      testIsCurrent: () => testIsCurrent,
      onError: errors.add,
    ).whenComplete(() => events.add('done'));
  }
}

/// Whether [call] completes, with a value or an error, within [turns] real
/// event-loop turns.
///
/// A bound for a call that must never complete: everything the fakes do
/// happens within a few turns.
Future<bool> _completesWithin(Future<Object?> call, {int turns = 20}) async {
  var completed = false;
  unawaited(
    call.then((_) => completed = true, onError: (_) => completed = true),
  );
  for (var turn = 0; turn < turns && !completed; turn++) {
    await Future<void>(() {});
  }
  return completed;
}

void main() {
  test('a callback done within the first turn sees no frame', () async {
    final rig = _Rig();

    expect(await rig.drive(() async => 7), 7);
    expect(rig.events, ['window', 'done']);
  });

  test('a callback done on its first real turn sees no frame', () async {
    final rig = _Rig();

    expect(await rig.drive(() => Future(() => 8)), 8);
    expect(rig.events, ['window', 'done']);
  });

  test('pumps one frame per real turn until the callback completes', () async {
    final rig = _Rig();
    final work = Completer<int>();
    rig.afterPump = (pumps) {
      if (pumps == 3) work.complete(9);
    };

    expect(await rig.drive(() => work.future), 9);
    expect(rig.events, [
      'window',
      'pump',
      'window',
      'pump',
      'window',
      'pump',
      'window',
      'done',
    ]);
  });

  test('pumps no frame while the callback holds a guarded call', () async {
    final rig = _Rig()..mayPump = false;
    final work = Completer<int>();
    rig.afterTurn = (turns) {
      if (turns == 2) rig.mayPump = true;
    };
    rig.afterPump = (_) => work.complete(4);

    expect(await rig.drive(() => work.future), 4);
    expect(rig.events, [
      'window',
      'window',
      'window',
      'pump',
      'window',
      'done',
    ]);
  });

  test('stops pumping once its test has ended and never resumes its caller, '
      'even when the callback completes later', () async {
    final rig = _Rig();
    final work = Completer<int>();
    rig.afterPump = (pumps) {
      if (pumps == 2) rig.testIsCurrent = false;
    };
    var resumed = false;
    final caller = () async {
      await rig.drive(() => work.future);
      // A timed-out test body would make its next call here.
      resumed = true;
    }();

    expect(await _completesWithin(caller), isFalse);
    expect(rig.events, ['window', 'pump', 'window', 'pump']);

    work.complete(5);
    expect(await _completesWithin(caller), isFalse);
    expect(resumed, isFalse);
    expect(rig.events, ['window', 'pump', 'window', 'pump']);
  });

  test('drops an error that arrives after its test has ended', () async {
    final rig = _Rig();
    final work = Completer<int>();
    rig.afterPump = (_) => rig.testIsCurrent = false;

    final call = rig.drive(() => work.future);
    expect(await _completesWithin(call), isFalse);
    work.completeError(StateError('late'));
    expect(await _completesWithin(call), isFalse);
    expect(rig.errors, isEmpty);
  });

  test(
    'drops a result that arrives as its test ends and never completes',
    () async {
      final rig = _Rig();
      final work = Completer<int>();
      rig.afterTurn = (_) {
        work.complete(6);
        rig.testIsCurrent = false;
      };

      expect(await _completesWithin(rig.drive(() => work.future)), isFalse);
      expect(rig.events, ['window', 'pump', 'window']);
    },
  );

  test(
    'reports an error like the stock call and completes with null',
    () async {
      final rig = _Rig();
      final error = StateError('callback failed');

      expect(await rig.drive<int>(() async => throw error), isNull);
      expect(rig.errors, hasLength(1));
      expect(rig.errors.single.exception, same(error));
      expect(rig.errors.single.library, 'Flutter test framework');
      expect(
        rig.errors.single.context.toString(),
        'while running async test code',
      );
      expect(
        rig.errors.single.informationCollector!().single.toString(),
        'The exception was caught asynchronously.',
      );
      expect(rig.events, ['window', 'done']);
    },
  );

  test('reports a synchronous throw the same way', () async {
    final rig = _Rig();
    final error = StateError('thrown before the first await');

    expect(await rig.drive<int>(() => throw error), isNull);
    expect(rig.errors.single.exception, same(error));
    expect(
      rig.errors.single.informationCollector!().single.toString(),
      'The exception was caught synchronously.',
    );
  });

  test('each window closes before a zero-duration timer registered after it '
      'opened, and none opens once the test has ended', () async {
    final closedInTime = <bool>[];
    var windows = 0;
    var current = true;
    final stranded = Completer<int>();

    final call = driveWithFrames(
      () => stranded.future,
      inRealZone: (work) {
        // The test ends while its fourth window is open.
        if (++windows == 4) current = false;
        var closed = false;
        final window = work().whenComplete(() => closed = true);
        final probe = Completer<void>();
        Timer.run(() {
          closedInTime.add(closed);
          probe.complete();
        });
        return window.then((_) => probe.future);
      },
      pump: () async {},
      mayPump: () => true,
      testIsCurrent: () => current,
    );
    expect(await _completesWithin(call), isFalse);
    expect(windows, 4);
    expect(closedInTime, [true, true, true, true]);
  });

  group('admission', () {
    test('admits the next test at once while an ended test still holds a '
        'call, and the late completion keeps the newer admission', () async {
      final binding = Object();
      final testA = TestLifetime();
      final strandedA = Completer<int?>();
      final callA = admitFrameDriving(binding, testA, () => strandedA.future);

      testA.end();
      final testB = TestLifetime();
      final heldB = Completer<int?>();
      final callB = admitFrameDriving(binding, testB, () => heldB.future);

      strandedA.complete(1);
      expect(await callA, 1);
      expect(
        () => admitFrameDriving(binding, testB, () async => 3),
        throwsA(isA<TestFailure>()),
      );

      heldB.complete(2);
      expect(await callB, 2);
      expect(await admitFrameDriving(binding, testB, () async => 3), 3);
    });

    test('refuses a second call in the same test', () async {
      final binding = Object();
      final lifetime = TestLifetime();
      final held = Completer<int?>();
      final first = admitFrameDriving(binding, lifetime, () => held.future);

      expect(
        () => admitFrameDriving(binding, lifetime, () async => 2),
        throwsA(isA<TestFailure>()),
      );
      held.complete(1);
      expect(await first, 1);
    });
  });
}
