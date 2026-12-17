import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/application/quest_checklist.dart';
import 'package:targrid/application/scan_correction.dart';
import 'package:targrid/application/scan_epoch.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/map_floors.dart';
import 'package:targrid/domain/map_geometry.dart';
import 'package:targrid/domain/inspection_context.dart';
import 'package:targrid/domain/settings.dart';
import 'package:targrid/domain/title_matching.dart';
import 'package:targrid/maps/marker_presentation.dart';
import 'package:targrid/maps/native_map_scene.dart';
import 'package:targrid/maps/prepared_map.dart';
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
  testWidgets(
    'the first Escape dismisses the answer after a selected pin is hidden',
    (tester) async {
      final h = await pumpMapFixture(tester);
      await _select(tester, h);
      final pin = CustomPin(
        id: 'hidden-selection',
        mapId: 'shoreline',
        x: .64,
        y: .69,
        frame: 'legacy-normalized',
        frameRevision: 0,
        label: 'Meeting spot',
        updatedAt: DateTime.utc(2026),
      );
      final settings = h.services.settings;
      expect(await tester.runAsync(() => settings.savePin(pin)), isTrue);
      await settleMapFixture(tester, h);

      final point = h.services.maps.projectPin(pin)!;
      await tester.tapAt(tester.getTopLeft(_pane) + Offset(point.x, point.y));
      await tester.pumpAndSettle();
      expect(_key('map-pin-bar'), findsOneWidget);
      expect(_answer, findsOneWidget);

      expect(
        await tester.runAsync(() => settings.setMarker('CustomPins', false)),
        isTrue,
      );
      await tester.pumpAndSettle();
      expect(_key('map-pin-bar'), findsNothing);

      await _escape(tester);
      expect(_answer, findsNothing);
    },
  );

  testWidgets(
    'off groups name only the switches that hide markers on this floor',
    (tester) async {
      final h = await pumpMapFixture(
        tester,
        extraMarkers: [
          for (final (id, category, key) in [
            ('task-item', 'questItems', 'QuestItems'),
            ('loot', 'loot', 'lootLoose'),
            ('boss', 'bosses', 'BossSpawns'),
            ('spawn', 'spawns', 'PmcSpawns'),
            ('utility', 'switches', 'Switches'),
          ])
            {
              'id': id,
              'name': id,
              'floorId': 'ground',
              'category': category,
              'filterKey': key,
              'position': {'x': 80, 'z': 80},
              'details': <String, Object?>{},
              'source': <String, Object?>{},
            },
        ],
      );
      final markers = h.services.maps.activeMarkers;
      for (final (id, filter, words) in [
        ('ground-hazard', 'Hazards', 'Danger is off'),
        ('loot', 'lootLoose', 'Loot is off'),
        ('utility', 'Switches', 'Utility is off'),
      ]) {
        h.services.maps.publishMarkers({
          'shoreline': [markers.singleWhere((marker) => marker.id == id)],
        }, changed: true);
        h.services.maps.setCategoryVisibility({filter: false});
        await tester.pumpAndSettle();
        expect(find.text(words), findsOneWidget);
      }

      h.services.maps.publishMarkers({
        'shoreline': markers
            .where((marker) => marker.id == 'task-item' || marker.id == 'loot')
            .toList(),
      }, changed: true);
      h.services.maps.setCategoryVisibility({
        'QuestItems': false,
        'lootLoose': false,
        'PmcExtracts': false,
      });
      await tester.pumpAndSettle();
      expect(find.text('Quests and Loot are off'), findsOneWidget);
      expect(find.text('Show filters'), findsNothing);
      await tester.runAsync(() async {
        await h.services.settings.savePin(
          CustomPin(
            id: 'hidden-pin',
            mapId: 'shoreline',
            x: .6,
            y: .6,
            frame: 'legacy-normalized',
            frameRevision: 0,
            label: 'Hidden pin',
            updatedAt: DateTime.utc(2026),
          ),
        );
        await h.services.settings.setMarker('CustomPins', false);
      });
      h.services.maps.publishMarkers(null, changed: true);
      await tester.runAsync(
        () => h.services.settings.save(
          (current) => current.copyWith(
            markerFilters: {
              ...current.markerFilters,
              'PmcExtracts': false,
              'QuestItems': false,
              'Hazards': false,
              'BossSpawns': false,
              'PmcSpawns': false,
              'lootLoose': false,
              'Switches': false,
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Extracts, Quests, Danger, Bosses, Spawns, Loot, Utility and Saved pins are off',
        ),
        findsOneWidget,
      );
    },
  );

  for (final singleFloor in [false, true]) {
    testWidgets(
      singleFloor
          ? 'an empty single-floor map suggests another map'
          : 'an empty floor suggests another floor when available',
      (tester) async {
        final h = await pumpMapFixture(tester, singleFloor: singleFloor);
        final maps = h.services.maps;
        maps.publishMarkers({
          'shoreline': [
            if (!singleFloor)
              maps.activeMarkers.singleWhere(
                (marker) => marker.id == 'upper-exit',
              ),
          ],
        }, changed: true);
        await tester.pumpAndSettle();
        expect(find.text('No markers on this floor'), findsOneWidget);
        expect(
          find.text(
            singleFloor
                ? 'Choose another map to see its markers.'
                : 'Choose another floor to see its markers.',
          ),
          findsOneWidget,
        );
      },
    );
  }

  testWidgets('a partially off group names only the affected category', (
    tester,
  ) async {
    final h = await pumpMapFixture(
      tester,
      extraMarkers: [
        {
          'id': 'shared-upper',
          'name': 'Shared upper exit',
          'floorId': 'upper',
          'category': 'extracts',
          'filterKey': 'SharedExtracts',
          'position': {'x': 80, 'z': 80},
          'details': <String, Object?>{},
          'source': <String, Object?>{},
        },
      ],
    );
    h.services.maps.setCategoryVisibility({
      'PmcExtracts': false,
      'Hazards': false,
    });
    await tester.pumpAndSettle();
    expect(find.text('PMC extracts and Danger are off'), findsOneWidget);
    expect(find.text('Extracts and Danger are off'), findsNothing);
  });

  testWidgets('bubble suppresses the no-match note until dismissal', (
    tester,
  ) async {
    final h = await pumpMapFixture(tester);
    final maps = h.services.maps;
    maps.setSearch('nonmatching fixture term');
    await tester.pumpAndSettle();
    final note = find.text('No markers match your search');
    expect(note, findsOneWidget);
    final marker = maps.visibleMarkers().firstWhere(
      (projection) => projection.marker.id == 'ground-exit',
    );
    expect(marker.dimmed, isTrue);
    final point = marker.viewportPoint;
    await tester.tapAt(tester.getTopLeft(_pane) + Offset(point.x, point.y));
    await tester.pumpAndSettle();
    final close = find.byTooltip('Close marker details');
    expect(close.hitTestable(), findsOneWidget);
    expect(note, findsNothing);
    expect(maps.search, 'nonmatching fixture term');
    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(note, findsOneWidget);
  });

  testWidgets(
    'panning and a matching visible pin do not produce a false note',
    (tester) async {
      final h = await pumpMapFixture(tester);
      final maps = h.services.maps;
      maps.setSearch('Ground exit');
      maps.panBy(4000, 0);
      await settleMapFixture(tester, h);
      expect(maps.visibleMarkers(), isEmpty);
      final note = find.text('No markers match your search');
      expect(note, findsNothing);
      maps.setSearch('meeting spot');
      await tester.pumpAndSettle();
      expect(note, findsOneWidget);
      await tester.runAsync(
        () => h.services.settings.savePin(
          CustomPin(
            id: 'matching-pin',
            mapId: 'shoreline',
            x: .6,
            y: .6,
            frame: 'legacy-normalized',
            frameRevision: 0,
            label: 'Synthetic meeting spot',
            updatedAt: DateTime.utc(2026),
          ),
        ),
      );
      await settleMapFixture(tester, h);
      expect(note, findsNothing);
    },
  );

  for (final width in [960.0, 1081.0, 1920.0]) {
    testWidgets(
      'Show filters opens, focuses and returns from Markers at $width',
      (tester) async {
        await tester.runAsync(loadRealFonts);
        final h = await pumpMapFixture(tester, size: Size(width, 720));
        final maps = h.services.maps;
        final floors = maps.floorSelection;
        maps.setSearch('nonmatching fixture term');
        await tester.pumpAndSettle();
        final action = find.widgetWithText(OutlinedButton, 'Show filters');
        expect(action.hitTestable(), findsOneWidget);
        if (width == 1081) {
          final button = tester.widget<OutlinedButton>(action);
          for (var i = 0; i < 80 && !button.focusNode!.hasFocus; i++) {
            await tester.sendKeyEvent(LogicalKeyboardKey.tab);
            await tester.pumpAndSettle();
          }
          expect(button.focusNode!.hasFocus, isTrue);
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        } else {
          await tester.tap(action);
        }
        await tester.pumpAndSettle();
        final field = find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.labelText == 'Find markers',
        );
        expect(field, findsOneWidget);
        expect(tester.widget<TextField>(field).focusNode?.hasFocus, isTrue);
        expect(maps.search, 'nonmatching fixture term');
        expect(maps.floorSelection, same(floors));
        if (width <= 1080) {
          await _escape(tester);
          expect(action.hitTestable(), findsOneWidget);
          final primary = FocusManager.instance.primaryFocus?.context;
          expect(
            primary?.findAncestorWidgetOfExactType<OutlinedButton>(),
            isNotNull,
          );
        }
      },
    );
  }

  testWidgets(
    'quest name, trader and progress filters open the Markers controls',
    (tester) async {
      final h = await pumpMapFixture(
        tester,
        extraMarkers: [
          {
            'id': 'quest-target',
            'name': 'Target',
            'floorId': 'ground',
            'category': 'questObjectives',
            'filterKey': 'QuestObjectives',
            'position': {'x': 80, 'z': 80},
            'details': {
              'id': 'fixture-objective',
              'quest': {
                'id': 'fixture-task',
                'name': 'Fixture quest',
                'trader': {'name': 'Prapor'},
              },
            },
            'source': <String, Object?>{},
          },
        ],
      );
      final maps = h.services.maps;
      maps.setCategoryVisibility({'PmcExtracts': false, 'Hazards': false});
      final note = find.text('Filters hide every marker');
      maps.setQuestFilters(name: 'wrong');
      await tester.pumpAndSettle();
      expect(note, findsOneWidget);
      maps.setQuestFilters(name: '', trader: 'Therapist');
      await tester.pumpAndSettle();
      expect(note, findsOneWidget);
      maps.setQuestFilters(trader: '');
      await tester.pumpAndSettle();
      expect(note, findsNothing);
      maps.setQuestProgressFilter(
        QuestMarkerFilter(startedTaskIds: const {}, doneObjectiveIds: const {}),
      );
      await tester.pumpAndSettle();
      expect(note, findsOneWidget);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Show filters'));
      await tester.pumpAndSettle();
      expect(_key('marker-quest-name'), findsOneWidget);
      expect(find.text('Quest trader'), findsOneWidget);
      expect(find.text('Show all quests'), findsOneWidget);
    },
  );

  testWidgets(
    'picture failure banner keeps a usable scene and reachable controls',
    (tester) async {
      late _ControlledScenes resources;
      final h = await pumpMapFixture(
        tester,
        resourcesFor: (loader) => resources = _ControlledScenes(loader),
      );
      final maps = h.services.maps;
      final scene = maps.scene;
      maps.setSearch('nonmatching fixture term');
      final release = Completer<void>();
      resources.beforeLoad = release.future;
      maps.panBy(4000, 0);
      try {
        await tester.pump();
        expect(maps.loading, isTrue);
        expect(maps.scene, same(scene));
        expect(find.text('No markers match your search'), findsOneWidget);
      } finally {
        release.complete();
      }
      await tester.pumpAndSettle();
      expect(maps.scene, same(scene));
      expect(find.text('Map picture could not be loaded'), findsOneWidget);
      expect(
        find.textContaining('The previous picture is still in use.'),
        findsOneWidget,
      );
      expect(find.textContaining('private/fixture'), findsNothing);
      expect(find.text('No markers match your search'), findsNothing);
      expect(_key('map-floor-control').hitTestable(), findsOneWidget);
    },
  );

  for (final (width, height) in [
    (960.0, 720.0),
    (1081.0, 720.0),
    (1920.0, 1080.0),
  ]) {
    for (final theme in [ThemeChoice.dark, ThemeChoice.light]) {
      testWidgets(
        'Map state stack remains operable at $width × $height in $theme',
        (tester) async {
          await tester.runAsync(loadRealFonts);
          final h = await pumpMapFixture(tester, size: Size(width, height));
          await tester.runAsync(
            () => h.services.settings.setThemeChoice(theme),
          );
          h.services.maps.setSearch('nonmatching fixture term');
          final state = _key('map-state-note');
          final action = find.widgetWithText(OutlinedButton, 'Show filters');
          void expectGeometry([Finder? last]) {
            expect(action.hitTestable(), findsOneWidget);
            final rect = tester.getRect(state);
            final pane = tester.getRect(_pane);
            expect(
              pane.contains(rect.topLeft) && pane.contains(rect.bottomRight),
              isTrue,
            );
            if (last != null) {
              expect(rect.top - tester.getRect(last).bottom, 8);
              expect(rect.width, tester.getRect(last).width);
            }
            for (final key in [
              'map-picker',
              'map-floor-control',
              'map-actions',
              'map-attribution',
            ]) {
              expect(
                rect.overlaps(tester.getRect(_key(key))),
                isFalse,
                reason: key,
              );
            }
          }

          await tester.pumpAndSettle();
          expectGeometry();
          await _select(tester, h);
          expectGeometry(_answer);
          h.services.selection.offerCorrection(
            _offer(7, h.services.catalog.snapshot!.revision),
          );
          await tester.pumpAndSettle();
          expectGeometry(_notice);
          await tester.tap(_key('map-answer-dismiss'));
          await tester.pumpAndSettle();
          expectGeometry(_notice);
        },
      );
    }
  }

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
          h.services.maps.setSearch('nonmatching fixture term');
          await tester.pumpAndSettle();
          expect(
            find.widgetWithText(OutlinedButton, 'Show filters').hitTestable(),
            findsOneWidget,
          );
          expect(
            tester.getRect(_key('map-state-note')).top -
                tester.getRect(_notice).bottom,
            8,
          );
          expect(
            tester.getRect(_key('map-picker')).top,
            greaterThan(tester.getRect(_key('map-state-note')).bottom),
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
        h.services.maps.setSearch('nonmatching fixture term');
        await tester.pumpAndSettle();
        expect(_key('map-state-note').hitTestable(), findsOneWidget);
        final pinBar = _key('map-pin-bar');
        expect(
          tester.getRect(pinBar).overlaps(tester.getRect(_answer)),
          isFalse,
        );
        for (final key in [
          'map-pin-edit',
          'map-pin-remove',
          'map-pin-close',
          'map-state-note',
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
                    onShowFilters: (_) {},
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
    h.services.maps.setSearch('nonmatching fixture term');
    await tester.tapAt(tester.getTopLeft(_pane) + const Offset(84, 2));
    h.services.maps.revealMarker('ground-exit');
    await tester.pumpAndSettle();
    expect(h.services.maps.selectedMarkerProjection?.marker.id, 'ground-exit');
    expect(_key('marker-popup'), findsNothing);
    final note = find.text('No markers match your search');
    expect(note, findsOneWidget);
    final readOnly = _key('marker-inspector-summary');
    expect(
      find.descendant(of: readOnly, matching: find.text('Ground exit')),
      findsOneWidget,
    );
    expect(
      tester.getBottomLeft(readOnly).dy,
      lessThanOrEqualTo(
        tester
            .getTopLeft(
              find.text('One click per group. Detail filters are below.'),
            )
            .dy,
      ),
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
    h.services.maps.panBy(4000, 0);
    await settleMapFixture(tester, h);
    expect(readOnly, findsNothing);
    expect(note, findsOneWidget);
    expect(h.services.maps.selectedMarkerProjection?.marker.id, 'ground-exit');
    h.services.maps.revealMarker('ground-exit');
    await tester.pumpAndSettle();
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
                width: 640,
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

class _ControlledScenes extends NativeMapResourceOwner {
  _ControlledScenes(super.loader);

  Future<void>? beforeLoad;

  @override
  Future<NativeMapScene?> loadScene(
    PreparedMap map,
    MapFloorSelection selection,
    MapViewTransform transform,
    Size viewportSize, {
    required bool Function() isCurrent,
  }) async {
    if (beforeLoad case final gate?) {
      await gate;
      throw StateError('Could not decode private/fixture.');
    }
    return super.loadScene(
      map,
      selection,
      transform,
      viewportSize,
      isCurrent: isCurrent,
    );
  }
}
