import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:targrid/application/map_session_controller.dart';
import 'package:targrid/application/settings_controller.dart';
import 'package:targrid/domain/local_progress.dart' show ProgressTaskStatus;
import 'package:targrid/domain/map_coordinates.dart';
import 'package:targrid/data/raid_panel_ocr.dart';
import 'package:targrid/domain/raid_panel_text_parser.dart';
import 'package:targrid/domain/settings.dart';
import 'package:targrid/maps/prepared_map.dart';
import 'package:targrid/ui/map_inspector.dart';
import 'package:targrid/ui/ember/ember_tokens.dart';
import 'package:targrid/ui/marker_popup.dart';
import 'package:targrid/ui/pin_editor.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../fixtures/m1/catalog/fixture.dart';
import '../support/fake_item_icon_cache.dart';
import '../support/map_widget_harness.dart';
import '../support/pump_async.dart';
import '../support/real_fonts.dart';
import '../support/rendered_text_style.dart';

/// A 1 x 1 PNG; the fake OCR never decodes it.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
  '60e6kgAAAABJRU5ErkJggg==',
);

/// An OCR that answers each read with the next scripted panel.
final class _ScriptedOcr extends RaidPanelOcr {
  _ScriptedOcr(this.panels);
  final List<RaidPanelEvidence> panels;

  @override
  Future<RaidPanelEvidence> recognize(Uint8List imageBytes) =>
      Future.value(panels.removeAt(0));
}

RaidPanelEvidence _matched(List<String> names) =>
    RaidPanelEvidence(state: RaidPanelState.recognized, extractNames: names);

/// Two extracts on the ground floor: one at the scene centre and one in its
/// corner, so that zooming in leaves the corner one outside the viewport.
final _extraMarkers = [
  {
    'id': 'alpha-exit',
    'name': 'Alpha gate',
    'floorId': 'ground',
    'category': 'extracts',
    'filterKey': 'PmcExtracts',
    'position': {'x': 240, 'z': 20},
    'details': {'description': 'Alpha gate offline fixture details'},
    'source': {'fixture': true},
  },
];

const _bothNames = ['Ground exit', 'Alpha gate'];

Finder get _inspector => find.byKey(const Key('map-inspector'));
Finder get _empty => find.byKey(const Key('raid-empty'));
Finder get _age => find.byKey(const Key('raid-age'));
Finder _raidRow(String id) => find.byKey(ValueKey('raid-row-$id'));
Finder get _anyRaidRow => find.byWidgetPredicate(
  (widget) => switch (widget.key) {
    ValueKey<String>(:final value) => value.startsWith('raid-row-'),
    _ => false,
  },
);
Finder _pinRow(String label) => find.byKey(ValueKey('pin-row-pin-$label'));
Finder _pinRemove(String label) =>
    find.byKey(ValueKey('pin-remove-pin-$label'));
Finder get _addPin => find.byKey(const Key('pins-add'));

CustomPin _pin(String label) => CustomPin(
  id: 'pin-$label',
  mapId: 'shoreline',
  x: .8,
  y: .8,
  frame: 'legacy-normalized',
  frameRevision: 0,
  label: label,
  updatedAt: DateTime.utc(2026),
);

/// Writes a screenshot modified at [modified] into a new folder and points the
/// Map's screenshot input at it, with log following off.
Future<Directory> _useFolder(WidgetTester tester, MapWidgetHarness h) async {
  final directory = h.createTempDirectory('blackgrid-map-inspector-');
  await tester.runAsync(
    () => h.services.settings.setMapInputs(
      screenshotDirectory: directory.path,
      followGameLogs: false,
    ),
  );
  return directory;
}

/// Saves a screenshot in [directory] and reads it as the newest one.
Future<void> _read(
  WidgetTester tester,
  MapWidgetHarness h,
  Directory directory,
  String name,
  DateTime modified,
) async {
  final file = File('${directory.path}${Platform.pathSeparator}$name.png');
  final outcome = await tester.runAsync(() async {
    await file.writeAsBytes(_png);
    await file.setLastModified(modified);
    return h.services.mapSession.readLatest();
  });
  expect(outcome, isA<ReadLatestApplied>());
  await tester.pump();
}

/// Pumps the whole app on the fixture map with the inspector open.
Future<MapWidgetHarness> _pumpApp(
  WidgetTester tester, {
  List<RaidPanelEvidence> panels = const [],
}) => pumpMapFixture(
  tester,
  panelOcr: _ScriptedOcr([...panels]),
  extraMarkers: _extraMarkers,
);

/// Pumps only the inspector, with [clock] as its time source.
Future<MapWidgetHarness> _pumpInspector(
  WidgetTester tester, {
  required DateTime Function() clock,
  MapInspectorTab tab = MapInspectorTab.raid,
  List<RaidPanelEvidence> panels = const [],
}) async {
  tester.view.physicalSize = const Size(420, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final h = (await tester.runAsync(
    () => MapWidgetHarness.create(
      panelOcr: _ScriptedOcr([...panels]),
      extraMarkers: _extraMarkers,
    ),
  ))!;
  addPumpedTearDown(tester, h.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: MapInspector(
          services: h.services,
          clock: clock,
          tab: tab,
          onTab: (_) {},
        ),
      ),
    ),
  );
  return h;
}

/// Matches [names] from a screenshot modified at [modified].
Future<void> _match(
  WidgetTester tester,
  MapWidgetHarness h,
  DateTime modified, [
  String name = 'first',
]) async {
  final directory = await _useFolder(tester, h);
  await _read(tester, h, directory, name, modified);
}

ViewportPoint _centre(MapWidgetHarness h) {
  final size = h.services.maps.viewportSize;
  return ViewportPoint(size.width / 2, size.height / 2);
}

/// Completes once [settings] is not saving; a tap that starts a save has
/// already set `busy` when it returns.
Future<void> _idle(SettingsController settings) {
  if (!settings.busy) return Future.value();
  final done = Completer<void>();
  void check() {
    if (settings.busy) return;
    settings.removeListener(check);
    done.complete();
  }

  settings.addListener(check);
  return done.future;
}

bool _inView(MapWidgetHarness h, String id) {
  final point = h.services.maps
      .visibleMarkers(margin: 0)
      .where((marker) => marker.marker.id == id);
  return point.isNotEmpty;
}

Finder _tab(String name) => find.byKey(ValueKey('map-tab-$name'));
Finder _objective(String id) =>
    find.byKey(ValueKey('quest-objective-task-a-$id'));

Map<String, Object?> _questMarker(
  String id,
  String objective, {
  bool item = false,
}) => {
  'id': id,
  'name': id,
  'floorId': 'upper',
  'category': item ? 'questItems' : 'questObjectives',
  'filterKey': item ? 'QuestItems' : 'QuestObjectives',
  'position': {'x': 128, 'z': 128},
  'details': {
    'id': objective,
    'quest': {'id': 'task-a'},
  },
  'source': <String, Object?>{},
};

Future<void> _startTask(WidgetTester tester, MapWidgetHarness h) async {
  await tester.runAsync(
    () => h.services.manualProgress.setTaskState(
      'task-a',
      ProgressTaskStatus.started,
    ),
  );
  await drainLocalProgress(tester, h);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'the animated inspector admits every visible trader portrait without scrolling',
    (tester) async {
      final cache = FakeItemIconCache();
      final wire = wireFixture();
      for (final id in ['trader-a', 'trader-b']) {
        wire['traders']['data'][id]['imageLink'] =
            'https://assets.tarkov.dev/$id.png';
      }
      await pumpMapFixture(
        tester,
        size: const Size(960, 720),
        pictures: cache,
        artwork: false,
        extraMarkers: [
          for (final name in ['Synthetic Alpha', 'Synthetic Beta'])
            _questMarker(name, 'find-a', item: true)
              ..['details'] = {
                'quest': {'name': name, 'trader': name},
              },
        ],
        client: MockClient((req) async {
          final value = wire[req.url.pathSegments.last];
          return http.Response(
            jsonEncode(value ?? {}),
            value == null ? 404 : 200,
          );
        }),
      );
      await openMapInspectorTab(tester, MapInspectorTab.markers);
      expect(
        cache.traderAcquires.map((acquire) => acquire.$1),
        unorderedEquals(['trader-a', 'trader-b']),
      );
      final toggle = find.byKey(const Key('inspector-toggle'));
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(cache.leases.every((lease) => lease.released), isTrue);
      cache.traderAcquires.clear();

      await tester.tap(toggle);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      expect(cache.traderAcquires, isEmpty);
      await tester.pump(EmberMotion.panel);
      await tester.pumpAndSettle();
      expect(
        cache.traderAcquires.map((acquire) => acquire.$1),
        unorderedEquals(['trader-a', 'trader-b']),
      );
    },
  );

  final modified = DateTime.utc(2026, 5, 1, 11, 50);
  final now = DateTime.utc(2026, 5, 1, 12);

  testWidgets("Raid shows this map's objectives without an extract reading", (
    tester,
  ) async {
    final h = await pumpMapFixture(
      tester,
      extraMarkers: [_questMarker('find-marker', 'find-a')],
    );
    await _startTask(tester, h);

    expect(_empty, findsOneWidget);
    expect(_objective('find-a'), findsOneWidget);
    expect(_objective('give-a'), findsNothing);
    final objective = _objective('find-a');
    expect(tester.getSize(objective).height, inInclusiveRange(30, 36));
    final tick = find.byKey(const ValueKey('quest-tick-task-a-find-a'));
    final count = find.descendant(of: objective, matching: find.text('0/3'));
    expect(tester.getSize(tick), const Size.square(28));
    expect(tester.getCenter(count).dy, closeTo(tester.getCenter(tick).dy, 4));
    expect(
      tester.getTopLeft(_empty).dy,
      lessThan(tester.getTopLeft(_objective('find-a')).dy),
    );
  });

  testWidgets('changing the selected map replaces its Raid objectives', (
    tester,
  ) async {
    final h = await pumpMapFixture(tester);
    await _startTask(tester, h);
    final maps = h.services.maps;
    maps.publishMarkers({
      'shoreline': [
        PreparedMarker.fromJson(_questMarker('find-marker', 'find-a')),
      ],
      'thelab': [
        PreparedMarker.fromJson(
          _questMarker('give-marker', 'give-a', item: true),
        ),
      ],
    }, changed: true);
    await settleMapFixture(tester, h);
    expect(_objective('find-a'), findsOneWidget);
    expect(_objective('give-a'), findsNothing);

    await tester.runAsync(() => h.services.settings.setMap('thelab'));
    await settleMapFixture(tester, h);
    expect(_objective('find-a'), findsNothing);
    expect(_objective('give-a'), findsOneWidget);
  });

  testWidgets('Raid keeps one objective row after its markers are hidden', (
    tester,
  ) async {
    final h = await pumpMapFixture(
      tester,
      extraMarkers: [
        _questMarker('find-zone', 'find-a'),
        _questMarker('find-item', 'find-a', item: true),
        _questMarker('not-a-match', 'give-a')..['details'] = {'id': 'give-a'},
      ],
    );
    await _startTask(tester, h);
    final maps = h.services.maps;
    expect(maps.floorSelection!.visibleLayerIds, isNot(contains('upper')));
    maps.toggleFloor('upper');
    maps.setCategoryVisibility({'QuestItems': false, 'QuestObjectives': false});
    maps.setQuestFilters(name: 'wrong quest');
    maps.setSearch('nonmatching term');
    await settleMapFixture(tester, h);
    maps.toggleFloor('upper');
    await settleMapFixture(tester, h);
    expect(_objective('find-a'), findsOneWidget);
    expect(_objective('give-a'), findsNothing);
  });

  testWidgets('Raid follows inventory loading and bind without reopening', (
    tester,
  ) async {
    Future<void>? hold;
    final release = Completer<void>();
    addTearDown(() {
      if (!release.isCompleted) release.complete();
    });
    final h = await pumpMapFixture(
      tester,
      beforeInventoryLoad: () => hold ?? Future.value(),
      extraMarkers: [_questMarker('find-marker', 'find-a')],
    );
    await _startTask(tester, h);
    hold = release.future;
    final rebind = h.services.maps.initialize(selectedMapId: 'shoreline');
    await tester.pump();
    await tester.pump();
    final loading = find.text('Loading map data…');
    final showsLoading = loading.evaluate().isNotEmpty;
    final showedRows = _objective('find-a').evaluate().isNotEmpty;
    release.complete();
    await pumpUntilComplete(tester, () => rebind);
    await settleMapFixture(tester, h);
    expect(showsLoading, isTrue);
    expect(showedRows, isFalse);
    expect(loading, findsNothing);
    expect(_objective('find-a'), findsOneWidget);
  });

  testWidgets('Raid explains a failed inventory load instead of no match', (
    tester,
  ) async {
    final h = await pumpMapFixture(tester, packFails: true);
    await _startTask(tester, h);
    expect(
      find.descendant(
        of: _inspector,
        matching: find.textContaining('Restart Targrid'),
      ),
      findsOneWidget,
    );
    expect(_objective('find-a'), findsNothing);
    expect(find.text('No quest objectives on this map'), findsNothing);
  });

  testWidgets('Raid asks for a supported map when no inventory can bind', (
    tester,
  ) async {
    final h = await pumpMapFixture(tester);
    await _startTask(tester, h);
    await tester.runAsync(() => h.services.settings.setMap('unknown'));
    await settleMapFixture(tester, h);
    expect(
      find.descendant(
        of: _inspector,
        matching: find.textContaining('Choose a supported map'),
      ),
      findsOneWidget,
    );
    expect(_objective('find-a'), findsNothing);
    expect(find.text('No quest objectives on this map'), findsNothing);
  });

  testWidgets('Raid lists objectives when artwork is missing', (tester) async {
    final h = await pumpMapFixture(
      tester,
      artwork: false,
      extraMarkers: [_questMarker('find-marker', 'find-a')],
    );
    await _startTask(tester, h);
    expect(h.services.maps.scene, isNull);
    expect(_objective('find-a'), findsOneWidget);
  });

  testWidgets('Plan remains selectable without inheriting Raid content', (
    tester,
  ) async {
    final h = await pumpMapFixture(
      tester,
      extraMarkers: [_questMarker('find-marker', 'find-a')],
      database: FixturePinsDatabase([_pin('Rally point')]),
    );
    await _startTask(tester, h);
    h.services.maps.setRaidHighlights({'ground-exit'});
    await tester.pump();
    expect(_raidRow('ground-exit'), findsOneWidget);
    expect(_objective('find-a'), findsOneWidget);

    expect(_tab('plan').hitTestable(), findsOneWidget);
    await tester.tap(_tab('plan'));
    await tester.pumpAndSettle();
    expect(_raidRow('ground-exit'), findsNothing);
    expect(_objective('find-a'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey(MapInspectorTab.plan)),
        matching: find.byType(Text),
      ),
      findsNothing,
    );
  });

  testWidgets('Pins counts saved pins on the selected map, grouped in Geist', (
    tester,
  ) async {
    await tester.runAsync(loadRealFonts);
    final h = await pumpMapFixture(
      tester,
      database: FixturePinsDatabase(
        List.generate(1234, (index) => _pin('$index')),
      ),
    );
    final count = find.descendant(of: _inspector, matching: find.text('1,234'));
    await tester.runAsync(
      () => h.services.settings.setMarker('CustomPins', false),
    );
    h.services.maps.setSearch('no matches');
    await tester.pump();
    expect(h.services.maps.categoryVisibility['CustomPins'], isFalse);
    expect(count.hitTestable(), findsOneWidget);
    expectTabularGeist(renderedTextStyle(tester, count));
    await tester.runAsync(() => h.services.settings.setMap('thelab'));
    await settleMapFixture(tester, h);
    expect(count, findsNothing);
    expect(_tab('pins').hitTestable(), findsOneWidget);
  });

  testWidgets(
    'revealing a Raid extract closes the sheet and focuses the canvas',
    (tester) async {
      final h = await pumpMapFixture(tester, size: const Size(960, 720));
      h.services.maps.setRaidHighlights({'ground-exit'});
      await openMapInspectorTab(tester, MapInspectorTab.raid);
      await tester.tap(_raidRow('ground-exit'));
      await tester.pumpAndSettle();

      expect(_inspector, findsNothing);
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'Native map workspace',
      );
      expect(
        h.services.maps.selectedMarkerProjection?.marker.id,
        'ground-exit',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(h.services.maps.selectedMarkerProjection, isNull);
    },
  );

  testWidgets('a rejected reveal keeps the overlay and focus', (tester) async {
    final h = await pumpMapFixture(tester, size: const Size(960, 720));
    final maps = h.services.maps;
    maps.setRaidHighlights({'ground-exit'});
    await openMapInspectorTab(tester, MapInspectorTab.raid);
    final staleAction = tester.widget<InkWell>(_raidRow('ground-exit')).onTap!;
    final before = maps.transform;
    final focus = FocusManager.instance.primaryFocus;

    maps.setRaidHighlights({});
    staleAction();
    await tester.pumpAndSettle();

    expect(_inspector, findsOneWidget);
    expect(maps.selectedMarkerProjection, isNull);
    expect(maps.transform, same(before));
    expect(FocusManager.instance.primaryFocus, same(focus));
  });

  testWidgets('map-controls: Matched extracts', (tester) async {
    final h = await _pumpApp(tester, panels: [_matched(_bothNames)]);
    await _match(tester, h, modified);

    expect(_raidRow('ground-exit'), findsOneWidget);
    expect(_raidRow('alpha-exit'), findsOneWidget);
    expect(_empty, findsNothing);
    for (final id in ['ground-exit', 'alpha-exit']) {
      expect(
        find.descendant(
          of: _raidRow(id),
          matching: find.byWidgetPredicate(
            (widget) => widget is CustomPaint && widget.painter != null,
          ),
        ),
        findsOneWidget,
        reason: 'badge of $id',
      );
    }
    expect(
      find.descendant(
        of: _raidRow('alpha-exit'),
        matching: find.text('Alpha gate'),
      ),
      findsOneWidget,
    );

    await tester.tap(_raidRow('alpha-exit'));
    await tester.pump();
    expect(h.services.maps.selectedMarkerProjection?.marker.id, 'alpha-exit');
  });

  testWidgets('map-controls: No reading', (tester) async {
    final h = await _pumpApp(tester);

    expect(_inspector, findsOneWidget);
    expect(_empty, findsOneWidget);
    expect(_anyRaidRow, findsNothing);
    expect(_age, findsNothing);
    expect(h.services.mapSession.raidMatchedAt, isNull);
  });

  testWidgets('map-controls: No reading after an empty raid panel', (
    tester,
  ) async {
    final h = await _pumpApp(
      tester,
      panels: [RaidPanelEvidence(state: RaidPanelState.empty)],
    );
    await _match(tester, h, modified);

    expect(h.services.mapSession.raidMatchedAt, isNotNull);
    expect(_empty, findsOneWidget);
    expect(_anyRaidRow, findsNothing);
    expect(_age, findsNothing);
  });

  testWidgets('map-controls: Matched extract is hidden', (tester) async {
    final h = await _pumpApp(tester, panels: [_matched(_bothNames)]);
    await _match(tester, h, modified);
    expect(_raidRow('alpha-exit'), findsOneWidget);

    await tester.runAsync(
      () => h.services.settings.setMarker('PmcExtracts', false),
    );
    await settleMapFixture(tester, h);

    expect(_anyRaidRow, findsNothing);
    expect(_empty, findsOneWidget);
    // A stale request for the hidden marker selects nothing.
    h.services.maps.revealMarker('alpha-exit');
    expect(h.services.maps.selectedMarkerProjection, isNull);
  });

  testWidgets('map-controls: Matched extract outside the view', (tester) async {
    final h = await _pumpApp(tester, panels: [_matched(_bothNames)]);
    await _match(tester, h, modified);
    h.services.maps.zoomAt(_centre(h), 8);
    await settleMapFixture(tester, h);

    expect(_inView(h, 'alpha-exit'), isFalse);
    expect(_raidRow('alpha-exit'), findsOneWidget);
    expect(_raidRow('ground-exit'), findsOneWidget);
  });

  testWidgets('map-controls: Choosing an off-view row', (tester) async {
    final h = await _pumpApp(tester, panels: [_matched(_bothNames)]);
    await _match(tester, h, modified);
    h.services.maps.zoomAt(_centre(h), 8);
    await settleMapFixture(tester, h);
    final scale = h.services.maps.transform.scale;
    expect(_inView(h, 'alpha-exit'), isFalse);

    await tester.tap(_raidRow('alpha-exit'));
    await settleMapFixture(tester, h);

    expect(h.services.maps.transform.scale, scale);
    expect(_inView(h, 'alpha-exit'), isTrue);
    expect(h.services.maps.selectedMarkerProjection?.marker.id, 'alpha-exit');
    expect(find.byType(MarkerPopup), findsOneWidget);
  });

  testWidgets('map-controls: Choosing an in-view row', (tester) async {
    final h = await _pumpApp(tester, panels: [_matched(_bothNames)]);
    await _match(tester, h, modified);
    final before = h.services.maps.transform;
    expect(_inView(h, 'ground-exit'), isTrue);

    await tester.tap(_raidRow('ground-exit'));
    await settleMapFixture(tester, h);

    final after = h.services.maps.transform;
    expect(after.scale, before.scale);
    expect(after.translationX, before.translationX);
    expect(after.translationY, before.translationY);
    expect(find.byType(MarkerPopup), findsOneWidget);
  });

  testWidgets('map-controls: Selected pin gives way', (tester) async {
    final h = await _pumpApp(tester, panels: [_matched(_bothNames)]);
    await _match(tester, h, modified);
    final pin = _pin('Camp');
    expect(
      await tester.runAsync(() => h.services.settings.savePin(pin)),
      isTrue,
    );
    await settleMapFixture(tester, h);
    final point = h.services.maps.projectPin(pin)!;
    final viewport = find.byKey(const Key('native-map-viewport'));
    await tester.tapAt(tester.getTopLeft(viewport) + Offset(point.x, point.y));
    await settleMapFixture(tester, h);
    expect(find.byKey(const Key('map-pin-bar')), findsOneWidget);

    await tester.tap(_raidRow('ground-exit'));
    await settleMapFixture(tester, h);

    expect(find.byKey(const Key('map-pin-bar')), findsNothing);
    expect(h.services.maps.selectedMarkerProjection?.marker.id, 'ground-exit');
  });

  testWidgets('map-controls: Age advances', (tester) async {
    var clock = now;
    final h = await _pumpInspector(
      tester,
      clock: () => clock,
      panels: [_matched(_bothNames)],
    );
    await _match(tester, h, modified);

    expect(
      find.descendant(of: _age, matching: find.text('Screenshot 10 min ago')),
      findsOneWidget,
    );

    clock = now.add(const Duration(minutes: 1));
    await tester.pump(const Duration(minutes: 1));

    expect(
      find.descendant(of: _age, matching: find.text('Screenshot 11 min ago')),
      findsOneWidget,
    );
  });

  testWidgets('map-controls: Later non-panel screenshot', (tester) async {
    final h = await _pumpInspector(
      tester,
      clock: () => now,
      panels: [
        _matched(_bothNames),
        RaidPanelEvidence(state: RaidPanelState.partial),
      ],
    );
    final directory = await _useFolder(tester, h);
    await _read(tester, h, directory, 'first', modified);
    expect(
      find.descendant(of: _age, matching: find.text('Screenshot 10 min ago')),
      findsOneWidget,
    );

    await _read(
      tester,
      h,
      directory,
      'second',
      now.subtract(const Duration(minutes: 2)),
    );

    expect(
      h.services.mapSession.state.savedScreenshotModifiedAt?.toUtc(),
      now.subtract(const Duration(minutes: 2)),
    );
    expect(_raidRow('alpha-exit'), findsOneWidget);
    expect(
      find.descendant(of: _age, matching: find.text('Screenshot 10 min ago')),
      findsOneWidget,
    );
  });

  testWidgets('map-controls: Pins listed', (tester) async {
    final h = await _pumpInspector(
      tester,
      clock: () => now,
      tab: MapInspectorTab.pins,
    );
    for (final label in ['Camp', 'Bridge']) {
      expect(
        await tester.runAsync(() => h.services.settings.savePin(_pin(label))),
        isTrue,
      );
    }
    await tester.pump();

    for (final label in ['Camp', 'Bridge']) {
      expect(
        find.descendant(of: _pinRow(label), matching: find.text(label)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _pinRow(label),
          matching: find.byWidgetPredicate(
            (widget) => widget is CustomPaint && widget.painter != null,
          ),
        ),
        findsOneWidget,
        reason: 'badge of $label',
      );
    }
    for (final debug in ['legacy', 'revision', 'X 0', 'Y 0']) {
      expect(find.textContaining(debug), findsNothing);
    }

    await tester.tap(_pinRow('Camp'));
    await tester.pumpAndSettle();
    expect(find.byType(PinEditor), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is EditableText && widget.controller.text == 'Camp',
      ),
      findsOneWidget,
    );
  });

  testWidgets('map-controls: No pins', (tester) async {
    await _pumpInspector(tester, clock: () => now, tab: MapInspectorTab.pins);

    expect(_addPin, findsOneWidget);
    expect(find.text('Add pin'), findsOneWidget);
    expect(find.text('No saved pins for this map'), findsOneWidget);
    expect(
      find.text('Use Add pin to mark a place on this map.'),
      findsOneWidget,
    );
  });

  testWidgets('map-controls: Removal while saving', (tester) async {
    final h = await _pumpInspector(
      tester,
      clock: () => now,
      tab: MapInspectorTab.pins,
    );
    expect(
      await tester.runAsync(() => h.services.settings.savePin(_pin('Camp'))),
      isTrue,
    );
    await tester.pump();
    h.services.settings.busy = true;
    // ignore: invalid_use_of_protected_member
    h.services.settings.notifyListeners();
    await tester.pump();

    await tester.tap(_addPin, warnIfMissed: false);
    await tester.tap(_pinRow('Camp'), warnIfMissed: false);
    await tester.tap(_pinRemove('Camp'), warnIfMissed: false);
    await tester.pump();

    expect(find.byType(PinEditor), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    expect(h.services.settings.pins, hasLength(1));
    h.services.settings.busy = false;
  });

  testWidgets('map-controls: Pin removal asks first', (tester) async {
    final h = await _pumpInspector(
      tester,
      clock: () => now,
      tab: MapInspectorTab.pins,
    );
    expect(
      await tester.runAsync(() => h.services.settings.savePin(_pin('Camp'))),
      isTrue,
    );
    await tester.pump();

    await tester.tap(_pinRemove('Camp'));
    await tester.pumpAndSettle();
    expect(find.text('Remove pin record?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(h.services.settings.pins, hasLength(1));

    await tester.tap(_pinRemove('Camp'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await tester.pump();
    await tester.runAsync(() => _idle(h.services.settings));
    await tester.pump();
    expect(h.services.settings.pins, isEmpty);
  });
}
