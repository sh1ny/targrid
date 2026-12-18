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
/// none. The test's tear-down releases the hold
/// and puts the previous `allMessagesHandler` back.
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
      return hold._release.future.then(
        (_) => forward(channel, handler, message),
      );
    };
    addTearDown(() {
      hold.release();
      messenger.allMessagesHandler = previous;
    });
    return hold;
  }

  final _release = Completer<void>();
  int _entered = 0;

  /// How many marker source reads are waiting, or waited, at this hold.
  int get entered => _entered;

  /// Lets every held read go on, in the zone that started it.
  void release() {
    if (!_release.isCompleted) _release.complete();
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
