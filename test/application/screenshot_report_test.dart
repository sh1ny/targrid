@Timeout(Duration(seconds: 15))
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:targrid/application/recognition_matcher.dart';
import 'package:targrid/application/scan_coordinator.dart';
import 'package:targrid/application/scan_epoch.dart';
import 'package:targrid/application/scan_input.dart';
import 'package:targrid/application/scan_result.dart';
import 'package:targrid/application/screenshot_intake.dart';
import 'package:targrid/application/screenshot_report.dart';
import 'package:targrid/application/settings_controller.dart';
import 'package:targrid/data/screenshot_directory_watcher.dart';
import 'package:targrid/data/vision/inspection_evidence.dart';
import 'package:targrid/data/vision/marker_template.dart';
import 'package:targrid/data/vision/vision_failure.dart';
import 'package:targrid/data/vision/vision_job.dart';
import 'package:targrid/data/vision/vision_service.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/settings.dart';
import 'package:targrid/domain/title_matching.dart';
import 'package:targrid/ui/labels.dart';

import '../qualification/support/scan_input.dart';
import 'support/fake_scan_ports.dart';
import 'support/screenshot_report_driver.dart';

class _FakeSettings extends ChangeNotifier implements SettingsController {
  _FakeSettings(this._screenshotDirectory);

  final String _screenshotDirectory;

  @override
  AppSettings get settings =>
      AppSettings(screenshotDirectory: _screenshotDirectory);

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
        elapsedMicros: 5000,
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
        utcClock: clock.readUtc,
        elapsedMicros: clock.readElapsedMicros,
        readEpoch: clock.readEpoch,
      );
      final fixtureRun = fixture.start<ScreenshotReport>(
        consume: (frame) async {
          final snapIndex = activeIndex;
          final outcome = await processScreenshotFrame(
            frame,
            vision: fixtureVision,
            index: snapIndex,
            mode: GameMode.pvp,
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
        utcClock: clock.readUtc,
        elapsedMicros: clock.readElapsedMicros,
        readEpoch: clock.readEpoch,
      );
      await intakeInput.start<ScreenshotReport>(
        consume: (frame) async {
          final outcome = await processScreenshotFrame(
            frame,
            vision: intakeVision,
            index: originalIndex,
            mode: GameMode.pvp,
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
          entries: [FixtureScanEntry(path: f1.path, modifiedAtUtc: saveTime)],
          onRelease: released.add,
        );
        await input.start<ScreenshotReport>(
          consume: (frame) async => screenshotReportFromOutcome(
            await processScreenshotFrame(
              frame,
              vision: null,
              startupFailure: fault,
              index: index,
              mode: GameMode.pvp,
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
        entries: [FixtureScanEntry(path: f1.path, modifiedAtUtc: saveTime)],
        onRelease: unavailReleased.add,
      );
      await unavailInput.start<ScreenshotReport>(
        consume: (frame) async => screenshotReportFromOutcome(
          await processScreenshotFrame(
            frame,
            vision: unavailableVision,
            index: index,
            mode: GameMode.pvp,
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
            index: index,
            mode: GameMode.pvp,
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
      final frame = ScanImageFrame(receipt: receipt, image: tinyVisionImage(1));

      final vision = FakeScanVision(<String>[], name: 'r3');
      await vision.start();
      var matchCalls = 0;

      // 1. No index + non-empty evidence => catalogUnavailable, no matcher call.
      final p1 = processScreenshotFrame(
        frame,
        vision: vision,
        index: null,
        mode: GameMode.pvp,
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
        index: null,
        mode: GameMode.pvp,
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
        index: pveIndex,
        mode: GameMode.pvp,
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
        index: pvpIndex,
        mode: GameMode.pvp,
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
      final frame = ScanImageFrame(receipt: receipt, image: tinyVisionImage(2));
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
          index: index,
          mode: GameMode.pvp,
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
        index: index,
        mode: GameMode.pvp,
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
        index: index,
        mode: GameMode.pvp,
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
        index: index,
        mode: GameMode.pvp,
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
        index: index,
        mode: GameMode.pvp,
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
          ScanDecodeFailedFrame(receipt: receipt, reason: 'bad header'),
          vision: vision,
          index: index,
          mode: GameMode.pvp,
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
  });
}
