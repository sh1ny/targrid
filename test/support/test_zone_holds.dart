import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:targrid/application/settings_controller.dart';
import 'package:targrid/application/task_log_progress_controller.dart';
import 'package:targrid/maps/map_source_identity.dart';

import 'frame_bound_work.dart';

/// Holds the quest map read the shell starts in the test zone when it mounts.
///
/// The shell reads the active map pack's marker source through `rootBundle`
/// as soon as it is built, in the fake-async test zone. This hold makes that
/// read wait at the asset channel until [release], so a test can call
/// `tester.runAsync` while the read is still pending: the order that left a
/// `runAsync` callback waiting on the shared read forever in CI.
///
/// Install it before the shell is pumped. Every other message on every
/// channel, assets and non-asset channels alike, and the held read after
/// [release], goes on to the previous `allMessagesHandler`, else to the
/// channel's handler, or to the messenger's delegate when the channel has
/// none. The test's tear-down puts the previous `allMessagesHandler` back.
/// If the test ended before [release], for example because it failed first,
/// the tear-down answers each held read with no data at once, so no message
/// stays pending once the test zone is gone.
final class QuestMapReadHold {
  QuestMapReadHold._();

  /// Installs the hold on [tester]'s binary messenger until the test ends.
  factory QuestMapReadHold.install(WidgetTester tester) {
    final hold = QuestMapReadHold._();
    final messenger = tester.binding.defaultBinaryMessenger;
    final previous = messenger.allMessagesHandler;
    messenger.allMessagesHandler = (channel, handler, message) {
      final forward =
          previous ??
          (channel, handler, message) => handler != null
              ? handler(message)
              : messenger.delegate.send(channel, message);
      if (channel != 'flutter/assets' ||
          message == null ||
          !_isMarkerSource(message)) {
        return forward(channel, handler, message);
      }
      hold._entered++;
      if (hold._released) return forward(channel, handler, message);
      final reply = Completer<ByteData?>.sync();
      hold._held.add(() {
        try {
          reply.complete(forward(channel, handler, message));
        } catch (error, stack) {
          reply.completeError(error, stack);
        }
      });
      hold._dropped.add(() => reply.complete(null));
      return reply.future;
    };
    addTearDown(() {
      if (!hold._released) {
        hold._released = true;
        for (final drop in hold._dropped) {
          drop();
        }
      }
      messenger.allMessagesHandler = previous;
    });
    return hold;
  }

  final _held = <void Function()>[];
  final _dropped = <void Function()>[];
  var _released = false;
  int _entered = 0;

  /// How many marker source reads are waiting, or waited, at this hold.
  int get entered => _entered;

  /// Lets every held read go on to its handler.
  ///
  /// A handler that throws fails only the read it was given; the other held
  /// reads still go on.
  void release() {
    if (_released) return;
    _released = true;
    for (final forward in _held) {
      forward();
    }
  }

  static bool _isMarkerSource(ByteData message) => utf8
      .decode(
        message.buffer.asUint8List(
          message.offsetInBytes,
          message.lengthInBytes,
        ),
      )
      .endsWith(mapSourceEvidencePath);
}

/// Queues a progress operation from the fake-async test zone that ends after
/// the next real event-loop turn.
///
/// The operation, and every progress read or write queued after it, can only
/// finish once a frame runs the test zone's microtasks. It stands in for a
/// progress read a mounted widget queued just before the test calls
/// `tester.runAsync`. Returns the operation's future.
Future<void> queueProgressInTestZone(TaskLogProgressController progress) =>
    progress.enqueueProgress(nextRealTurn);

/// Holds the settings writer's turn from the fake-async test zone until the
/// next real event-loop turn, without writing anything.
///
/// Every settings write queued after it can only start once a frame runs the
/// test zone's microtasks. It stands in for a settings write a widget started
/// just before the test calls `tester.runAsync`. Completes with `true` when
/// the hold had the writer's turn.
Future<bool?> holdSettingsWriterInTestZone(SettingsController settings) =>
    settings.rebindScanKey(settings.settings.scanHotkey, (_, _) async {
      await nextRealTurn();
      return true;
    });
