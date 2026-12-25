import 'dart:io';

import 'package:targrid/application/app_services.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/data/vision/inspection_evidence.dart';
import 'package:targrid/domain/settings.dart';
import 'package:targrid/ui/evidence_panels.dart';
import 'package:targrid/ui/panels.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../application/support/history_wait.dart';
import '../support/m1_harness.dart';
import '../support/m1_widget_harness.dart';
import '../support/map_widget_harness.dart';
import 'support/scan_ui_support.dart';

const _back = 'Back to latest scan';

Finder _card(String title) =>
    find.byWidgetPredicate((w) => w is GridPanel && w.title == title);
Finder get _backInStrip => find.descendant(
  of: find.byKey(const Key('answer-strip')),
  matching: find.text(_back),
);

/// Drives one real screenshot scan for "Alternative component" (`item-b`) and
/// waits until it is recorded as a scan row.
Future<void> _acceptB(
  WidgetTester tester,
  AppServices services,
  ScreenshotScanPorts ports,
  Directory shots,
) async {
  await tester.runAsync(
    () => publishScreenshotScan(
      services,
      ports,
      shots,
      text: 'Alternative component',
    ),
  );
  await tester.runAsync(
    () => untilRow(services.history, (r) => r.source == ActivitySource.scan),
  );
  await tester.pumpAndSettle();
}

/// Opens the stored row for `item-a` through the Scanner history panel.
Future<void> _openHistoryA(WidgetTester tester, M1Harness h) async {
  await tester.tap(find.byKey(const Key('nav-scanner')));
  await tester.pumpAndSettle();
  await tapM1Async(
    tester,
    find.descendant(
      of: find.byType(HistoryPanel),
      matching: find.widgetWithText(ListTile, 'Synthetic component'),
    ),
    () =>
        h.services.selection.isHistory && !h.services.selection.loadingHistory,
  );
}

Future<void> _selectAByHand(WidgetTester tester, M1Harness h) =>
    tester.runAsync(
      () => h.services.selection.selectManual(
        h.services.catalog.snapshot!.items['item-a']!,
      ),
    );

void main() {
  testWidgets('Back to latest scan closes history only on Scanner', (
    tester,
  ) async {
    final ports = ScreenshotScanPorts();
    final h = await pumpM1(tester, scanPorts: ports);
    final shots = h.createTempDirectory('latest-scan-back-');
    final selection = h.services.selection;
    await _acceptB(tester, h.services, ports, shots);
    await _selectAByHand(tester, h);
    await tester.pumpAndSettle();
    expect(h.services.scans.latest?.itemId, 'item-b');
    final acceptedAt = h.services.scans.latest!.acceptedAt;

    await _openHistoryA(tester, h);
    expect(selection.isHistory, isTrue);
    await tester.tap(find.byKey(const Key('nav-map')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('map-answer-card')), findsOneWidget);
    expect(find.text(_back), findsNothing);
    await tester.tap(find.byKey(const Key('map-answer-open')));
    await tester.pumpAndSettle();
    expect(_backInStrip, findsOneWidget);
    await tester.tap(_backInStrip);
    await tester.pumpAndSettle();
    expect(selection.isHistory, isFalse);
    expect(selection.selectedId, 'item-b');
    expect(selection.scan?.acceptedAt, acceptedAt);
    expect(_backInStrip, findsNothing);
    expect(h.services.scans.latest?.itemId, 'item-b');
    // Neither opening Scanner nor showing the scan records another row.
    expect(h.services.history.rows, hasLength(2));
  });

  testWidgets('no Back action while the latest scan is shown', (tester) async {
    final ports = ScreenshotScanPorts();
    final h = await pumpM1(tester, scanPorts: ports);
    final shots = h.createTempDirectory('latest-scan-shown-');
    await _acceptB(tester, h.services, ports, shots);
    await tester.tap(find.byKey(const Key('nav-scanner')));
    await tester.pumpAndSettle();

    expect(h.services.selection.scan?.itemId, 'item-b');
    expect(find.byKey(const Key('answer-provenance')), findsOneWidget);
    expect(_backInStrip, findsNothing);
    await tester.tap(find.byKey(const Key('nav-scanner')));
    await tester.pumpAndSettle();
    expect(_backInStrip, findsNothing);
  });

  testWidgets('no Back action without or after clearing a latest scan', (
    tester,
  ) async {
    final ports = ScreenshotScanPorts();
    final h = await pumpM1(tester, scanPorts: ports);
    final shots = h.createTempDirectory('latest-scan-clear-');
    await _selectAByHand(tester, h);
    await tester.tap(find.byKey(const Key('nav-scanner')));
    await tester.pumpAndSettle();
    expect(h.services.scans.latest, isNull);
    expect(_backInStrip, findsNothing);

    await _acceptB(tester, h.services, ports, shots);
    await _selectAByHand(tester, h);
    await tester.pumpAndSettle();
    expect(_backInStrip, findsOneWidget);

    // A mode change clears the latest scan.
    await tester.runAsync(() => h.services.setMode(GameMode.pve));
    await tester.pumpAndSettle();
    expect(h.services.scans.latest, isNull);
    expect(_backInStrip, findsNothing);
    await _openHistoryAnyRow(tester, h);
    expect(_backInStrip, findsNothing);
  });

  testWidgets('latest-accepted-scan: No separate panel', (tester) async {
    await pumpMapFixture(tester, scanPorts: ScreenshotScanPorts());
    expect(find.byKey(const Key('nav-map')), findsOneWidget);
    expect(find.text('Latest accepted scan'), findsNothing);
    expect(_card('Latest accepted scan'), findsNothing);
    expect(_card('Accepted scan'), findsNothing);
    // The Map keeps its picker, without a card before any inspection.
    expect(_card('Active map'), findsNothing);
    expect(find.byKey(const Key('map-picker')), findsOneWidget);
    expect(find.byKey(const Key('map-answer-card')), findsNothing);
    expect(find.byKey(const Key('answer-strip')), findsNothing);
  });

  testWidgets('latest-accepted-scan: Scan accepted with Map open', (
    tester,
  ) async {
    final ports = ScreenshotScanPorts();
    final h = await pumpMapFixture(tester, scanPorts: ports);
    final shots = h.createTempDirectory('latest-scan-map-');
    expect(find.byKey(const Key('map-picker')), findsOneWidget);

    await _acceptB(tester, h.services, ports, shots);

    // Still on Map, where the compact answer carries the accepted scan.
    expect(find.byKey(const Key('map-picker')), findsOneWidget);
    final strip = find.byKey(const Key('map-answer-card'));
    expect(
      find.descendant(
        of: strip,
        matching: find.text('Accepted scan · just now'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: strip, matching: find.text('Alternative component')),
      findsWidgets,
    );
    expect(_card('Accepted scan'), findsNothing);
    expect(_card('Active map'), findsNothing);
    expect(h.services.scans.latest?.itemId, 'item-b');
    expect(h.services.selection.scan?.itemId, 'item-b');
  });

  testWidgets('a fenced scan with Map open changes nothing', (tester) async {
    final ports = ScreenshotScanPorts();
    final h = await pumpM1(tester, scanPorts: ports);
    final shots = h.createTempDirectory('latest-scan-fenced-');
    await tester.runAsync(() async {
      await h.services.settings.setMapInputs(screenshotDirectory: shots.path);
      await h.services.screenshotIntake.ready;
      final shot = File('${shots.path}/fenced.png');
      await shot.writeAsBytes(const [1, 2, 3, 4], flush: true);
      await shot.setLastModified(h.services.clock().toUtc());
      final rescan = h.services.screenshotIntake.rescan();
      final v = await ports.waitVision;
      final call = await v.imageCalls.at(0);
      // The mode changes while the scan is in flight.
      await h.services.setMode(GameMode.pve);
      call.deliver(
        scanRecognised(InspectionFrameKind.fullClient, [
          scanEvidence(text: 'Alternative component'),
        ]),
      );
      await rescan;
      await screenshotReportPublished(h.services.scanner, 1);
    });
    await tester.pumpAndSettle();

    expect(h.services.scans.latest, isNull);
    expect(h.services.selection.scan, isNull);
    expect(_card('Accepted scan'), findsNothing);
    expect(_backInStrip, findsNothing);
    expect(
      h.services.history.rows.where((r) => r.source == ActivitySource.scan),
      isEmpty,
    );
  });
}

/// Opens whichever history row is first on Scanner, then returns to Map.
Future<void> _openHistoryAnyRow(WidgetTester tester, M1Harness h) async {
  await tester.tap(find.byKey(const Key('nav-scanner')));
  await tester.pumpAndSettle();
  final row = find.descendant(
    of: find.byType(HistoryPanel),
    matching: find.byType(ListTile),
  );
  await tapM1Async(
    tester,
    row.first,
    () =>
        h.services.selection.isHistory && !h.services.selection.loadingHistory,
  );
}
