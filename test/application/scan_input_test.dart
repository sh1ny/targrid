@Timeout(Duration(seconds: 15))
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:targrid/application/scan_input.dart';
import 'package:targrid/application/screenshot_intake.dart';
import 'package:targrid/application/settings_controller.dart';
import 'package:targrid/data/screenshot_directory_watcher.dart';
import 'package:targrid/data/vision/scan_image.dart';
import 'package:targrid/data/vision/vision_image.dart';
import 'package:targrid/domain/settings.dart';

class _FakeSettings extends ChangeNotifier implements SettingsController {
  _FakeSettings(this._screenshotDirectory);

  String _screenshotDirectory;

  @override
  AppSettings get settings =>
      AppSettings(screenshotDirectory: _screenshotDirectory);

  void setScreenshotDirectory(String value) {
    _screenshotDirectory = value;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

VisionImage _tinyImage(int tag) => VisionImage(
  Uint8List.fromList([tag, tag + 1, tag + 2, 255]),
  width: 1,
  height: 1,
  stride: 4,
  channels: 4,
);

var _stageCounter = 0;

Future<File> _writeFile(
  Directory stageDir,
  Directory dir,
  String name,
  List<int> bytes,
  DateTime modified,
) async {
  final staged = File(
    '${stageDir.path}${Platform.pathSeparator}.stage_${++_stageCounter}_$name',
  );
  await staged.writeAsBytes(bytes, flush: true);
  await staged.setLastModified(modified);
  return staged.rename('${dir.path}${Platform.pathSeparator}$name');
}

void main() {
  group('IntakeScanInput', () {
    late Directory tempRoot;

    setUp(() async {
      tempRoot = await Directory.systemTemp.createTemp('targrid_scan_input_');
    });

    tearDown(() async {
      if (await tempRoot.exists()) {
        await tempRoot.delete(recursive: true);
      }
    });

    test('keeps equal bytes and late arrivals distinct', () async {
      final folder = await Directory(
        '${tempRoot.path}${Platform.pathSeparator}shots',
      ).create();
      final settings = _FakeSettings(folder.path);
      final clock = DateTime.utc(2026, 12, 22, 10, 0, 0);
      final watcher = ScreenshotDirectoryWatcher(
        stabilityDelay: Duration.zero,
        pollInterval: const Duration(hours: 1),
        clock: () => clock,
      );
      final intake = ScreenshotIntake(
        settings: settings,
        watcher: watcher,
        clock: () => clock,
      );

      final events = <String>[];
      var decodeCount = 0;
      final firstEntered = Completer<void>();
      final releaseFirst = Completer<void>();
      final delivered = <ScanFrame>[];
      final allDone = Completer<void>();

      final input = IntakeScanInput(
        intake: intake,
        decode: (bytes) async {
          decodeCount++;
          return ScanImageDecoded(_tinyImage(decodeCount));
        },
      );

      // Subscribe before binding.
      expect(intake.folder.revision, 0);
      await input.start<int>(
        consume: (frame) async {
          delivered.add(frame);
          if (delivered.length == 1) {
            firstEntered.complete();
            await releaseFirst.future;
          }
          return frame.arrivalId;
        },
        onResult: (frame, result) {
          events.add('result:$result');
          if (delivered.length == 3 && !allDone.isCompleted) {
            allDone.complete();
          }
        },
      );

      // Observe scan end and retain count via cleanup exclusion.
      final scanEnded = Completer<void>();
      final eventSub = intake.events.listen((event) {
        if (event is ScreenshotIntakeScanEnded && !scanEnded.isCompleted) {
          scanEnded.complete();
        }
      });

      await intake.initialize();
      expect(intake.folder.revision, 1);

      final sameBytes = Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8]);
      final t1 = DateTime.utc(2026, 12, 22, 10, 1, 0);
      final tOlder = DateTime.utc(2026, 12, 22, 10, 0, 30);

      await _writeFile(tempRoot, folder, 'shot_a.png', sameBytes, t1);
      await _writeFile(tempRoot, folder, 'shot_b.png', sameBytes, t1);

      await intake.rescan();
      await scanEnded.future;
      await firstEntered.future;

      // While first consumer is blocked, second arrival is queued and held,
      // and only the head has been decoded.
      expect(decodeCount, 1);
      final batchDuringFirst = intake.beginCleanupBatch([
        'shot_a.png',
        'shot_b.png',
      ]);
      expect(batchDuringFirst.submit, isEmpty);
      batchDuringFirst.release();

      // Deliver an older late arrival in the next scan while first is blocked.
      await _writeFile(tempRoot, folder, 'shot_late.png', sameBytes, tOlder);
      await intake.rescan();

      expect(decodeCount, 1);
      final batchWithLate = intake.beginCleanupBatch([
        'shot_a.png',
        'shot_b.png',
        'shot_late.png',
      ]);
      expect(batchWithLate.submit, isEmpty);
      batchWithLate.release();

      // Unblock first consumer and wait for all three to complete in order.
      releaseFirst.complete();
      await allDone.future;

      expect(decodeCount, 3);
      expect(delivered.map((f) => f.arrivalId).toList(), [1, 2, 3]);
      expect(delivered.map((f) => f.modifiedAtUtc).toList(), [t1, t1, tOlder]);
      expect(events, ['result:1', 'result:2', 'result:3']);

      // All holds released after completion.
      final batchAfter = intake.beginCleanupBatch([
        'shot_a.png',
        'shot_b.png',
        'shot_late.png',
      ]);
      expect(batchAfter.submit, ['shot_a.png', 'shot_b.png', 'shot_late.png']);
      batchAfter.release();

      // Resubscription must not replay prior arrivals.
      final replayed = <ScanFrame>[];
      final secondInput = IntakeScanInput(
        intake: intake,
        decode: (bytes) async => ScanImageDecoded(_tinyImage(99)),
      );
      await secondInput.start<void>(
        consume: (frame) async {
          replayed.add(frame);
        },
      );
      await intake.rescan();
      expect(replayed, isEmpty);

      await eventSub.cancel();
      await secondInput.close();
      await input.close();
      await intake.close();
    });

    test('rebind protects active reads until completion', () async {
      final folder1 = await Directory(
        '${tempRoot.path}${Platform.pathSeparator}f1',
      ).create();
      final folder2 = await Directory(
        '${tempRoot.path}${Platform.pathSeparator}f2',
      ).create();
      final settings = _FakeSettings(folder1.path);
      final clock = DateTime.utc(2026, 12, 22, 10, 0, 0);
      final watcher = ScreenshotDirectoryWatcher(
        stabilityDelay: Duration.zero,
        pollInterval: const Duration(hours: 1),
        clock: () => clock,
      );
      final intake = ScreenshotIntake(
        settings: settings,
        watcher: watcher,
        clock: () => clock,
      );

      final entered = Completer<void>();
      final finishConsumer = Completer<void>();
      final results = <int>[];

      final input = IntakeScanInput(
        intake: intake,
        decode: (bytes) async => ScanImageDecoded(_tinyImage(1)),
      );
      await input.start<int>(
        consume: (frame) async {
          entered.complete();
          await finishConsumer.future;
          return frame.arrivalId;
        },
        onResult: (_, r) => results.add(r),
      );
      await intake.initialize();

      const name = 'shared_name.png';
      await _writeFile(tempRoot, folder1, name, [
        1,
        2,
        3,
        4,
      ], DateTime.utc(2026, 12, 22, 10, 1, 0));
      await intake.rescan();
      await entered.future;

      // Rebind while blocked.
      settings.setScreenshotDirectory(folder2.path);
      await intake.ready;

      // Cleanup before old consumer finishes must NOT recycle shared_name.png.
      final beforeFinish = intake.beginCleanupBatch([name]);
      expect(beforeFinish.submit, isEmpty);
      beforeFinish.release();

      // Finish old consumer; drain and verify cleanup now succeeds.
      finishConsumer.complete();
      await input.close();

      expect(results, isEmpty);
      final afterFinish = intake.beginCleanupBatch([name]);
      expect(afterFinish.submit, [name]);
      afterFinish.release();

      await intake.close();
    });

    test('releases only the finished reader', () async {
      final folder = await Directory(
        '${tempRoot.path}${Platform.pathSeparator}shots',
      ).create();
      final settings = _FakeSettings(folder.path);
      final clock = DateTime.utc(2026, 12, 22, 10, 0, 0);
      final watcher = ScreenshotDirectoryWatcher(
        stabilityDelay: Duration.zero,
        pollInterval: const Duration(hours: 1),
        clock: () => clock,
      );
      final intake = ScreenshotIntake(
        settings: settings,
        watcher: watcher,
        clock: () => clock,
      );

      final otherHolds = <String, ScreenshotReadHold>{};
      final otherSub = intake.arrivals.listen((arrival) {
        final name = arrival.path.split(Platform.pathSeparator).last;
        otherHolds[name] = arrival.retain();
      });

      final firstEntered = Completer<void>();
      final releaseFirst = Completer<void>();
      final secondEntered = Completer<void>();
      final releaseSecond = Completer<void>();
      final allFinished = Completer<void>();

      final input = IntakeScanInput(
        intake: intake,
        decode: (bytes) async => ScanImageDecoded(_tinyImage(1)),
      );
      await input.start<int>(
        consume: (frame) async {
          if (frame.arrivalId == 1) {
            firstEntered.complete();
            await releaseFirst.future;
          } else if (frame.arrivalId == 2) {
            secondEntered.complete();
            await releaseSecond.future;
          }
          return frame.arrivalId;
        },
        onResult: (_, id) {
          if (id == 2 && !allFinished.isCompleted) {
            allFinished.complete();
          }
        },
      );
      await intake.initialize();

      final t = DateTime.utc(2026, 12, 22, 10, 1, 0);
      await _writeFile(tempRoot, folder, 'first.png', [1, 2, 3], t);
      await _writeFile(tempRoot, folder, 'second.png', [4, 5, 6], t);
      await intake.rescan();
      await firstEntered.future;

      // During queued (second.png) and active (first.png) work: neither recycles.
      final b1 = intake.beginCleanupBatch(['first.png', 'second.png']);
      expect(b1.submit, isEmpty);
      b1.release();

      // Finish Scanner's work on first.png and second.png.
      releaseFirst.complete();
      await secondEntered.future;
      releaseSecond.complete();
      await allFinished.future;

      // Second reader still holds both: still cannot recycle.
      final b2 = intake.beginCleanupBatch(['first.png', 'second.png']);
      expect(b2.submit, isEmpty);
      b2.release();

      // Release second reader on second.png only.
      otherHolds['second.png']!.release();
      final b3 = intake.beginCleanupBatch(['first.png', 'second.png']);
      expect(b3.submit, ['second.png']);
      b3.release();

      // Release second reader on first.png.
      otherHolds['first.png']!.release();
      final b4 = intake.beginCleanupBatch(['first.png']);
      expect(b4.submit, ['first.png']);
      b4.release();

      await otherSub.cancel();
      await input.close();
      await intake.close();
    });

    test('drains active and abandons queued on rebind', () async {
      final folder1 = await Directory(
        '${tempRoot.path}${Platform.pathSeparator}f1',
      ).create();
      final folder2 = await Directory(
        '${tempRoot.path}${Platform.pathSeparator}f2',
      ).create();
      final settings = _FakeSettings(folder1.path);
      final clock = DateTime.utc(2026, 12, 22, 10, 0, 0);
      final watcher = ScreenshotDirectoryWatcher(
        stabilityDelay: Duration.zero,
        pollInterval: const Duration(hours: 1),
        clock: () => clock,
      );
      final intake = ScreenshotIntake(
        settings: settings,
        watcher: watcher,
        clock: () => clock,
      );

      var decodeCount = 0;
      final firstEntered = Completer<void>();
      final finishFirst = Completer<void>();
      final results = <int>[];
      final errors = <Object>[];

      final input = IntakeScanInput(
        intake: intake,
        decode: (bytes) async {
          decodeCount++;
          return ScanImageDecoded(_tinyImage(decodeCount));
        },
      );
      await input.start<int>(
        consume: (frame) async {
          if (frame.arrivalId == 1) {
            firstEntered.complete();
            await finishFirst.future;
          }
          return frame.arrivalId;
        },
        onResult: (_, id) => results.add(id),
        onError: (_, error, _) => errors.add(error),
      );
      await intake.initialize();

      final t = DateTime.utc(2026, 12, 22, 10, 1, 0);
      await _writeFile(tempRoot, folder1, 'a.png', [1, 2, 3], t);
      await _writeFile(tempRoot, folder1, 'b.png', [4, 5, 6], t);
      await intake.rescan();
      await firstEntered.future;
      expect(decodeCount, 1);

      // Change folder while a.png is active and b.png is queued.
      settings.setScreenshotDirectory(folder2.path);
      await intake.ready;

      // Queued b.png is immediately released without decoding; active a.png is still held.
      final duringDrain = intake.beginCleanupBatch(['a.png', 'b.png']);
      expect(duringDrain.submit, ['b.png']);
      duringDrain.release();

      // Finish old consumer, then close twice.
      finishFirst.complete();
      await input.close();
      await input.close();

      expect(results, isEmpty);
      expect(errors, isEmpty);
      expect(decodeCount, 1);

      final afterClose = intake.beginCleanupBatch(['a.png', 'b.png']);
      expect(afterClose.submit, ['a.png', 'b.png']);
      afterClose.release();

      // Repeat with a throwing consumer and a later valid arrival without rebinding.
      final validDone = Completer<void>();
      final secondResults = <int>[];
      final secondErrors = <Object>[];
      var secondDecodes = 0;

      final input2 = IntakeScanInput(
        intake: intake,
        decode: (bytes) async {
          secondDecodes++;
          return ScanImageDecoded(_tinyImage(secondDecodes));
        },
      );
      await input2.start<int>(
        consume: (frame) async {
          if (frame.arrivalId == 1) {
            throw StateError('consumer boom');
          }
          return frame.arrivalId;
        },
        onResult: (_, id) {
          secondResults.add(id);
          if (!validDone.isCompleted) validDone.complete();
        },
        onError: (_, error, _) => secondErrors.add(error),
      );

      final t2 = DateTime.utc(2026, 12, 22, 10, 2, 0);
      await _writeFile(tempRoot, folder2, 'bad.png', [7, 8, 9], t2);
      await _writeFile(tempRoot, folder2, 'good.png', [10, 11, 12], t2);
      await intake.rescan();
      await validDone.future;

      expect(secondErrors, hasLength(1));
      expect(secondResults, [2]);

      final afterThrow = intake.beginCleanupBatch(['bad.png', 'good.png']);
      expect(afterThrow.submit, ['bad.png', 'good.png']);
      afterThrow.release();

      await input2.close();
      await intake.close();
    });
  });
}
