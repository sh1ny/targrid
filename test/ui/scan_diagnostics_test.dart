import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/data/vision/inspection_evidence.dart';
import 'package:targrid/data/vision/scan_image.dart';
import 'package:targrid/data/vision/vision_job.dart';
import 'package:targrid/ui/ember/ember_theme.dart';
import 'package:targrid/ui/scan_evidence_panel.dart';

import 'support/scan_ui_support.dart';

Future<ScanUiRig> _pump(
  WidgetTester tester, {
  bool Function(dynamic)? onReport,
}) async {
  tester.view.physicalSize = const Size(420, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final rig = (await tester.runAsync(
    () => ScanUiRig.create(
      onReport: onReport == null ? (_) => true : (r) => onReport(r),
    ),
  ))!;
  addTearDown(() async => tester.runAsync(rig.dispose));
  await tester.pumpWidget(
    MaterialApp(
      theme: blackgridTheme(Brightness.dark),
      home: Scaffold(
        body: SingleChildScrollView(
          child: ScanDiagnostics(
            scanner: rig.scanner,
            catalog: rig.catalog,
            timingLog: rig.timingLog,
          ),
        ),
      ),
    ),
  );
  return rig;
}

Future<void> _untilCrop(WidgetTester tester) async {
  final elapsed = Stopwatch()..start();
  while (find.byKey(const Key('scan-crop-image')).evaluate().isEmpty) {
    if (elapsed.elapsed > const Duration(seconds: 10)) {
      throw StateError('The crop was not decoded within 10 seconds.');
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump();
  }
}

void main() {
  testWidgets('one timing set for newest save and ten completion summaries', (
    tester,
  ) async {
    var applyNext = true;
    int? onReportElapsed;
    late ScanUiRig rig;
    rig = await _pump(
      tester,
      onReport: (_) {
        if (onReportElapsed case final value?) {
          rig.clock.elapsedMicros = value;
          onReportElapsed = null;
        }
        return applyNext;
      },
    );

    // Before any scan: empty states, no timings, no log error.
    expect(find.text('No screenshot read yet'), findsOneWidget);
    expect(find.text('No scans yet'), findsOneWidget);
    expect(find.byKey(const Key('scan-timings-label')), findsNothing);
    expect(find.byKey(const Key('scan-log-status')), findsNothing);

    // 1. Applied acceptance with exact 84 / 190 / 196 / 201 ms stages.
    final baseSave = DateTime.utc(2026, 12, 23, 16, 0, 0);
    rig.clock.utc = baseSave.add(const Duration(milliseconds: 84));
    rig.clock.elapsedMicros = 1000000;
    await tester.runAsync(() async {
      await rig.writeScreenshot(modifiedAtUtc: baseSave);
      final rescan = rig.intake.rescan();
      final v = await rig.ports.waitVision;
      final call = await v.imageCalls.at(0);
      rig.clock.elapsedMicros = 1000000 + (190 - 84) * 1000;
      final ev = scanEvidence();
      call.deliver(scanRecognised(InspectionFrameKind.fullClient, [ev]));
      final matchCall = await rig.matcher.calls.at(0);
      rig.clock.elapsedMicros = 1000000 + (196 - 84) * 1000;
      onReportElapsed = 1000000 + (201 - 84) * 1000;
      matchCall.complete(scanAccepted(ev));
      await rescan;
      await screenshotReportPublished(rig.scanner, 1);
    });
    await tester.pump();
    await _untilCrop(tester);

    expect(find.text('Scan #1'), findsOneWidget);
    expect(find.text('Accepted'), findsOneWidget);
    expect(find.text('Item ID: $scanItemId'), findsOneWidget);
    expect(find.text('OCR text: $scanItemName'), findsOneWidget);
    expect(find.text('Timings • Scan #1'), findsOneWidget);
    expect(
      find.text('Counted from when the screenshot file was saved'),
      findsOneWidget,
    );
    expect(find.text('Received 84 ms'), findsOneWidget);
    expect(find.text('Vision 190 ms'), findsOneWidget);
    expect(find.text('Matching 196 ms'), findsOneWidget);
    expect(find.text('Total 201 ms'), findsOneWidget);
    expect(find.textContaining('Targeted pass'), findsNothing);
    expect(find.textContaining('Fallback pass'), findsNothing);
    expect(find.textContaining('Pass:'), findsNothing);
    expect(find.textContaining('hotkey'), findsNothing);

    // 2. Rejection after accepted keeps accepted crop and shows rejection code.
    final t2 = baseSave.add(const Duration(seconds: 2));
    rig.clock.utc = t2.add(const Duration(milliseconds: 50));
    rig.clock.elapsedMicros = 2000000;
    await tester.runAsync(() async {
      await rig.writeScreenshot(modifiedAtUtc: t2);
      final rescan = rig.intake.rescan();
      final rejEv = scanEvidence(text: 'FILTERBYITEM', withCrop: false);
      await rig.ports.visionDeliver(
        1,
        scanRecognised(InspectionFrameKind.fullClient, [rejEv]),
      );
      (await rig.matcher.calls.at(1)).complete(scanBelowSimilarity(rejEv));
      await rescan;
      await screenshotReportPublished(rig.scanner, 2);
    });
    await tester.pump();
    expect(find.text('Code: belowSimilarity'), findsOneWidget);
    expect(find.text('OCR text: FILTERBYITEM'), findsOneWidget);
    expect(find.byKey(const Key('scan-crop-image')), findsOneWidget);
    expect(find.text('Timings • Scan #2'), findsOneWidget);

    // 3. Unapplied late acceptance: older save time -> recent row says
    //    `#3 Accepted · no total`, and Timings stay on Scan #2.
    applyNext = false;
    final tOlder = baseSave.subtract(const Duration(seconds: 5));
    rig.clock.utc = t2.add(const Duration(seconds: 1));
    await tester.runAsync(() async {
      await rig.writeScreenshot(modifiedAtUtc: tOlder);
      final rescan = rig.intake.rescan();
      final ev = scanEvidence();
      await rig.ports.visionDeliver(
        2,
        scanRecognised(InspectionFrameKind.fullClient, [ev]),
      );
      (await rig.matcher.calls.at(2)).complete(scanAccepted(ev));
      await rescan;
      await screenshotReportPublished(rig.scanner, 3);
    });
    applyNext = true;
    await tester.pump();
    expect(find.text('#3 Accepted · no total'), findsOneWidget);
    expect(find.text('Timings • Scan #2'), findsOneWidget);

    // 4. Newer failed decode: Received and Total present, Vision & Matching
    //    absent.
    final t4 = baseSave.add(const Duration(seconds: 4));
    rig.clock.utc = t4.add(const Duration(milliseconds: 25));
    rig.clock.elapsedMicros = 3000000;
    rig.ports.decodeOverride = (_) async =>
        const ScanImageDecodeFailed('corrupt');
    await tester.runAsync(() async {
      await rig.writeScreenshot(modifiedAtUtc: t4);
      await rig.intake.rescan();
      await screenshotReportPublished(rig.scanner, 4);
    });
    rig.ports.decodeOverride = null;
    await tester.pump();
    expect(find.text('Timings • Scan #4'), findsOneWidget);
    expect(find.text('Received 25 ms'), findsOneWidget);
    expect(find.text('Vision absent'), findsOneWidget);
    expect(find.text('Matching absent'), findsOneWidget);
    expect(find.text('Total 25 ms'), findsOneWidget);

    // 5. Timing log failure shows first under Scans and recovers on write.
    await tester.runAsync(rig.failTimingLog);
    await tester.pump();
    expect(find.byKey(const Key('scan-log-status')), findsOneWidget);
    expect(find.textContaining('Timing log unavailable:'), findsOneWidget);
    rig.sink.failing = false;

    // 6. Future save suppresses all four timing stages with exact notice.
    final tFuture = baseSave.add(const Duration(seconds: 20));
    rig.clock.utc = baseSave.add(const Duration(seconds: 10));
    await tester.runAsync(() async {
      await rig.writeScreenshot(modifiedAtUtc: tFuture);
      final rescan = rig.intake.rescan();
      await rig.ports.visionDeliver(
        3,
        scanRecognised(InspectionFrameKind.fullClient, const []),
      );
      await rescan;
      await screenshotReportPublished(rig.scanner, 5);
      await rig.timingLog.idle;
    });
    await tester.pump();
    expect(find.byKey(const Key('scan-log-status')), findsNothing);
    expect(find.text('Timings • Scan #5'), findsOneWidget);
    expect(
      find.text(
        "The file's saved time is later than its arrival, "
        'so no times are shown',
      ),
      findsOneWidget,
    );
    expect(find.text('Received absent'), findsOneWidget);
    expect(find.text('Vision absent'), findsOneWidget);
    expect(find.text('Matching absent'), findsOneWidget);
    expect(find.text('Total absent'), findsOneWidget);
    expect(find.text('no item in the screenshot'), findsOneWidget);

    // 7. Complete 6 more (11 total) -> recent list caps at 10 newest; #1 gone.
    for (var i = 6; i <= 11; i++) {
      final t = tFuture.add(Duration(seconds: i));
      rig.clock.utc = t.add(const Duration(milliseconds: 10));
      await tester.runAsync(() async {
        await rig.writeScreenshot(modifiedAtUtc: t);
        final rescan = rig.intake.rescan();
        await rig.ports.visionDeliver(
          i - 2,
          scanRecognised(InspectionFrameKind.fullClient, const []),
        );
        await rescan;
        await screenshotReportPublished(rig.scanner, i);
      });
    }
    await tester.pump();
    expect(find.byKey(const Key('scan-recent-11')), findsOneWidget);
    expect(find.byKey(const Key('scan-recent-2')), findsOneWidget);
    expect(find.byKey(const Key('scan-recent-1')), findsNothing);
  });

  testWidgets('standalone visionTimeout and later no-entry marker score', (
    tester,
  ) async {
    final rig = await _pump(tester);
    final baseSave = DateTime.utc(2026, 12, 24, 15, 0, 0);

    // 1. Standalone visionTimeout with no prior accepted scan: shows code and
    //    failure message, and no crop image or placeholder.
    rig.clock.utc = baseSave.add(const Duration(milliseconds: 50));
    await tester.runAsync(() async {
      await rig.writeScreenshot(modifiedAtUtc: baseSave);
      final rescan = rig.intake.rescan();
      final v = await rig.ports.waitVision;
      (await v.imageCalls.at(0))
          .answer(const VisionDeadlineExceeded<InspectionRecognition>(5));
      await rescan;
      await screenshotReportPublished(rig.scanner, 1);
    });
    await tester.pump();
    expect(find.byKey(const Key('scan-end')), findsOneWidget);
    expect(find.text('Failed'), findsOneWidget);
    expect(find.text('Code: visionTimeout'), findsOneWidget);
    expect(find.byKey(const Key('scan-failure-message')), findsOneWidget);
    expect(find.byKey(const Key('scan-crop-image')), findsNothing);
    expect(find.byKey(const Key('scan-crop-placeholder')), findsNothing);

    // 2. Accept an item, then deliver a later noMarker refusal with no entry
    //    but a bestMarkerScore -> _noteDetails shows its marker score without
    //    fabricating OCR text.
    final t2 = baseSave.add(const Duration(seconds: 2));
    rig.clock.utc = t2.add(const Duration(milliseconds: 20));
    final ev = scanEvidence();
    await tester.runAsync(() async {
      await rig.writeScreenshot(modifiedAtUtc: t2);
      final rescan = rig.intake.rescan();
      final nextMatch = rig.matcher.calls.length;
      await rig.ports.visionDeliver(
        1,
        scanRecognised(InspectionFrameKind.fullClient, [ev]),
      );
      (await rig.matcher.calls.at(nextMatch)).complete(scanAccepted(ev));
      await rescan;
      await screenshotReportPublished(rig.scanner, 2);
    });
    await tester.pump();

    final t3 = baseSave.add(const Duration(seconds: 4));
    rig.clock.utc = t3.add(const Duration(milliseconds: 20));
    await tester.runAsync(() async {
      await rig.writeScreenshot(modifiedAtUtc: t3);
      final rescan = rig.intake.rescan();
      await rig.ports.visionDeliver(
        2,
        const InspectionRecognised(
          kind: InspectionFrameKind.fullClient,
          scale: 1,
          evidence: [],
          bestMarkerScore: 0.42,
        ),
      );
      await rescan;
      await screenshotReportPublished(rig.scanner, 3);
    });
    await tester.pump();
    expect(find.text('Code: noMarker'), findsOneWidget);
    expect(find.byKey(const Key('scan-note-text')), findsNothing);
    expect(find.byKey(const Key('scan-note-marker')), findsOneWidget);
    expect(find.text('Marker score 0.42'), findsOneWidget);
  });
}
