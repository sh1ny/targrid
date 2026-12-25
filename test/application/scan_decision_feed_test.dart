import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:targrid/application/scan_decision_feed.dart';
import 'package:targrid/application/scan_epoch.dart';
import 'package:targrid/application/scan_result.dart';
import 'package:targrid/application/selection_controller.dart';
import 'package:targrid/application/session_scan_state.dart';
import 'package:targrid/data/vision/inspection_fir.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/inspection_context.dart';
import 'package:targrid/domain/settings.dart';
import 'package:targrid/domain/title_matching.dart';

import '../fixtures/m1/catalog/fixture.dart';
import '../support/m1_harness.dart';
import 'support/fake_accepted_scan_source.dart';
import 'support/history_wait.dart';

void main() {
  const e0 = ScanEpoch(1, 1);
  late M1Harness h;
  late FakeScanEpochReader epoch;
  late SessionScanState scans;
  late ScanDecisionFeed feed;
  late DateTime now;
  late List<String> debugLines;
  late DebugPrintCallback originalDebugPrint;

  setUp(() async {
    now = fixtureNow;
    h = M1Harness(clock: () => now);
    await h.initialize();
    epoch = FakeScanEpochReader(e0);
    scans = SessionScanState();
    feed = ScanDecisionFeed(
      scans: scans,
      selection: h.services.selection,
      catalog: h.services.catalog,
      epoch: epoch.call,
    );
    debugLines = [];
    originalDebugPrint = debugPrint;
    debugPrint = (message, {wrapWidth}) => debugLines.add(message ?? '');
  });

  tearDown(() async {
    debugPrint = originalDebugPrint;
    feed.dispose();
    scans.dispose();
    await h.dispose();
  });

  bool acceptScan(
    int id,
    String itemId, {
    ScanEpoch stamped = e0,
    GameMode? mode = GameMode.pvp,
    DateTime? modifiedAtUtc,
    InspectionFirReading fir = const InspectionFirReading(
      reason: InspectionFirReason.cornerUnreadable,
    ),
    bool withCrop = false,
  }) => feed.consume(
    acceptedScreenshotReport(
      id: id,
      itemId: itemId,
      epoch: stamped,
      mode: mode,
      modifiedAtUtc: modifiedAtUtc,
      fir: fir,
      withCrop: withCrop,
    ),
  );

  Future<void> scanLanded(String itemId) => untilRow(
    h.services.history,
    (row) => row.itemId == itemId && row.source == ActivitySource.scan,
  );

  const found = InspectionFirReading(reason: InspectionFirReason.iconFound);
  const absent = InspectionFirReading(reason: InspectionFirReason.iconAbsent);

  test('winning inspection supplies FIR', () async {
    now = now.add(const Duration(seconds: 1));
    expect(acceptScan(1, 'item-b', fir: absent), isTrue);
    expect(h.services.selection.fir, FirState.no);
    expect(h.services.selection.scan!.detectedFir, same(absent));
    expect(h.services.selection.firSource, FirSource.scan);
    await untilRow(
      h.services.history,
      (row) => row.itemId == 'item-b' && row.observedAt == now,
    );
  });

  test('duplicate accepted report preserves the manual override', () async {
    final report = acceptedScreenshotReport(
      id: 1,
      itemId: 'item-b',
      epoch: e0,
      fir: found,
    );
    expect(feed.consume(report), isTrue);
    await scanLanded('item-b');
    final accepted = scans.latest!;
    final rows = h.services.history.rows.length;
    h.services.selection.setFir(FirState.no);
    now = now.add(const Duration(minutes: 5));
    expect(feed.consume(report), isFalse);
    expect(h.services.selection.fir, FirState.no);
    expect(h.services.selection.firSource, FirSource.manual);
    expect(scans.latest, same(accepted));
    expect(scans.latest!.acceptedAt, accepted.acceptedAt);
    expect(h.services.history.rows, hasLength(rows));
  });

  test('accepted scan replaces a manual selection', () async {
    final selection = h.services.selection;
    await selection.selectManual(h.services.catalog.snapshot!.items['item-a']!);

    expect(acceptScan(1, 'item-b'), isTrue);
    await scanLanded('item-b');

    expect(selection.selectedId, 'item-b');
    expect(selection.scan?.reportId, 1);
    expect(selection.scan?.epoch, e0);
    expect(selection.decision, isNotNull);
    expect(h.services.history.rows.map((row) => row.itemId).toSet(), {
      'item-a',
      'item-b',
    });
  });

  test('rejected scan with a candidate changes nothing', () async {
    final selection = h.services.selection;
    await selection.selectManual(h.services.catalog.snapshot!.items['item-a']!);
    final decision = selection.decision;

    expect(
      feed.consume(
        rejectedScreenshotReport(
          id: 1,
          epoch: e0,
          reason: ScanRejectReason.belowSimilarity,
          candidates: const [TitleCandidate('item-b', 0.45)],
        ),
      ),
      isFalse,
    );

    expect(selection.selectedId, 'item-a');
    expect(selection.scan, isNull);
    expect(selection.decision, same(decision));
    expect(h.services.history.rows.map((row) => row.itemId), ['item-a']);
  });

  test('refresh after an accepted scan records nothing new', () async {
    expect(acceptScan(1, 'item-b'), isTrue);
    await scanLanded('item-b');
    final recorded = h.services.history.rows.single;
    final accepted = h.services.selection.scan!.acceptedAt;

    now = now.add(const Duration(minutes: 5));
    await h.services.catalog.refresh();
    await h.progressReady();

    final rows = h.services.history.rows;
    expect(rows, hasLength(1));
    expect(rows.single.observedAt, recorded.observedAt);
    expect(rows.single.revision, recorded.revision);
    expect(h.services.selection.scan?.acceptedAt, accepted);
    expect(h.services.selection.selectedId, 'item-b');
  });

  test(
    'notification without a new accepted scan keeps the manual item',
    () async {
      final selection = h.services.selection;
      final report = acceptedScreenshotReport(
        id: 1,
        itemId: 'item-b',
        epoch: e0,
      );
      expect(feed.consume(report), isTrue);
      await scanLanded('item-b');
      await selection.selectManual(
        h.services.catalog.snapshot!.items['item-a']!,
      );

      expect(feed.consume(report), isFalse);

      expect(selection.selectedId, 'item-a');
      expect(selection.scan, isNull);
    },
  );

  test('scan of an item missing from the current catalog is fenced', () async {
    final selection = h.services.selection;
    await selection.selectManual(h.services.catalog.snapshot!.items['item-a']!);

    expect(acceptScan(1, 'item-missing'), isFalse);

    expect(selection.selectedId, 'item-a');
    expect(selection.scan, isNull);
    expect(h.services.history.rows.map((row) => row.itemId), ['item-a']);
    expect(debugLines.where((line) => line.contains('catalog')), hasLength(1));

    // The fenced scan is never retried.
    expect(acceptScan(1, 'item-missing'), isFalse);
    expect(selection.selectedId, 'item-a');
    expect(debugLines.where((line) => line.contains('catalog')), hasLength(1));
  });

  test('saved time then arrival guards all outcomes across fences', () async {
    final selection = h.services.selection;
    final t10 = DateTime.utc(2026, 12, 23, 12, 0, 10);
    final t20 = DateTime.utc(2026, 12, 23, 12, 0, 20);
    final t30 = DateTime.utc(2026, 12, 23, 12, 0, 30);

    // 1. A@20 (id 1) accepted -> applies and sets FIR.
    expect(acceptScan(1, 'item-a', modifiedAtUtc: t20, fir: found), isTrue);
    await scanLanded('item-a');
    selection.setFir(FirState.no); // manual FIR override

    // 2. Late older B@10 (id 2, higher ID but older saved time) -> ignored.
    expect(acceptScan(2, 'item-b', modifiedAtUtc: t10, fir: found), isFalse);
    expect(selection.selectedId, 'item-a');
    expect(selection.fir, FirState.no);
    expect(selection.firSource, FirSource.manual);
    expect(scans.latest?.reportId, 1);

    // 3. Equal saved time C@20 (id 3 > id 1) -> higher ID wins.
    expect(acceptScan(3, 'item-b', modifiedAtUtc: t20, fir: absent), isTrue);
    await scanLanded('item-b');
    expect(selection.selectedId, 'item-b');
    expect(selection.scan?.reportId, 3);
    expect(scans.latest?.reportId, 3);

    // 4. Newer refusal at t30 (id 4) -> opens offer; then dismiss it.
    expect(
      feed.consume(
        rejectedScreenshotReport(
          id: 4,
          epoch: e0,
          modifiedAtUtc: t30,
          reason: ScanRejectReason.ambiguous,
          candidates: const [TitleCandidate('item-a', 0.9)],
        ),
      ),
      isFalse,
    );
    expect(selection.correctionOffer?.reportId, 4);
    selection.dismissCorrection();
    expect(selection.correctionOffer, isNull);

    // 5. Late older acceptance (id 5 at t20) after newer refusal at t30 ->
    //    must not change selection, history, FIR, latest, or offer.
    final historyCount = h.services.history.rows.length;
    expect(acceptScan(5, 'item-a', modifiedAtUtc: t20, fir: found), isFalse);
    expect(selection.selectedId, 'item-b');
    expect(h.services.history.rows, hasLength(historyCount));
    expect(scans.latest?.reportId, 3);

    // 6. Late older ambiguous refusal (id 6 at t20) -> cannot reopen offer.
    expect(
      feed.consume(
        rejectedScreenshotReport(
          id: 6,
          epoch: e0,
          modifiedAtUtc: t20,
          reason: ScanRejectReason.ambiguous,
          candidates: const [TitleCandidate('item-a', 0.9)],
        ),
      ),
      isFalse,
    );
    expect(selection.correctionOffer, isNull);

    // 7. Session change clears latest return target, but clearing cannot
    //    revive older files (id 7 at t20 still loses to t30 guard).
    epoch.value = const ScanEpoch(1, 2);
    feed.epochChanged();
    expect(scans.latest, isNull);
    expect(
      acceptScan(
        7,
        'item-a',
        stamped: const ScanEpoch(1, 2),
        modifiedAtUtc: t20,
      ),
      isFalse,
    );
    expect(scans.latest, isNull);

    // 8. Mode transitions away and back -> stale receipt epoch fenced even if
    //    catalog still holds the item.
    final t40 = DateTime.utc(2026, 12, 23, 12, 0, 40);
    epoch.value = const ScanEpoch(3, 2);
    expect(
      acceptScan(
        8,
        'item-a',
        stamped: const ScanEpoch(1, 2),
        modifiedAtUtc: t40,
      ),
      isFalse,
    );
    expect(scans.latest, isNull);
  });

  group('latest scan', () {
    test('accepted scan advances the latest scan without a pump', () {
      expect(scans.latest, isNull);

      expect(acceptScan(1, 'item-b'), isTrue);

      final latest = scans.latest;
      expect(latest, isNotNull);
      expect(latest!.itemId, 'item-b');
      expect(latest, same(h.services.selection.scan));
      expect(latest.acceptedAt, fixtureNow.toUtc());
    });

    test('repeated notification keeps the first acceptance time', () async {
      final report = acceptedScreenshotReport(
        id: 1,
        itemId: 'item-b',
        epoch: e0,
      );
      expect(feed.consume(report), isTrue);
      await scanLanded('item-b');
      final first = scans.latest!.acceptedAt;

      now = now.add(const Duration(minutes: 5));
      expect(feed.consume(report), isFalse);

      expect(scans.latest?.itemId, 'item-b');
      expect(scans.latest?.acceptedAt, first);
    });

    test('same item scanned again takes the second acceptance time', () async {
      expect(acceptScan(1, 'item-b'), isTrue);
      await scanLanded('item-b');
      final first = scans.latest!.acceptedAt;

      now = now.add(const Duration(minutes: 5));
      expect(acceptScan(2, 'item-b'), isTrue);

      expect(scans.latest?.itemId, 'item-b');
      expect(scans.latest?.reportId, 2);
      expect(scans.latest?.acceptedAt, isNot(first));
      expect(scans.latest?.acceptedAt, now.toUtc());
    });

    test('refresh and age tick leave the latest scan unchanged', () async {
      expect(acceptScan(1, 'item-b'), isTrue);
      await scanLanded('item-b');
      final before = scans.latest!;

      now = now.add(const Duration(minutes: 10));
      await h.services.catalog.refresh();

      expect(scans.latest, same(before));
      expect(scans.latest!.acceptedAt, before.acceptedAt);
    });

    test(
      'accepted scan matched against another catalog mode is fenced',
      () async {
        expect(acceptScan(1, 'item-b', mode: GameMode.pve), isFalse);
        await h.services.history.load();

        expect(h.services.selection.item, isNull);
        expect(h.services.selection.scan, isNull);
        expect(h.services.history.rows, isEmpty);
        expect(scans.latest, isNull);
      },
    );

    test('epochChanged clears the latest scan', () async {
      expect(acceptScan(1, 'item-b'), isTrue);
      await scanLanded('item-b');
      expect(scans.latest, isNotNull);

      epoch.value = const ScanEpoch(2, 1);
      feed.epochChanged();

      expect(scans.latest, isNull);
      expect(scans.hasAcceptedScan, isFalse);
    });
  });
}
