import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:targrid/application/catalog_controller.dart';
import 'package:targrid/application/progress_reader.dart';
import 'package:targrid/application/recognition_matcher.dart';
import 'package:targrid/application/scan_epoch.dart';
import 'package:targrid/application/scan_input.dart';
import 'package:targrid/application/scan_result.dart';
import 'package:targrid/application/screenshot_report.dart';
import 'package:targrid/data/vision/inspection_evidence.dart';
import 'package:targrid/data/vision/scan_image.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/inspection_context.dart';
import 'package:targrid/domain/map_session.dart';
import 'package:targrid/domain/raid_panel_text_parser.dart';
import 'package:targrid/domain/settings.dart';
import 'package:targrid/ui/labels.dart';

import '../application/support/fake_scan_ports.dart';
import '../application/support/screenshot_report_driver.dart';
import '../qualification/support/scan_input.dart';

void _expectPlain<T extends Enum>(List<T> values, String Function(T) label) {
  for (final value in values) {
    final text = label(value);
    final reason = '${value.runtimeType}.${value.name} -> "$text"';
    expect(text, isNotEmpty, reason: reason);
    expect(text, isNot(matches(RegExp('[a-z][A-Z]'))), reason: reason);
    if (!RegExp(r'^[a-z]+$').hasMatch(value.name)) {
      expect(text, isNot(equals(value.name)), reason: reason);
    }
  }
}

void main() {
  test('every value of every shown kind has a plain label', () {
    _expectPlain(
      CatalogStatus.values,
      (status) => catalogStatusLabel(status, downloadFailed: true),
    );
    _expectPlain(ProgressAuthorityStatus.values, progressStatusLabel);
    _expectPlain(MapInputStatus.values, mapInputStatusLabel);
    _expectPlain(RaidPanelState.values, raidPanelStateLabel);
    _expectPlain(ScanRejectReason.values, scanRejectReasonLabel);
    _expectPlain(ScanFailureCode.values, scanFailureCodeLabel);
    _expectPlain(InspectionRejection.values, inspectionRejectionLabel);
    _expectPlain(FirState.values, firLabel);
    _expectPlain(ActivitySource.values, activitySourceLabel);
  });

  test('screenshot labels prefer specific job refusals', () {
    _expectPlain(ScanRejectReason.values, scanRejectReasonLabel);
    _expectPlain(ScanFailureCode.values, scanFailureCodeLabel);
    _expectPlain(InspectionRejection.values, inspectionRejectionLabel);

    expect(
      scanRejectReasonLabel(ScanRejectReason.noMarker),
      'no item in the screenshot',
    );
    expect(
      screenshotRejectShortLabel(
        ScanRejectReason.noMarker,
        jobRejection: InspectionRejection.scaleOutOfRange,
      ),
      'screenshot size not supported',
    );
    expect(
      screenshotRejectShortLabel(
        ScanRejectReason.noMarker,
        jobRejection: InspectionRejection.markerPeaksOverflow,
      ),
      'too many possible item windows',
    );
    expect(
      scanFailureCodeLabel(ScanFailureCode.visionTimeout),
      'reading the item took too long',
    );
    expect(
      scanFailureCodeLabel(ScanFailureCode.visionUnavailable),
      'item reader error',
    );
    expect(
      scanFailureCodeLabel(ScanFailureCode.markerTemplateInvalid),
      'item marker file problem',
    );
    expect(
      scanFailureCodeLabel(ScanFailureCode.imageDecodeFailed),
      "screenshot couldn't be opened",
    );
    // No capture, trigger, supersession, start or stop labels remain.
    for (final code in ScanFailureCode.values) {
      final label = scanFailureCodeLabel(code).toLowerCase();
      expect(label, isNot(contains('capture')), reason: code.name);
      expect(label, isNot(contains('trigger')), reason: code.name);
      expect(label, isNot(contains('mouse')), reason: code.name);
      expect(label, isNot(contains('window')), reason: code.name);
      expect(label, isNot(contains('replaced')), reason: code.name);
      expect(label, isNot(contains('live scan')), reason: code.name);
    }
  });

  group('relativeAgeLabel', () {
    final now = DateTime(2026, 10, 3, 18, 0);
    String at(Duration ago) => relativeAgeLabel(now.subtract(ago), now);

    test('reads just now under ten seconds', () {
      expect(at(Duration.zero), 'just now');
      expect(at(const Duration(seconds: 9)), 'just now');
    });

    test('counts seconds, minutes, hours and days, flooring each', () {
      expect(at(const Duration(seconds: 10)), '10 s');
      expect(at(const Duration(seconds: 59)), '59 s');
      expect(at(const Duration(seconds: 60)), '1 min');
      expect(at(const Duration(seconds: 179)), '2 min');
      expect(at(const Duration(minutes: 59)), '59 min');
      expect(at(const Duration(minutes: 60)), '1 h');
      expect(at(const Duration(hours: 23)), '23 h');
      expect(at(const Duration(hours: 24)), '1 d');
      expect(at(const Duration(days: 2, hours: 5)), '2 d');
    });

    test('a future time reads just now', () {
      expect(
        relativeAgeLabel(now.add(const Duration(minutes: 5)), now),
        'just now',
      );
    });

    test('the status can wake exactly when each age unit changes', () {
      for (final (age, delay) in [
        (const Duration(seconds: -5), const Duration(seconds: 15)),
        (
          const Duration(seconds: 9, milliseconds: 999),
          const Duration(milliseconds: 1),
        ),
        (const Duration(seconds: 59), const Duration(seconds: 1)),
        (const Duration(seconds: 89), const Duration(seconds: 31)),
        (const Duration(minutes: 59, seconds: 45), const Duration(seconds: 15)),
        (const Duration(hours: 7, minutes: 50), const Duration(minutes: 10)),
        (const Duration(hours: 23, minutes: 59), const Duration(minutes: 1)),
        (const Duration(days: 2, hours: 5), const Duration(hours: 19)),
      ]) {
        expect(relativeAgeRefreshDelay(now.subtract(age), now), delay);
        expect(at(age + delay - const Duration(microseconds: 1)), at(age));
        expect(at(age + delay), isNot(at(age)));
      }
    });
  });

  group('localTimeLabel', () {
    final now = DateTime(2026, 10, 3, 18, 0);

    test('localTimeLabel gives time only for the same local day', () {
      expect(localTimeLabel(DateTime(2026, 10, 3, 9, 5), now: now), '09:05');
    });

    test('localTimeLabel gives date and time for an earlier day', () {
      expect(
        localTimeLabel(DateTime(2026, 10, 2, 14, 32), now: now),
        '2 Oct 14:32',
      );
      expect(
        localTimeLabel(DateTime(2025, 1, 21, 0, 7), now: now),
        '21 Jan 00:07',
      );
    });

    test('localTimeLabel gives unknown for null', () {
      expect(localTimeLabel(null, now: now), 'unknown');
    });
  });

  group('screenshot explanations', () {
    ScanRunContext sampleContext() => ScanRunContext(
      utcNow: () => DateTime.utc(2026, 12, 23, 16, 0, 1),
      elapsedMicros: () => 1000,
      readEpoch: () => const ScanEpoch(0, 0),
    );

    ScanReceipt sampleReceipt([int id = 1]) => ScanReceipt(
      arrivalId: id,
      modifiedAtUtc: DateTime.utc(2026, 12, 23, 16, 0, 0),
      receivedAtUtc: DateTime.utc(2026, 12, 23, 16, 0, 1),
      receivedElapsedMicros: 1000,
      epoch: const ScanEpoch(0, 0),
    );

    test('empty inspection has screenshot wording only offline', () async {
      expect(
        scanRejectReasonLabel(ScanRejectReason.noMarker),
        'no item in the screenshot',
      );

      final vision = FakeScanVision(<String>[], name: 'p1');
      await vision.start();
      final pending = processScreenshotFrame(
        ScanImageFrame(
          receipt: sampleReceipt(),
          runContext: sampleContext(),
          image: tinyVisionImage(1),
        ),
        vision: vision,
        resolveCatalog: () => (
          index: syntheticTitleIndex({'kit': 'Field Medkit'}),
          mode: GameMode.pvp,
        ),
      );
      (await vision.imageCalls.at(0))
          .deliver(syntheticRecognised(evidence: const []));
      final report = screenshotReportFromOutcome(await pending);
      await vision.close();

      expect(
        report.end,
        isA<ScanRejected>().having(
          (e) => e.reason,
          'reason',
          ScanRejectReason.noMarker,
        ),
      );
      expect(
        screenshotExplanation(report),
        const ScreenshotExplanation(
          headline: 'No item in the latest screenshot',
          nextStep: "Open an item's inspect window, then take a screenshot.",
          shortLabel: 'no item in the screenshot',
        ),
      );

      // scaleOutOfRange and markerPeaksOverflow have no approved wording.
      for (final refusal in const [
        InspectionRejection.scaleOutOfRange,
        InspectionRejection.markerPeaksOverflow,
      ]) {
        final raw = ScreenshotScanJobRejected(
          receipt: sampleReceipt(),
          reason: refusal,
          recognition: InspectionRejected(
            kind: InspectionFrameKind.fullClient,
            scale: 1,
            reason: refusal,
          ),
        );
        expect(screenshotExplanation(screenshotReportFromOutcome(raw)), isNull);
      }
    });

    test('two windows name neither item', () async {
      final vision = FakeScanVision(<String>[], name: 'p2');
      await vision.start();
      final pending = processScreenshotFrame(
        ScanImageFrame(
          receipt: sampleReceipt(),
          runContext: sampleContext(),
          image: tinyVisionImage(2),
        ),
        vision: vision,
        resolveCatalog: () => (
          index: syntheticTitleIndex({'kit': 'Field Medkit'}),
          mode: GameMode.pvp,
        ),
      );
      (await vision.imageCalls.at(0)).deliver(
        const InspectionRejected(
          kind: InspectionFrameKind.fullClient,
          scale: 1,
          reason: InspectionRejection.multipleWindows,
        ),
      );
      final report = screenshotReportFromOutcome(await pending);
      await vision.close();

      expect(
        report.end,
        isA<ScanRejected>()
            .having((e) => e.reason, 'reason', ScanRejectReason.multipleWindows)
            .having((e) => e.outcome, 'outcome', isNull),
      );
      expect(
        screenshotExplanation(report),
        const ScreenshotExplanation(
          headline: 'More than one inspect window is open',
          nextStep: 'Close the others, then take another screenshot.',
          shortLabel: 'more than one inspect window',
        ),
      );
    });

    test('covered title is not a catalog tie', () async {
      final vision = FakeScanVision(<String>[], name: 'p3');
      await vision.start();
      var matchCalls = 0;
      final pending = processScreenshotFrame(
        ScanImageFrame(
          receipt: sampleReceipt(),
          runContext: sampleContext(),
          image: tinyVisionImage(3),
        ),
        vision: vision,
        resolveCatalog: () => (
          index: syntheticTitleIndex({'kit': 'Field Medkit'}),
          mode: GameMode.pvp,
        ),
        match: (idx, {targeted, fullClient, required mode}) async {
          matchCalls++;
          return matchScreenshotRecognitionOffUi(
            idx,
            targeted: targeted,
            fullClient: fullClient,
            mode: mode,
          );
        },
      );
      (await vision.imageCalls.at(0)).deliver(
        const InspectionRejected(
          kind: InspectionFrameKind.fullClient,
          scale: 1,
          reason: InspectionRejection.incompleteName,
        ),
      );
      final report = screenshotReportFromOutcome(await pending);
      await vision.close();

      expect(matchCalls, 0);
      expect(
        report.end,
        isA<ScanRejected>()
            .having((e) => e.reason, 'reason', ScanRejectReason.incompleteName)
            .having((e) => e.outcome, 'outcome', isNull),
      );
      expect(
        screenshotExplanation(report),
        const ScreenshotExplanation(
          headline: "The item's name is covered or cut off",
          nextStep: 'Show the whole name, then take another screenshot.',
          shortLabel: 'item name covered or cut off',
        ),
      );
    });

    test('unreadable image hides decoder details', () async {
      final tempDir = await Directory.systemTemp.createTemp('targrid_p4_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final badFile = File('${tempDir.path}${Platform.pathSeparator}bad.png');
      await badFile.writeAsBytes([0xFF, 0x00, 0x01], flush: true);
      final goodFile = File('${tempDir.path}${Platform.pathSeparator}good.png');
      await goodFile.writeAsBytes(
        Uint8List.fromList(img.encodePng(img.Image(width: 4, height: 4))),
        flush: true,
      );

      const secretDetail = 'DECODER_SECRET_DIAGNOSTIC_42';
      final vision = FakeScanVision(<String>[], name: 'p4');
      await vision.start();
      final index = syntheticTitleIndex({'kit': 'Field Medkit'});
      final reports = <ScreenshotReport>[];
      final saveTime = DateTime.utc(2026, 12, 23, 16, 5, 0);

      final input = FixtureScanInput(
        entries: [
          FixtureScanEntry(path: badFile.path, modifiedAtUtc: saveTime),
          FixtureScanEntry(path: goodFile.path, modifiedAtUtc: saveTime),
        ],
        runContext: sampleContext(),
        decode: (bytes) async {
          if (bytes.length == 3) {
            return const ScanImageDecodeFailed(secretDetail);
          }
          return decodeScanImageOffUi(bytes);
        },
      );

      final run = input.start<ScreenshotReport>(
        consume: (frame) async => screenshotReportFromOutcome(
          await processScreenshotFrame(
            frame,
            vision: vision,
            resolveCatalog: () => (index: index, mode: GameMode.pvp),
          ),
        ),
        onResult: (_, report) => reports.add(report),
      );
      final call = await vision.imageCalls.at(0);
      call.deliver(
        syntheticRecognised(
          evidence: [syntheticEvidence(text: 'Field Medkit')],
        ),
      );
      await run;
      await input.close();
      await vision.close();

      expect(vision.imageCalls.length, 1);
      expect(reports, hasLength(2));
      expect(
        reports[0].end,
        isA<ScanFailed>().having(
          (e) => e.failure.code,
          'code',
          ScanFailureCode.imageDecodeFailed,
        ),
      );
      final explanation = screenshotExplanation(reports[0]);
      expect(
        explanation,
        const ScreenshotExplanation(
          headline: "The latest screenshot couldn't be opened",
          nextStep: 'Take another screenshot.',
          shortLabel: "screenshot couldn't be opened",
        ),
      );
      expect(explanation!.headline, isNot(contains(secretDetail)));
      expect(explanation.nextStep, isNot(contains(secretDetail)));
      expect(explanation.shortLabel, isNot(contains(secretDetail)));

      expect(reports[1].end, isA<ScanAccepted>());
      expect((reports[1].end as ScanAccepted).itemId, 'kit');
    });
  });
}
