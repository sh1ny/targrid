import 'dart:async';
import 'dart:io';

import 'package:targrid/application/recycle_port.dart';
import 'package:targrid/application/screenshot_cleanup_controller.dart';
import 'package:targrid/application/screenshot_intake.dart';
import 'package:targrid/application/settings_controller.dart';
import 'package:targrid/data/screenshot_directory_watcher.dart';
import 'package:targrid/data/screenshot_folder_lister.dart';
import 'package:targrid/domain/map_session.dart';
import 'package:targrid/domain/raid_lifecycle.dart';
import 'package:targrid/domain/screenshot_cleanup.dart';
import 'package:targrid/domain/settings.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_recycle_port.dart';

final _now = DateTime(2026, 11, 22, 14, 30);
const _base = '2026-11-22[14-05]_-120.5, 2.1, 33.4_0, 0.70711, 0, 0.70711';

LogRecordId _id(int value) =>
    LogRecordId('session', LogFile.application, value);
Raid _raid(
  int id, {
  DateTime? end,
  RaidEndCause cause = RaidEndCause.raidExit,
}) => Raid(
  mapId: null,
  mode: null,
  queueTime: null,
  startTime: _now.subtract(const Duration(minutes: 30)),
  startId: _id(id),
  entry: RaidEntry.noQueue,
  endTime: end ?? _now,
  endCause: cause,
);

class _Lifecycle {
  final _stream = StreamController<RaidTransition>.broadcast(sync: true);
  Stream<RaidTransition> get transitions => _stream.stream;
  void emit(RaidTransition transition) => _stream.add(transition);
  void end(Raid raid) =>
      emit(RaidEndedTransition(raid.startId, raid.endTime!, raid));
  void reduceEvents(Iterable<GameLogEvent> events) {
    var current = RaidLifecycleState.initial;
    for (final event in events) {
      final (next, transitions) = reduce(current, event);
      current = next;
      transitions.forEach(emit);
    }
  }

  void dispose() => unawaited(_stream.close());
}

class _Settings extends ChangeNotifier implements SettingsController {
  bool enabled = true;
  String screenshotDirectory = '';
  @override
  AppSettings get settings => AppSettings(
    cleanUpRaidScreenshots: enabled,
    screenshotDirectory: screenshotDirectory,
  );
  void setEnabled(bool value) {
    enabled = value;
    notifyListeners();
  }

  void setScreenshotDirectory(String value) {
    screenshotDirectory = value;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Harness {
  _Harness({
    int count = 1,
    bool enabled = true,
    Future<bool> Function(LogRecordId)? claim,
  }) {
    final claimed = <LogRecordId>{};
    settings.enabled = enabled;
    entries = List.generate(
      count,
      (i) => ScreenshotEntry(
        name: '${_base}_${i + 1}.png',
        isFile: true,
        isLink: false,
        modified: _now.subtract(const Duration(minutes: 1)),
      ),
    );
    controller = ScreenshotCleanupController(
      transitions: lifecycle.transitions,
      settings: settings,
      folder: () async => folder,
      listFolder: (path) async {
        listed.add(path);
        if (heldListing case final held?) return held.future;
        return listing ?? ScreenshotFolderListed(entries);
      },
      claim: claim ?? ((id) async => claimed.add(id)),
      recycle: recycle,
      clock: () => now,
      backstop: (_) => const Duration(seconds: 2),
      cancelWait: const Duration(seconds: 3),
    );
    now = _now;
  }
  final lifecycle = _Lifecycle();
  final settings = _Settings();
  final recycle = FakeRecyclePort();
  DateTime now = _now.subtract(const Duration(hours: 1));
  final listed = <String>[];
  late List<ScreenshotEntry> entries;
  ScreenshotFolderListing? listing;
  Completer<ScreenshotFolderListing>? heldListing;
  String folder = 'first';
  late ScreenshotCleanupController controller;
  void close() {
    controller.dispose();
    lifecycle.dispose();
    settings.dispose();
  }
}

void main() {
  test(
    'screenshot-cleanup: A live raid ends',
    () => fakeAsync((async) {
      final h = _Harness();
      expect(h.controller.lastResult, isNull);
      h.lifecycle.end(_raid(1));
      async.flushMicrotasks();
      expect(h.recycle.calls, hasLength(1));
      h.recycle.calls.single.complete();
      async.flushMicrotasks();
      expect(h.controller.lastResult!.moved, 1);
      h.close();
    }),
  );

  test(
    'screenshot-cleanup: A raid ended by a client restart',
    () => fakeAsync((async) {
      final h = _Harness();
      final old = _now.subtract(const Duration(minutes: 2));
      h.entries = [
        ScreenshotEntry(
          name: '${_base}_1.png',
          isFile: true,
          isLink: false,
          modified: _now.subtract(const Duration(minutes: 3)),
        ),
        ScreenshotEntry(
          name: '${_base}_2.png',
          isFile: true,
          isLink: false,
          modified: _now.subtract(const Duration(minutes: 1)),
        ),
      ];
      h.lifecycle.reduceEvents([
        RaidStarted(_id(1), _now.subtract(const Duration(minutes: 30))),
        SessionFolderChanged('stale-restart', old),
        ProfileSelected(_id(3), old),
        QueueEntered(_id(10), old),
      ]);
      async.flushMicrotasks();
      expect(h.recycle.calls, isEmpty);
      h.lifecycle.reduceEvents([
        RaidStarted(_id(2), _now.subtract(const Duration(minutes: 30))),
        SessionFolderChanged('live-restart', old),
        ProfileSelected(_id(4), old),
        QueueEntered(_id(11), _now),
      ]);
      async.flushMicrotasks();
      expect(h.recycle.calls, hasLength(1));
      expect(h.recycle.calls.single.names, ['${_base}_1.png']);
      h.recycle.calls.single.complete();
      async.flushMicrotasks();
      h.close();
    }),
  );

  test(
    'screenshot-cleanup: Raid ending logged in the future',
    () => fakeAsync((async) {
      final h = _Harness();
      h.lifecycle.end(_raid(1, end: _now.add(const Duration(milliseconds: 1))));
      async.flushMicrotasks();
      expect(h.listed, isEmpty);
      expect(h.recycle.calls, isEmpty);
      h.close();
    }),
  );

  test(
    'screenshot-cleanup: Restart queue logged in the future',
    () => fakeAsync((async) {
      final h = _Harness();
      h.lifecycle.end(_raid(1, end: _now, cause: RaidEndCause.clientRestart));
      h.lifecycle.emit(
        QueueEnteredTransition(
          _id(2),
          _now.add(const Duration(milliseconds: 1)),
        ),
      );
      h.lifecycle.emit(QueueEnteredTransition(_id(3), _now));
      async.flushMicrotasks();
      expect(h.listed, isEmpty);
      expect(h.recycle.calls, isEmpty);
      h.close();
    }),
  );

  test(
    'screenshot-cleanup: Actual restart ending logged in the future',
    () => fakeAsync((async) {
      final h = _Harness();
      h.lifecycle.end(
        _raid(
          1,
          end: _now.add(const Duration(milliseconds: 1)),
          cause: RaidEndCause.clientRestart,
        ),
      );
      h.lifecycle.emit(QueueEnteredTransition(_id(2), _now));
      async.flushMicrotasks();
      expect(h.listed, isEmpty);
      expect(h.recycle.calls, isEmpty);
      h.close();
    }),
  );

  test(
    'screenshot-cleanup: Replay at start-up',
    () => fakeAsync((async) {
      final h = _Harness();
      h.lifecycle.end(
        _raid(1, end: _now.subtract(const Duration(seconds: 31))),
      );
      async.flushMicrotasks();
      expect(h.recycle.calls, isEmpty);
      expect(h.controller.lastResult, isNull);
      h.close();
    }),
  );

  test(
    'screenshot-cleanup: Switched on after the raid ended',
    () => fakeAsync((async) {
      final h = _Harness(enabled: false);
      final earlier = _now.subtract(const Duration(seconds: 1));
      h.settings.setEnabled(true);
      h.lifecycle.end(_raid(1, end: earlier));
      h.lifecycle.end(
        _raid(2, end: earlier, cause: RaidEndCause.clientRestart),
      );
      h.lifecycle.emit(QueueEnteredTransition(_id(10), _now));
      async.flushMicrotasks();
      expect(h.recycle.calls, isEmpty);
      expect(h.controller.lastResult, isNull);
      h.close();
    }),
  );

  test(
    'screenshot-cleanup: Matching aborted',
    () => fakeAsync((async) {
      final h = _Harness();
      h.lifecycle.emit(MatchingAbortedTransition(_id(1), _now));
      async.flushMicrotasks();
      expect(h.recycle.calls, isEmpty);
      expect(h.controller.lastResult, isNull);
      h.close();
    }),
  );

  test(
    'screenshot-cleanup: The same raid ends again',
    () => fakeAsync((async) {
      final h = _Harness();
      final raid = _raid(1);
      h.lifecycle.end(raid);
      h.lifecycle.end(raid);
      async.flushMicrotasks();
      expect(h.recycle.calls, hasLength(1));
      h.recycle.calls.single.complete();
      async.flushMicrotasks();
      h.lifecycle.end(raid);
      async.flushMicrotasks();
      expect(h.recycle.calls, hasLength(1));
      h.close();
    }),
  );

  test(
    'reconnect with the same start identity is cleaned once',
    () => fakeAsync((async) {
      final h = _Harness();
      final start = _now.subtract(const Duration(minutes: 30));
      final restart = _now.subtract(const Duration(minutes: 3));
      h.lifecycle.reduceEvents([
        RaidStarted(_id(1), start),
        SessionFolderChanged('reconnect', restart),
        ProfileSelected(_id(3), restart),
        RaidRejoined(_id(4), restart, 'MatchWait', 'bigmap', 'customs'),
        RaidStarted(_id(5), restart),
        RaidExit(_id(6), _now),
      ]);
      async.flushMicrotasks();
      h.recycle.calls.single.complete();
      async.flushMicrotasks();
      h.lifecycle.end(_raid(1));
      async.flushMicrotasks();
      expect(h.recycle.calls, hasLength(1));
      h.close();
    }),
  );

  test(
    'held restart ending is discarded when the next transition is not a queue',
    () => fakeAsync((async) {
      final h = _Harness();
      h.lifecycle.end(_raid(1, cause: RaidEndCause.clientRestart));
      h.lifecycle.emit(MatchingAbortedTransition(_id(2), _now));
      h.lifecycle.emit(QueueEnteredTransition(_id(3), _now));
      async.flushMicrotasks();
      expect(h.recycle.calls, isEmpty);
      h.close();
    }),
  );

  test(
    'screenshot-cleanup: Every file moves',
    () => fakeAsync((async) {
      final h = _Harness(count: 3);
      h.lifecycle.end(_raid(1));
      async.flushMicrotasks();
      h.recycle.calls.single.complete();
      async.flushMicrotasks();
      expect(h.controller.lastResult!.moved, 3);
      expect(h.controller.lastResult!.notMoved, 0);
      h.close();
    }),
  );

  test(
    'screenshot-cleanup: The Recycle Bin cannot take a file',
    () => fakeAsync((async) {
      final h = _Harness(count: 2);
      h.lifecycle.end(_raid(1));
      async.flushMicrotasks();
      final call = h.recycle.calls.single;
      call.complete({call.names.first: const RecycleNotRecyclable()});
      async.flushMicrotasks();
      expect(h.controller.lastResult!.moved, 1);
      expect(h.controller.lastResult!.notMoved, 1);
      h.close();
    }),
  );

  test(
    'screenshot-cleanup: The recycle call fails',
    () => fakeAsync((async) {
      final h = _Harness(count: 2);
      h.lifecycle.end(_raid(1));
      async.flushMicrotasks();
      h.recycle.calls.single.completion.complete(const RecycleCallFailure());
      async.flushMicrotasks();
      expect(h.controller.lastResult!.moved, 0);
      expect(h.controller.lastResult!.notMoved, 2);
      h.close();
    }),
  );

  test(
    'invalid acknowledgement leaves move counts unconfirmed',
    () => fakeAsync((async) {
      final h = _Harness(count: 2);
      h.lifecycle.end(_raid(1));
      async.flushMicrotasks();
      h.recycle.calls.single.completion.complete(const RecycleUnknownOutcome());
      async.flushMicrotasks();
      expect(h.controller.lastResult!.notMoved, 0);
      expect(h.controller.lastResult!.unconfirmed, 2);
      h.close();
    }),
  );

  test(
    'claim failure leaves all files alone',
    () => fakeAsync((async) {
      final h = _Harness(claim: (_) async => throw StateError('unwritable'));
      h.lifecycle.end(_raid(1));
      async.flushMicrotasks();
      expect(h.recycle.calls, isEmpty);
      expect(h.controller.lastResult!.claimFailed, isTrue);
      h.close();
    }),
  );

  test(
    'screenshot-cleanup: One file is locked',
    () => fakeAsync((async) {
      final h = _Harness(count: 2);
      h.lifecycle.end(_raid(1));
      async.flushMicrotasks();
      final call = h.recycle.calls.single;
      call.complete({call.names.first: const RecycleFailed()});
      async.flushMicrotasks();
      expect(h.controller.lastResult!.moved, 1);
      expect(h.controller.lastResult!.notMoved, 1);
      h.close();
    }),
  );

  test(
    'screenshot-cleanup: A file vanished before the move',
    () => fakeAsync((async) {
      final h = _Harness(count: 2);
      h.lifecycle.end(_raid(1));
      async.flushMicrotasks();
      final call = h.recycle.calls.single;
      call.complete({call.names.first: const RecycleMissing()});
      async.flushMicrotasks();
      expect(h.controller.lastResult!.moved, 1);
      expect(h.controller.lastResult!.notMoved, 0);
      h.close();
    }),
  );

  test(
    'screenshot-cleanup: The folder changed during the raid',
    () => fakeAsync((async) {
      final h = _Harness();
      h.folder = 'changed';
      h.lifecycle.end(_raid(1));
      async.flushMicrotasks();
      expect(h.listed, ['changed']);
      expect(h.recycle.calls.single.folder, 'changed');
      h.recycle.calls.single.complete();
      async.flushMicrotasks();
      h.close();
    }),
  );

  test(
    'screenshot-cleanup: Two raids end close together',
    () => fakeAsync((async) {
      final h = _Harness();
      h.lifecycle.end(_raid(1));
      async.flushMicrotasks();
      h.lifecycle.end(_raid(2));
      async.flushMicrotasks();
      expect(h.recycle.calls, hasLength(1));
      h.folder = 'second';
      h.recycle.calls[0].complete();
      async.flushMicrotasks();
      expect(h.recycle.calls, hasLength(2));
      expect(h.recycle.calls[1].folder, 'second');
      h.recycle.calls[1].complete();
      async.flushMicrotasks();
      h.close();
    }),
  );

  test(
    'screenshot-cleanup: Switched off while a cleanup waits',
    () => fakeAsync((async) {
      final h = _Harness();
      h.lifecycle.end(_raid(1));
      async.flushMicrotasks();
      h.lifecycle.end(_raid(2));
      h.settings.setEnabled(false);
      h.recycle.calls[0].complete();
      async.flushMicrotasks();
      expect(h.recycle.calls, hasLength(1));
      expect(h.controller.lastResult!.moved, 1);
      h.close();
    }),
  );

  test(
    'opt-out during preparation prevents dispatch',
    () => fakeAsync((async) {
      final h = _Harness();
      final listing = h.heldListing = Completer<ScreenshotFolderListing>();
      h.lifecycle.end(_raid(1));
      async.flushMicrotasks();
      expect(h.listed, ['first']);
      h.settings.setEnabled(false);
      h.settings.setEnabled(true);
      listing.complete(ScreenshotFolderListed(h.entries));
      async.flushMicrotasks();
      expect(h.recycle.calls, isEmpty);
      h.close();
    }),
  );

  test(
    'screenshot-cleanup: Blackgrid closes during a cleanup',
    () => fakeAsync((async) {
      final h = _Harness();
      var notifications = 0;
      h.controller.addListener(() => notifications++);
      h.lifecycle.end(_raid(1));
      async.flushMicrotasks();
      h.lifecycle.end(_raid(2));
      h.controller.dispose();
      expect(h.recycle.cancellations, 1);
      h.recycle.calls[0].complete();
      async.flushMicrotasks();
      expect(h.recycle.calls, hasLength(1));
      expect(notifications, 0);
      h.lifecycle.dispose();
      h.settings.dispose();
    }),
  );

  test(
    'screenshot-cleanup: Too many cleanups waiting',
    () => fakeAsync((async) {
      final h = _Harness();
      h.lifecycle.end(_raid(1));
      async.flushMicrotasks();
      for (var i = 2; i <= 6; i++) {
        h.lifecycle.end(_raid(i));
      }
      h.recycle.calls[0].complete();
      async.flushMicrotasks();
      expect(h.controller.lastResult!.skippedRaids, 1);
      for (var i = 1; i < 5; i++) {
        expect(h.recycle.calls, hasLength(i + 1));
        h.recycle.calls[i].complete();
        async.flushMicrotasks();
      }
      expect(h.recycle.calls, hasLength(5));
      h.close();
    }),
  );

  test(
    'screenshot-cleanup: The folder is missing',
    () => fakeAsync((async) {
      final h = _Harness();
      h.listing = const ScreenshotFolderMissing();
      h.lifecycle.end(_raid(1));
      async.flushMicrotasks();
      expect(h.controller.lastResult!.folderUnreadable, isTrue);
      expect(h.recycle.calls, isEmpty);
      h.close();
    }),
  );

  test(
    'unreadable and empty folders and no matches are reported',
    () => fakeAsync((async) {
      final h = _Harness();
      h.listing = const ScreenshotFolderUnreadable();
      h.lifecycle.end(_raid(1));
      async.flushMicrotasks();
      expect(h.controller.lastResult!.folderUnreadable, isTrue);
      h.folder = '';
      h.lifecycle.end(_raid(2));
      async.flushMicrotasks();
      expect(h.controller.lastResult!.folderUnreadable, isTrue);
      h.folder = 'first';
      h.listing = const ScreenshotFolderListed([]);
      h.lifecycle.end(_raid(3));
      async.flushMicrotasks();
      expect(h.controller.lastResult!.noScreenshots, isTrue);
      expect(h.recycle.calls, isEmpty);
      h.close();
    }),
  );

  test(
    'batches at most 64 names serially',
    () => fakeAsync((async) {
      final h = _Harness(count: 130);
      h.lifecycle.end(_raid(1));
      async.flushMicrotasks();
      expect(h.recycle.calls.single.names, hasLength(64));
      h.recycle.calls[0].complete();
      async.flushMicrotasks();
      expect(h.recycle.calls[1].names, hasLength(64));
      h.recycle.calls[1].complete();
      async.flushMicrotasks();
      expect(h.recycle.calls[2].names, hasLength(2));
      h.recycle.calls[2].complete();
      async.flushMicrotasks();
      expect(h.controller.lastResult!.moved, 130);
      h.close();
    }),
  );

  test(
    'screenshot-cleanup: The recycle call does not answer',
    () => fakeAsync((async) {
      final h = _Harness(count: 65);
      h.lifecycle.end(_raid(1));
      async.flushMicrotasks();
      h.lifecycle.end(_raid(2));
      async.elapse(const Duration(seconds: 2));
      async.flushMicrotasks();
      expect(h.recycle.cancellations, 1);
      expect(h.recycle.calls, hasLength(1));
      expect(h.controller.lastResult!.unconfirmed, 64);
      expect(h.controller.lastResult!.notMoved, 1);
      // The second result must include skips made after the first one.
      for (var i = 3; i <= 6; i++) {
        h.lifecycle.end(_raid(i));
      }
      async.elapse(const Duration(seconds: 3));
      async.flushMicrotasks();
      expect(h.recycle.calls, hasLength(1));
      expect(h.controller.lastResult!.unavailable, isTrue);
      expect(h.controller.lastResult!.unconfirmed, 64);
      expect(h.controller.lastResult!.notMoved, 1);
      expect(h.controller.lastResult!.skippedRaids, 1);
      h.lifecycle.end(_raid(3));
      async.flushMicrotasks();
      expect(h.recycle.calls, hasLength(1));
      expect(h.controller.lastResult!.unconfirmed, 64);
      h.recycle.calls[0].complete();
      async.flushMicrotasks();
      h.close();
    }),
  );

  test(
    'late reply after timeout permits the next raid without overlap',
    () => fakeAsync((async) {
      final h = _Harness();
      h.lifecycle.end(_raid(1));
      async.flushMicrotasks();
      h.lifecycle.end(_raid(2));
      async.elapse(const Duration(seconds: 2));
      async.flushMicrotasks();
      expect(h.recycle.calls, hasLength(1));
      h.recycle.calls[0].complete();
      async.flushMicrotasks();
      expect(h.recycle.calls, hasLength(2));
      h.recycle.calls[1].complete();
      async.flushMicrotasks();
      expect(h.controller.lastResult!.moved, 1);
      h.close();
    }),
  );

  group('intake and cleanup coordination', () {
    final sep = Platform.pathSeparator;
    final dirA = Platform.isWindows ? r'C:\shots-a' : '/shots-a';
    final dirB = Platform.isWindows ? r'C:\shots-b' : '/shots-b';
    final nameA = '${_base}_1.png';
    final nameB = '${_base}_2.png';

    test(
      'C1 last reader protects the claimed batch',
      () => fakeAsync((async) {
        final files = <String, List<_MemFile>>{dirA: [], dirB: []};
        final claimGate = Completer<bool>();
        final claimed = <LogRecordId>{};
        var gateNextClaim = true;

        IOOverrides.runZoned(() {
          final c = _CoordHarness(
            async: async,
            files: files,
            initialFolder: dirA,
            claim: (id) {
              if (gateNextClaim) {
                gateNextClaim = false;
                return claimGate.future.then((ok) {
                  if (ok) claimed.add(id);
                  return ok;
                });
              }
              return Future.value(claimed.add(id));
            },
          );
          unawaited(c.intake.initialize());
          async.flushMicrotasks();

          final fileA = _MemFile(
            '$dirA$sep$nameA',
            Uint8List.fromList([1]),
            _now.subtract(const Duration(minutes: 2)),
          );
          final fileB = _MemFile(
            '$dirA$sep$nameB',
            Uint8List.fromList([2]),
            _now.subtract(const Duration(minutes: 1)),
          );
          files[dirA]!.addAll([fileA, fileB]);

          final holds = <ScreenshotReadHold>[];
          c.intake.arrivals.listen((arrival) {
            if (arrival.path == fileA.path) {
              holds.add(arrival.retain());
              holds.add(arrival.retain());
            }
          });

          // Start cleanup, pause at claim after listing A and B.
          c.lifecycle.end(_raid(1));
          async.flushMicrotasks();
          expect(c.recycle.calls, isEmpty);

          // Deliver A (acquiring two holds), rebind to dirB, release one hold.
          unawaited(c.intake.rescan());
          async.flushMicrotasks();
          expect(holds, hasLength(2));
          c.settings.setScreenshotDirectory(dirB);
          async.flushMicrotasks();
          holds.first.release();
          holds.first.release(); // idempotent second release

          // Finish claim: A is still held by the second retain, so only B moves.
          claimGate.complete(true);
          async.flushMicrotasks();
          expect(c.recycle.calls, hasLength(1));
          expect(c.recycle.calls.single.names, [nameB]);
          c.recycle.calls.single.complete();
          async.flushMicrotasks();
          expect(c.controller.lastResult!.moved, 1);
          expect(c.controller.lastResult!.notMoved, 1);

          // Release last hold and prove A is eligible in a distinct claim.
          holds.last.release();
          c.settings.setScreenshotDirectory(dirA);
          async.flushMicrotasks();
          files[dirA] = [fileA];
          c.lifecycle.end(_raid(2));
          async.flushMicrotasks();
          expect(c.recycle.calls, hasLength(2));
          expect(c.recycle.calls[1].names, [nameA]);
          c.recycle.calls[1].complete();
          async.flushMicrotasks();
          expect(c.controller.lastResult!.moved, 1);
          expect(c.controller.lastResult!.notMoved, 0);

          // Repeat with a hold acquired while an earlier 64-name batch is pending,
          // including a case variant on Windows.
          final batchFiles = List.generate(
            65,
            (i) => _MemFile(
              '$dirA$sep${_base}_${100 + i}.png',
              Uint8List.fromList([i % 250 + 1]),
              _now.subtract(const Duration(minutes: 1)),
            ),
          );
          final secondBatchName = '${_base}_164.png';
          final heldVariantPath = Platform.isWindows
              ? '$dirA$sep${secondBatchName.toUpperCase()}'
              : '$dirA$sep$secondBatchName';
          files[dirA] = batchFiles;
          c.lifecycle.end(_raid(3));
          async.flushMicrotasks();
          expect(c.recycle.calls, hasLength(3));
          expect(c.recycle.calls[2].names, hasLength(64));

          // Hold the 65th file (in the second slice) while batch 1 is pending.
          ScreenshotReadHold? lateHold;
          final sub = c.intake.arrivals.listen((arrival) {
            if (arrival.path == heldVariantPath) {
              lateHold = arrival.retain();
            }
          });
          files[dirB] = [
            _MemFile(
              '$dirB$sep${Platform.isWindows ? secondBatchName.toUpperCase() : secondBatchName}',
              Uint8List.fromList([99]),
              _now.subtract(const Duration(seconds: 30)),
            ),
          ];
          c.settings.setScreenshotDirectory(dirB);
          async.flushMicrotasks();
          // Rebind to empty dirB baseline, then add the file to trigger arrival.
          files[dirB] = [];
          c.settings.setScreenshotDirectory(dirA);
          async.flushMicrotasks();
          c.settings.setScreenshotDirectory(dirB);
          async.flushMicrotasks();
          final variantFile = _MemFile(
            '$dirB$sep${Platform.isWindows ? secondBatchName.toUpperCase() : secondBatchName}',
            Uint8List.fromList([99]),
            _now.subtract(const Duration(seconds: 10)),
          );
          files[dirB] = [variantFile];
          unawaited(sub.cancel());
          final sub2 = c.intake.arrivals.listen((arrival) {
            if (arrival.path == variantFile.path) {
              lateHold = arrival.retain();
            }
          });
          unawaited(c.intake.rescan());
          async.flushMicrotasks();
          expect(lateHold, isNotNull);
          unawaited(sub2.cancel());

          // Complete first 64-name batch; second slice only has the held name -> skipped.
          c.recycle.calls[2].complete();
          async.flushMicrotasks();
          expect(c.recycle.calls, hasLength(3));
          expect(c.controller.lastResult!.moved, 64);
          expect(c.controller.lastResult!.notMoved, 1);
          lateHold!.release();

          c.close(async);
        }, createDirectory: (path) => _MemDirectory(path, files));
      }),
    );

    test(
      'C2 skip all held names without retry',
      () => fakeAsync((async) {
        final files = <String, List<_MemFile>>{dirA: []};

        IOOverrides.runZoned(() {
          final c = _CoordHarness(
            async: async,
            files: files,
            initialFolder: dirA,
          );
          unawaited(c.intake.initialize());
          async.flushMicrotasks();

          // 1. Explicit read paused before bytes for sole A.
          final readEntered = Completer<void>();
          final readRelease = Completer<void>();
          final fileA = _MemFile(
            '$dirA$sep$nameA',
            Uint8List.fromList([1]),
            _now.subtract(const Duration(minutes: 1)),
            onRead: () async {
              if (!readEntered.isCompleted) readEntered.complete();
              await readRelease.future;
              return Uint8List.fromList([1]);
            },
          );
          files[dirA] = [fileA];

          final explicit = c.intake.readLatest();
          async.flushMicrotasks();
          expect(readEntered.isCompleted, isTrue);

          c.lifecycle.end(_raid(1));
          async.flushMicrotasks();
          expect(c.recycle.calls, isEmpty);
          expect(c.controller.lastResult!.notMoved, 1);
          expect(c.controller.lastResult!.moved, 0);

          readRelease.complete();
          async.flushMicrotasks();
          unawaited(explicit);
          // No retry after release.
          expect(c.recycle.calls, isEmpty);

          // 2. Watch read paused before bytes for sole A.
          final watchEntered = Completer<void>();
          final watchRelease = Completer<void>();
          files[dirA] = [
            _MemFile(
              '$dirA$sep$nameA',
              Uint8List.fromList([2]),
              _now.subtract(const Duration(seconds: 30)),
              onRead: () async {
                if (!watchEntered.isCompleted) watchEntered.complete();
                await watchRelease.future;
                return Uint8List.fromList([2]);
              },
            ),
          ];
          final scan = c.intake.rescan();
          async.flushMicrotasks();
          expect(watchEntered.isCompleted, isTrue);

          c.lifecycle.end(_raid(2));
          async.flushMicrotasks();
          expect(c.recycle.calls, isEmpty);
          expect(c.controller.lastResult!.notMoved, 1);

          watchRelease.complete();
          async.flushMicrotasks();
          unawaited(scan);
          expect(c.recycle.calls, isEmpty);

          c.close(async);
        }, createDirectory: (path) => _MemDirectory(path, files));
      }),
    );

    test(
      'C3 cancellation does not release moving names',
      () => fakeAsync((async) {
        final files = <String, List<_MemFile>>{dirA: []};

        IOOverrides.runZoned(() {
          final c = _CoordHarness(
            async: async,
            files: files,
            initialFolder: dirA,
          );
          final statuses = <ScreenshotInputReport>[];
          final arrivals = <ScreenshotArrival>[];
          c.intake.statuses.listen(statuses.add);
          c.intake.arrivals.listen(arrivals.add);

          unawaited(c.intake.initialize());
          async.flushMicrotasks();

          var byteReads = 0;
          final fileA = _MemFile(
            '$dirA$sep$nameA',
            Uint8List.fromList([7]),
            _now.subtract(const Duration(minutes: 1)),
            onRead: () async {
              byteReads++;
              return Uint8List.fromList([7]);
            },
          );
          files[dirA] = [fileA];

          // Submit newest A and block reply.
          c.lifecycle.end(_raid(1));
          async.flushMicrotasks();
          expect(c.recycle.calls, hasLength(1));
          expect(c.recycle.calls.single.names, [nameA]);

          // Before backstop: manual read returns notReady with unchanged status;
          // watch read skips A with no byte access and no emission.
          final statusCountBefore = statuses.length;
          ScreenshotRead? manualBefore;
          unawaited(c.intake.readLatest().then((r) => manualBefore = r));
          async.flushMicrotasks();
          expect(
            manualBefore,
            isA<ScreenshotUnavailable>().having(
              (r) => r.reason,
              'reason',
              ScreenshotReadFailure.notReady,
            ),
          );
          expect(statuses.length, statusCountBefore);
          expect(byteReads, 0);

          unawaited(c.intake.rescan());
          async.flushMicrotasks();
          expect(byteReads, 0);
          expect(arrivals, isEmpty);

          // Fire backstop (2s): cancellation is requested, but reply has not settled!
          async.elapse(const Duration(seconds: 2));
          async.flushMicrotasks();
          expect(c.recycle.cancellations, 1);

          final statusCountAfterBackstop = statuses.length;
          ScreenshotRead? manualAfterBackstop;
          unawaited(c.intake.readLatest().then((r) => manualAfterBackstop = r));
          async.flushMicrotasks();
          expect(
            manualAfterBackstop,
            isA<ScreenshotUnavailable>().having(
              (r) => r.reason,
              'reason',
              ScreenshotReadFailure.notReady,
            ),
          );
          expect(statuses.length, statusCountAfterBackstop);
          expect(statuses.last.status, MapInputStatus.watching);
          expect(byteReads, 0);

          unawaited(c.intake.rescan());
          async.flushMicrotasks();
          expect(byteReads, 0);
          expect(arrivals, isEmpty);

          // Fire cancelWait (3s) so port becomes unavailable, then complete late reply.
          async.elapse(const Duration(seconds: 3));
          async.flushMicrotasks();
          expect(c.controller.lastResult!.unavailable, isTrue);

          // Still moving until original reply settles!
          ScreenshotRead? manualAfterCancelWait;
          unawaited(
            c.intake.readLatest().then((r) => manualAfterCancelWait = r),
          );
          async.flushMicrotasks();
          expect(
            manualAfterCancelWait,
            isA<ScreenshotUnavailable>().having(
              (r) => r.reason,
              'reason',
              ScreenshotReadFailure.notReady,
            ),
          );
          expect(byteReads, 0);

          // Complete original reply with refusal: remaining A becomes readable.
          c.recycle.calls.single.complete({nameA: const RecycleFailed()});
          async.flushMicrotasks();

          ScreenshotRead? manualAfterSettle;
          unawaited(c.intake.readLatest().then((r) => manualAfterSettle = r));
          async.flushMicrotasks();
          expect(manualAfterSettle, isA<ScreenshotFound>());
          expect(byteReads, 1);

          unawaited(c.intake.rescan());
          async.flushMicrotasks();
          expect(arrivals.map((a) => a.path), [fileA.path]);

          c.close(async);
        }, createDirectory: (path) => _MemDirectory(path, files));

        // Cover synchronous throw, async error, and mixed held/submitted timeout totals.
        final files2 = <String, List<_MemFile>>{dirA: []};
        final throwingPort = _ThrowingRecyclePort();
        IOOverrides.runZoned(() {
          final c2 = _CoordHarness(
            async: async,
            files: files2,
            initialFolder: dirA,
            recycle: throwingPort,
          );
          unawaited(c2.intake.initialize());
          async.flushMicrotasks();
          final fileA = _MemFile(
            '$dirA$sep$nameA',
            Uint8List.fromList([3]),
            _now.subtract(const Duration(minutes: 1)),
          );
          files2[dirA] = [fileA];

          final now2 = async.getClock(_now).now();
          // Synchronous throw releases moving marker immediately.
          throwingPort.mode = _ThrowMode.syncThrow;
          c2.lifecycle.end(_raid(10, end: now2));
          async.flushMicrotasks();
          expect(c2.controller.lastResult!.unconfirmed, 1);
          ScreenshotRead? readAfterSyncThrow;
          unawaited(c2.intake.readLatest().then((r) => readAfterSyncThrow = r));
          async.flushMicrotasks();
          expect(readAfterSyncThrow, isA<ScreenshotFound>());

          // Async error releases moving marker when the future rejects.
          throwingPort.mode = _ThrowMode.asyncError;
          c2.lifecycle.end(_raid(11, end: now2));
          async.flushMicrotasks();
          expect(c2.controller.lastResult!.unconfirmed, 1);
          ScreenshotRead? readAfterAsyncErr;
          unawaited(c2.intake.readLatest().then((r) => readAfterAsyncErr = r));
          async.flushMicrotasks();
          expect(readAfterAsyncErr, isA<ScreenshotFound>());

          // Mixed held + submitted + later slice timeout totals.
          final mixedFiles = List.generate(
            65,
            (i) => _MemFile(
              '$dirA$sep${_base}_${200 + i}.png',
              Uint8List.fromList([i % 250 + 1]),
              now2.subtract(const Duration(minutes: 1)),
            ),
          );
          files2[dirA] = mixedFiles;
          ScreenshotReadHold? heldOne;
          final sub = c2.intake.arrivals.listen((a) {
            if (a.path == mixedFiles.first.path) heldOne = a.retain();
          });
          unawaited(c2.intake.rescan());
          async.flushMicrotasks();
          unawaited(sub.cancel());
          expect(heldOne, isNotNull);

          throwingPort.mode = _ThrowMode.hang;
          c2.lifecycle.end(_raid(12, end: now2));
          async.flushMicrotasks();
          expect(throwingPort.lastSubmitted, hasLength(63));
          async.elapse(const Duration(seconds: 2));
          async.flushMicrotasks();
          // 1 held + 1 untouched in slice 2 = 2 notMoved; 63 submitted = 63 unconfirmed.
          expect(c2.controller.lastResult!.notMoved, 2);
          expect(c2.controller.lastResult!.unconfirmed, 63);
          heldOne!.release();
          throwingPort.hung!.complete(const RecycleCallFailure());
          async.flushMicrotasks();

          c2.close(async);
        }, createDirectory: (path) => _MemDirectory(path, files2));
      }),
    );

    test(
      'C4 failed and stale reads release the name',
      () => fakeAsync((async) {
        final files = <String, List<_MemFile>>{dirA: [], dirB: []};

        IOOverrides.runZoned(() {
          final c = _CoordHarness(
            async: async,
            files: files,
            initialFolder: dirA,
          );
          unawaited(c.intake.initialize());
          async.flushMicrotasks();

          // Route 1: explicit read paused, fails with FileSystemException.
          final errEntered = Completer<void>();
          final errRelease = Completer<void>();
          var shouldFail = true;
          final fileA = _MemFile(
            '$dirA$sep$nameA',
            Uint8List.fromList([1]),
            _now.subtract(const Duration(minutes: 1)),
            onRead: () async {
              if (!errEntered.isCompleted) errEntered.complete();
              await errRelease.future;
              if (shouldFail) throw const FileSystemException('disk error');
              return Uint8List.fromList([1]);
            },
          );
          files[dirA] = [fileA];

          final failedExplicit = c.intake.readLatest();
          async.flushMicrotasks();
          expect(errEntered.isCompleted, isTrue);

          // While paused, cleanup excludes A.
          c.lifecycle.end(_raid(1));
          async.flushMicrotasks();
          expect(c.recycle.calls, isEmpty);
          expect(c.controller.lastResult!.notMoved, 1);

          // Fail IO and drain read -> next distinct raid can submit A.
          errRelease.complete();
          async.flushMicrotasks();
          unawaited(failedExplicit);

          c.lifecycle.end(_raid(2));
          async.flushMicrotasks();
          expect(c.recycle.calls, hasLength(1));
          expect(c.recycle.calls.single.names, [nameA]);
          c.recycle.calls.single.complete();
          async.flushMicrotasks();

          // Route 2: watch read paused, rebind makes it stale, drain releases name.
          // Also verify no premature release while a second hold remains.
          shouldFail = false;
          final staleEntered = Completer<void>();
          final staleRelease = Completer<void>();
          files[dirA] = [
            _MemFile(
              '$dirA$sep$nameA',
              Uint8List.fromList([5]),
              _now.subtract(const Duration(seconds: 30)),
              onRead: () async {
                if (!staleEntered.isCompleted) staleEntered.complete();
                await staleRelease.future;
                return Uint8List.fromList([5]);
              },
            ),
          ];
          final staleScan = c.intake.rescan();
          async.flushMicrotasks();
          expect(staleEntered.isCompleted, isTrue);

          c.lifecycle.end(_raid(3));
          async.flushMicrotasks();
          expect(c.recycle.calls, hasLength(1));
          expect(c.controller.lastResult!.notMoved, 1);

          // Rebind while watch read is in flight, then release read.
          c.settings.setScreenshotDirectory(dirB);
          async.flushMicrotasks();
          staleRelease.complete();
          async.flushMicrotasks();
          unawaited(staleScan);

          // Rebind back to dirA and verify A is now submittable.
          c.settings.setScreenshotDirectory(dirA);
          async.flushMicrotasks();
          c.lifecycle.end(_raid(4));
          async.flushMicrotasks();
          expect(c.recycle.calls, hasLength(2));
          expect(c.recycle.calls[1].names, [nameA]);
          c.recycle.calls[1].complete();
          async.flushMicrotasks();

          // Verify no premature release while a second hold remains.
          ScreenshotReadHold? hold1;
          ScreenshotReadHold? hold2;
          files[dirA] = [
            _MemFile(
              '$dirA$sep$nameA',
              Uint8List.fromList([9]),
              _now.subtract(const Duration(seconds: 10)),
            ),
          ];
          final sub = c.intake.arrivals.listen((a) {
            hold1 = a.retain();
            hold2 = a.retain();
          });
          unawaited(c.intake.rescan());
          async.flushMicrotasks();
          unawaited(sub.cancel());
          expect(hold1, isNotNull);
          expect(hold2, isNotNull);

          hold1!.release();
          c.lifecycle.end(_raid(5));
          async.flushMicrotasks();
          expect(c.recycle.calls, hasLength(2));
          expect(c.controller.lastResult!.notMoved, 1);

          hold2!.release();
          c.lifecycle.end(_raid(6));
          async.flushMicrotasks();
          expect(c.recycle.calls, hasLength(3));
          expect(c.recycle.calls[2].names, [nameA]);
          c.recycle.calls[2].complete();
          async.flushMicrotasks();

          c.close(async);
        }, createDirectory: (path) => _MemDirectory(path, files));
      }),
    );
  });
}

class _CoordHarness {
  _CoordHarness({
    required FakeAsync async,
    required this.files,
    required String initialFolder,
    Future<bool> Function(LogRecordId)? claim,
    RecyclePort? recycle,
  }) : recycle = recycle is FakeRecyclePort ? recycle : FakeRecyclePort(),
       _port = recycle {
    final claimed = <LogRecordId>{};
    final clock = async.getClock(_now).now;
    settings.enabled = true;
    settings.screenshotDirectory = initialFolder;
    watcher = ScreenshotDirectoryWatcher(
      stabilityDelay: Duration.zero,
      pollInterval: const Duration(days: 1),
      clock: clock,
    );
    intake = ScreenshotIntake(
      settings: settings,
      watcher: watcher,
      clock: clock,
    );
    controller = ScreenshotCleanupController(
      transitions: lifecycle.transitions,
      settings: settings,
      folder: intake.resolveCleanupFolder,
      listFolder: intake.listCleanupFolder,
      claim: claim ?? ((id) async => claimed.add(id)),
      recycle: _port ?? this.recycle,
      clock: clock,
      beginBatch: intake.beginCleanupBatch,
      backstop: (_) => const Duration(seconds: 2),
      cancelWait: const Duration(seconds: 3),
    );
  }

  final Map<String, List<_MemFile>> files;
  final lifecycle = _Lifecycle();
  final settings = _Settings();
  final FakeRecyclePort recycle;
  final RecyclePort? _port;
  late final ScreenshotDirectoryWatcher watcher;
  late final ScreenshotIntake intake;
  late final ScreenshotCleanupController controller;

  void close(FakeAsync async) {
    controller.dispose();
    unawaited(intake.close());
    async.flushMicrotasks();
    lifecycle.dispose();
    settings.dispose();
  }
}

enum _ThrowMode { syncThrow, asyncError, hang }

class _ThrowingRecyclePort implements RecyclePort {
  _ThrowMode mode = _ThrowMode.syncThrow;
  List<String>? lastSubmitted;
  Completer<RecycleReply>? hung;
  int cancellations = 0;

  @override
  Future<RecycleReply> recycle(String folder, List<String> names) {
    lastSubmitted = List.of(names);
    return switch (mode) {
      _ThrowMode.syncThrow => throw StateError('sync port error'),
      _ThrowMode.asyncError => Future<RecycleReply>.error(
        StateError('async port error'),
      ),
      _ThrowMode.hang => (hung = Completer<RecycleReply>()).future,
    };
  }

  @override
  Future<void> cancel() async {
    cancellations++;
  }
}

class _MemDirectory implements Directory {
  _MemDirectory(this.path, this._files);

  @override
  final String path;
  final Map<String, List<_MemFile>> _files;

  @override
  Directory get absolute => this;

  @override
  bool get isAbsolute => true;

  @override
  Future<bool> exists() async => _files.containsKey(path);

  @override
  Stream<FileSystemEntity> list({
    bool recursive = false,
    bool followLinks = true,
  }) => Stream.fromIterable(_files[path] ?? const []);

  @override
  Stream<FileSystemEvent> watch({
    int events = FileSystemEvent.all,
    bool recursive = false,
  }) => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MemFile implements File {
  _MemFile(this.path, this.bytes, this.modified, {this.onRead});

  @override
  final String path;
  final Uint8List bytes;
  final DateTime modified;
  final Future<Uint8List> Function()? onRead;

  @override
  Future<FileStat> stat() async => _MemFileStat(bytes.length, modified);

  @override
  Future<Uint8List> readAsBytes() =>
      onRead != null ? onRead!() : Future.value(bytes);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MemFileStat implements FileStat {
  _MemFileStat(this.size, this.modified);

  @override
  final int size;
  @override
  final DateTime modified;
  @override
  DateTime get changed => modified;
  @override
  DateTime get accessed => modified;
  @override
  FileSystemEntityType get type => FileSystemEntityType.file;
  @override
  int get mode => 0;
  @override
  String modeString() => 'rw-rw-rw-';
}
