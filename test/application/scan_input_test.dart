@Timeout(Duration(minutes: 2))
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:targrid/application/recognition_matcher.dart';
import 'package:targrid/application/scan_epoch.dart';
import 'package:targrid/application/scan_input.dart';
import 'package:targrid/application/scan_result.dart';
import 'package:targrid/application/screenshot_intake.dart';
import 'package:targrid/application/settings_controller.dart';
import 'package:targrid/data/screenshot_directory_watcher.dart';
import 'package:targrid/data/vision/inspection_evidence.dart';
import 'package:targrid/data/vision/inspection_geometry.dart';
import 'package:targrid/data/vision/scan_image.dart';
import 'package:targrid/data/vision/vision_image.dart';
import 'package:targrid/data/vision/vision_job.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/settings.dart';
import 'package:targrid/domain/title_matching.dart';

import '../qualification/support/scan_input.dart';
import 'support/fake_scan_ports.dart';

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

ScanRunContext _testRunContext({
  DateTime Function()? utcNow,
  int Function()? elapsedMicros,
  ScanEpoch Function()? readEpoch,
}) => ScanRunContext(
  utcNow: utcNow ?? () => DateTime.utc(2026, 12, 22, 10, 0, 0),
  elapsedMicros: elapsedMicros ?? () => 0,
  readEpoch: readEpoch ?? () => const ScanEpoch(0, 0),
);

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
        runContext: _testRunContext(),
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
        runContext: _testRunContext(),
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
        runContext: _testRunContext(),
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
        runContext: _testRunContext(),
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
        runContext: _testRunContext(),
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
        runContext: _testRunContext(),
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

    test('folder and intake produce the same request', () async {
      // Generate a small off-center asymmetric PNG.
      final generated = img.Image(width: 24, height: 16, numChannels: 3);
      for (var y = 0; y < 16; y++) {
        for (var x = 0; x < 24; x++) {
          final inCorner = x >= 14 && y >= 8;
          generated.setPixelRgb(
            x,
            y,
            inCorner ? 220 : 12,
            inCorner ? 110 : 24,
            inCorner ? 40 : 36,
          );
        }
      }
      final pngBytes = Uint8List.fromList(img.encodePng(generated));
      final fixedTime = DateTime.utc(2026, 12, 22, 11, 30, 0);

      final catalog = CatalogSnapshot(
        mode: GameMode.pvp,
        revision: 'r1',
        observedAt: fixedTime,
        items: {
          'kit': CatalogItem(
            id: 'kit',
            name: 'Salewa First Aid Kit',
            normalizedName: 'salewa-first-aid-kit',
          ),
        },
        traders: const {},
        requirements: const [],
      );
      final index = TitleMatchIndex.build(catalog);
      final ev = InspectionEvidence(
        markerScore: 0.96,
        markerX: 14,
        markerY: 8,
        titleRect: const TitleRegion(x: 16, y: 8, width: 6, height: 4),
        titleStatus: InspectionTitleStatus.read,
        fir: const InspectionFirReading(
          reason: InspectionFirReason.cornerUnreadable,
        ),
        text: 'Salewa First Aid Kit',
        crop: Uint8List(0),
        cropWidth: 0,
        cropHeight: 0,
        cropDownscaled: false,
        qpcMarker: 1,
        qpcTitle: 2,
        qpcPreprocess: 3,
        qpcOcr: 4,
      );

      // Run through FixtureScanInput.
      final fixtureFile = await _writeFile(
        tempRoot,
        tempRoot,
        'fixture_shot.png',
        pngBytes,
        fixedTime,
      );
      final fixtureEvents = <String>[];
      final fixtureVision = FakeScanVision(fixtureEvents, name: 'fixture');
      await fixtureVision.start();
      final fixtureOutcomes = <ScreenshotScanOutcome>[];
      final fixtureInput = FixtureScanInput(
        runContext: _testRunContext(),
        entries: [
          FixtureScanEntry(path: fixtureFile.path, modifiedAtUtc: fixedTime),
        ],
      );
      final fixtureDone = fixtureInput.start<ScreenshotScanOutcome>(
        consume: (frame) => processScreenshotFrame(
          frame,
          vision: fixtureVision,
          resolveCatalog: () => (index: index, mode: GameMode.pvp),
        ),
        onResult: (_, outcome) => fixtureOutcomes.add(outcome),
        onError: (_, error, stackTrace) =>
            Error.throwWithStackTrace(error, stackTrace),
      );
      final fixtureCall = await fixtureVision.imageCalls.at(0);
      fixtureCall.deliver(
        InspectionRecognised(
          kind: InspectionFrameKind.fullClient,
          scale: 1,
          bestMarkerScore: 0.96,
          evidence: [ev],
        ),
      );
      await fixtureDone;
      await fixtureInput.close();

      // Run the exact same PNG through IntakeScanInput.
      final intakeDir = await Directory(
        '${tempRoot.path}${Platform.pathSeparator}intake_same',
      ).create();
      final settings = _FakeSettings(intakeDir.path);
      final watcher = ScreenshotDirectoryWatcher(
        stabilityDelay: Duration.zero,
        pollInterval: const Duration(hours: 1),
        clock: () => fixedTime,
      );
      final intake = ScreenshotIntake(
        settings: settings,
        watcher: watcher,
        clock: () => fixedTime,
      );
      final intakeEvents = <String>[];
      final intakeVision = FakeScanVision(intakeEvents, name: 'intake');
      await intakeVision.start();
      final intakeOutcomes = <ScreenshotScanOutcome>[];
      final intakeGotResult = Completer<void>();
      final intakeInput = IntakeScanInput(
        intake: intake,
        runContext: _testRunContext(),
      );
      await intakeInput.start<ScreenshotScanOutcome>(
        consume: (frame) => processScreenshotFrame(
          frame,
          vision: intakeVision,
          resolveCatalog: () => (index: index, mode: GameMode.pvp),
        ),
        onResult: (_, outcome) {
          intakeOutcomes.add(outcome);
          if (!intakeGotResult.isCompleted) intakeGotResult.complete();
        },
      );
      await intake.initialize();
      await _writeFile(
        tempRoot,
        intakeDir,
        'intake_shot.png',
        pngBytes,
        fixedTime,
      );
      await intake.rescan();
      final intakeCall = await intakeVision.imageCalls.at(0);
      intakeCall.deliver(
        InspectionRecognised(
          kind: InspectionFrameKind.fullClient,
          scale: 1,
          bestMarkerScore: 0.96,
          evidence: [ev],
        ),
      );
      await intakeGotResult.future;

      // Both adapters submitted exactly one full-client screenshot request with
      // identical pixels, dimensions, policy, and accepted answer.
      expect(fixtureVision.imageCalls.length, 1);
      expect(intakeVision.imageCalls.length, 1);
      expect(fixtureCall.request.kind, InspectionFrameKind.fullClient);
      expect(intakeCall.request.kind, InspectionFrameKind.fullClient);
      expect(fixtureCall.request.screenshotPolicy, isTrue);
      expect(intakeCall.request.screenshotPolicy, isTrue);
      expect(fixtureCall.request.clientWidth, 24);
      expect(fixtureCall.request.clientHeight, 16);
      expect(intakeCall.request.clientWidth, 24);
      expect(intakeCall.request.clientHeight, 16);
      expect(intakeCall.image.width, fixtureCall.image.width);
      expect(intakeCall.image.height, fixtureCall.image.height);
      expect(intakeCall.image.stride, fixtureCall.image.stride);
      expect(intakeCall.image.channels, fixtureCall.image.channels);
      expect(intakeCall.image.bytes, orderedEquals(fixtureCall.image.bytes));

      expect(fixtureOutcomes.single, isA<ScreenshotScanAccepted>());
      expect(intakeOutcomes.single, isA<ScreenshotScanAccepted>());
      expect((fixtureOutcomes.single as ScreenshotScanAccepted).itemId, 'kit');
      expect((intakeOutcomes.single as ScreenshotScanAccepted).itemId, 'kit');

      await intakeInput.close();
      await intake.close();
      await fixtureVision.close();
      await intakeVision.close();
    });

    test('preserves job refusals and worker failures', () async {
      final fixedTime = DateTime.utc(2026, 12, 22, 12, 0, 0);
      final catalog = CatalogSnapshot(
        mode: GameMode.pvp,
        revision: 'r1',
        observedAt: fixedTime,
        items: {
          'kit': CatalogItem(
            id: 'kit',
            name: 'Salewa First Aid Kit',
            normalizedName: 'salewa-first-aid-kit',
          ),
        },
        traders: const {},
        requirements: const [],
      );
      final index = TitleMatchIndex.build(catalog);
      var matcherCalls = 0;

      Future<RecognitionOutcome<InspectionEvidence>> countingMatch(
        TitleMatchIndex idx, {
        required InspectionRecognition? targeted,
        InspectionRecognition? fullClient,
        required GameMode mode,
      }) async {
        matcherCalls++;
        return const OutcomeRejected<InspectionEvidence>(
          OutcomeRejectReason.noMarker,
        );
      }

      // 1. Vision failure and worker exit with queued reads: both active and
      // queued deliveries get typed worker failures, zero matcher calls, and
      // one release per hold.
      final exitDir = await Directory(
        '${tempRoot.path}${Platform.pathSeparator}exit_run',
      ).create();
      final exitSettings = _FakeSettings(exitDir.path);
      final exitIntake = ScreenshotIntake(
        settings: exitSettings,
        watcher: ScreenshotDirectoryWatcher(
          stabilityDelay: Duration.zero,
          pollInterval: const Duration(hours: 1),
          clock: () => fixedTime,
        ),
        clock: () => fixedTime,
      );
      final exitVision = FakeScanVision(<String>[], name: 'exit');
      await exitVision.start();
      final exitOutcomes = <ScreenshotScanOutcome>[];
      final exitAllDone = Completer<void>();
      final exitInput = IntakeScanInput(
        runContext: _testRunContext(),
        intake: exitIntake,
        decode: (bytes) async => ScanImageDecoded(_tinyImage(1)),
      );
      await exitInput.start<ScreenshotScanOutcome>(
        consume: (frame) => processScreenshotFrame(
          frame,
          vision: exitVision,
          resolveCatalog: () => (index: index, mode: GameMode.pvp),
          match: countingMatch,
        ),
        onResult: (_, outcome) {
          exitOutcomes.add(outcome);
          if (exitOutcomes.length == 2 && !exitAllDone.isCompleted) {
            exitAllDone.complete();
          }
        },
      );
      await exitIntake.initialize();
      await _writeFile(tempRoot, exitDir, 'q1.png', [1, 2, 3], fixedTime);
      await _writeFile(tempRoot, exitDir, 'q2.png', [4, 5, 6], fixedTime);
      await exitIntake.rescan();

      final firstCall = await exitVision.imageCalls.at(0);
      // Crash worker while q2.png is queued, then answer q1.png with job failure.
      exitVision.crash(
        const ScanFailure(ScanFailureCode.visionUnavailable, 'worker exited'),
      );
      firstCall.answer(
        const VisionJobFailed<InspectionRecognition>(
          'native boom',
          submittedQpc: 0,
          startedQpc: 0,
          finishedQpc: 0,
        ),
      );
      await exitAllDone.future;

      expect(exitOutcomes, hasLength(2));
      expect(exitOutcomes[0], isA<ScreenshotScanWorkerFailed>());
      expect(
        (exitOutcomes[0] as ScreenshotScanWorkerFailed).failure.code,
        ScanFailureCode.visionJobFailed,
      );
      expect(exitOutcomes[1], isA<ScreenshotScanWorkerFailed>());
      expect(
        (exitOutcomes[1] as ScreenshotScanWorkerFailed).failure.code,
        ScanFailureCode.visionUnavailable,
      );
      expect(matcherCalls, 0);
      final afterExit = exitIntake.beginCleanupBatch(['q1.png', 'q2.png']);
      expect(afterExit.submit, ['q1.png', 'q2.png']);
      afterExit.release();
      await exitInput.close();
      await exitIntake.close();
      await exitVision.close();

      // 2. Each InspectionRejection reason in independent runs: exact refusal,
      // zero matcher calls, no item ID, and one release per hold.
      for (final reason in [
        InspectionRejection.scaleOutOfRange,
        InspectionRejection.markerPeaksOverflow,
        InspectionRejection.multipleWindows,
        InspectionRejection.incompleteName,
      ]) {
        final retained = <String>[];
        final released = <String>[];
        final file = await _writeFile(
          tempRoot,
          tempRoot,
          'rej_${reason.name}.png',
          [1, 2, 3],
          fixedTime,
        );
        final vision = FakeScanVision(<String>[], name: reason.name);
        await vision.start();
        final outcomes = <ScreenshotScanOutcome>[];
        final input = FixtureScanInput(
          runContext: _testRunContext(),
          entries: [
            FixtureScanEntry(path: file.path, modifiedAtUtc: fixedTime),
          ],
          decode: (_) async => ScanImageDecoded(_tinyImage(2)),
          onRetain: retained.add,
          onRelease: released.add,
        );
        final run = input.start<ScreenshotScanOutcome>(
          consume: (frame) => processScreenshotFrame(
            frame,
            vision: vision,
            resolveCatalog: () => (index: index, mode: GameMode.pvp),
            match: countingMatch,
          ),
          onResult: (_, outcome) => outcomes.add(outcome),
        );
        final call = await vision.imageCalls.at(0);
        call.deliver(
          InspectionRejected(
            kind: InspectionFrameKind.fullClient,
            scale: 1,
            reason: reason,
            bestMarkerScore: 0.9,
          ),
        );
        await run;
        await input.close();
        await vision.close();

        expect(outcomes.single, isA<ScreenshotScanJobRejected>());
        expect((outcomes.single as ScreenshotScanJobRejected).reason, reason);
        expect(matcherCalls, 0);
        expect(retained, [file.path]);
        expect(released, [file.path]);
      }
    });

    test('only screenshot matching recovers supported titles', () async {
      final fixedTime = DateTime.utc(2026, 12, 22, 12, 0, 0);
      final catalog = CatalogSnapshot(
        mode: GameMode.pvp,
        revision: 'r1',
        observedAt: fixedTime,
        items: {
          'zx1': CatalogItem(
            id: 'zx1',
            name: 'ZX1 Example combat stimulant injector',
            normalizedName: 'zx1-example-combat-stimulant-injector',
          ),
          'zx12': CatalogItem(
            id: 'zx12',
            name: 'ZX12 Example combat stimulant injector',
            normalizedName: 'zx12-example-combat-stimulant-injector',
          ),
          'zx9': CatalogItem(
            id: 'zx9',
            name: 'ZX9 Example combat stimulant injector',
            normalizedName: 'zx9-example-combat-stimulant-injector',
          ),
          'xr-base': CatalogItem(
            id: 'xr-base',
            name: 'Arc XR-515 5.45x39 carbine',
            shortName: 'XR-515',
            normalizedName: 'arc-xr-515-545x39-carbine',
          ),
          'xr-def': CatalogItem(
            id: 'xr-def',
            name: 'Arc XR-515 5.45x39 carbine Default',
            normalizedName: 'arc-xr-515-545x39-carbine-default',
          ),
        },
        traders: const {},
        requirements: const [],
      );
      final index = TitleMatchIndex.build(catalog);

      // Build a valid V1 crop: 5 words, word 0 has letter ink + 2px gap + 7x16 '1'.
      const height = 22;
      const topY = 3;
      const wordGap = 9;
      const sideMargin = 2;
      const w0Width = 10 + 2 + 7;
      const otherWidth = 14;
      const totalWidth =
          sideMargin * 2 + w0Width + otherWidth * 4 + wordGap * 4;
      final cropBytes = Uint8List(totalWidth * height)
        ..fillRange(0, totalWidth * height, 255);
      void fillRect(int x0, int y0, int w, int h) {
        for (var y = y0; y < y0 + h; y++) {
          for (var x = x0; x < x0 + w; x++) {
            cropBytes[y * totalWidth + x] = 0;
          }
        }
      }

      var cx = sideMargin;
      // Word 0: letter block + 2px gap + printed '1'.
      fillRect(cx, topY, 10, 16);
      final gx = cx + 12;
      fillRect(gx + 2, topY, 2, 16); // solid 2-col stem
      cropBytes[(topY + 1) * totalWidth + gx + 1] = 0;
      fillRect(gx, topY + 14, 7, 2); // full foot spanning both sides
      cx += w0Width + wordGap;
      for (var w = 1; w < 5; w++) {
        fillRect(cx, topY, otherWidth, 16);
        cx += otherWidth + wordGap;
      }

      final v1Evidence = InspectionEvidence(
        markerScore: 0.96,
        markerX: 100,
        markerY: 100,
        titleRect: const TitleRegion(x: 120, y: 100, width: 300, height: 22),
        titleStatus: InspectionTitleStatus.read,
        fir: const InspectionFirReading(
          reason: InspectionFirReason.iconFound,
          score: 0.91,
        ),
        text: 'ZX1 Example combat stimulant injector',
        crop: cropBytes,
        cropWidth: totalWidth,
        cropHeight: height,
        cropDownscaled: false,
        qpcMarker: 1,
        qpcTitle: 2,
        qpcPreprocess: 3,
        qpcOcr: 4,
      );
      final v1Recognised = InspectionRecognised(
        kind: InspectionFrameKind.fullClient,
        scale: 1,
        bestMarkerScore: 0.96,
        evidence: [v1Evidence],
      );

      final vision = FakeScanVision(<String>[], name: 'v1');
      await vision.start();
      final frame = ScanImageFrame(
        runContext: _testRunContext(),
        receipt: ScanReceipt(
          arrivalId: 42,
          modifiedAtUtc: fixedTime,
          receivedAtUtc: fixedTime,
          receivedElapsedMicros: 0,
          epoch: const ScanEpoch(0, 0),
        ),
        image: _tinyImage(7),
      );
      final pending = processScreenshotFrame(
        frame,
        vision: vision,
        resolveCatalog: () => (index: index, mode: GameMode.pvp),
      );
      final call = await vision.imageCalls.at(0);
      call.deliver(v1Recognised);
      final outcome = await pending;

      expect(outcome, isA<ScreenshotScanAccepted>());
      final acc = outcome as ScreenshotScanAccepted;
      expect(acc.itemId, 'zx1');
      expect(acc.arrivalId, 42);
      expect(acc.modifiedAtUtc, fixedTime);
      expect(acc.outcome.evidence.text, v1Evidence.text);
      expect(acc.outcome.evidence.crop, orderedEquals(cropBytes));
      expect(acc.outcome.evidence.fir, v1Evidence.fir);

      // Pure rankOutcome controls without screenshot recovery stay ambiguous.
      final v1Input = recognitionInputFor(v1Recognised);
      final pureTargeted = rankOutcome<InspectionEvidence>(
        index,
        targeted: v1Input,
        mode: GameMode.pvp,
      );
      expect(
        pureTargeted,
        isA<OutcomeRejected<InspectionEvidence>>().having(
          (o) => o.reason,
          'reason',
          OutcomeRejectReason.ambiguous,
        ),
      );
      final pureFullOnly = rankOutcome<InspectionEvidence>(
        index,
        targeted: const RecognitionResultInput<InspectionEvidence>(
          bestMarkerScore: null,
          entries: [],
        ),
        fallback: v1Input,
        mode: GameMode.pvp,
      );
      expect(
        pureFullOnly,
        isA<OutcomeRejected<InspectionEvidence>>().having(
          (o) => o.reason,
          'reason',
          OutcomeRejectReason.ambiguous,
        ),
      );

      // V2: repeated model with added name recovers base on screenshot path.
      final v2Evidence = InspectionEvidence(
        markerScore: 0.95,
        markerX: 110,
        markerY: 110,
        titleRect: const TitleRegion(x: 130, y: 110, width: 320, height: 22),
        titleStatus: InspectionTitleStatus.read,
        fir: const InspectionFirReading(
          reason: InspectionFirReason.iconAbsent,
          score: 0.12,
        ),
        text: 'Arc XR-S15 5.45x39 carbine XR-515 Pine',
        crop: cropBytes,
        cropWidth: totalWidth,
        cropHeight: height,
        cropDownscaled: false,
        qpcMarker: 10,
        qpcTitle: 20,
        qpcPreprocess: 30,
        qpcOcr: 40,
      );
      final v2Recognised = InspectionRecognised(
        kind: InspectionFrameKind.fullClient,
        scale: 1,
        bestMarkerScore: 0.95,
        evidence: [v2Evidence],
      );
      final v2Frame = ScanImageFrame(
        runContext: _testRunContext(),
        receipt: ScanReceipt(
          arrivalId: 43,
          modifiedAtUtc: fixedTime,
          receivedAtUtc: fixedTime,
          receivedElapsedMicros: 0,
          epoch: const ScanEpoch(0, 0),
        ),
        image: _tinyImage(8),
      );
      final v2Pending = processScreenshotFrame(
        v2Frame,
        vision: vision,
        resolveCatalog: () => (index: index, mode: GameMode.pvp),
      );
      final v2Call = await vision.imageCalls.at(1);
      v2Call.deliver(v2Recognised);
      final v2Outcome = await v2Pending;

      expect(v2Outcome, isA<ScreenshotScanAccepted>());
      final v2Acc = v2Outcome as ScreenshotScanAccepted;
      expect(v2Acc.itemId, 'xr-base');
      expect(v2Acc.arrivalId, 43);
      expect(v2Acc.modifiedAtUtc, fixedTime);
      expect(v2Acc.outcome.evidence.text, v2Evidence.text);
      expect(v2Acc.outcome.evidence.crop, orderedEquals(cropBytes));
      expect(v2Acc.outcome.evidence.fir, v2Evidence.fir);

      // Pure rankOutcome controls without screenshot recovery stay ambiguous for V2 too.
      final v2Input = recognitionInputFor(v2Recognised);
      for (final pureOutcome in [
        rankOutcome<InspectionEvidence>(
          index,
          targeted: v2Input,
          mode: GameMode.pvp,
        ),
        rankOutcome<InspectionEvidence>(
          index,
          targeted: const RecognitionResultInput<InspectionEvidence>(
            bestMarkerScore: null,
            entries: [],
          ),
          fallback: v2Input,
          mode: GameMode.pvp,
        ),
      ]) {
        expect(
          pureOutcome,
          isA<OutcomeRejected<InspectionEvidence>>().having(
            (o) => o.reason,
            'reason',
            OutcomeRejectReason.ambiguous,
          ),
        );
      }

      // Wrong mode must reject catalogModeMismatch.
      final wrongModePending = processScreenshotFrame(
        frame,
        vision: vision,
        resolveCatalog: () => (index: index, mode: GameMode.pve),
      );
      final wrongCall = await vision.imageCalls.at(2);
      wrongCall.deliver(v1Recognised);
      final wrongOutcome = await wrongModePending;
      expect(
        wrongOutcome,
        isA<ScreenshotScanMatchRejected>().having(
          (o) => o.outcome.reason,
          'reason',
          OutcomeRejectReason.catalogModeMismatch,
        ),
      );

      await vision.close();
    });

    test('raw listener rebind cannot deliver stale input', () async {
      final folderA = await Directory(
        '${tempRoot.path}${Platform.pathSeparator}raw_a',
      ).create();
      final folderB = await Directory(
        '${tempRoot.path}${Platform.pathSeparator}raw_b',
      ).create();
      final settings = _FakeSettings(folderA.path);
      final clock = DateTime.utc(2026, 12, 22, 13, 0, 0);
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

      // Install an earlier raw listener BEFORE starting the adapter.
      var switched = false;
      final rebindSeen = Completer<void>();
      final rawSub = intake.arrivals.listen((_) {
        if (!switched) {
          switched = true;
          settings.setScreenshotDirectory(folderB.path);
        }
      });
      final eventSub = intake.events.listen((event) {
        if (switched &&
            event is ScreenshotIntakeBindingChanged &&
            !rebindSeen.isCompleted) {
          rebindSeen.complete();
        }
      });

      final decodedTags = <int>[];
      final results = <ScanFrame>[];
      final errors = <Object>[];
      final bDone = Completer<void>();

      final input = IntakeScanInput(
        runContext: _testRunContext(),
        intake: intake,
        decode: (bytes) async {
          decodedTags.add(bytes.first);
          return ScanImageDecoded(_tinyImage(bytes.first));
        },
      );
      await input.start<ScanFrame>(
        consume: (frame) async => frame,
        onResult: (frame, _) {
          results.add(frame);
          if (frame is ScanImageFrame &&
              frame.image.bytes[0] == 2 &&
              !bDone.isCompleted) {
            bDone.complete();
          }
        },
        onError: (_, error, _) => errors.add(error),
      );
      await intake.initialize();

      final tA = DateTime.utc(2026, 12, 22, 13, 1, 0);
      final tB = DateTime.utc(2026, 12, 22, 13, 2, 0);
      await _writeFile(tempRoot, folderA, 'stale_a.png', [1, 1, 1], tA);
      await intake.rescan();
      await rebindSeen.future;
      await intake.ready;

      await _writeFile(tempRoot, folderB, 'fresh_b.png', [2, 2, 2], tB);
      await intake.rescan();
      await bDone.future;

      expect(decodedTags, [2]);
      expect(results, hasLength(1));
      expect(results.single.arrivalId, 1);
      expect(results.single.modifiedAtUtc, tB);
      expect(errors, isEmpty);

      final cleanupA = intake.beginCleanupBatch(['stale_a.png']);
      expect(cleanupA.submit, ['stale_a.png']);
      cleanupA.release();

      await rawSub.cancel();
      await eventSub.cancel();
      await input.close();
      await intake.close();
    });

    test('close suppresses a late consumer error', () async {
      final folder = await Directory(
        '${tempRoot.path}${Platform.pathSeparator}close_err',
      ).create();
      final settings = _FakeSettings(folder.path);
      final clock = DateTime.utc(2026, 12, 22, 14, 0, 0);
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
      final failFirst = Completer<void>();
      final results = <int>[];
      final errors = <Object>[];

      final input = IntakeScanInput(
        runContext: _testRunContext(),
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
            await failFirst.future;
            throw StateError('late boom');
          }
          return frame.arrivalId;
        },
        onResult: (_, id) => results.add(id),
        onError: (_, error, _) => errors.add(error),
      );
      await intake.initialize();

      final t = DateTime.utc(2026, 12, 22, 14, 1, 0);
      await _writeFile(tempRoot, folder, 'first.png', [1, 2, 3], t);
      await _writeFile(tempRoot, folder, 'second.png', [4, 5, 6], t);
      await intake.rescan();
      await firstEntered.future;

      final closing = input.close();
      failFirst.complete();
      await closing;
      await input.close();

      expect(results, isEmpty);
      expect(errors, isEmpty);
      expect(decodeCount, 1);

      final cleanup = intake.beginCleanupBatch(['first.png', 'second.png']);
      expect(cleanup.submit, ['first.png', 'second.png']);
      cleanup.release();

      // Repeat rebind with decode blocked: old completion never enters consumer.
      final folder2 = await Directory(
        '${tempRoot.path}${Platform.pathSeparator}decode_rebind',
      ).create();
      final decodeEntered = Completer<void>();
      final finishDecode = Completer<void>();
      var consumedCount = 0;

      final input2 = IntakeScanInput(
        runContext: _testRunContext(),
        intake: intake,
        decode: (bytes) async {
          if (!decodeEntered.isCompleted) decodeEntered.complete();
          await finishDecode.future;
          return ScanImageDecoded(_tinyImage(1));
        },
      );
      await input2.start<void>(
        consume: (_) async {
          consumedCount++;
        },
      );
      await _writeFile(tempRoot, folder, 'blocked_decode.png', [9, 9, 9], t);
      await intake.rescan();
      await decodeEntered.future;

      settings.setScreenshotDirectory(folder2.path);
      await intake.ready;
      finishDecode.complete();
      await input2.close();

      expect(consumedCount, 0);
      final cleanupDecode = intake.beginCleanupBatch(['blocked_decode.png']);
      expect(cleanupDecode.submit, ['blocked_decode.png']);
      cleanupDecode.release();

      await intake.close();
    });

    test('pending bytes exclude the active head', () async {
      final folder = await Directory(
        '${tempRoot.path}${Platform.pathSeparator}pending_bytes',
      ).create();
      final settings = _FakeSettings(folder.path);
      final clock = DateTime.utc(2026, 12, 22, 15, 0, 0);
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

      final firstEntered = Completer<void>();
      final releaseFirst = Completer<void>();
      final secondEntered = Completer<void>();
      final releaseSecond = Completer<void>();
      final allDone = Completer<void>();
      final deliveredIds = <int>[];

      final input = IntakeScanInput(
        runContext: _testRunContext(),
        intake: intake,
        decode: (bytes) async => ScanImageDecoded(_tinyImage(bytes.length)),
      );
      await input.start<int>(
        consume: (frame) async {
          deliveredIds.add(frame.arrivalId);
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
          if (id == 3 && !allDone.isCompleted) allDone.complete();
        },
      );
      await intake.initialize();

      final t = DateTime.utc(2026, 12, 22, 15, 1, 0);
      await _writeFile(tempRoot, folder, 'p1.png', List<int>.filled(8, 1), t);
      await _writeFile(tempRoot, folder, 'p2.png', List<int>.filled(3, 2), t);
      await _writeFile(tempRoot, folder, 'p3.png', List<int>.filled(5, 3), t);
      await intake.rescan();
      await firstEntered.future;

      // Active head is 8 bytes; waiting queue holds 3 + 5 = 8 bytes.
      expect(input.pendingEncodedBytes, 8);

      releaseFirst.complete();
      await secondEntered.future;
      // Active head is 3 bytes; waiting queue holds 5 bytes.
      expect(input.pendingEncodedBytes, 5);

      releaseSecond.complete();
      await allDone.future;
      expect(input.pendingEncodedBytes, 0);
      expect(deliveredIds, [1, 2, 3]);

      await input.close();
      expect(input.pendingEncodedBytes, 0);

      // Repeat with 10 and 100 distinct 1 KiB files while the head blocks.
      for (final count in [10, 100]) {
        final burstDir = await Directory(
          '${tempRoot.path}${Platform.pathSeparator}burst_$count',
        ).create();
        settings.setScreenshotDirectory(burstDir.path);
        await intake.ready;

        final headEntered = Completer<void>();
        final releaseHead = Completer<void>();
        final burstDone = Completer<void>();
        final ids = <int>[];
        final burstInput = IntakeScanInput(
          runContext: _testRunContext(),
          intake: intake,
          decode: (bytes) async => ScanImageDecoded(_tinyImage(1)),
        );
        await burstInput.start<int>(
          consume: (frame) async {
            ids.add(frame.arrivalId);
            if (frame.arrivalId == 1) {
              headEntered.complete();
              await releaseHead.future;
            }
            return frame.arrivalId;
          },
          onResult: (_, id) {
            if (id == count && !burstDone.isCompleted) burstDone.complete();
          },
        );

        final payload = List<int>.filled(1024, 42);
        final names = <String>[];
        for (var i = 1; i <= count; i++) {
          final name = 'shot_${i.toString().padLeft(3, '0')}.png';
          names.add(name);
          await _writeFile(tempRoot, burstDir, name, payload, t);
        }
        await intake.rescan();
        await headEntered.future;

        expect(burstInput.pendingEncodedBytes, (count - 1) * 1024);

        releaseHead.complete();
        await burstDone.future;
        expect(burstInput.pendingEncodedBytes, 0);
        expect(ids, List<int>.generate(count, (i) => i + 1));

        final cleanup = intake.beginCleanupBatch(names);
        expect(cleanup.submit, names);
        cleanup.release();

        await burstInput.close();
        expect(burstInput.pendingEncodedBytes, 0);
      }

      await intake.close();
    });

    test('rebind drops only waiting bytes', () async {
      final folder1 = await Directory(
        '${tempRoot.path}${Platform.pathSeparator}rebind_bytes_1',
      ).create();
      final folder2 = await Directory(
        '${tempRoot.path}${Platform.pathSeparator}rebind_bytes_2',
      ).create();
      final settings = _FakeSettings(folder1.path);
      final clock = DateTime.utc(2026, 12, 22, 16, 0, 0);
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

      final headEntered = Completer<void>();
      final releaseHead = Completer<void>();
      final input = IntakeScanInput(
        runContext: _testRunContext(),
        intake: intake,
        decode: (bytes) async => ScanImageDecoded(_tinyImage(bytes.length)),
      );
      await input.start<int>(
        consume: (frame) async {
          if (frame.arrivalId == 1) {
            headEntered.complete();
            await releaseHead.future;
          }
          return frame.arrivalId;
        },
      );
      await intake.initialize();

      final t = DateTime.utc(2026, 12, 22, 16, 1, 0);
      await _writeFile(tempRoot, folder1, 'a.png', List<int>.filled(8, 1), t);
      await _writeFile(tempRoot, folder1, 'b.png', List<int>.filled(3, 2), t);
      await _writeFile(tempRoot, folder1, 'c.png', List<int>.filled(5, 3), t);
      await intake.rescan();
      await headEntered.future;

      expect(input.pendingEncodedBytes, 8);

      // Rebind while head is still blocked.
      settings.setScreenshotDirectory(folder2.path);
      await intake.ready;

      // Waiting bytes drop to 0 immediately; active head stays protected.
      expect(input.pendingEncodedBytes, 0);
      final duringActive = intake.beginCleanupBatch([
        'a.png',
        'b.png',
        'c.png',
      ]);
      expect(duringActive.submit, ['b.png', 'c.png']);
      duringActive.release();

      releaseHead.complete();
      await input.close();
      expect(input.pendingEncodedBytes, 0);

      final afterClose = intake.beginCleanupBatch(['a.png', 'b.png', 'c.png']);
      expect(afterClose.submit, ['a.png', 'b.png', 'c.png']);
      afterClose.release();

      await intake.close();
    });

    test('queued receipts survive mode and session changes', () async {
      // Intake case: hold A, admit valid B and corrupt C at epoch (2, 7),
      // advance both counters before dequeue.
      final folder = await Directory(
        '${tempRoot.path}${Platform.pathSeparator}receipt_epoch',
      ).create();
      final settings = _FakeSettings(folder.path);
      var currentUtc = DateTime(2026, 12, 23, 12, 0, 0);
      var currentElapsedUs = 0;
      var currentEpoch = const ScanEpoch(1, 3);
      final watcher = ScreenshotDirectoryWatcher(
        stabilityDelay: Duration.zero,
        pollInterval: const Duration(hours: 1),
        clock: () => currentUtc.toUtc(),
      );
      final intake = ScreenshotIntake(
        settings: settings,
        watcher: watcher,
        clock: () => currentUtc.toUtc(),
      );

      final firstEntered = Completer<void>();
      final releaseFirst = Completer<void>();
      final delivered = <ScanFrame>[];
      final allDone = Completer<void>();

      final input = IntakeScanInput(
        intake: intake,
        runContext: ScanRunContext(
          utcNow: () => currentUtc,
          elapsedMicros: () => currentElapsedUs,
          readEpoch: () => currentEpoch,
        ),
        decode: (bytes) async {
          if (bytes.length == 1 && bytes[0] == 0xFF) {
            return const ScanImageDecodeFailed('corrupt test bytes');
          }
          return ScanImageDecoded(_tinyImage(bytes.first));
        },
      );
      await input.start<int>(
        consume: (frame) async {
          delivered.add(frame);
          if (delivered.length == 1) {
            firstEntered.complete();
            await releaseFirst.future;
          }
          return frame.arrivalId;
        },
        onResult: (_, _) {
          if (delivered.length == 3 && !allDone.isCompleted) {
            allDone.complete();
          }
        },
      );
      await intake.initialize();

      final saveA = DateTime.utc(2026, 12, 23, 12, 0, 1);
      final saveB = DateTime.utc(2026, 12, 23, 12, 0, 2);
      final saveC = DateTime.utc(2026, 12, 23, 12, 0, 3);
      final receiptAUtc = currentUtc.toUtc();
      await _writeFile(tempRoot, folder, 'a.png', [1, 2, 3, 4], saveA);
      await intake.rescan();
      await firstEntered.future;

      // Admit valid B and corrupt C at epoch (2, 7) while A is blocked.
      currentEpoch = const ScanEpoch(2, 7);
      final receiptBLocal = DateTime(2026, 12, 23, 12, 0, 5);
      currentUtc = receiptBLocal;
      currentElapsedUs = 45000;
      await _writeFile(tempRoot, folder, 'b.png', [5, 6, 7, 8], saveB);
      await _writeFile(tempRoot, folder, 'c.png', [0xFF], saveC);
      await intake.rescan();

      // Advance both epoch counters and clocks before B and C dequeue.
      currentEpoch = const ScanEpoch(3, 8);
      currentUtc = DateTime.utc(2026, 12, 23, 12, 5, 0);
      currentElapsedUs = 999000;

      releaseFirst.complete();
      await allDone.future;

      await input.close();
      await intake.close();

      expect(delivered, hasLength(3));
      expect(delivered[0].receipt.arrivalId, 1);
      expect(delivered[0].receipt.receivedAtUtc, receiptAUtc);
      expect(delivered[0].receipt.receivedAtUtc.isUtc, isTrue);
      expect(delivered[0].receipt.receivedElapsedMicros, 0);
      expect(delivered[0].receipt.epoch, const ScanEpoch(1, 3));

      expect(delivered[1], isA<ScanImageFrame>());
      expect(delivered[1].receipt.arrivalId, 2);
      expect(delivered[1].receipt.modifiedAtUtc, saveB);
      expect(delivered[1].receipt.receivedAtUtc, receiptBLocal.toUtc());
      expect(delivered[1].receipt.receivedAtUtc.isUtc, isTrue);
      expect(delivered[1].receipt.receivedElapsedMicros, 45000);
      expect(delivered[1].receipt.epoch, const ScanEpoch(2, 7));

      expect(delivered[2], isA<ScanDecodeFailedFrame>());
      expect(delivered[2].receipt.arrivalId, 3);
      expect(delivered[2].receipt.modifiedAtUtc, saveC);
      expect(delivered[2].receipt.receivedAtUtc, receiptBLocal.toUtc());
      expect(delivered[2].receipt.receivedElapsedMicros, 45000);
      expect(delivered[2].receipt.epoch, const ScanEpoch(2, 7));

      // Paired fixture case: explicit zero elapsed and epoch (2, 7) survive
      // clock and epoch advances during decode for both valid and corrupt B/C.
      final fixtureA = await _writeFile(tempRoot, tempRoot, 'fix_a.png', [
        1,
        2,
        3,
        4,
      ], saveA);
      final fixtureB = await _writeFile(tempRoot, tempRoot, 'fix_b.png', [
        5,
        6,
        7,
        8,
      ], saveB);
      final fixtureC = await _writeFile(tempRoot, tempRoot, 'fix_c.png', [
        0xFF,
      ], saveC);
      var fixtureUtc = DateTime.utc(2026, 12, 23, 12, 0, 5);
      var fixtureElapsed = 0;
      var fixtureEpoch = const ScanEpoch(2, 7);
      final fixtureFrames = <ScanFrame>[];
      final decodeBEntered = Completer<void>();
      final releaseDecodeB = Completer<void>();
      final decodeCEntered = Completer<void>();
      final releaseDecodeC = Completer<void>();

      final fixtureInput = FixtureScanInput(
        entries: [
          FixtureScanEntry(
            path: fixtureA.path,
            modifiedAtUtc: saveA,
            receivedAtUtc: receiptAUtc,
            receivedElapsedMicros: 0,
            epoch: const ScanEpoch(1, 3),
          ),
          FixtureScanEntry(path: fixtureB.path, modifiedAtUtc: saveB),
          FixtureScanEntry(path: fixtureC.path, modifiedAtUtc: saveC),
        ],
        runContext: ScanRunContext(
          utcNow: () => fixtureUtc,
          elapsedMicros: () => fixtureElapsed,
          readEpoch: () => fixtureEpoch,
        ),
        decode: (bytes) async {
          if (bytes.first == 5) {
            decodeBEntered.complete();
            await releaseDecodeB.future;
            return ScanImageDecoded(_tinyImage(bytes.first));
          }
          if (bytes.length == 1 && bytes[0] == 0xFF) {
            decodeCEntered.complete();
            await releaseDecodeC.future;
            return const ScanImageDecodeFailed('corrupt fixture bytes');
          }
          return ScanImageDecoded(_tinyImage(bytes.first));
        },
      );
      final fixtureRun = fixtureInput.start<int>(
        consume: (frame) async {
          fixtureFrames.add(frame);
          return frame.arrivalId;
        },
      );
      await decodeBEntered.future;
      fixtureEpoch = const ScanEpoch(3, 8);
      fixtureUtc = DateTime.utc(2026, 12, 23, 12, 9, 0);
      fixtureElapsed = 500000;
      releaseDecodeB.complete();

      await decodeCEntered.future;
      fixtureEpoch = const ScanEpoch(4, 9);
      fixtureUtc = DateTime.utc(2026, 12, 23, 12, 10, 0);
      fixtureElapsed = 900000;
      releaseDecodeC.complete();

      await fixtureRun;
      await fixtureInput.close();

      expect(fixtureFrames, hasLength(3));
      expect(fixtureFrames[0].receipt.epoch, const ScanEpoch(1, 3));
      expect(fixtureFrames[0].receipt.receivedElapsedMicros, 0);
      expect(fixtureFrames[1], isA<ScanImageFrame>());
      expect(fixtureFrames[1].receipt.epoch, const ScanEpoch(2, 7));
      expect(
        fixtureFrames[1].receipt.receivedAtUtc,
        DateTime.utc(2026, 12, 23, 12, 0, 5),
      );
      expect(fixtureFrames[1].receipt.receivedElapsedMicros, 0);
      expect(fixtureFrames[2], isA<ScanDecodeFailedFrame>());
      expect(fixtureFrames[2].receipt.epoch, const ScanEpoch(3, 8));
      expect(
        fixtureFrames[2].receipt.receivedAtUtc,
        DateTime.utc(2026, 12, 23, 12, 9, 0),
      );
      expect(fixtureFrames[2].receipt.receivedElapsedMicros, 500000);
    });

    test('delivery order does not rewrite save or receipt', () async {
      final folder = await Directory(
        '${tempRoot.path}${Platform.pathSeparator}late_older',
      ).create();
      final settings = _FakeSettings(folder.path);
      final receipt1Utc = DateTime.utc(2026, 12, 23, 13, 1, 1);
      final receipt2Utc = DateTime.utc(2026, 12, 23, 13, 1, 2);
      final receipt3Utc = DateTime.utc(2026, 12, 23, 13, 1, 5);
      final receiptQueue = [receipt1Utc, receipt2Utc, receipt3Utc];
      final elapsedQueue = [1000, 2000, 5000];
      var receiptIndex = 0;

      final watcher = ScreenshotDirectoryWatcher(
        stabilityDelay: Duration.zero,
        pollInterval: const Duration(hours: 1),
        clock: () => receipt3Utc,
      );
      final intake = ScreenshotIntake(
        settings: settings,
        watcher: watcher,
        clock: () => receipt3Utc,
      );

      final firstEntered = Completer<void>();
      final releaseFirst = Completer<void>();
      final delivered = <ScanFrame>[];
      final allDone = Completer<void>();

      final input = IntakeScanInput(
        runContext: _testRunContext(
          utcNow: () => receiptQueue[receiptIndex],
          elapsedMicros: () => elapsedQueue[receiptIndex++],
        ),
        intake: intake,
        decode: (bytes) async => ScanImageDecoded(_tinyImage(bytes.first)),
      );
      await input.start<int>(
        consume: (frame) async {
          delivered.add(frame);
          if (delivered.length == 1) {
            firstEntered.complete();
            await releaseFirst.future;
          }
          return frame.arrivalId;
        },
        onResult: (_, _) {
          if (delivered.length == 3 && !allDone.isCompleted) {
            allDone.complete();
          }
        },
      );
      await intake.initialize();

      final sameBytes = Uint8List.fromList([7, 8, 9, 10]);
      final tNew = DateTime.utc(2026, 12, 23, 13, 1, 0);
      final tOld = DateTime.utc(2026, 12, 23, 13, 0, 30);

      await _writeFile(tempRoot, folder, 'n1.png', sameBytes, tNew);
      await _writeFile(tempRoot, folder, 'n2.png', sameBytes, tNew);
      await intake.rescan();
      await firstEntered.future;

      await _writeFile(tempRoot, folder, 'older_late.png', sameBytes, tOld);
      await intake.rescan();

      releaseFirst.complete();
      await allDone.future;

      await input.close();
      await intake.close();

      expect(delivered.map((f) => f.arrivalId).toList(), [1, 2, 3]);
      expect(delivered.map((f) => f.modifiedAtUtc).toList(), [
        tNew,
        tNew,
        tOld,
      ]);
      expect(delivered.map((f) => f.receipt.receivedAtUtc).toList(), [
        receipt1Utc,
        receipt2Utc,
        receipt3Utc,
      ]);
      expect(delivered.map((f) => f.receipt.receivedElapsedMicros).toList(), [
        1000,
        2000,
        5000,
      ]);

      // Paired fixture case with non-UTC local DateTime inputs normalized.
      final f1 = await _writeFile(
        tempRoot,
        tempRoot,
        'late_f1.png',
        sameBytes,
        tNew,
      );
      final f2 = await _writeFile(
        tempRoot,
        tempRoot,
        'late_f2.png',
        sameBytes,
        tNew,
      );
      final f3 = await _writeFile(
        tempRoot,
        tempRoot,
        'late_f3.png',
        sameBytes,
        tOld,
      );
      final fixtureDelivered = <ScanFrame>[];
      final fixtureInput = FixtureScanInput(
        runContext: _testRunContext(),
        entries: [
          FixtureScanEntry(
            path: f1.path,
            modifiedAtUtc: tNew.toLocal(),
            receivedAtUtc: receipt1Utc.toLocal(),
            receivedElapsedMicros: 1000,
          ),
          FixtureScanEntry(
            path: f2.path,
            modifiedAtUtc: tNew.toLocal(),
            receivedAtUtc: receipt2Utc.toLocal(),
            receivedElapsedMicros: 2000,
          ),
          FixtureScanEntry(
            path: f3.path,
            modifiedAtUtc: tOld.toLocal(),
            receivedAtUtc: receipt3Utc.toLocal(),
            receivedElapsedMicros: 5000,
          ),
        ],
        decode: (bytes) async => ScanImageDecoded(_tinyImage(bytes.first)),
      );
      await fixtureInput.start<int>(
        consume: (frame) async {
          fixtureDelivered.add(frame);
          return frame.arrivalId;
        },
      );
      await fixtureInput.close();

      expect(fixtureDelivered.map((f) => f.arrivalId).toList(), [1, 2, 3]);
      expect(fixtureDelivered.map((f) => f.modifiedAtUtc).toList(), [
        tNew,
        tNew,
        tOld,
      ]);
      expect(
        fixtureDelivered.every(
          (f) => f.modifiedAtUtc.isUtc && f.receipt.receivedAtUtc.isUtc,
        ),
        isTrue,
      );
      expect(fixtureDelivered.map((f) => f.receipt.receivedAtUtc).toList(), [
        receipt1Utc,
        receipt2Utc,
        receipt3Utc,
      ]);
      expect(
        fixtureDelivered.map((f) => f.receipt.receivedElapsedMicros).toList(),
        [1000, 2000, 5000],
      );
    });

    test('held input and fixture submit only owned pixels', () async {
      final tinyImg = img.Image(width: 6, height: 4, numChannels: 3);
      tinyImg.setPixelRgb(0, 0, 120, 80, 40);
      final pngBytes = Uint8List.fromList(img.encodePng(tinyImg));
      final saveTime = DateTime.utc(2026, 12, 24, 9, 0, 0);

      final folder = await Directory(
        '${tempRoot.path}${Platform.pathSeparator}i3_held',
      ).create();
      final fixtureValid = await _writeFile(
        tempRoot,
        tempRoot,
        'i3_valid.png',
        pngBytes,
        saveTime,
      );
      final fixtureBad = await _writeFile(
        tempRoot,
        tempRoot,
        'i3_bad.png',
        const [0, 1, 2, 3],
        saveTime,
      );

      final nowUtc = DateTime.utc(2026, 12, 24, 9, 0, 0, 50);
      var elapsedUs = 10000;
      const fixedEpoch = ScanEpoch(4, 9);

      final index = TitleMatchIndex.build(
        CatalogSnapshot(
          mode: GameMode.pvp,
          revision: 'rev-i3',
          observedAt: DateTime.utc(2026, 12, 24),
          items: {
            'item-i3': CatalogItem(
              id: 'item-i3',
              name: 'I3 Test Medkit',
              shortName: 'I3',
              normalizedName: 'i3 test medkit',
            ),
          },
          traders: const {},
          requirements: const [],
        ),
      );
      final evidence = InspectionEvidence(
        markerScore: 0.95,
        markerX: 10,
        markerY: 12,
        titleRect: const TitleRegion(x: 20, y: 12, width: 100, height: 18),
        titleStatus: InspectionTitleStatus.read,
        fir: const InspectionFirReading(
          reason: InspectionFirReason.iconAbsent,
          score: 0.1,
        ),
        text: 'I3 Test Medkit',
        crop: Uint8List.fromList([1, 2, 3, 4]),
        cropWidth: 2,
        cropHeight: 2,
        cropDownscaled: false,
        qpcMarker: 1,
        qpcTitle: 2,
        qpcPreprocess: 3,
        qpcOcr: 4,
      );

      final fixtureVision = FakeScanVision(<String>[], name: 'i3-fix');
      await fixtureVision.start();
      final fixtureOutcomes = <ScreenshotScanOutcome>[];
      final fixtureInput = FixtureScanInput(
        entries: [
          FixtureScanEntry(path: fixtureBad.path, modifiedAtUtc: saveTime),
          FixtureScanEntry(path: fixtureValid.path, modifiedAtUtc: saveTime),
        ],
        runContext: ScanRunContext(
          utcNow: () => nowUtc,
          elapsedMicros: () => elapsedUs,
          readEpoch: () => fixedEpoch,
        ),
      );
      final fixtureRun = fixtureInput.start<ScreenshotScanOutcome>(
        consume: (frame) {
          elapsedUs += 5000;
          return processScreenshotFrame(
            frame,
            vision: fixtureVision,
            resolveCatalog: () => (index: index, mode: GameMode.pvp),
            match: (idx, {targeted, fullClient, required mode}) async {
              elapsedUs += 7000;
              return matchScreenshotRecognitionOffUi(
                idx,
                targeted: targeted,
                fullClient: fullClient,
                mode: mode,
              );
            },
          );
        },
        onResult: (_, o) => fixtureOutcomes.add(o),
      );

      final fixCall = await fixtureVision.imageCalls.at(0);
      elapsedUs += 40000;
      fixCall.deliver(
        InspectionRecognised(
          kind: InspectionFrameKind.fullClient,
          scale: 1,
          bestMarkerScore: 0.95,
          evidence: [evidence],
        ),
      );
      await fixtureRun;
      await fixtureInput.close();
      await fixtureVision.close();

      expect(fixtureVision.imageCalls.length, 1);
      expect(fixtureOutcomes[0], isA<ScreenshotScanDecodeFailed>());
      expect(fixtureOutcomes[1], isA<ScreenshotScanAccepted>());
      expect(fixtureOutcomes[1].receipt.epoch, fixedEpoch);
      expect(fixtureOutcomes[1].stageStamps.visionElapsedMicros, isNotNull);
      expect(fixtureOutcomes[1].stageStamps.matchingElapsedMicros, isNotNull);
      expect(
        fixtureOutcomes[1].stageStamps.matchingElapsedMicros!,
        greaterThan(fixtureOutcomes[1].stageStamps.visionElapsedMicros!),
      );

      // Held intake path with identical bytes and stepped clock.
      final settings = _FakeSettings(folder.path);
      final watcher = ScreenshotDirectoryWatcher(
        stabilityDelay: Duration.zero,
        pollInterval: const Duration(hours: 1),
        clock: () => nowUtc,
      );
      final intake = ScreenshotIntake(
        settings: settings,
        watcher: watcher,
        clock: () => nowUtc,
      );
      final intakeVision = FakeScanVision(<String>[], name: 'i3-in');
      await intakeVision.start();
      final intakeOutcomes = <ScreenshotScanOutcome>[];
      final intakeDone = Completer<void>();
      final intakeInput = IntakeScanInput(
        intake: intake,
        runContext: ScanRunContext(
          utcNow: () => nowUtc,
          elapsedMicros: () => elapsedUs,
          readEpoch: () => fixedEpoch,
        ),
      );
      await intakeInput.start<ScreenshotScanOutcome>(
        consume: (frame) {
          elapsedUs += 5000;
          return processScreenshotFrame(
            frame,
            vision: intakeVision,
            resolveCatalog: () => (index: index, mode: GameMode.pvp),
            match: (idx, {targeted, fullClient, required mode}) async {
              elapsedUs += 7000;
              return matchScreenshotRecognitionOffUi(
                idx,
                targeted: targeted,
                fullClient: fullClient,
                mode: mode,
              );
            },
          );
        },
        onResult: (_, o) {
          intakeOutcomes.add(o);
          if (intakeOutcomes.length == 2 && !intakeDone.isCompleted) {
            intakeDone.complete();
          }
        },
      );
      await intake.initialize();
      await _writeFile(tempRoot, folder, 'a_bad.png', const [
        0,
        1,
        2,
      ], saveTime);
      await _writeFile(tempRoot, folder, 'b_valid.png', pngBytes, saveTime);
      await intake.rescan();

      final inCall = await intakeVision.imageCalls.at(0);
      elapsedUs += 40000;
      inCall.deliver(
        InspectionRecognised(
          kind: InspectionFrameKind.fullClient,
          scale: 1,
          bestMarkerScore: 0.95,
          evidence: [evidence],
        ),
      );
      await intakeDone.future;
      await intakeInput.close();
      await intakeVision.close();
      await intake.close();

      expect(intakeVision.imageCalls.length, 1);
      expect(inCall.image.width, fixCall.image.width);
      expect(inCall.image.height, fixCall.image.height);
      expect(inCall.image.bytes, orderedEquals(fixCall.image.bytes));
      expect(intakeOutcomes[0], isA<ScreenshotScanDecodeFailed>());
      expect(intakeOutcomes[1], isA<ScreenshotScanAccepted>());
      expect(intakeOutcomes[1].receipt.epoch, fixedEpoch);
      expect(intakeOutcomes[1].stageStamps.visionElapsedMicros, isNotNull);
      expect(intakeOutcomes[1].stageStamps.matchingElapsedMicros, isNotNull);
    });

    test('watcher waits before the next payload and protects the batch', () async {
      Future<void> runBurst(int count, String subName) async {
        final folder = await Directory(
          '${tempRoot.path}${Platform.pathSeparator}$subName',
        ).create();
        final settings = _FakeSettings(folder.path);
        final clock = DateTime.utc(2026, 12, 24, 10, 0, 0);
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

        final rawArrivals = <String>[];
        var scanEndedCount = 0;
        String? mapNewest;
        final mapSub = intake.events.listen((event) {
          switch (event) {
            case ScreenshotIntakeArrival(:final arrival):
              final name = arrival.path.split(Platform.pathSeparator).last;
              rawArrivals.add(name);
              mapNewest = name;
            case ScreenshotIntakeScanEnded():
              scanEndedCount++;
            case ScreenshotIntakeBindingChanged() || ScreenshotIntakeBaseline():
              break;
          }
        });

        final firstEntered = Completer<void>();
        final releaseFirst = Completer<void>();
        final deliveredIds = <int>[];
        var decodeCount = 0;
        var payloadReadCount = 0;
        final readPaths = <String>{};

        final input = IntakeScanInput(
          intake: intake,
          runContext: _testRunContext(utcNow: () => clock),
          decode: (bytes) async {
            decodeCount++;
            return ScanImageDecoded(_tinyImage(decodeCount % 200));
          },
        );
        intake.attachScanConsumerPacing(() => input.activeDrain);
        await input.start<int>(
          consume: (frame) async {
            deliveredIds.add(frame.arrivalId);
            if (deliveredIds.length == 1) {
              firstEntered.complete();
              await releaseFirst.future;
            }
            return frame.arrivalId;
          },
        );
        await intake.initialize();

        final names = <String>[];
        final staged = <(File, String)>[];
        for (var i = 0; i < count; i++) {
          final name = 'shot_${i.toString().padLeft(3, '0')}.png';
          names.add(name);
          final tmp = File(
            '${tempRoot.path}${Platform.pathSeparator}.batch_${subName}_$name',
          );
          await tmp.writeAsBytes([
            i % 250,
            (i + 1) % 250,
            (i + 2) % 250,
            (i + 3) % 250,
          ], flush: true);
          await tmp.setLastModified(clock.add(Duration(seconds: i + 1)));
          staged.add((tmp, '${folder.path}${Platform.pathSeparator}$name'));
        }
        for (final (tmp, dest) in staged) {
          tmp.renameSync(dest);
        }

        final waitingForDrain = Completer<void>();
        void onPendingBatch() {
          if (intake.hasPendingScanBatch.value &&
              !waitingForDrain.isCompleted) {
            waitingForDrain.complete();
          }
        }

        intake.hasPendingScanBatch.addListener(onPendingBatch);

        final countingDir = _CountingDirectory(
          folder,
          onReadBytes: (path) {
            payloadReadCount++;
            readPaths.add(path);
          },
        );
        await IOOverrides.runZoned(
          () async {
            final rescanFuture = intake.rescan();
            await firstEntered.future;
            await waitingForDrain.future;

            // While A is blocked and the watcher is waiting on the drain before
            // reading candidate #2, only A's payload has been read, pending
            // bytes stay 0, and cleanup cannot recycle any of the batch.
            expect(intake.hasPendingScanBatch.value, isTrue);
            expect(payloadReadCount, 1);
            expect(rawArrivals, hasLength(1));
            expect(input.pendingEncodedBytes, 0);
            expect(scanEndedCount, 0);
            final blockedCleanup = intake.beginCleanupBatch(names);
            expect(blockedCleanup.submit, isEmpty);
            blockedCleanup.release();

            releaseFirst.complete();
            await rescanFuture;
          },
          createDirectory: (path) =>
              path == folder.path ? countingDir : Directory(path),
        );

        intake.hasPendingScanBatch.removeListener(onPendingBatch);
        await input.close();

        expect(intake.hasPendingScanBatch.value, isFalse);
        expect(readPaths, hasLength(count));
        expect(deliveredIds, List<int>.generate(count, (i) => i + 1));
        expect(rawArrivals, names);
        expect(mapNewest, names.last);
        expect(scanEndedCount, greaterThanOrEqualTo(1));
        final afterCleanup = intake.beginCleanupBatch(names);
        expect(afterCleanup.submit, names);
        afterCleanup.release();

        await mapSub.cancel();
        await intake.close();
      }

      await runBurst(10, 'i1_burst_10');
      await runBurst(100, 'i1_burst_100');
    });

    test('folder replacement or removal releases unread names', () async {
      // 1. Delete B externally while A is blocked -> C arrives without fabricating B.
      {
        final folder = await Directory(
          '${tempRoot.path}${Platform.pathSeparator}i2_vanish',
        ).create();
        final settings = _FakeSettings(folder.path);
        final clock = DateTime.utc(2026, 12, 24, 10, 0, 0);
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
        final firstEntered = Completer<void>();
        final releaseFirst = Completer<void>();
        final delivered = <String>[];
        final input = IntakeScanInput(
          intake: intake,
          runContext: _testRunContext(utcNow: () => clock),
          decode: (bytes) async => ScanImageDecoded(_tinyImage(bytes.first)),
        );
        intake.attachScanConsumerPacing(() => input.activeDrain);
        await input.start<int>(
          consume: (frame) async {
            delivered.add('${frame.arrivalId}:${frame.modifiedAtUtc.second}');
            if (delivered.length == 1) {
              firstEntered.complete();
              await releaseFirst.future;
            }
            return frame.arrivalId;
          },
        );
        await intake.initialize();

        final stA = File('${tempRoot.path}${Platform.pathSeparator}.st_i2_a');
        final stB = File('${tempRoot.path}${Platform.pathSeparator}.st_i2_b');
        final stC = File('${tempRoot.path}${Platform.pathSeparator}.st_i2_c');
        final stD = File('${tempRoot.path}${Platform.pathSeparator}.st_i2_d');
        await stA.writeAsBytes([1, 2, 3], flush: true);
        await stA.setLastModified(clock.add(const Duration(seconds: 1)));
        await stB.writeAsBytes([4, 5, 6], flush: true);
        await stB.setLastModified(clock.add(const Duration(seconds: 2)));
        await stC.writeAsBytes([7, 8, 9], flush: true);
        await stC.setLastModified(clock.add(const Duration(seconds: 3)));
        await stD.writeAsBytes([10, 11, 12], flush: true);
        await stD.setLastModified(clock.add(const Duration(seconds: 4)));
        // Mark d.png moving before moving the batch into the folder.
        final movingD = intake.beginCleanupBatch(['d.png']);
        expect(movingD.submit, ['d.png']);
        stA.renameSync('${folder.path}${Platform.pathSeparator}a.png');
        final fileB = stB.renameSync(
          '${folder.path}${Platform.pathSeparator}b.png',
        );
        stC.renameSync('${folder.path}${Platform.pathSeparator}c.png');
        stD.renameSync('${folder.path}${Platform.pathSeparator}d.png');

        final scanFuture = intake.rescan();
        await firstEntered.future;
        await fileB.delete();
        releaseFirst.complete();
        await scanFuture;
        await input.close();

        expect(delivered, ['1:1', '2:3']);
        movingD.release();
        final after = intake.beginCleanupBatch([
          'a.png',
          'b.png',
          'c.png',
          'd.png',
        ]);
        expect(after.submit, ['a.png', 'b.png', 'c.png', 'd.png']);
        after.release();
        await intake.close();
      }

      // 2. Rebind twice while A is blocked -> unread B and C release immediately,
      // A stays held until settled, and first new file in folder3 arrives.
      {
        final folder1 = await Directory(
          '${tempRoot.path}${Platform.pathSeparator}i2_f1',
        ).create();
        final folder2 = await Directory(
          '${tempRoot.path}${Platform.pathSeparator}i2_f2',
        ).create();
        final folder3 = await Directory(
          '${tempRoot.path}${Platform.pathSeparator}i2_f3',
        ).create();
        final settings = _FakeSettings(folder1.path);
        final clock = DateTime.utc(2026, 12, 24, 10, 0, 0);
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

        final firstEntered = Completer<void>();
        final releaseFirst = Completer<void>();
        final delivered = <int>[];
        final results = <int>[];

        final input = IntakeScanInput(
          intake: intake,
          runContext: _testRunContext(utcNow: () => clock),
          decode: (bytes) async => bytes.first == 1
              ? const ScanImageDecodeFailed('bad old')
              : ScanImageDecoded(_tinyImage(bytes.first)),
        );
        intake.attachScanConsumerPacing(() => input.activeDrain);
        await input.start<int>(
          consume: (frame) async {
            delivered.add(frame.arrivalId);
            if (delivered.length == 1) {
              firstEntered.complete();
              await releaseFirst.future;
            }
            return frame.arrivalId;
          },
          onResult: (_, id) => results.add(id),
        );
        await intake.initialize();

        final stA = File('${tempRoot.path}${Platform.pathSeparator}.st_i2b_a');
        final stB = File('${tempRoot.path}${Platform.pathSeparator}.st_i2b_b');
        final stC = File('${tempRoot.path}${Platform.pathSeparator}.st_i2b_c');
        await stA.writeAsBytes([1, 2, 3], flush: true);
        await stA.setLastModified(clock.add(const Duration(seconds: 1)));
        await stB.writeAsBytes([4, 5, 6], flush: true);
        await stB.setLastModified(clock.add(const Duration(seconds: 2)));
        await stC.writeAsBytes([7, 8, 9], flush: true);
        await stC.setLastModified(clock.add(const Duration(seconds: 3)));
        stA.renameSync('${folder1.path}${Platform.pathSeparator}a.png');
        stB.renameSync('${folder1.path}${Platform.pathSeparator}b.png');
        stC.renameSync('${folder1.path}${Platform.pathSeparator}c.png');

        final scanFuture = intake.rescan();
        await firstEntered.future;

        settings.setScreenshotDirectory(folder2.path);
        settings.setScreenshotDirectory(folder3.path);
        await intake.ready;

        // Unread names B and C released synchronously on rebind; A stays held.
        final midCleanup = intake.beginCleanupBatch([
          'a.png',
          'b.png',
          'c.png',
        ]);
        expect(midCleanup.submit, ['b.png', 'c.png']);
        midCleanup.release();

        // New file in folder3 waits for old A to settle, then arrives cleanly.
        await _writeFile(tempRoot, folder3, 'new_in_f3.png', [
          42,
          43,
          44,
        ], clock.add(const Duration(seconds: 10)));
        final f3Scan = intake.rescan();
        releaseFirst.complete();
        await scanFuture;
        await f3Scan;
        await input.close();

        expect(delivered, [1, 2]);
        expect(results, [2]);
        final endCleanup = intake.beginCleanupBatch([
          'a.png',
          'b.png',
          'c.png',
          'new_in_f3.png',
        ]);
        expect(endCleanup.submit, ['a.png', 'b.png', 'c.png', 'new_in_f3.png']);
        endCleanup.release();

        await intake.close();
      }

      // 3. Close while A is blocked with B and C reserved -> unread B and C
      // release immediately, A stays held until settled, no late result
      // publishes, and all holds balance after settlement.
      {
        final folder = await Directory(
          '${tempRoot.path}${Platform.pathSeparator}i2_close',
        ).create();
        final settings = _FakeSettings(folder.path);
        final clock = DateTime.utc(2026, 12, 24, 10, 5, 0);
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

        final firstEntered = Completer<void>();
        final releaseFirst = Completer<void>();
        final delivered = <int>[];
        final results = <int>[];

        final input = IntakeScanInput(
          intake: intake,
          runContext: _testRunContext(utcNow: () => clock),
          decode: (bytes) async => ScanImageDecoded(_tinyImage(bytes.first)),
        );
        intake.attachScanConsumerPacing(() => input.activeDrain);
        await input.start<int>(
          consume: (frame) async {
            delivered.add(frame.arrivalId);
            if (delivered.length == 1) {
              firstEntered.complete();
              await releaseFirst.future;
            }
            return frame.arrivalId;
          },
          onResult: (_, id) => results.add(id),
        );
        await intake.initialize();

        final stA = File('${tempRoot.path}${Platform.pathSeparator}.st_i2c_a');
        final stB = File('${tempRoot.path}${Platform.pathSeparator}.st_i2c_b');
        final stC = File('${tempRoot.path}${Platform.pathSeparator}.st_i2c_c');
        await stA.writeAsBytes([1, 2, 3], flush: true);
        await stA.setLastModified(clock.add(const Duration(seconds: 1)));
        await stB.writeAsBytes([4, 5, 6], flush: true);
        await stB.setLastModified(clock.add(const Duration(seconds: 2)));
        await stC.writeAsBytes([7, 8, 9], flush: true);
        await stC.setLastModified(clock.add(const Duration(seconds: 3)));
        stA.renameSync('${folder.path}${Platform.pathSeparator}a.png');
        stB.renameSync('${folder.path}${Platform.pathSeparator}b.png');
        stC.renameSync('${folder.path}${Platform.pathSeparator}c.png');

        final scanFuture = intake.rescan();
        await firstEntered.future;

        final closeIntakeFuture = intake.close();
        final closeInputFuture = input.close();

        // Unread B and C released synchronously on close; A remains held until
        // its active consumer settles.
        final midCleanup = intake.beginCleanupBatch([
          'a.png',
          'b.png',
          'c.png',
        ]);
        expect(midCleanup.submit, ['b.png', 'c.png']);
        midCleanup.release();

        releaseFirst.complete();
        await scanFuture;
        await closeInputFuture;
        await closeIntakeFuture;

        expect(delivered, [1]);
        expect(results, isEmpty);
        final endCleanup = intake.beginCleanupBatch([
          'a.png',
          'b.png',
          'c.png',
        ]);
        expect(endCleanup.submit, ['a.png', 'b.png', 'c.png']);
        endCleanup.release();
      }
    });
  });
}

class _CountingDirectory implements Directory {
  _CountingDirectory(this._inner, {required this.onReadBytes});

  final Directory _inner;
  final void Function(String path) onReadBytes;

  @override
  String get path => _inner.path;

  @override
  Future<bool> exists() => _inner.exists();

  @override
  Stream<FileSystemEntity> list({
    bool recursive = false,
    bool followLinks = true,
  }) => _inner
      .list(recursive: recursive, followLinks: followLinks)
      .map(
        (entity) => entity is File
            ? _CountingFile(entity, onReadBytes: onReadBytes)
            : entity,
      );

  @override
  Stream<FileSystemEvent> watch({
    int events = FileSystemEvent.all,
    bool recursive = false,
  }) => _inner.watch(events: events, recursive: recursive);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CountingFile implements File {
  _CountingFile(this._inner, {required this.onReadBytes});

  final File _inner;
  final void Function(String path) onReadBytes;

  @override
  String get path => _inner.path;

  @override
  Future<FileStat> stat() => _inner.stat();

  @override
  Future<Uint8List> readAsBytes() {
    onReadBytes(_inner.path);
    return _inner.readAsBytes();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
