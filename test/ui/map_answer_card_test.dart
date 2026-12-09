import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/application/scan_correction.dart';
import 'package:targrid/application/scan_epoch.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/inspection_context.dart';
import 'package:targrid/domain/settings.dart';
import 'package:targrid/domain/title_matching.dart';
import 'package:targrid/maps/marker_presentation.dart';
import 'package:targrid/ui/ember/ember_theme.dart';
import 'package:targrid/ui/map_floor_rail.dart';
import 'package:targrid/ui/map_inspector.dart';
import 'package:targrid/ui/map_workspace.dart';
import 'package:targrid/ui/scanner_screen.dart';

import '../support/map_widget_harness.dart';
import '../support/real_fonts.dart';

Finder _key(String key) => find.byKey(Key(key));
Finder get _answer => _key('map-answer-card');
Finder get _notice => _key('map-review-notice');
Finder get _pane => _key('native-map-viewport');

ScanCorrectionOffer _offer(int reportId, String revision) =>
    ScanCorrectionOffer(
      reportId: reportId,
      epoch: const ScanEpoch(2, 2),
      mode: GameMode.pvp,
      catalogRevision: revision,
      ocrText: 'Alternative',
      candidates: const [TitleCandidate('item-b', .7)],
      query: 'Alternative',
    );

Future<void> _select(
  WidgetTester tester,
  MapWidgetHarness h, [
  String id = 'item-a',
]) async {
  await tester.runAsync(
    () => h.services.selection.selectManual(
      h.services.catalog.snapshot!.items[id]!,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _escape(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.escape);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Map opens Scanner without changing the inspection', (
    tester,
  ) async {
    final h = await pumpMapFixture(tester);
    await _select(tester, h);
    final selection = h.services.selection;
    selection.setFir(FirState.yes);
    final before = h.services.history.rows.toList();
    final decision = selection.decision;
    await tester.pumpAndSettle();
    expect(_answer, findsOneWidget);
    expect(_key('answer-strip'), findsNothing);
    expect(find.text('Found in raid'), findsNothing);
    expect(tester.getRect(_pane).contains(tester.getCenter(_answer)), isTrue);
    await tester.tap(_key('map-answer-open'));
    await tester.pumpAndSettle();
    expect(find.byType(ScannerScreen), findsOneWidget);
    expect(_answer, findsNothing);
    expect(selection.fir, FirState.yes);
    expect(selection.decision, same(decision));
    expect(h.services.history.rows, before);
    final details = _key('answer-strip');
    expect(
      tester.getRect(details).bottom,
      lessThan(tester.getRect(find.text('Why').first).top),
    );
  });

  testWidgets(
    'dismissal survives FIR, refresh, time and a no-op history close',
    (tester) async {
      final h = await pumpMapFixture(tester);
      await _select(tester, h);
      await tester.tap(_key('map-answer-dismiss'));
      await tester.pumpAndSettle();
      expect(_answer, findsNothing);
      h.services.selection.setFir(FirState.yes);
      await tester.runAsync(h.services.reloadAfterImport);
      await tester.runAsync(h.services.catalog.refresh);
      await tester.pumpAndSettle(const Duration(minutes: 1));
      expect(_answer, findsNothing);
      await _select(tester, h);
      expect(_answer, findsOneWidget);
    },
  );

  testWidgets(
    'closing history is a new presentation of the retained manual pick',
    (tester) async {
      final h = await pumpMapFixture(tester);
      await _select(tester, h, 'item-b');
      final history = h.services.history.rows.single;
      await _select(tester, h);
      await tester.tap(_key('map-answer-dismiss'));
      await tester.pumpAndSettle();
      await tester.runAsync(() => h.services.selection.openHistory(history));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: _answer,
          matching: find.text('Alternative component'),
        ),
        findsOneWidget,
      );
      await tester.tap(_key('map-answer-dismiss'));
      await tester.pumpAndSettle();
      await tester.tap(_key('nav-scanner'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close history inspection'));
      await tester.pumpAndSettle();
      await tester.tap(_key('nav-map'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: _answer,
          matching: find.text('Synthetic component'),
        ),
        findsOneWidget,
      );
      expect(h.services.history.rows, hasLength(2));
    },
  );

  testWidgets(
    'pending review is independent and Escape dismisses the newest visible float',
    (tester) async {
      final h = await pumpMapFixture(tester);
      await _select(tester, h);
      final selection = h.services.selection;
      final revision = h.services.catalog.snapshot!.revision;
      await tester.tapAt(tester.getCenter(_pane));
      // Start from the canvas without any marker or pin selected.
      h.services.maps.setSelectedMarker(null);
      await tester.pumpAndSettle();
      selection.offerCorrection(_offer(7, revision));
      await tester.pumpAndSettle();
      expect(_answer, findsOneWidget);
      expect(_notice, findsOneWidget);
      expect(tester.getRect(_notice).top, tester.getRect(_answer).bottom + 8);
      expect(_key('correction-query'), findsNothing);
      await _escape(tester);
      expect(_notice, findsNothing);
      expect(_answer, findsOneWidget);
      selection.setCorrectionQuery('Different text');
      await tester.pumpAndSettle();
      expect(_notice, findsNothing);
      await _escape(tester);
      expect(_answer, findsNothing);
      selection.offerCorrection(_offer(8, revision));
      await tester.pumpAndSettle();
      expect(_notice, findsOneWidget);
      await tester.tap(_key('map-review-open'));
      await tester.pumpAndSettle();
      expect(_key('correction-query'), findsOneWidget);
      expect(selection.correctionOffer?.reportId, 8);
      expect(selection.selectedId, 'item-a');
    },
  );

  for (final (width, height, scale) in [
    (960.0, 720.0, 1.0),
    (1081.0, 720.0, 1.0),
    (1920.0, 1080.0, 1.0),
    (320.0, 720.0, 1.5),
  ]) {
    testWidgets(
      'answer, notice and Map tools fit at $width × $height with scale $scale',
      (tester) async {
        await tester.runAsync(loadRealFonts);
        final h = await pumpMapFixture(
          tester,
          size: Size(width, height),
          scale: scale,
        );
        await _select(tester, h);
        h.services.selection.offerCorrection(
          _offer(7, h.services.catalog.snapshot!.revision),
        );
        await tester.pumpAndSettle();
        final bounds = tester.getRect(_pane);
        for (final key in [
          'map-answer-open',
          'map-answer-dismiss',
          'map-review-open',
          'map-review-dismiss',
          'map-picker',
        ]) {
          final control = _key(key);
          expect(control.hitTestable(), findsOneWidget, reason: key);
          final rect = tester.getRect(control);
          expect(
            bounds.contains(rect.topLeft) && bounds.contains(rect.bottomRight),
            isTrue,
            reason: key,
          );
        }
        if (width == 320) {
          expect(
            tester.getRect(_key('map-picker')).top,
            greaterThan(tester.getRect(_notice).bottom),
          );
          return;
        }
        h.services.maps.revealMarker('ground-exit');
        await settleMapFixture(tester, h);
        final popup = _key('marker-popup');
        expect(
          find.byTooltip('Close marker details').hitTestable(),
          findsOneWidget,
        );
        for (final overlay in [
          _key('map-picker'),
          _key('map-floor-control'),
          _key('map-actions'),
          _key('map-attribution'),
          _answer,
          _notice,
        ]) {
          expect(
            tester.getRect(popup).overlaps(tester.getRect(overlay)),
            isFalse,
          );
        }
        await tester.tap(find.byTooltip('Close marker details'));
        const label = 'Synthetic meeting spot';
        final pin = CustomPin(
          id: 'shell-pin',
          mapId: 'shoreline',
          x: .64,
          y: .69,
          frame: 'legacy-normalized',
          frameRevision: 0,
          label: label,
          updatedAt: DateTime.utc(2026),
        );
        expect(
          await tester.runAsync(() => h.services.settings.savePin(pin)),
          isTrue,
        );
        await settleMapFixture(tester, h);
        final point = h.services.maps.projectPin(pin)!;
        await tester.tapAt(bounds.topLeft + Offset(point.x, point.y));
        await settleMapFixture(tester, h);
        final pinBar = _key('map-pin-bar');
        expect(
          tester.getRect(pinBar).overlaps(tester.getRect(_answer)),
          isFalse,
        );
        for (final key in [
          'map-pin-edit',
          'map-pin-remove',
          'map-pin-close',
          'map-answer-open',
          'map-review-open',
        ]) {
          expect(_key(key).hitTestable(), findsOneWidget, reason: key);
        }
      },
    );
  }

  testWidgets(
    'a marker bubble never overlaps the rail and Escape leaves the rail first',
    (tester) async {
      final h = await pumpMapFixture(tester, size: const Size(1081, 720));
      await _select(tester, h);
      h.services.selection.offerCorrection(
        _offer(7, h.services.catalog.snapshot!.revision),
      );
      h.services.maps.revealMarker('ground-exit');
      await settleMapFixture(tester, h);
      final bubble = _key('marker-popup');
      final rail = tester.state<MapFloorRailState>(find.byType(MapFloorRail));
      expect(bubble.hitTestable(), findsOneWidget);
      for (final overlay in [
        _key('map-floor-control'),
        _key('map-picker'),
        _key('map-actions'),
        _key('map-attribution'),
        _answer,
        _notice,
      ]) {
        expect(
          tester.getRect(bubble).overlaps(tester.getRect(overlay)),
          isFalse,
        );
      }
      rail.focusCurrent();
      await tester.pumpAndSettle();
      await _escape(tester);
      expect(rail.hasFocus, isFalse);
      expect(bubble, findsOneWidget);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(bubble, findsNothing);
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(_notice.hitTestable(), findsOneWidget);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.escape);
      await _escape(tester);
      expect(_notice, findsNothing);
      expect(_answer, findsOneWidget);
    },
  );

  testWidgets(
    'Tab enters the card after floors and Escape prefers the focused card',
    (tester) async {
      await tester.runAsync(loadRealFonts);
      final h = await pumpMapFixture(
        tester,
        size: const Size(320, 720),
        scale: 1.5,
      );
      await _select(tester, h);
      final rail = tester.state<MapFloorRailState>(find.byType(MapFloorRail));
      rail.focusCurrent();
      await tester.pumpAndSettle();
      expect(
        rail.hasFocus,
        isTrue,
        reason: 'reachable before the notice arrives',
      );
      h.services.selection.offerCorrection(
        _offer(7, h.services.catalog.snapshot!.revision),
      );
      await tester.pumpAndSettle();
      expect(rail.hasFocus, isTrue, reason: 'arrival never steals focus');
      String? floatFocus() {
        String? key;
        FocusManager.instance.primaryFocus?.context?.visitAncestorElements((e) {
          final k = e.widget.key;
          if (k == const Key('map-answer-card') ||
              k == const Key('map-review-notice')) {
            key = (k! as ValueKey<String>).value;
            return false;
          }
          return true;
        });
        return key;
      }

      final visits = <String>[];
      for (var i = 0; i < 12; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        if (floatFocus() case final key?) visits.add(key);
        if (visits.length == 4) break;
      }
      expect(visits, [
        'map-answer-card',
        'map-answer-card',
        'map-review-notice',
        'map-review-notice',
      ]);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      for (var i = 0; i < 2; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
      }
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      expect(floatFocus(), 'map-answer-card');
      await _escape(tester);
      expect(_answer, findsNothing);
      expect(_notice, findsOneWidget);
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'Native map workspace',
      );
      expect(h.services.selection.correctionOffer?.reportId, 7);
    },
  );

  testWidgets('no-fit marker uses its read-only summary and stays clearable', (
    tester,
  ) async {
    final h = await pumpMapFixture(tester, size: const Size(320, 720));
    final summary = ValueNotifier<MarkerPresentation?>(null);
    addTearDown(summary.dispose);
    final size = ValueNotifier(const Size(170, 52));
    addTearDown(size.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: blackgridTheme(Brightness.dark),
        home: Scaffold(
          body: Column(
            children: [
              ValueListenableBuilder(
                valueListenable: size,
                builder: (context, size, _) => SizedBox.fromSize(
                  size: size,
                  child: MapWorkspace(
                    services: h.services,
                    onMarkerWithoutBubble: (marker) => summary.value = marker,
                  ),
                ),
              ),
              Expanded(
                child: ValueListenableBuilder(
                  valueListenable: summary,
                  builder: (context, marker, _) => MapInspector(
                    services: h.services,
                    tab: MapInspectorTab.markers,
                    onTab: (_) {},
                    markerWithoutBubble: marker,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await settleMapFixture(tester, h);
    await tester.tapAt(tester.getTopLeft(_pane) + const Offset(84, 2));
    h.services.maps.revealMarker('ground-exit');
    await tester.pumpAndSettle();
    expect(h.services.maps.selectedMarkerProjection?.marker.id, 'ground-exit');
    expect(_key('marker-popup'), findsNothing);
    final readOnly = _key('marker-inspector-summary');
    expect(
      find.descendant(of: readOnly, matching: find.text('Ground exit')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: readOnly,
        matching: find.byWidgetPredicate(
          (w) => w is ButtonStyleButton || w is IconButton,
        ),
      ),
      findsNothing,
    );
    await _escape(tester);
    expect(readOnly, findsNothing);
    size.value = const Size(64, 224);
    await tester.pumpAndSettle();
    h.services.maps.revealMarker('ground-exit');
    await tester.pumpAndSettle();
    expect(
      _key('marker-popup'),
      findsNothing,
      reason: 'height fits but width does not',
    );
    expect(readOnly, findsOneWidget);
    await tester.tapAt(tester.getBottomLeft(_pane) + const Offset(1, -22));
    await tester.pumpAndSettle();
    expect(readOnly, findsNothing);
    expect(h.services.maps.selectedMarkerProjection, isNull);
  });

  testWidgets(
    'fallback bubble suspends displaced controls until Close or Escape',
    (tester) async {
      await tester.runAsync(loadRealFonts);
      final h = await pumpMapFixture(tester, size: const Size(960, 720));
      await _select(tester, h);
      h.services.selection.offerCorrection(
        _offer(7, h.services.catalog.snapshot!.revision),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: blackgridTheme(Brightness.dark),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 920,
                height: 154,
                child: MapWorkspace(
                  services: h.services,
                  onOpenScanner: () => fail('A hidden control took focus'),
                ),
              ),
            ),
          ),
        ),
      );
      await settleMapFixture(tester, h);
      final answerOpen = _key('map-answer-open');
      final noticeOpen = _key('map-review-open');
      final close = find.byTooltip('Close marker details');
      for (final keyboard in [false, true]) {
        expect(answerOpen.hitTestable(), findsOneWidget);
        expect(noticeOpen.hitTestable(), findsOneWidget);
        h.services.maps.revealMarker('ground-exit');
        await settleMapFixture(tester, h);
        expect(close.hitTestable(), findsOneWidget);
        expect(answerOpen.hitTestable(), findsNothing);
        expect(noticeOpen.hitTestable(), findsNothing);
        for (final tool in [
          _key('map-picker'),
          _key('map-floor-control'),
          _key('map-actions'),
        ]) {
          if (tool.evaluate().isNotEmpty) {
            expect(
              tester
                  .getRect(_key('marker-popup'))
                  .overlaps(tester.getRect(tool)),
              isFalse,
            );
          }
        }
        if (keyboard) {
          String? tooltip() => FocusManager.instance.primaryFocus?.context
              ?.findAncestorWidgetOfExactType<Tooltip>()
              ?.message;
          for (var i = 0; i < 32 && tooltip() != 'Close marker details'; i++) {
            await tester.sendKeyEvent(LogicalKeyboardKey.tab);
            await tester.pumpAndSettle();
            expect(
              FocusManager.instance.primaryFocus?.ancestors.map(
                (n) => n.debugLabel,
              ),
              isNot(
                contains(anyOf('Map item answer', 'Map scan review notice')),
              ),
            );
          }
          expect(tooltip(), 'Close marker details');
          await _escape(tester);
        } else {
          await tester.tap(close);
          await tester.pumpAndSettle();
        }
        expect(close, findsNothing);
        expect(answerOpen.hitTestable(), findsOneWidget);
        expect(noticeOpen.hitTestable(), findsOneWidget);
      }
    },
  );

  testWidgets('notice alone resolves to a new inspection', (tester) async {
    final h = await pumpMapFixture(
      tester,
      size: const Size(320, 720),
      scale: 1.5,
    );
    final selection = h.services.selection;
    final offer = _offer(7, h.services.catalog.snapshot!.revision);
    selection.offerCorrection(offer);
    await tester.pumpAndSettle();
    expect(_answer, findsNothing);
    expect(_notice.hitTestable(), findsOneWidget);
    expect(_key('correction-query'), findsNothing);
    await tester.tap(_key('map-review-open'));
    await tester.pumpAndSettle();
    final candidate = _key('correction-candidate-item-b');
    await tester.ensureVisible(candidate);
    await tester.runAsync(() => tester.tap(candidate));
    await tester.pumpAndSettle();
    expect(selection.correction?.reportId, offer.reportId);
    expect(selection.selectedId, 'item-b');
    await tester.tap(_key('nav-map'));
    await tester.pumpAndSettle();
    expect(_notice, findsNothing);
    expect(_answer.hitTestable(), findsOneWidget);
  });

  testWidgets(
    'Map and Scanner answers stay out of utility dialogs and Settings',
    (tester) async {
      final h = await pumpMapFixture(tester);
      await _select(tester, h);
      for (final (area, answer) in [
        ('nav-map', _answer),
        ('nav-scanner', _key('answer-strip')),
      ]) {
        await tester.tap(_key(area));
        await tester.pumpAndSettle();
        for (final utility in ['nav-stats', 'nav-import', 'nav-settings']) {
          expect(answer, findsOneWidget);
          await tester.tap(_key(utility));
          await tester.pumpAndSettle();
          expect(_answer, findsNothing);
          expect(_key('answer-strip'), findsNothing);
          await _escape(tester);
          expect(answer, findsOneWidget);
        }
      }
    },
  );
}
