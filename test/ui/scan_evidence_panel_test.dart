import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/data/vision/inspection_evidence.dart';
import 'package:targrid/data/vision/scan_image.dart';
import 'package:targrid/data/vision/vision_job.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/map_session.dart';
import 'package:targrid/domain/title_matching.dart';
import 'package:targrid/ui/ember/ember_theme.dart';
import 'package:targrid/ui/ember/theme_access.dart';
import 'package:targrid/ui/scan_evidence_panel.dart';

import 'support/scan_ui_support.dart';

Future<ScanUiRig> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(608, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final rig = (await tester.runAsync(ScanUiRig.create))!;
  addTearDown(() async => tester.runAsync(rig.dispose));
  await tester.pumpWidget(
    MaterialApp(
      theme: blackgridTheme(Brightness.dark),
      home: Scaffold(
        body: SingleChildScrollView(
          child: ScanEvidenceSection(
            scanner: rig.scanner,
            catalog: rig.catalog,
            screenshotStatus: rig.statusNotifier,
          ),
        ),
      ),
    ),
  );
  return rig;
}

void _expectNoDiagnostics() {
  for (final key in [
    'scan-end',
    'scan-marker',
    'scan-text',
    'scan-best',
    'scan-runner-up',
    'scan-margin',
    'scan-item-id',
    'scan-crop-image',
    'scan-crop-placeholder',
    'scan-reason-code',
    'scan-failure-message',
    'scan-note-code',
    'scan-note-text',
    'scan-note-marker',
    'scan-timings-label',
    'scan-timing-received',
    'scan-timing-total',
    'scan-recent-1',
  ]) {
    expect(find.byKey(Key(key)), findsNothing, reason: key);
  }
  expect(find.byType(RawImage), findsNothing);
  expect(find.textContaining(' ms'), findsNothing);
  expect(find.textContaining('Marker score'), findsNothing);
  expect(find.textContaining('OCR text'), findsNothing);
}

Future<void> _deliverRecognition(
  WidgetTester tester,
  ScanUiRig rig, {
  required int callIndex,
  required int arrivalId,
  required InspectionRecognition recognition,
  RecognitionOutcome<InspectionEvidence>? matchOutcome,
  DateTime? modifiedAtUtc,
}) async {
  await tester.runAsync(() async {
    await rig.writeScreenshot(
      modifiedAtUtc:
          modifiedAtUtc ?? rig.clock.utc.add(Duration(seconds: arrivalId)),
    );
    final rescan = rig.intake.rescan();
    final nextMatch = rig.matcher.calls.length;
    await rig.ports.visionDeliver(callIndex, recognition);
    if (matchOutcome != null) {
      final call = await rig.matcher.calls.at(nextMatch);
      call.complete(matchOutcome);
    }
    await rescan;
    await screenshotReportPublished(rig.scanner, arrivalId);
  });
  await tester.pump();
}

void main() {
  testWidgets('folder instructions react and checking replaces empty text', (
    tester,
  ) async {
    final rig = await _pump(tester);
    expect(
      find.text(
        'Latest screenshots · shows what was read, never a keep/sell call',
      ),
      findsOneWidget,
    );

    ScreenshotInputReport statusReport(
      MapInputStatus status, {
      ScreenshotInputFailure? failure,
    }) => (
      status: status,
      failure: failure,
      message: null,
      polling: false,
      lastReadAt: null,
      directory: '',
      watchMessage: null,
    );

    final cases = <(ScreenshotInputReport, String)>[
      (
        disabledScreenshotInput,
        'Choose your screenshot folder in Settings, under Game files.',
      ),
      (
        statusReport(MapInputStatus.missing),
        "Targrid can't find your screenshot folder. "
            'Check it in Settings, under Game files.',
      ),
      (
        statusReport(
          MapInputStatus.error,
          failure: ScreenshotInputFailure.folder,
        ),
        "Targrid can't open your screenshot folder. "
            'Check it in Settings, under Game files.',
      ),
      (
        statusReport(MapInputStatus.error),
        "Targrid can't open your screenshot folder. "
            'Check it in Settings, under Game files.',
      ),
      // File errors are not folder errors.
      (
        statusReport(
          MapInputStatus.error,
          failure: ScreenshotInputFailure.read,
        ),
        "Open an item's inspect window in Tarkov, then take a screenshot.",
      ),
      (
        statusReport(MapInputStatus.watching),
        "Open an item's inspect window in Tarkov, then take a screenshot.",
      ),
    ];

    for (final (report, expected) in cases) {
      rig.statusNotifier.value = report;
      await tester.pump();
      expect(find.text('No scans yet'), findsOneWidget);
      expect(find.text(expected), findsOneWidget);
      expect(find.textContaining('Live scan'), findsNothing);
    }

    // While the first screenshot is being checked, show the checking phase
    // and hide the empty-state text.
    late Future<void> rescan;
    await tester.runAsync(() async {
      await rig.writeScreenshot(
        modifiedAtUtc: rig.clock.utc.add(const Duration(seconds: 1)),
      );
      rescan = rig.intake.rescan();
      final v = await rig.ports.waitVision;
      await v.imageCalls.at(0);
    });
    await tester.pump();
    expect(find.byKey(const Key('scan-phase')), findsOneWidget);
    expect(find.text('Checking the screenshot…'), findsOneWidget);
    expect(find.text('No scans yet'), findsNothing);
    expect(find.byKey(const Key('scan-empty-instruction')), findsNothing);

    // Finish the first scan cleanly.
    await tester.runAsync(() async {
      final ev = scanEvidence();
      await rig.ports.visionDeliver(
        0,
        scanRecognised(InspectionFrameKind.fullClient, [ev]),
      );
      (await rig.matcher.calls.at(0)).complete(scanAccepted(ev));
      await rescan;
      await screenshotReportPublished(rig.scanner, 1);
    });
    await tester.pump();
    expect(find.byKey(const Key('scan-phase')), findsNothing);
    expect(find.byKey(const Key('scan-item')), findsOneWidget);
  });

  testWidgets('screenshot outcomes identify only the retained earlier item', (
    tester,
  ) async {
    final rig = await _pump(tester);
    var visionCall = 0;
    var arrival = 0;

    // 1. Standalone multipleWindows before any acceptance: no earlier-item
    //    sentence, no candidate, ordinary ink.
    await _deliverRecognition(
      tester,
      rig,
      callIndex: visionCall++,
      arrivalId: ++arrival,
      recognition: const InspectionRejected(
        kind: InspectionFrameKind.fullClient,
        scale: 1,
        reason: InspectionRejection.multipleWindows,
      ),
    );
    expect(find.text('More than one inspect window is open'), findsOneWidget);
    expect(
      find.text('Close the others, then take another screenshot.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('scan-earlier-item-note')), findsNothing);
    expect(find.text('No candidate'), findsNothing);
    final headlineText = tester.widget<Text>(
      find.byKey(const Key('scan-reason')),
    );
    final ember = tester.element(find.byKey(const Key('scan-reason'))).ember;
    expect(headlineText.style?.color, ember.ink);
    _expectNoDiagnostics();

    // 2. Accept an item (Salewa First Aid Kit).
    final acceptedEv = scanEvidence();
    await _deliverRecognition(
      tester,
      rig,
      callIndex: visionCall++,
      arrivalId: ++arrival,
      recognition: scanRecognised(InspectionFrameKind.fullClient, [acceptedEv]),
      matchOutcome: scanAccepted(acceptedEv),
    );
    expect(find.text(scanItemName), findsOneWidget);
    expect(find.byKey(const Key('scan-note-reason')), findsNothing);
    _expectNoDiagnostics();

    // 3. No inspect window after success -> ordinary ink, no candidate,
    //    followed by earlier-item sentence and retained item name.
    await _deliverRecognition(
      tester,
      rig,
      callIndex: visionCall++,
      arrivalId: ++arrival,
      recognition: scanRecognised(InspectionFrameKind.fullClient, const []),
    );
    expect(find.text('No item in the latest screenshot'), findsOneWidget);
    expect(
      find.text("Open an item's inspect window, then take a screenshot."),
      findsOneWidget,
    );
    expect(
      find.text('The item below is from an earlier screenshot.'),
      findsOneWidget,
    );
    expect(find.text(scanItemName), findsOneWidget);
    expect(find.text('No candidate'), findsNothing);
    expect(
      tester
          .widget<Text>(find.byKey(const Key('scan-note-reason')))
          .style
          ?.color,
      ember.ink,
    );

    // 4. Incomplete name -> exact headline & next step, no candidate.
    await _deliverRecognition(
      tester,
      rig,
      callIndex: visionCall++,
      arrivalId: ++arrival,
      recognition: const InspectionRejected(
        kind: InspectionFrameKind.fullClient,
        scale: 1,
        reason: InspectionRejection.incompleteName,
      ),
    );
    expect(find.text("The item's name is covered or cut off"), findsOneWidget);
    expect(
      find.text('Show the whole name, then take another screenshot.'),
      findsOneWidget,
    );
    expect(find.text('No candidate'), findsNothing);

    // 5. Specific job refusals (scaleOutOfRange / markerPeaksOverflow) take
    //    the last row, never the no-item text.
    for (final (reason, short) in const [
      (InspectionRejection.scaleOutOfRange, 'screenshot size not supported'),
      (
        InspectionRejection.markerPeaksOverflow,
        'too many possible item windows',
      ),
    ]) {
      await _deliverRecognition(
        tester,
        rig,
        callIndex: visionCall++,
        arrivalId: ++arrival,
        recognition: InspectionRejected(
          kind: InspectionFrameKind.fullClient,
          scale: 1,
          reason: reason,
        ),
      );
      expect(
        find.text('Latest screenshot not recognised: $short'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Take another screenshot. If this keeps happening, restart Targrid.',
        ),
        findsOneWidget,
      );
      expect(find.text('No item in the latest screenshot'), findsNothing);
      expect(find.text('No candidate'), findsNothing);
    }

    // 6. Decode failure -> exact unusable-image headline & next step, no
    //    vision call, retained earlier item.
    rig.ports.decodeOverride = (_) async =>
        const ScanImageDecodeFailed('decoder detail');
    await tester.runAsync(() async {
      await rig.writeScreenshot(
        modifiedAtUtc: rig.clock.utc.add(Duration(seconds: ++arrival)),
      );
      await rig.intake.rescan();
      await screenshotReportPublished(rig.scanner, arrival);
    });
    rig.ports.decodeOverride = null;
    await tester.pump();
    expect(
      find.text("The latest screenshot couldn't be opened"),
      findsOneWidget,
    );
    expect(find.text('Take another screenshot.'), findsOneWidget);
    expect(
      find.text('The item below is from an earlier screenshot.'),
      findsOneWidget,
    );
    expect(find.text(scanItemName), findsOneWidget);
    expect(find.textContaining('decoder detail'), findsNothing);

    // 7. belowSimilarity after accepted -> shows candidate labelled not
    //    accepted, no raw code or OCR text.
    final rejEv = scanEvidence(text: 'FILTERBYITEM', withCrop: false);
    await _deliverRecognition(
      tester,
      rig,
      callIndex: visionCall++,
      arrivalId: ++arrival,
      recognition: scanRecognised(InspectionFrameKind.fullClient, [rejEv]),
      matchOutcome: scanBelowSimilarity(rejEv),
    );
    expect(
      find.text(
        'Latest screenshot not recognised: '
        'name did not match any item closely enough',
      ),
      findsOneWidget,
    );
    expect(find.text('$scanOtherName (not accepted)'), findsOneWidget);
    expect(
      find.text('Take another screenshot or pick the item by name.'),
      findsOneWidget,
    );
    expect(find.textContaining('belowSimilarity'), findsNothing);
    expect(find.textContaining('FILTERBYITEM'), findsNothing);
    _expectNoDiagnostics();

    // 8. Accepted again clears the note and shows the newer item.
    final nextEv = scanEvidence(text: scanOtherName);
    await _deliverRecognition(
      tester,
      rig,
      callIndex: visionCall++,
      arrivalId: ++arrival,
      recognition: scanRecognised(InspectionFrameKind.fullClient, [nextEv]),
      matchOutcome: scanAccepted(nextEv, id: scanOtherId),
    );
    expect(find.byKey(const Key('scan-note-reason')), findsNothing);
    expect(find.text(scanOtherName), findsOneWidget);
    expect(find.text(scanItemName), findsNothing);

    // 9. Catalog unavailable after an accepted item -> exact refresh next step,
    //    no candidate, retained earlier item.
    await tester.runAsync(() => rig.catalog.setMode(GameMode.pve));
    await _deliverRecognition(
      tester,
      rig,
      callIndex: visionCall++,
      arrivalId: ++arrival,
      recognition: scanRecognised(InspectionFrameKind.fullClient, [
        scanEvidence(text: 'SALEWA'),
      ]),
    );
    expect(
      find.text('Latest screenshot not recognised: item data is not available'),
      findsOneWidget,
    );
    expect(
      find.text('Refresh item data in Settings, then take another screenshot.'),
      findsOneWidget,
    );
    expect(
      find.text('The item below is from an earlier screenshot.'),
      findsOneWidget,
    );
    expect(find.text(scanOtherId), findsOneWidget);
    expect(find.text('No candidate'), findsNothing);
    _expectNoDiagnostics();

    // 10. Reader failure (visionTimeout) after an accepted item -> exact
    //     restart next step, no candidate, retained earlier item.
    await tester.runAsync(() => rig.catalog.setMode(GameMode.pvp));
    await tester.runAsync(() async {
      await rig.writeScreenshot(
        modifiedAtUtc: rig.clock.utc.add(Duration(seconds: ++arrival)),
      );
      final rescan = rig.intake.rescan();
      final v = await rig.ports.waitVision;
      (await v.imageCalls.at(visionCall++))
          .answer(const VisionDeadlineExceeded<InspectionRecognition>(5));
      await rescan;
      await screenshotReportPublished(rig.scanner, arrival);
    });
    await tester.pump();
    expect(
      find.text(
        'Latest screenshot not recognised: reading the item took too long',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Take another screenshot. If this keeps happening, restart Targrid.',
      ),
      findsOneWidget,
    );
    expect(
      find.text('The item below is from an earlier screenshot.'),
      findsOneWidget,
    );
    expect(find.text(scanOtherName), findsOneWidget);
    expect(find.text('No candidate'), findsNothing);
    _expectNoDiagnostics();
  });

  testWidgets('standalone visionTimeout and catalog refusals show next steps', (
    tester,
  ) async {
    // 1. Standalone visionTimeout (no earlier item).
    final rig = await _pump(tester);
    await tester.runAsync(() async {
      await rig.writeScreenshot(
        modifiedAtUtc: rig.clock.utc.add(const Duration(seconds: 1)),
      );
      final rescan = rig.intake.rescan();
      final v = await rig.ports.waitVision;
      (await v.imageCalls.at(0))
          .answer(const VisionDeadlineExceeded<InspectionRecognition>(5));
      await rescan;
      await screenshotReportPublished(rig.scanner, 1);
    });
    await tester.pump();
    expect(
      find.text(
        'Latest screenshot not recognised: reading the item took too long',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Take another screenshot. If this keeps happening, restart Targrid.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('scan-earlier-item-note')), findsNothing);
    expect(find.text('No candidate'), findsNothing);
    _expectNoDiagnostics();

    // 2. Standalone catalogUnavailable (no earlier item).
    await tester.runAsync(() => rig.catalog.setMode(GameMode.pve));
    await _deliverRecognition(
      tester,
      rig,
      callIndex: 1,
      arrivalId: 2,
      recognition: scanRecognised(InspectionFrameKind.fullClient, [
        scanEvidence(text: 'SALEWA'),
      ]),
    );
    expect(
      find.text('Latest screenshot not recognised: item data is not available'),
      findsOneWidget,
    );
    expect(
      find.text('Refresh item data in Settings, then take another screenshot.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('scan-earlier-item-note')), findsNothing);
    expect(find.text('No candidate'), findsNothing);
    _expectNoDiagnostics();

    // 3. Standalone emptyCatalog (no earlier item).
    final emptyRig = (await tester.runAsync(
      () => ScanUiRig.create(
        snapshot: CatalogSnapshot(
          mode: GameMode.pvp,
          revision: 'r-empty',
          observedAt: DateTime.utc(2026, 1, 1),
          items: const {},
          traders: const {},
          requirements: const [],
        ),
      ),
    ))!;
    addTearDown(() async => tester.runAsync(emptyRig.dispose));
    await tester.pumpWidget(
      MaterialApp(
        theme: blackgridTheme(Brightness.dark),
        home: Scaffold(
          body: SingleChildScrollView(
            child: ScanEvidenceSection(
              scanner: emptyRig.scanner,
              catalog: emptyRig.catalog,
              screenshotStatus: emptyRig.statusNotifier,
            ),
          ),
        ),
      ),
    );
    await _deliverRecognition(
      tester,
      emptyRig,
      callIndex: 0,
      arrivalId: 1,
      recognition: scanRecognised(InspectionFrameKind.fullClient, [
        scanEvidence(text: 'SALEWA'),
      ]),
      matchOutcome: OutcomeRejected<InspectionEvidence>(
        OutcomeRejectReason.emptyCatalog,
        evidence: scanEvidence(text: 'SALEWA'),
      ),
    );
    expect(
      find.text(
        'Latest screenshot not recognised: no item data to match against',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Refresh item data in Settings, then take another screenshot.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('scan-earlier-item-note')), findsNothing);
    expect(find.text('No candidate'), findsNothing);
    _expectNoDiagnostics();
  });

  testWidgets('after a rejection the Scanner shows no crop and no timing', (
    tester,
  ) async {
    final rig = await _pump(tester);
    final ev = scanEvidence();
    await _deliverRecognition(
      tester,
      rig,
      callIndex: 0,
      arrivalId: 1,
      recognition: scanRecognised(InspectionFrameKind.fullClient, [ev]),
      matchOutcome: scanAccepted(ev),
    );
    final rejEv = scanEvidence(text: 'FILTERBYITEM', withCrop: false);
    await _deliverRecognition(
      tester,
      rig,
      callIndex: 1,
      arrivalId: 2,
      recognition: scanRecognised(InspectionFrameKind.fullClient, [rejEv]),
      matchOutcome: scanBelowSimilarity(rejEv),
    );
    _expectNoDiagnostics();
    expect(find.text(scanItemName), findsOneWidget);
  });
}
