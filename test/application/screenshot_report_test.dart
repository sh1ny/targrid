@Timeout(Duration(seconds: 15))
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:targrid/application/recognition_matcher.dart';
import 'package:targrid/application/screenshot_scanner.dart';
import 'package:targrid/application/scan_epoch.dart';
import 'package:targrid/application/scan_input.dart';
import 'package:targrid/application/scan_result.dart';
import 'package:targrid/application/screenshot_intake.dart';
import 'package:targrid/application/screenshot_report.dart';
import 'package:targrid/application/settings_controller.dart';
import 'package:targrid/data/screenshot_directory_watcher.dart';
import 'package:targrid/data/vision/inspection_evidence.dart';
import 'package:targrid/data/vision/marker_template.dart';
import 'package:targrid/data/vision/scan_image.dart';
import 'package:targrid/data/vision/vision_failure.dart';
import 'package:targrid/data/vision/vision_job.dart';
import 'package:targrid/data/vision/vision_service.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/inspection_context.dart';
import 'package:targrid/domain/settings.dart';
import 'package:targrid/domain/title_matching.dart';
import 'package:targrid/ui/labels.dart';

import '../../tool/qualification/scan_latency_report.dart';
import '../qualification/support/scan_input.dart';
import 'support/fake_scan_ports.dart';
import 'support/screenshot_report_driver.dart';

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

var _fileCounter = 0;

Future<File> _writeStaged(
  Directory stageDir,
  Directory targetDir,
  String name,
  List<int> bytes,
  DateTime modified,
) async {
  final staged = File(
    '${stageDir.path}${Platform.pathSeparator}.st_${++_fileCounter}_$name',
  );
  await staged.writeAsBytes(bytes, flush: true);
  await staged.setLastModified(modified);
  return staged.rename('${targetDir.path}${Platform.pathSeparator}$name');
}

ScanRunContext _testRunContext({
  DateTime Function()? utcNow,
  int Function()? elapsedMicros,
  ScanEpoch Function()? readEpoch,
}) => ScanRunContext(
  utcNow: utcNow ?? () => DateTime.utc(2026, 12, 23, 14, 0, 0),
  elapsedMicros: elapsedMicros ?? () => 0,
  readEpoch: readEpoch ?? () => const ScanEpoch(0, 0),
);

void main() {
  group('ScreenshotReport', () {
    late Directory tempRoot;

    setUp(() async {
      tempRoot = await Directory.systemTemp.createTemp(
        'targrid_screenshot_report_',
      );
    });

    tearDown(() async {
      if (await tempRoot.exists()) {
        await tempRoot.delete(recursive: true);
      }
    });

    test('fixture and intake report the same winner', () async {
      final tinyImg = img.Image(width: 8, height: 6, numChannels: 3);
      tinyImg.setPixelRgb(0, 0, 200, 100, 50);
      final pngBytes = Uint8List.fromList(img.encodePng(tinyImg));
      final jpgBytes = Uint8List.fromList(img.encodeJpg(tinyImg));

      final savePng = DateTime.utc(2026, 12, 23, 14, 0, 0);
      final saveJpg = DateTime.utc(2026, 12, 23, 14, 0, 1);

      final fixturePng = await _writeStaged(
        tempRoot,
        tempRoot,
        'win.png',
        pngBytes,
        savePng,
      );
      final fixtureJpg = await _writeStaged(
        tempRoot,
        tempRoot,
        'win.jpg',
        jpgBytes,
        saveJpg,
      );

      final intakeDir = await Directory(
        '${tempRoot.path}${Platform.pathSeparator}intake_r1',
      ).create();
      final settings = _FakeSettings(intakeDir.path);
      final clock = ControlledScanClock(
        utc: DateTime.utc(2026, 12, 23, 14, 0, 2),
        epoch: const ScanEpoch(1, 2),
      );
      final watcher = ScreenshotDirectoryWatcher(
        stabilityDelay: Duration.zero,
        pollInterval: const Duration(hours: 1),
        clock: clock.readUtc,
      );
      final intake = ScreenshotIntake(
        settings: settings,
        watcher: watcher,
        clock: clock.readUtc,
      );

      final originalIndex = syntheticTitleIndex(
        {'item-alpha': 'Alpha Field Medkit'},
        mode: GameMode.pvp,
        revision: 'rev-original',
      );
      final replacedIndex = syntheticTitleIndex(
        {'item-beta': 'Beta Field Medkit'},
        mode: GameMode.pve,
        revision: 'rev-replaced',
      );
      var activeIndex = originalIndex;

      final cropBytes = Uint8List.fromList([11, 22, 33, 44]);
      const fir = InspectionFirReading(
        reason: InspectionFirReason.iconAbsent,
        score: 0.14,
      );
      final winningEvidence = syntheticEvidence(
        text: 'Alpha Field Medkit',
        fir: fir,
        crop: cropBytes,
      );

      // Run FixtureScanInput with a blocked matcher that replaces activeIndex
      // while matching is in flight.
      final fixtureVision = FakeScanVision(<String>[], name: 'r1-fix');
      await fixtureVision.start();
      final matchEntered = Completer<void>();
      final releaseMatch = Completer<void>();
      final fixtureReports = <ScreenshotReport>[];

      final fixture = FixtureScanInput(
        entries: [
          FixtureScanEntry(path: fixturePng.path, modifiedAtUtc: savePng),
          FixtureScanEntry(path: fixtureJpg.path, modifiedAtUtc: saveJpg),
        ],
        runContext: clock.runContext,
      );
      final fixtureRun = fixture.start<ScreenshotReport>(
        consume: (frame) async {
          final snapIndex = activeIndex;
          final outcome = await processScreenshotFrame(
            frame,
            vision: fixtureVision,
            resolveCatalog: () => (index: snapIndex, mode: GameMode.pvp),
            match: (idx, {targeted, fullClient, required mode}) async {
              if (!matchEntered.isCompleted) {
                matchEntered.complete();
                await releaseMatch.future;
              }
              return matchScreenshotRecognitionOffUi(
                idx,
                targeted: targeted,
                fullClient: fullClient,
                mode: mode,
              );
            },
          );
          return screenshotReportFromOutcome(outcome);
        },
        onResult: (_, report) => fixtureReports.add(report),
      );

      final call0 = await fixtureVision.imageCalls.at(0);
      call0.deliver(syntheticRecognised(evidence: [winningEvidence]));
      await matchEntered.future;
      // Replace the caller's active index while the first match is blocked.
      activeIndex = replacedIndex;
      releaseMatch.complete();

      // Restore originalIndex for the JPEG pair so both PNG and JPEG match.
      final call1 = await fixtureVision.imageCalls.at(1);
      activeIndex = originalIndex;
      call1.deliver(syntheticRecognised(evidence: [winningEvidence]));
      await fixtureRun;
      await fixture.close();
      await fixtureVision.close();

      expect(fixtureVision.imageCalls.length, 2);
      expect(fixtureReports, hasLength(2));

      // Run IntakeScanInput with the same PNG and JPEG bytes.
      final intakeVision = FakeScanVision(<String>[], name: 'r1-in');
      await intakeVision.start();
      final intakeReports = <ScreenshotReport>[];
      final intakeDone = Completer<void>();

      final intakeInput = IntakeScanInput(
        intake: intake,
        runContext: clock.runContext,
      );
      await intakeInput.start<ScreenshotReport>(
        consume: (frame) async {
          final outcome = await processScreenshotFrame(
            frame,
            vision: intakeVision,
            resolveCatalog: () => (index: originalIndex, mode: GameMode.pvp),
          );
          return screenshotReportFromOutcome(outcome);
        },
        onResult: (_, report) {
          intakeReports.add(report);
          if (intakeReports.length == 2 && !intakeDone.isCompleted) {
            intakeDone.complete();
          }
        },
      );
      await intake.initialize();
      await _writeStaged(tempRoot, intakeDir, 'in_a.png', pngBytes, savePng);
      await _writeStaged(tempRoot, intakeDir, 'in_b.jpg', jpgBytes, saveJpg);
      await intake.rescan();

      final inCall0 = await intakeVision.imageCalls.at(0);
      inCall0.deliver(syntheticRecognised(evidence: [winningEvidence]));
      final inCall1 = await intakeVision.imageCalls.at(1);
      inCall1.deliver(syntheticRecognised(evidence: [winningEvidence]));
      await intakeDone.future;

      await intakeInput.close();
      await intakeVision.close();
      await intake.close();

      expect(intakeVision.imageCalls.length, 2);
      expect(intakeReports, hasLength(2));

      // First report from fixture kept originalIndex provenance even though
      // activeIndex changed mid-match.
      final firstFix = fixtureReports[0];
      expect(firstFix.catalogMode, GameMode.pvp);
      expect(firstFix.catalogRevision, 'rev-original');
      expect(firstFix.receipt.epoch, const ScanEpoch(1, 2));
      expect(firstFix.end, isA<ScanAccepted>());
      final firstFixEnd = firstFix.end as ScanAccepted;
      expect(firstFixEnd.itemId, 'item-alpha');
      expect(firstFixEnd.outcome.evidence.text, 'Alpha Field Medkit');
      expect(firstFixEnd.outcome.evidence.fir, fir);
      expect(firstFixEnd.outcome.evidence.crop, orderedEquals(cropBytes));

      // Intake reports match fixture winner and evidence.
      for (final report in intakeReports) {
        expect(report.catalogMode, GameMode.pvp);
        expect(report.catalogRevision, 'rev-original');
        final end = report.end as ScanAccepted;
        expect(end.itemId, 'item-alpha');
        expect(end.outcome.evidence.text, 'Alpha Field Medkit');
        expect(end.outcome.evidence.fir, fir);
        expect(end.outcome.evidence.crop, orderedEquals(cropBytes));
      }

      // Unreadable FIR corner accepts with FirState.unknown and the exact
      // reason from a single owned image submission.
      const unreadableFir = InspectionFirReading(
        reason: InspectionFirReason.cornerUnreadable,
      );
      final unreadableVision = FakeScanVision(<String>[], name: 'r1-fir');
      await unreadableVision.start();
      final unreadableReports = <ScreenshotReport>[];
      final unreadableFixture = FixtureScanInput(
        entries: [
          FixtureScanEntry(path: fixturePng.path, modifiedAtUtc: savePng),
        ],
        runContext: clock.runContext,
      );
      final unreadableRun = unreadableFixture.start<ScreenshotReport>(
        consume: (frame) async {
          final outcome = await processScreenshotFrame(
            frame,
            vision: unreadableVision,
            resolveCatalog: () => (index: originalIndex, mode: GameMode.pvp),
          );
          return screenshotReportFromOutcome(outcome);
        },
        onResult: (_, report) => unreadableReports.add(report),
      );
      (await unreadableVision.imageCalls.at(0)).deliver(
        syntheticRecognised(
          evidence: [
            syntheticEvidence(
              text: 'Alpha Field Medkit',
              fir: unreadableFir,
              crop: cropBytes,
            ),
          ],
        ),
      );
      await unreadableRun;
      await unreadableFixture.close();
      await unreadableVision.close();

      expect(unreadableVision.imageCalls.length, 1);
      expect(unreadableReports, hasLength(1));
      final unreadableEnd = unreadableReports.single.end as ScanAccepted;
      expect(unreadableEnd.itemId, 'item-alpha');
      expect(unreadableEnd.outcome.evidence.fir.value, FirState.unknown);
      expect(
        unreadableEnd.outcome.evidence.fir.reason,
        InspectionFirReason.cornerUnreadable,
      );
    });

    test('reader faults survive conversion and release', () async {
      final pngBytes = Uint8List.fromList(
        img.encodePng(img.Image(width: 4, height: 4)),
      );
      final saveTime = DateTime.utc(2026, 12, 23, 14, 10, 0);
      final f1 = await _writeStaged(
        tempRoot,
        tempRoot,
        'f1.png',
        pngBytes,
        saveTime,
      );
      final f2 = await _writeStaged(
        tempRoot,
        tempRoot,
        'f2.png',
        pngBytes,
        saveTime,
      );

      final index = syntheticTitleIndex({'kit': 'Field Medkit'});
      var matchCalls = 0;
      Future<RecognitionOutcome<InspectionEvidence>> guardedMatch(
        TitleMatchIndex idx, {
        required InspectionRecognition? targeted,
        InspectionRecognition? fullClient,
        required GameMode mode,
      }) {
        matchCalls++;
        return matchScreenshotRecognitionOffUi(
          idx,
          targeted: targeted,
          fullClient: fullClient,
          mode: mode,
        );
      }

      // 1. Template failures and start failures converted via existing mappers.
      final startupFaults = <(ScanFailure, ScanFailureCode)>[
        (
          scanFailureFromInspectionTemplates(
            const InspectionTemplatesUnavailable(
              VisionMissingFile('marker.gray'),
            ),
          )!,
          ScanFailureCode.markerTemplateUnavailable,
        ),
        (
          scanFailureFromInspectionTemplates(
            const InspectionTemplatesInvalid('marker.json', 'bad template'),
          )!,
          ScanFailureCode.markerTemplateInvalid,
        ),
        (
          scanFailureFromVisionStart(
            const VisionRuntimeStartFailure(VisionMissingFile('runtime.dll')),
          ),
          ScanFailureCode.visionRuntimeUnavailable,
        ),
        (
          scanFailureFromVisionStart(
            const VisionWorkerStartFailure('worker failed to start'),
          ),
          ScanFailureCode.visionStartFailed,
        ),
      ];

      for (final (fault, expectedCode) in startupFaults) {
        final released = <String>[];
        final reports = <ScreenshotReport>[];
        final input = FixtureScanInput(
          runContext: _testRunContext(),
          entries: [FixtureScanEntry(path: f1.path, modifiedAtUtc: saveTime)],
          onRelease: released.add,
        );
        await input.start<ScreenshotReport>(
          consume: (frame) async => screenshotReportFromOutcome(
            await processScreenshotFrame(
              frame,
              vision: null,
              startupFailure: fault,
              resolveCatalog: () => (index: index, mode: GameMode.pvp),
              match: guardedMatch,
            ),
          ),
          onResult: (_, report) => reports.add(report),
        );
        await input.close();

        expect(released, [f1.path]);
        expect(reports.single.end, isA<ScanFailed>());
        expect((reports.single.end as ScanFailed).failure.code, expectedCode);
      }
      expect(matchCalls, 0);

      // 2. Unavailable worker preserves code and releases without calling match.
      final unavailableVision = FakeScanVision(<String>[], name: 'unavail');
      await unavailableVision.start();
      unavailableVision.crash(
        const ScanFailure(ScanFailureCode.visionUnavailable, 'worker died'),
      );
      final unavailReleased = <String>[];
      final unavailReports = <ScreenshotReport>[];
      final unavailInput = FixtureScanInput(
        runContext: _testRunContext(),
        entries: [FixtureScanEntry(path: f1.path, modifiedAtUtc: saveTime)],
        onRelease: unavailReleased.add,
      );
      await unavailInput.start<ScreenshotReport>(
        consume: (frame) async => screenshotReportFromOutcome(
          await processScreenshotFrame(
            frame,
            vision: unavailableVision,
            resolveCatalog: () => (index: index, mode: GameMode.pvp),
            match: guardedMatch,
          ),
        ),
        onResult: (_, report) => unavailReports.add(report),
      );
      await unavailInput.close();
      await unavailableVision.close();

      expect(unavailableVision.imageCalls.length, 0);
      expect(unavailReleased, [f1.path]);
      expect(
        (unavailReports.single.end as ScanFailed).failure.code,
        ScanFailureCode.visionUnavailable,
      );
      expect(matchCalls, 0);

      // 3. Deadline on first frame then success on second, no restart per file.
      final events = <String>[];
      final vision = FakeScanVision(events, name: 'deadline');
      await vision.start();
      final released = <String>[];
      final reports = <ScreenshotReport>[];
      final input = FixtureScanInput(
        runContext: _testRunContext(),
        entries: [
          FixtureScanEntry(path: f1.path, modifiedAtUtc: saveTime),
          FixtureScanEntry(path: f2.path, modifiedAtUtc: saveTime),
        ],
        onRelease: released.add,
      );
      final run = input.start<ScreenshotReport>(
        consume: (frame) async => screenshotReportFromOutcome(
          await processScreenshotFrame(
            frame,
            vision: vision,
            resolveCatalog: () => (index: index, mode: GameMode.pvp),
            match: guardedMatch,
          ),
        ),
        onResult: (_, report) => reports.add(report),
      );

      final firstCall = await vision.imageCalls.at(0);
      firstCall.answer(const VisionDeadlineExceeded(0));
      final secondCall = await vision.imageCalls.at(1);
      secondCall.deliver(
        syntheticRecognised(
          evidence: [syntheticEvidence(text: 'Field Medkit')],
        ),
      );
      await run;
      await input.close();
      await vision.close();

      expect(events.where((e) => e == 'deadline.start').length, 1);
      expect(released, [f1.path, f2.path]);
      expect(reports, hasLength(2));
      expect(reports[0].end, isA<ScanFailed>());
      expect(
        (reports[0].end as ScanFailed).failure.code,
        ScanFailureCode.visionTimeout,
      );
      expect(reports[1].end, isA<ScanAccepted>());
      expect((reports[1].end as ScanAccepted).itemId, 'kit');
      expect(matchCalls, 1);
    });

    test('missing index is not a negative', () async {
      final receipt = ScanReceipt(
        arrivalId: 1,
        modifiedAtUtc: DateTime.utc(2026, 12, 23, 14, 20, 0),
        receivedAtUtc: DateTime.utc(2026, 12, 23, 14, 20, 1),
        receivedElapsedMicros: 1000,
        epoch: const ScanEpoch(0, 1),
      );
      final frame = ScanImageFrame(
        runContext: _testRunContext(),
        receipt: receipt,
        image: tinyVisionImage(1),
      );

      final vision = FakeScanVision(<String>[], name: 'r3');
      await vision.start();
      var matchCalls = 0;

      // 1. No index + non-empty evidence => catalogUnavailable, no matcher call.
      final p1 = processScreenshotFrame(
        frame,
        vision: vision,
        resolveCatalog: () => (index: null, mode: GameMode.pvp),
        match: (idx, {targeted, fullClient, required mode}) async {
          matchCalls++;
          return const OutcomeRejected<InspectionEvidence>(
            OutcomeRejectReason.noMarker,
          );
        },
      );
      (await vision.imageCalls.at(0)).deliver(
        syntheticRecognised(evidence: [syntheticEvidence(text: 'Some Item')]),
      );
      final r1 = screenshotReportFromOutcome(await p1);
      expect(matchCalls, 0);
      expect(r1.catalogMode, isNull);
      expect(r1.catalogRevision, isNull);
      expect(
        r1.end,
        isA<ScanRejected>()
            .having(
              (e) => e.reason,
              'reason',
              ScanRejectReason.catalogUnavailable,
            )
            .having((e) => e.outcome, 'outcome', isNull),
      );

      // 2. No index + empty evidence => noMarker, no matcher call.
      final p2 = processScreenshotFrame(
        frame,
        vision: vision,
        resolveCatalog: () => (index: null, mode: GameMode.pvp),
        match: (idx, {targeted, fullClient, required mode}) async {
          matchCalls++;
          return const OutcomeRejected<InspectionEvidence>(
            OutcomeRejectReason.noMarker,
          );
        },
      );
      (await vision.imageCalls.at(
        1,
      )).deliver(syntheticRecognised(evidence: const [], bestMarkerScore: 0.1));
      final r2 = screenshotReportFromOutcome(await p2);
      expect(matchCalls, 0);
      expect(r2.catalogMode, isNull);
      expect(r2.catalogRevision, isNull);
      expect(
        r2.end,
        isA<ScanRejected>().having(
          (e) => e.reason,
          'reason',
          ScanRejectReason.noMarker,
        ),
      );

      // 3. Wrong mode => catalogModeMismatch.
      final pveIndex = syntheticTitleIndex(
        {'kit': 'Field Medkit'},
        mode: GameMode.pve,
        revision: 'pve-rev-1',
      );
      final p3 = processScreenshotFrame(
        frame,
        vision: vision,
        resolveCatalog: () => (index: pveIndex, mode: GameMode.pvp),
      );
      (await vision.imageCalls.at(2)).deliver(
        syntheticRecognised(
          evidence: [syntheticEvidence(text: 'Field Medkit')],
        ),
      );
      final r3 = screenshotReportFromOutcome(await p3);
      expect(r3.catalogMode, GameMode.pve);
      expect(r3.catalogRevision, 'pve-rev-1');
      expect(
        r3.end,
        isA<ScanRejected>().having(
          (e) => e.reason,
          'reason',
          ScanRejectReason.catalogModeMismatch,
        ),
      );

      // 4. Returned matcherFailed outcome (not a throwing fake).
      final pvpIndex = syntheticTitleIndex(
        {'kit': 'Field Medkit'},
        mode: GameMode.pvp,
        revision: 'pvp-rev-1',
      );
      final p4 = processScreenshotFrame(
        frame,
        vision: vision,
        resolveCatalog: () => (index: pvpIndex, mode: GameMode.pvp),
        match: (idx, {targeted, fullClient, required mode}) async =>
            const OutcomeRejected<InspectionEvidence>(
              OutcomeRejectReason.matcherFailed,
            ),
      );
      (await vision.imageCalls.at(3)).deliver(
        syntheticRecognised(
          evidence: [syntheticEvidence(text: 'Field Medkit')],
        ),
      );
      final r4 = screenshotReportFromOutcome(await p4);
      expect(
        r4.end,
        isA<ScanRejected>().having(
          (e) => e.reason,
          'reason',
          ScanRejectReason.matcherFailed,
        ),
      );

      await vision.close();
    });

    test('preserves raw refusals without matching', () async {
      final receipt = ScanReceipt(
        arrivalId: 1,
        modifiedAtUtc: DateTime.utc(2026, 12, 23, 15, 0, 0),
        receivedAtUtc: DateTime.utc(2026, 12, 23, 15, 0, 1),
        receivedElapsedMicros: 2000,
        epoch: const ScanEpoch(0, 0),
      );
      final frame = ScanImageFrame(
        runContext: _testRunContext(),
        receipt: receipt,
        image: tinyVisionImage(2),
      );
      final index = syntheticTitleIndex({'kit': 'Field Medkit'});
      final vision = FakeScanVision(<String>[], name: 'r4');
      await vision.start();

      var matchCalls = 0;
      final cases = <(InspectionRejection, double?)>[
        (InspectionRejection.scaleOutOfRange, 0.42),
        (InspectionRejection.scaleOutOfRange, null),
        (InspectionRejection.markerPeaksOverflow, 0.88),
        (InspectionRejection.markerPeaksOverflow, null),
      ];

      for (var i = 0; i < cases.length; i++) {
        final (reason, score) = cases[i];
        final pending = processScreenshotFrame(
          frame,
          vision: vision,
          resolveCatalog: () => (index: index, mode: GameMode.pvp),
          match: (idx, {targeted, fullClient, required mode}) async {
            matchCalls++;
            return const OutcomeRejected<InspectionEvidence>(
              OutcomeRejectReason.noMarker,
            );
          },
        );
        (await vision.imageCalls.at(i)).deliver(
          InspectionRejected(
            kind: InspectionFrameKind.fullClient,
            scale: 1,
            reason: reason,
            bestMarkerScore: score,
          ),
        );
        final report = screenshotReportFromOutcome(await pending);
        expect(report.jobRejection, reason);
        expect(report.bestMarkerScore, score);
        expect(report.catalogMode, isNull);
        expect(report.catalogRevision, isNull);
        expect(
          report.end,
          isA<ScanRejected>()
              .having((e) => e.reason, 'reason', ScanRejectReason.noMarker)
              .having((e) => e.outcome, 'outcome', isNull),
        );
        // No approved wording for scaleOutOfRange or markerPeaksOverflow.
        expect(screenshotExplanation(report), isNull);
      }

      expect(matchCalls, 0);
      await vision.close();
    });

    test('a real tie keeps its own candidates', () async {
      final receipt = ScanReceipt(
        arrivalId: 1,
        modifiedAtUtc: DateTime.utc(2026, 12, 23, 15, 30, 0),
        receivedAtUtc: DateTime.utc(2026, 12, 23, 15, 30, 1),
        receivedElapsedMicros: 3000,
        epoch: const ScanEpoch(1, 1),
      );
      final imageFrame = ScanImageFrame(
        runContext: _testRunContext(),
        receipt: receipt,
        image: tinyVisionImage(3),
      );
      final index = syntheticTitleIndex({
        'tie-a': 'Zircon Tactical Keycard',
        'tie-b': 'Zircon Tactical Keycard',
      });
      final vision = FakeScanVision(<String>[], name: 'p5');
      await vision.start();

      // Genuine catalog tie keeps ambiguous reason, text, and ranked matches.
      final tiePending = processScreenshotFrame(
        imageFrame,
        vision: vision,
        resolveCatalog: () => (index: index, mode: GameMode.pvp),
      );
      (await vision.imageCalls.at(0)).deliver(
        syntheticRecognised(
          evidence: [syntheticEvidence(text: 'Zircon Tactical Keycard')],
        ),
      );
      final tieReport = screenshotReportFromOutcome(await tiePending);
      expect(tieReport.end, isA<ScanRejected>());
      final tieEnd = tieReport.end as ScanRejected;
      expect(tieEnd.reason, ScanRejectReason.ambiguous);
      expect(tieEnd.outcome, isNotNull);
      expect(tieEnd.outcome!.evidence?.text, 'Zircon Tactical Keycard');
      expect(tieEnd.outcome!.match, isNotNull);
      expect(
        tieEnd.outcome!.match!.candidates.map((c) => c.id),
        containsAll(['tie-a', 'tie-b']),
      );
      expect(screenshotExplanation(tieReport), isNull);

      // P1: empty inspection => noMarker, no eligible candidate payload.
      final p1Pending = processScreenshotFrame(
        imageFrame,
        vision: vision,
        resolveCatalog: () => (index: index, mode: GameMode.pvp),
      );
      (await vision.imageCalls.at(1))
          .deliver(syntheticRecognised(evidence: const []));
      final p1Report = screenshotReportFromOutcome(await p1Pending);
      expect(p1Report.end, isA<ScanRejected>());
      final p1End = p1Report.end as ScanRejected;
      expect(p1End.reason, ScanRejectReason.noMarker);
      expect(p1End.outcome?.match, isNull);
      expect(screenshotExplanation(p1Report), isNotNull);

      // P2: multipleWindows => no outcome or candidate.
      final p2Pending = processScreenshotFrame(
        imageFrame,
        vision: vision,
        resolveCatalog: () => (index: index, mode: GameMode.pvp),
      );
      (await vision.imageCalls.at(2)).deliver(
        const InspectionRejected(
          kind: InspectionFrameKind.fullClient,
          scale: 1,
          reason: InspectionRejection.multipleWindows,
        ),
      );
      final p2Report = screenshotReportFromOutcome(await p2Pending);
      expect(p2Report.end, isA<ScanRejected>());
      final p2End = p2Report.end as ScanRejected;
      expect(p2End.reason, ScanRejectReason.multipleWindows);
      expect(p2End.outcome, isNull);
      expect(screenshotExplanation(p2Report), isNotNull);

      // P3: incompleteName => no outcome or candidate.
      final p3Pending = processScreenshotFrame(
        imageFrame,
        vision: vision,
        resolveCatalog: () => (index: index, mode: GameMode.pvp),
      );
      (await vision.imageCalls.at(3)).deliver(
        const InspectionRejected(
          kind: InspectionFrameKind.fullClient,
          scale: 1,
          reason: InspectionRejection.incompleteName,
        ),
      );
      final p3Report = screenshotReportFromOutcome(await p3Pending);
      expect(p3Report.end, isA<ScanRejected>());
      final p3End = p3Report.end as ScanRejected;
      expect(p3End.reason, ScanRejectReason.incompleteName);
      expect(p3End.outcome, isNull);
      expect(screenshotExplanation(p3Report), isNotNull);

      // P4: imageDecodeFailed => ScanFailed, no candidate.
      final p4Report = screenshotReportFromOutcome(
        await processScreenshotFrame(
          ScanDecodeFailedFrame(
            runContext: _testRunContext(),
            receipt: receipt,
            reason: 'bad header',
          ),
          vision: vision,
          resolveCatalog: () => (index: index, mode: GameMode.pvp),
        ),
      );
      expect(p4Report.end, isA<ScanFailed>());
      expect(
        (p4Report.end as ScanFailed).failure.code,
        ScanFailureCode.imageDecodeFailed,
      );
      expect(screenshotExplanation(p4Report), isNotNull);

      await vision.close();
    });

    test('abandoned work never publishes a timing', () async {
      final folder1 = await Directory(
        '${tempRoot.path}${Platform.pathSeparator}i3_f1',
      ).create();
      final folder2 = await Directory(
        '${tempRoot.path}${Platform.pathSeparator}i3_f2',
      ).create();
      final settings = _FakeSettings(folder1.path);
      final clock = ControlledScanClock(
        utc: DateTime.utc(2026, 12, 23, 16, 0, 1),
      );
      final watcher = ScreenshotDirectoryWatcher(
        stabilityDelay: Duration.zero,
        pollInterval: const Duration(hours: 1),
        clock: clock.readUtc,
      );
      final intake = ScreenshotIntake(
        settings: settings,
        watcher: watcher,
        clock: clock.readUtc,
      );

      final vision = FakeScanVision(<String>[], name: 'i3');
      await vision.start();
      final index = syntheticTitleIndex({'kit': 'Field Medkit'});

      final publishedReports = <ScreenshotReport>[];
      final publishedLines = <String>[];
      final errors = <Object>[];
      final nextPublished = Completer<void>();
      var throwOnNextConsume = false;

      final input = IntakeScanInput(
        intake: intake,
        runContext: clock.runContext,
        decode: (bytes) async => ScanImageDecoded(tinyVisionImage(bytes.first)),
      );
      await input.start<ScreenshotReport>(
        consume: (frame) async {
          final outcome = await processScreenshotFrame(
            frame,
            vision: vision,
            resolveCatalog: () => (index: index, mode: GameMode.pvp),
          );
          if (throwOnNextConsume) {
            throwOnNextConsume = false;
            throw StateError('consumer error after rebind');
          }
          return screenshotReportFromOutcome(outcome);
        },
        onResult: (_, report) {
          final finalised = report.finaliseTiming(
            publishedElapsedMicros: clock.elapsedMicros,
            decidedElapsedMicros: report.end is ScanAccepted
                ? clock.elapsedMicros
                : null,
          );
          publishedReports.add(finalised);
          publishedLines.add(
            finalised.toTimingLogLine(completedAtUtc: clock.utc)!,
          );
          if (!nextPublished.isCompleted) nextPublished.complete();
        },
        onError: (_, error, _) => errors.add(error),
      );
      await intake.initialize();

      final saveTime = DateTime.utc(2026, 12, 23, 16, 0, 0);
      await _writeStaged(tempRoot, folder1, 'a.png', [1, 2, 3, 4], saveTime);
      await _writeStaged(tempRoot, folder1, 'b.png', [5, 6, 7, 8], saveTime);
      await intake.rescan();

      // A is awaiting vision; B is queued behind A.
      final callA = await vision.imageCalls.at(0);

      // Rebind to folder2 while A awaits vision and B waits.
      settings.setScreenshotDirectory(folder2.path);
      await intake.ready;

      // B's hold is released immediately without decoding; A's stays held.
      final duringActive = intake.beginCleanupBatch(['a.png', 'b.png']);
      expect(duringActive.submit, ['b.png']);
      duringActive.release();

      // Complete A with success -> suppressed, no report or timing line.
      clock.elapsedMicros = 50000;
      callA.deliver(
        syntheticRecognised(
          evidence: [syntheticEvidence(text: 'Field Medkit')],
        ),
      );
      // Wait for A's hold to release by observing the next delivery in folder2.
      await _writeStaged(tempRoot, folder2, 'c.png', [9, 10, 11, 12], saveTime);
      await intake.rescan();
      final callC = await vision.imageCalls.at(1);
      expect(publishedReports, isEmpty);
      expect(publishedLines, isEmpty);
      expect(errors, isEmpty);

      // A's hold is now released.
      final afterA = intake.beginCleanupBatch(['a.png']);
      expect(afterA.submit, ['a.png']);
      afterA.release();

      // Next binding (folder2) works and publishes a timing line.
      clock.elapsedMicros = 60000;
      callC.deliver(
        syntheticRecognised(
          evidence: [syntheticEvidence(text: 'Field Medkit')],
        ),
      );
      await nextPublished.future;
      expect(publishedReports, hasLength(1));
      expect(publishedLines, hasLength(1));

      // Repeat with a consumer error during rebind, then close().
      final folder3 = await Directory(
        '${tempRoot.path}${Platform.pathSeparator}i3_f3',
      ).create();
      throwOnNextConsume = true;
      await _writeStaged(tempRoot, folder2, 'd.png', [2, 3, 4, 5], saveTime);
      await intake.rescan();
      final callD = await vision.imageCalls.at(2);

      settings.setScreenshotDirectory(folder3.path);
      await intake.ready;
      callD.deliver(
        syntheticRecognised(
          evidence: [syntheticEvidence(text: 'Field Medkit')],
        ),
      );

      // Repeat abandonment on close().
      await _writeStaged(tempRoot, folder3, 'e.png', [3, 4, 5, 6], saveTime);
      await intake.rescan();
      final callE = await vision.imageCalls.at(3);
      final closing = input.close();
      callE.deliver(
        syntheticRecognised(
          evidence: [syntheticEvidence(text: 'Field Medkit')],
        ),
      );
      await closing;

      expect(publishedReports, hasLength(1));
      expect(publishedLines, hasLength(1));
      expect(errors, isEmpty);

      final afterClose = intake.beginCleanupBatch(['d.png', 'e.png']);
      expect(afterClose.submit, ['d.png', 'e.png']);
      afterClose.release();

      await vision.close();
      await intake.close();
    });

    test('save clock includes time behind the active head', () async {
      final folder = await Directory(
        '${tempRoot.path}${Platform.pathSeparator}t1_queue',
      ).create();
      final settings = _FakeSettings(folder.path);
      final saveB = DateTime.utc(2026, 12, 23, 16, 10, 0, 0);
      final receiptB = DateTime.utc(2026, 12, 23, 16, 10, 0, 84);
      final clock = ControlledScanClock(utc: saveB, elapsedMicros: 10000);
      final watcher = ScreenshotDirectoryWatcher(
        stabilityDelay: Duration.zero,
        pollInterval: const Duration(hours: 1),
        clock: clock.readUtc,
      );
      final intake = ScreenshotIntake(
        settings: settings,
        watcher: watcher,
        clock: clock.readUtc,
      );

      final vision = FakeScanVision(<String>[], name: 't1');
      await vision.start();
      final index = syntheticTitleIndex({'kit': 'Field Medkit'});

      final finalised = <ScreenshotReport>[];
      final bDone = Completer<void>();

      final input = IntakeScanInput(
        intake: intake,
        runContext: clock.runContext,
        decode: (bytes) async => ScanImageDecoded(tinyVisionImage(bytes.first)),
      );
      await input.start<ScreenshotReport>(
        consume: (frame) async {
          final outcome = await processScreenshotFrame(
            frame,
            vision: vision,
            resolveCatalog: () => (index: index, mode: GameMode.pvp),
            match: (idx, {targeted, fullClient, required mode}) async {
              final res = await matchScreenshotRecognitionOffUi(
                idx,
                targeted: targeted,
                fullClient: fullClient,
                mode: mode,
              );
              if (frame.arrivalId == 2) {
                // Matching finishes 112 ms after B's receipt.
                clock.elapsedMicros =
                    frame.receipt.receivedElapsedMicros + 112000;
              }
              return res;
            },
          );
          return screenshotReportFromOutcome(outcome);
        },
        onResult: (frame, report) {
          if (frame.arrivalId == 2) {
            // Decision applies 117 ms after B's receipt despite wall clock jump.
            final pubTick = frame.receipt.receivedElapsedMicros + 115000;
            final decTick = frame.receipt.receivedElapsedMicros + 117000;
            finalised.add(
              report.finaliseTiming(
                publishedElapsedMicros: pubTick,
                decidedElapsedMicros: decTick,
              ),
            );
            bDone.complete();
          } else {
            finalised.add(
              report.finaliseTiming(
                publishedElapsedMicros: clock.elapsedMicros,
                decidedElapsedMicros: clock.elapsedMicros,
              ),
            );
          }
        },
      );
      await intake.initialize();

      // Admit A and hold it in vision.
      await _writeStaged(tempRoot, folder, 'a.png', [1, 2, 3, 4], saveB);
      await intake.rescan();
      final callA = await vision.imageCalls.at(0);

      // Admit B 84 ms after saveB while A is blocked.
      clock.utc = receiptB;
      clock.elapsedMicros = 50000;
      await _writeStaged(tempRoot, folder, 'b.png', [5, 6, 7, 8], saveB);
      await intake.rescan();

      // Jump wall clock by 10 minutes before completing A and B.
      clock.utc = receiptB.add(const Duration(minutes: 10));
      callA.deliver(syntheticRecognised(evidence: const []));

      final callB = await vision.imageCalls.at(1);
      // Vision finishes 106 ms after B's receipt (50_000 + 106_000).
      clock.elapsedMicros = 50000 + 106000;
      callB.deliver(
        syntheticRecognised(
          evidence: [syntheticEvidence(text: 'Field Medkit')],
        ),
      );
      await bDone.future;

      await input.close();
      await vision.close();
      await intake.close();

      final timingB = finalised[1].timing!;
      expect(timingB.futureSave, isFalse);
      expect(timingB.receivedMs, 84);
      expect(timingB.visionMs, 190);
      expect(timingB.matchingMs, 196);
      expect(timingB.totalMs, 201);
    });

    test('absent stages never borrow publication', () async {
      final save = DateTime.utc(2026, 12, 23, 16, 20, 0);
      final receipt = ScanReceipt(
        arrivalId: 1,
        modifiedAtUtc: save,
        receivedAtUtc: save.add(const Duration(milliseconds: 10)),
        receivedElapsedMicros: 1000,
        epoch: const ScanEpoch(0, 0),
      );
      var elapsed = 1000;
      final runContext = _testRunContext(elapsedMicros: () => elapsed);
      final imageFrame = ScanImageFrame(
        receipt: receipt,
        runContext: runContext,
        image: tinyVisionImage(1),
      );
      final index = syntheticTitleIndex({'kit': 'Field Medkit'});
      final vision = FakeScanVision(<String>[], name: 't2');
      await vision.start();

      // 1. Decode failure: only received and total.
      final decodeReport = screenshotReportFromOutcome(
        await processScreenshotFrame(
          ScanDecodeFailedFrame(
            receipt: receipt,
            runContext: runContext,
            reason: 'bad bytes',
          ),
          vision: vision,
          resolveCatalog: () => (index: index, mode: GameMode.pvp),
        ),
      ).finaliseTiming(publishedElapsedMicros: 1000 + 5000);
      expect(decodeReport.timing!.receivedMs, 10);
      expect(decodeReport.timing!.visionMs, isNull);
      expect(decodeReport.timing!.matchingMs, isNull);
      expect(decodeReport.timing!.totalMs, 15);

      // 2. No submission (startupFailure): only received and total.
      final noSubReport = screenshotReportFromOutcome(
        await processScreenshotFrame(
          imageFrame,
          vision: null,
          startupFailure: const ScanFailure(
            ScanFailureCode.visionStartFailed,
            'no start',
          ),
          resolveCatalog: () => (index: index, mode: GameMode.pvp),
        ),
      ).finaliseTiming(publishedElapsedMicros: 1000 + 6000);
      expect(noSubReport.timing!.receivedMs, 10);
      expect(noSubReport.timing!.visionMs, isNull);
      expect(noSubReport.timing!.matchingMs, isNull);
      expect(noSubReport.timing!.totalMs, 16);

      // 3. Submitted timeout: received, vision, total; no matching.
      final timeoutPending = processScreenshotFrame(
        imageFrame,
        vision: vision,
        resolveCatalog: () => (index: index, mode: GameMode.pvp),
      );
      elapsed = 1000 + 50000;
      (await vision.imageCalls.at(0)).answer(const VisionDeadlineExceeded(0));
      final timeoutReport = screenshotReportFromOutcome(await timeoutPending)
          .finaliseTiming(publishedElapsedMicros: 1000 + 55000);
      expect(timeoutReport.timing!.receivedMs, 10);
      expect(timeoutReport.timing!.visionMs, 60);
      expect(timeoutReport.timing!.matchingMs, isNull);
      expect(timeoutReport.timing!.totalMs, 65);

      // 4. Job refusal: received, vision, total; no matching.
      final jobPending = processScreenshotFrame(
        imageFrame,
        vision: vision,
        resolveCatalog: () => (index: index, mode: GameMode.pvp),
      );
      elapsed = 1000 + 30000;
      (await vision.imageCalls.at(1)).deliver(
        const InspectionRejected(
          kind: InspectionFrameKind.fullClient,
          scale: 1,
          reason: InspectionRejection.multipleWindows,
        ),
      );
      final jobReport = screenshotReportFromOutcome(await jobPending)
          .finaliseTiming(publishedElapsedMicros: 1000 + 32000);
      expect(jobReport.timing!.receivedMs, 10);
      expect(jobReport.timing!.visionMs, 40);
      expect(jobReport.timing!.matchingMs, isNull);
      expect(jobReport.timing!.totalMs, 42);

      // 5. Failed matcher (returned matcherFailed): all four reached.
      final matchFailPending = processScreenshotFrame(
        imageFrame,
        vision: vision,
        resolveCatalog: () => (index: index, mode: GameMode.pvp),
        match: (idx, {targeted, fullClient, required mode}) async {
          elapsed = 1000 + 45000;
          return const OutcomeRejected<InspectionEvidence>(
            OutcomeRejectReason.matcherFailed,
          );
        },
      );
      elapsed = 1000 + 40000;
      (await vision.imageCalls.at(2)).deliver(
        syntheticRecognised(
          evidence: [syntheticEvidence(text: 'Field Medkit')],
        ),
      );
      final matchFailReport = screenshotReportFromOutcome(
        await matchFailPending,
      ).finaliseTiming(publishedElapsedMicros: 1000 + 48000);
      expect(matchFailReport.timing!.receivedMs, 10);
      expect(matchFailReport.timing!.visionMs, 50);
      expect(matchFailReport.timing!.matchingMs, 55);
      expect(matchFailReport.timing!.totalMs, 58);

      // 6. Unapplied/fenced acceptance: total is null even when published.
      final acceptPending = processScreenshotFrame(
        imageFrame,
        vision: vision,
        resolveCatalog: () => (index: index, mode: GameMode.pvp),
        match: (idx, {targeted, fullClient, required mode}) async {
          final res = await matchScreenshotRecognitionOffUi(
            idx,
            targeted: targeted,
            fullClient: fullClient,
            mode: mode,
          );
          elapsed = 1000 + 75000;
          return res;
        },
      );
      elapsed = 1000 + 70000;
      (await vision.imageCalls.at(3)).deliver(
        syntheticRecognised(
          evidence: [syntheticEvidence(text: 'Field Medkit')],
        ),
      );
      final fencedAccept = screenshotReportFromOutcome(await acceptPending)
          .finaliseTiming(publishedElapsedMicros: 1000 + 80000);
      expect(fencedAccept.end, isA<ScanAccepted>());
      expect(fencedAccept.timing!.receivedMs, 10);
      expect(fencedAccept.timing!.visionMs, 80);
      expect(fencedAccept.timing!.matchingMs, 85);
      expect(fencedAccept.timing!.totalMs, isNull);

      await vision.close();
    });

    test('future save suppresses even attained stages', () async {
      final receiptTime = DateTime.utc(2026, 12, 23, 16, 30, 0);
      final futureSave = receiptTime.add(const Duration(microseconds: 1));
      final index = syntheticTitleIndex({'kit': 'Field Medkit'});
      final vision = FakeScanVision(<String>[], name: 't3');
      await vision.start();

      // 1 microsecond ahead => futureSave true, all four timings null.
      final futureReceipt = ScanReceipt(
        arrivalId: 1,
        modifiedAtUtc: futureSave,
        receivedAtUtc: receiptTime,
        receivedElapsedMicros: 100,
        epoch: const ScanEpoch(0, 0),
      );
      final pFuture = processScreenshotFrame(
        ScanImageFrame(
          receipt: futureReceipt,
          runContext: _testRunContext(elapsedMicros: () => 5100),
          image: tinyVisionImage(1),
        ),
        vision: vision,
        resolveCatalog: () => (index: index, mode: GameMode.pvp),
      );
      (await vision.imageCalls.at(0)).deliver(
        syntheticRecognised(
          evidence: [syntheticEvidence(text: 'Field Medkit')],
        ),
      );
      final futureReport = screenshotReportFromOutcome(await pFuture)
          .finaliseTiming(
            publishedElapsedMicros: 6100,
            decidedElapsedMicros: 7100,
          );
      expect(futureReport.timing!.futureSave, isTrue);
      expect(futureReport.timing!.receivedMs, isNull);
      expect(futureReport.timing!.visionMs, isNull);
      expect(futureReport.timing!.matchingMs, isNull);
      expect(futureReport.timing!.totalMs, isNull);
      final futureJson = jsonDecode(
        futureReport.toTimingLogLine(completedAtUtc: receiptTime)!,
      ) as Map<String, Object?>;
      expect(futureJson['futureSave'], isTrue);
      expect(futureJson['ms'], isEmpty);

      // Equal save and receipt => real zero, futureSave false.
      final equalReceipt = ScanReceipt(
        arrivalId: 2,
        modifiedAtUtc: receiptTime,
        receivedAtUtc: receiptTime,
        receivedElapsedMicros: 100,
        epoch: const ScanEpoch(0, 0),
      );
      final pEqual = processScreenshotFrame(
        ScanImageFrame(
          receipt: equalReceipt,
          runContext: _testRunContext(elapsedMicros: () => 100),
          image: tinyVisionImage(2),
        ),
        vision: vision,
        resolveCatalog: () => (index: index, mode: GameMode.pvp),
      );
      (await vision.imageCalls.at(1)).deliver(
        syntheticRecognised(
          evidence: [syntheticEvidence(text: 'Field Medkit')],
        ),
      );
      final equalReport = screenshotReportFromOutcome(
        await pEqual,
      ).finaliseTiming(publishedElapsedMicros: 100, decidedElapsedMicros: 100);
      expect(equalReport.timing!.futureSave, isFalse);
      expect(equalReport.timing!.receivedMs, 0);
      expect(equalReport.timing!.visionMs, 0);
      expect(equalReport.timing!.matchingMs, 0);
      expect(equalReport.timing!.totalMs, 0);

      await vision.close();
    });

    test('emitted v4 round trips without private fields', () async {
      const privateItemId = 'PRIVATE_ITEM_ID_MARKER_77';
      const privateOcrText = 'Private Synthetic Title Marker 88';
      const privateError = 'PRIVATE_ERROR_DETAIL_MARKER_99';

      final save = DateTime.utc(2026, 12, 23, 17, 0, 0);
      final receipt = ScanReceipt(
        arrivalId: 1,
        modifiedAtUtc: save,
        receivedAtUtc: save.add(const Duration(milliseconds: 84)),
        receivedElapsedMicros: 1000,
        epoch: const ScanEpoch(2, 5),
      );
      final index = syntheticTitleIndex({privateItemId: privateOcrText});
      final vision = FakeScanVision(<String>[], name: 'l8');
      await vision.start();

      var elapsed = 1000;
      final runContext = _testRunContext(elapsedMicros: () => elapsed);
      final pending = processScreenshotFrame(
        ScanImageFrame(
          receipt: receipt,
          runContext: runContext,
          image: tinyVisionImage(1),
        ),
        vision: vision,
        resolveCatalog: () => (index: index, mode: GameMode.pvp),
        match: (idx, {targeted, fullClient, required mode}) async {
          final res = await matchScreenshotRecognitionOffUi(
            idx,
            targeted: targeted,
            fullClient: fullClient,
            mode: mode,
          );
          elapsed = 1000 + 112000;
          return res;
        },
      );
      elapsed = 1000 + 106000;
      (await vision.imageCalls.at(0)).deliver(
        syntheticRecognised(
          evidence: [syntheticEvidence(text: privateOcrText)],
        ),
      );
      final accepted = screenshotReportFromOutcome(await pending)
          .finaliseTiming(
            publishedElapsedMicros: 1000 + 115000,
            decidedElapsedMicros: 1000 + 117000,
          );
      final completedUtc = DateTime.utc(2026, 12, 23, 17, 0, 1);
      final line = accepted.toTimingLogLine(completedAtUtc: completedUtc)!;

      // Exact allowlisted key sets and values.
      final decoded = jsonDecode(line) as Map<String, Object?>;
      expect(decoded.keys.toSet(), {'v', 'utc', 'end', 'futureSave', 'ms'});
      expect(decoded['v'], 4);
      expect(decoded['utc'], completedUtc.toIso8601String());
      expect(decoded['end'], 'accepted');
      expect(decoded['futureSave'], isFalse);
      expect(decoded['ms'], {
        'received': 84,
        'vision': 190,
        'matching': 196,
        'total': 201,
      });

      // Round-trips cleanly through the real scan_latency_report reader.
      final parsed = parseLine(line);
      expect(parsed, isA<ScreenshotScanLine>());
      final v4 = parsed as ScreenshotScanLine;
      expect(v4.utc, completedUtc);
      expect(v4.end, 'accepted');
      expect(v4.futureSave, isFalse);
      expect(v4.total, 201);

      final summary = summarise([line]).toJson();
      final screenshots = summary['screenshots']! as Map<String, Object?>;
      expect((screenshots['total']! as Map<String, Object?>)['n'], 1);
      expect((screenshots['total']! as Map<String, Object?>)['max'], 201);

      // Private markers in evidence, item ID, or error detail never leak.
      final failed = screenshotReportFromOutcome(
        await processScreenshotFrame(
          ScanDecodeFailedFrame(
            receipt: receipt,
            runContext: runContext,
            reason: privateError,
          ),
          vision: vision,
          resolveCatalog: () => (index: index, mode: GameMode.pvp),
        ),
      ).finaliseTiming(publishedElapsedMicros: 1000 + 5000);
      final failedLine = failed.toTimingLogLine(completedAtUtc: completedUtc)!;

      for (final emitted in [line, failedLine]) {
        expect(emitted, isNot(contains(privateItemId)));
        expect(emitted, isNot(contains(privateOcrText)));
        expect(emitted, isNot(contains(privateError)));
      }

      await vision.close();
    });
  });
}
