import 'package:targrid/ui/ember/ember_compact_controls.dart';

import 'dart:async';

import 'package:flutter/foundation.dart'
    show ByteData, FlutterError, TargetPlatform;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/application/quest_list_session.dart';
import 'package:targrid/application/quest_state_projection.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/local_progress.dart';
import 'package:targrid/domain/local_progress_store.dart';
import 'package:targrid/maps/prepared_map.dart';
import 'package:targrid/maps/quest_map_lookup.dart';
import 'package:targrid/ui/ember/ember_theme.dart';
import 'package:targrid/ui/ember/ember_icon.dart';
import 'package:targrid/ui/ember/view_states.dart';
import 'package:targrid/ui/quests/quest_list_view.dart';
import 'package:targrid/ui/trader_badge.dart';
import 'package:targrid_progress/targrid_progress.dart';

import '../../support/prepared_pack_manifest.dart';
import '../../support/quest_list_fixtures.dart';
import '../../support/quest_test_rig.dart';
import '../../support/real_fonts.dart';
import 'quest_widget_harness.dart';

Finder _key(String key) => find.byKey(ValueKey(key));
Finder _in(String key, Finder child) =>
    find.descendant(of: _key(key), matching: child);

final _catalog = questSnapshot(
  traders: [
    CatalogTraderLevels(id: 'fence', name: 'Fence', levels: [0, 1]),
    CatalogTraderLevels(id: 'therapist', name: 'Therapist', levels: [1, 2]),
  ],
  tasks: [
    listQuest(
      'available',
      name: 'Fence pickup',
      trader: 'fence',
      kappa: true,
      objectives: [
        TaskObjective(id: 'o', mapIds: ['woods'], optional: false),
      ],
    ),
    listQuest(
      'second',
      name: 'Second Fence pickup',
      trader: 'fence',
      restartable: true,
    ),
    listQuest('other', name: 'Unassigned quest', trader: 'unlisted'),
    listQuest('locked', name: 'Locked quest', level: 20),
  ],
);

final _pack = PreparedMapPack(
  version: 'fixture',
  assetRoot: '',
  maps: [
    PreparedMap.fromJson({
      ...minimalPreparedMap('woods'),
      'sourceKey': 'woods',
      'name': 'Woods',
    }, assetRoot: ''),
  ],
);

void _wide(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<QuestListSession> _mount(
  WidgetTester tester,
  QuestTestRig h, {
  QuestMapLookup? lookup,
  CatalogSnapshot? catalog,
  Size size = const Size(1200, 720),
  double scale = 1,
}) async {
  _wide(tester, size);
  await tester.runAsync(() => h.start(catalog ?? _catalog, attach: true));
  final list = QuestListSession(quests: h.quests, mapLookup: lookup);
  addTearDown(h.close);
  addTearDown(list.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: blackgridTheme(Brightness.dark),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(
        body: QuestListView(
          session: list,
          onShowDetails: (_) {},
          onOpenMap: (_) {},
          onOpenItemData: () {},
        ),
      ),
    ),
  );
  return list;
}

void main() {
  testWidgets('Larger text in the trader sidebar', (tester) async {
    await tester.runAsync(loadRealFonts);
    final list = await _mount(
      tester,
      QuestTestRig(),
      size: const Size(1920, 1080),
      scale: 1.5,
      lookup: QuestMapLookup(
        loadSource: (_) async => preparedJsonBytes({
          'data': {'maps': <String, Object?>{}},
        }),
      ),
    );
    await tester.runAsync(() => list.updateMapInventory(_pack, loading: false));
    await tester.pumpAndSettle();
    expect(tester.getSize(_key('quest-list-trader-fence')).height, 57);
    final raid = _key('quest-next-raid');
    expect(tester.getSize(raid).height, greaterThanOrEqualTo(87));
    expect(
      _in('quest-next-raid', find.text('Map')).hitTestable(),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a single filter removal restores the chosen status', (
    tester,
  ) async {
    final list = await _mount(tester, QuestTestRig());
    list.selectTrader(otherQuestTraders);
    list.setKappaOnly(true);
    list.setGroupByMap(false);
    await tester.pumpAndSettle();
    expect(find.textContaining('Kappa only · Other'), findsOneWidget);
    await tester.tap(find.text('Turn off Kappa only'));
    await tester.pumpAndSettle();
    expect(find.text('Unassigned quest'), findsOneWidget);
    expect(list.trader, otherQuestTraders);
    expect(list.groupByMap, isFalse);
  });

  testWidgets('Several single removals would work', (tester) async {
    final list = await _mount(
      tester,
      QuestTestRig(),
      catalog: questSnapshot(
        traders: _catalog.progressCatalog!.traders,
        tasks: [
          listQuest('local', name: 'Local quest', mapId: 'woods'),
          listQuest('kappa', name: 'Remote Kappa quest', kappa: true),
        ],
      ),
      lookup: QuestMapLookup(
        loadSource: (_) async => preparedJsonBytes({
          'data': {'maps': <String, Object?>{}},
        }),
      ),
    );
    await tester.runAsync(() => list.updateMapInventory(_pack, loading: false));
    list.selectMap(list.plan!.maps.single);
    list.setKappaOnly(true);
    await tester.pumpAndSettle();
    final action = find.text('Turn off Kappa only');
    Focus.of(tester.element(action)).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'Quest List');
    expect(find.text('Local quest'), findsOneWidget);
    expect(list.map?.id, 'woods');
    expect(list.groupByMap, isTrue);
    expect(list.status, QuestStatusGroup.availableNow);
  });

  for (final (woodsTherapist, remoteFence, action) in [
    (true, false, 'Show all traders'),
    (false, true, 'Clear map filter'),
    (true, true, 'Clear map filter'),
  ]) {
    testWidgets(
      'Recover Locked with map=$remoteFence and trader=$woodsTherapist',
      (tester) async {
        final list = await _mount(
          tester,
          QuestTestRig(),
          catalog: questSnapshot(
            traders: _catalog.progressCatalog!.traders,
            tasks: [
              if (woodsTherapist)
                listQuest(
                  'local',
                  name: 'Local quest',
                  mapId: 'woods',
                  level: 99,
                  kappa: true,
                ),
              if (remoteFence)
                listQuest(
                  'remote',
                  name: 'Remote quest',
                  trader: 'fence',
                  level: 99,
                  kappa: true,
                ),
            ],
          ),
          lookup: QuestMapLookup(
            loadSource: (_) async => preparedJsonBytes({
              'data': {'maps': <String, Object?>{}},
            }),
          ),
        );
        await tester.runAsync(
          () => list.updateMapInventory(_pack, loading: false),
        );
        final woods = list.plan!.maps.single;
        const fence = (id: 'fence', all: false);
        list.selectStatus(QuestStatusGroup.locked);
        list.selectMap(woods);
        list.selectTrader(fence);
        list.setKappaOnly(true);
        list.setGroupByMap(false);
        await tester.pumpAndSettle();

        await tester.tap(find.text(action));
        await tester.pumpAndSettle();
        final clearMap = remoteFence;
        expect(
          find.text(clearMap ? 'Remote quest' : 'Local quest'),
          findsOneWidget,
        );
        expect(list.map, clearMap ? isNull : woods);
        expect(list.trader, clearMap ? fence : allQuestTraders);
        expect(list.kappaOnly, isTrue);
        expect(list.groupByMap, isFalse);
        expect(list.status, QuestStatusGroup.locked);
      },
    );
  }

  testWidgets('Several filters must change', (tester) async {
    final list = await _mount(
      tester,
      QuestTestRig(),
      catalog: questSnapshot(
        traders: [
          CatalogTraderLevels(id: 'fence', name: 'Fence', levels: [0, 1]),
          CatalogTraderLevels(
            id: 'therapist',
            name: 'Therapist',
            levels: [1, 2],
          ),
        ],
        tasks: [listQuest('pickup', name: 'Fence pickup', trader: 'fence')],
      ),
    );
    list.selectTrader((id: 'therapist', all: false));
    list.setKappaOnly(true);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('Fence pickup'), findsOneWidget);
    expect(list.kappaOnly, isFalse);
    expect(list.trader, allQuestTraders);
    expect(list.groupByMap, isTrue);
  });

  testWidgets('Status is genuinely empty', (tester) async {
    final list = await _mount(tester, QuestTestRig());
    list.selectStatus(QuestStatusGroup.active);
    list.setKappaOnly(true);
    await tester.pumpAndSettle();
    expect(find.text('No active quests'), findsOneWidget);
    expect(find.text('Turn off Kappa only'), findsNothing);
    expect(find.text('Clear filters'), findsNothing);
    expect(list.status, QuestStatusGroup.active);
  });

  testWidgets('the loading row matches a Windows quest row with a Map action', (
    tester,
  ) async {
    await tester.runAsync(loadRealFonts);
    final h = QuestTestRig();
    final list = await _mount(
      tester,
      h,
      lookup: QuestMapLookup(
        loadSource: (_) async => preparedJsonBytes({
          'data': {'maps': <String, Object?>{}},
        }),
      ),
    );
    await tester.runAsync(() => list.updateMapInventory(_pack, loading: false));
    await tester.pumpAndSettle();
    final row = _key('quest-list-row-available');
    expect(_in('quest-list-row-available', find.text('Map')), findsOneWidget);
    final loadedHeight = tester.getSize(row).height;
    expect(loadedHeight, 44);
    expect(tester.getSize(_key('quest-list-trader-fence')).height, 38);

    final release = Completer<CatalogSnapshot?>();
    late Future<void> swap;
    await tester.runAsync(() async {
      h.catalogInputs.heldLoad = release.future;
      swap = h.use(GameMode.pve);
    });
    try {
      await tester.pumpAndSettle();
      final placeholder = find.byType(EmberLoadingState);
      final skeleton = find
          .descendant(of: placeholder, matching: find.byType(Row))
          .first;
      expect(tester.getSize(skeleton).height, loadedHeight);
    } finally {
      await tester.runAsync(() async {
        release.complete(null);
        await swap;
        await h.log.settled;
      });
    }
  }, variant: const TargetPlatformVariant({TargetPlatform.windows}));

  testWidgets('quest-list: A pending reveal stops when focus moves', (
    tester,
  ) async {
    final h = QuestTestRig();
    CatalogSnapshot catalog(GameMode mode) => questSnapshot(
      mode: mode,
      traders: traders,
      tasks: [for (var i = 0; i < 100; i++) listQuest('row-$i')],
    );
    final list = await _mount(tester, h, catalog: catalog(GameMode.pvp));
    final scope = h.quests.writeScope;
    expect(
      list.openQuestInList('row-99', scope, isCurrent: () => true),
      isTrue,
    );
    await tester.pump();
    expect(list.reveal?.questId, 'row-99');
    final rowFocus = tester
        .widgetList<InkWell>(find.byType(InkWell).hitTestable())
        .map((row) => row.focusNode)
        .whereType<FocusNode>()
        .firstWhere(
          (node) => node.debugLabel?.startsWith('Quest List row ') == true,
        );
    rowFocus.requestFocus();
    FocusManager.instance.applyFocusChangesIfNeeded();
    await tester.pump();
    // The first focus assigned to a shown List may be its default;
    // moving from it to an explicit control must stop the handoff.
    final control = tester
        .widgetList<InkWell>(find.byType(InkWell).hitTestable())
        .map((row) => row.focusNode)
        .whereType<FocusNode>()
        .firstWhere(
          (node) =>
              node != rowFocus &&
              node.debugLabel?.startsWith('Quest List row ') == true,
        );
    control.requestFocus();
    FocusManager.instance.applyFocusChangesIfNeeded();
    await tester.pumpAndSettle();
    expect(list.reveal, isNull);
    expect(
      FocusManager.instance.primaryFocus?.debugLabel,
      isNot('Quest List row row-99'),
    );
  });

  testWidgets('Trader filter and rank zero', (tester) async {
    final h = QuestTestRig();
    await _mount(tester, h);
    await tester.runAsync(() async {
      await h.manual.setLoyalty('fence', 0);
      await h.when(
        () => h.quests.questStates?.loyaltyByTrader['fence']?.currentLevel == 0,
      );
    });
    await tester.pump();
    expect(_in('quest-list-trader-fence', find.text('LL0')), findsOneWidget);
    expect(_in('quest-list-trader-fence', find.text('2')), findsOneWidget);
    expect(_in('quest-list-trader-therapist', find.text('0')), findsOneWidget);
    expect(
      _in('quest-list-trader-therapist', find.text('LL ?')),
      findsOneWidget,
    );
    expect(find.text('Available now 3'), findsOneWidget);
    expect(find.text('Locked 1'), findsOneWidget);
    await tester.tap(_key('quest-list-trader-fence'));
    await tester.pumpAndSettle();
    expect(_key('quest-list-row-available'), findsOneWidget);
    expect(_key('quest-list-row-second'), findsOneWidget);
    expect(_key('quest-list-row-other'), findsNothing);
    expect(find.text('Available now 2'), findsOneWidget);
    expect(find.text('Locked 0'), findsOneWidget);
    await tester.tap(_key('quest-list-status-locked'));
    await tester.pumpAndSettle();
    expect(find.text('No quests match these filters'), findsOneWidget);
    expect(
      find.descendant(
        of: find.widgetWithText(
          EmberEmptyState,
          'No quests match these filters',
        ),
        matching: find.byWidgetPredicate(
          (widget) => widget is EmberIcon && widget.glyph == EmberGlyph.quests,
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('No specific trader', (tester) async {
    await _mount(tester, QuestTestRig());
    await tester.tap(_key('quest-list-trader-other'));
    await tester.pumpAndSettle();
    expect(_key('quest-list-row-other'), findsOneWidget);
    expect(_in('quest-list-row-other', find.byType(TraderBadge)), findsNothing);
    expect(_key('quest-list-row-available'), findsNothing);
  });

  testWidgets('Unreadable roster', (tester) async {
    final db = QuestWidgetDatabase();
    final h = QuestTestRig(database: db);
    await _mount(tester, h);
    await tester.runAsync(() async {
      await mark(h, 'available', ProgressTaskStatus.started);
      await h.manual.setLoyalty('fence', 0);
      await h.when(
        () => h.quests.questStates?.loyaltyByTrader['fence']?.currentLevel == 0,
      );
    });
    await tester.pumpAndSettle();
    expect(_in('quest-list-trader-fence', find.text('LL0')), findsOneWidget);

    await tester.runAsync(() async {
      db.readFailure = const ProgressStorageFailure('Progress file locked.');
      h.logState('unrelated', ProgressTaskStatus.started, h.now, 1);
      await h.when(() => h.manual.progressUnavailableReason != null);
    });
    await tester.pumpAndSettle();
    expect(_in('quest-list-trader-fence', find.text('–')), findsOneWidget);
    expect(_in('quest-list-trader-fence', find.text('LL ?')), findsOneWidget);
    expect(_in('quest-list-trader-fence', find.text('LL0')), findsNothing);
    expect(find.text('Available now Unknown'), findsOneWidget);
    expect(find.text('Quest progress is unknown'), findsOneWidget);
    expect(find.text('Progress unavailable'), findsNothing);
    expect(find.text("Progress can't be read for PvP"), findsOneWidget);
    for (final (status, word) in [('active', 'Active'), ('done', 'Done')]) {
      await tester.tap(_key('quest-list-status-$status'));
      await tester.pumpAndSettle();
      expect(find.text('$word Unknown'), findsOneWidget);
      expect(find.text('Quest progress is unknown'), findsOneWidget);
    }
    await tester.tap(_key('quest-list-status-locked'));
    await tester.pumpAndSettle();
    expect(_key('quest-list-row-available'), findsOneWidget);
    expect(
      _in('quest-list-row-available', _key('trader-badge-ring')),
      findsNothing,
    );
    expect(
      _in('quest-list-trader-fence', _key('trader-badge-ring')),
      findsNothing,
    );
  });

  testWidgets('Available and locked rows omit only unrecorded state', (
    tester,
  ) async {
    final h = QuestTestRig();
    await _mount(tester, h);
    await tester.runAsync(() => mark(h, 'second', ProgressTaskStatus.failed));
    await tester.pumpAndSettle();
    expect(
      _in('quest-list-row-second', find.textContaining('Failed · Set by hand')),
      findsOneWidget,
    );
    expect(
      _in('quest-list-row-available', _key('trader-badge-ring')),
      findsOneWidget,
    );
    expect(
      _in('quest-list-row-available', find.textContaining('Available ·')),
      findsOneWidget,
    );
    expect(_in('quest-list-row-available', find.text('Unknown')), findsNothing);
    await tester.tap(_key('quest-list-status-locked'));
    await tester.pumpAndSettle();
    expect(
      _in('quest-list-row-locked', _key('trader-badge-ring')),
      findsOneWidget,
    );
    expect(
      _in('quest-list-row-locked', find.textContaining('Locked ·')),
      findsOneWidget,
    );
    expect(_in('quest-list-row-locked', find.text('Unknown')), findsNothing);
  });

  testWidgets('List filters keep one row under its selected map', (
    tester,
  ) async {
    final catalog = questSnapshot(
      traders: _catalog.progressCatalog!.traders,
      tasks: [
        listQuest(
          'multi',
          mapId: 'woods',
          kappa: true,
          objectives: [
            TaskObjective(id: 'at-customs', mapIds: ['customs']),
          ],
        ),
        listQuest(
          'multiple',
          kappa: null,
          objectives: [
            TaskObjective(id: 'several', mapIds: ['woods', 'customs']),
          ],
        ),
        listQuest('no-map'),
      ],
    );
    final lookup = QuestMapLookup(
      loadSource: (_) async => preparedJsonBytes({
        'data': {'maps': <String, Object?>{}},
      }),
    );
    final list = await _mount(
      tester,
      QuestTestRig(),
      lookup: lookup,
      catalog: catalog,
    );
    final pack = PreparedMapPack(
      version: 'grouping',
      assetRoot: '',
      maps: [
        ..._pack.maps,
        PreparedMap.fromJson({
          ...minimalPreparedMap('customs'),
          'name': 'Customs',
        }, assetRoot: ''),
      ],
    );
    await tester.runAsync(() => list.updateMapInventory(pack, loading: false));
    await tester.pumpAndSettle();

    final multi = _key('quest-list-row-multi');
    final multiple = _key('quest-list-row-multiple');
    final noMap = _key('quest-list-row-no-map');
    expect(multi, findsOneWidget);
    expect(multiple, findsOneWidget);
    expect(noMap, findsOneWidget);
    expect(
      tester.getTopLeft(multi).dy,
      greaterThan(tester.getTopLeft(_key('quest-list-map-heading-woods')).dy),
    );
    expect(_key('quest-list-map-heading-multiple'), findsOneWidget);
    expect(_key('quest-list-map-heading-unknown'), findsOneWidget);
    expect(
      _in('quest-list-row-multiple', find.widgetWithText(TextButton, 'Map')),
      findsNothing,
    );
    expect(_key('quest-next-raid'), findsNothing);
    expect(_key('quest-next-raid-status'), findsNothing);

    Future<void> tap(Finder control) async {
      await tester.tap(control);
      await tester.pumpAndSettle();
    }

    final picker = _key('quest-list-map-picker');
    await tap(picker);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(noMap, findsOneWidget);
    expect(find.text('Any map').hitTestable(), findsOneWidget);
    await tap(picker);
    await tap(find.text('Customs').hitTestable());
    expect(multi, findsOneWidget);
    expect(multiple, findsOneWidget);
    expect(noMap, findsNothing);
    expect(find.text('Woods'), findsNothing);
    expect(find.text('Multiple maps'), findsNothing);
    expect(
      tester
          .widget<Tooltip>(
            _in(
              'quest-list-row-multi',
              find.byWidgetPredicate(
                (widget) =>
                    widget is Tooltip && widget.message == 'Open Customs',
              ),
            ),
          )
          .message,
      'Open Customs',
    );
    final heading = _key('quest-list-map-heading-customs');
    expect(heading, findsOneWidget);
    expect(
      tester.getTopLeft(multi).dy,
      greaterThan(tester.getTopLeft(heading).dy),
    );

    await tap(picker);
    await tap(find.text('Any map').hitTestable());
    expect(noMap, findsOneWidget);
    expect(_key('quest-list-map-heading-multiple'), findsOneWidget);
    await tap(find.widgetWithText(EmberChip, 'By map'));
    expect(_key('quest-list-map-heading-woods'), findsNothing);
    expect(_key('quest-list-map-heading-multiple'), findsNothing);
    expect(_key('quest-list-map-heading-unknown'), findsNothing);
    expect(multi, findsOneWidget);
    expect(multiple, findsOneWidget);
    expect(noMap, findsOneWidget);
    final semantics = tester.ensureSemantics();
    try {
      await tester.pump();
      expect(find.bySemanticsLabel('Open Woods'), findsOneWidget);
    } finally {
      semantics.dispose();
    }
    final mapButton = _in(
      'quest-list-row-multi',
      find.widgetWithText(TextButton, 'Map'),
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: tester.getCenter(mapButton));
    await mouse.moveTo(tester.getCenter(mapButton) + const Offset(1, 0));
    await tester.pump(
      Theme.of(tester.element(mapButton)).tooltipTheme.waitDuration!,
    );
    await tester.pumpAndSettle();
    expect(find.text('Open Woods'), findsOneWidget);
    await mouse.removePointer();
    await tap(find.widgetWithText(EmberChip, 'Kappa only'));
    expect(multi, findsOneWidget);
    expect(multiple, findsNothing);
    expect(noMap, findsNothing);
    expect(find.text('Available now 1'), findsOneWidget);
  });

  testWidgets('Card names the unavailable input', (tester) async {
    final release = Completer<ByteData>();
    final lookup = QuestMapLookup(loadSource: (_) => release.future);
    final list = await _mount(tester, QuestTestRig(), lookup: lookup);
    final update = list.updateMapInventory(_pack, loading: false);
    await tester.pump();
    final status = _key('quest-next-raid-status');
    expect(
      _in('quest-next-raid-status', find.text('Checking map data')),
      findsOneWidget,
    );
    final before = tester.getSize(status).height;
    release.completeError(FlutterError('missing fixture maps'));
    await update;
    await tester.pump();
    expect(
      _in('quest-next-raid-status', find.text('Map data unavailable')),
      findsOneWidget,
    );
    expect(tester.getSize(status).height, before);
  });

  testWidgets('A pending wipe read hides prior quest evidence', (tester) async {
    final store = QuestWidgetDatabase();
    final h = QuestTestRig(database: store);
    final list = await _mount(
      tester,
      h,
      lookup: QuestMapLookup(
        loadSource: (_) async => preparedJsonBytes({
          'data': {'maps': <String, Object?>{}},
        }),
      ),
    );
    await tester.runAsync(() async {
      await list.updateMapInventory(_pack, loading: false);
      await mark(h, 'available', ProgressTaskStatus.started);
      await h.manual.setLoyalty('fence', 0);
      await h.when(
        () => h.quests.questStates?.loyaltyByTrader['fence']?.currentLevel == 0,
      );
    });
    await tester.pumpAndSettle();
    await tester.tap(_key('quest-list-status-active'));
    await tester.pumpAndSettle();
    expect(
      _in(
        'quest-list-row-available',
        find.textContaining('Active · Set by hand'),
      ),
      findsOneWidget,
    );
    expect(_in('quest-list-trader-fence', find.text('LL0')), findsOneWidget);
    expect(_in('quest-list-trader-fence', find.text('1')), findsOneWidget);
    expect(
      _in('quest-next-raid', find.textContaining('Next raid: Woods')),
      findsOneWidget,
    );

    final gate = QuestIoGate();
    addTearDown(gate.release);
    late Future<void> wipe;
    await tester.runAsync(() async {
      store.nextRead = gate;
      wipe = h.newWipe();
      await gate.entered.timeout(const Duration(seconds: 15));
    });
    await tester.pumpAndSettle();
    expect(_key('quest-list-row-available'), findsNothing);
    expect(find.textContaining('Active · Set by hand'), findsNothing);
    expect(find.text('Active Unknown'), findsOneWidget);
    expect(find.text('Checking quest progress'), findsOneWidget);
    expect(_in('quest-list-trader-fence', find.text('LL ?')), findsOneWidget);
    expect(_in('quest-list-trader-fence', find.text('–')), findsOneWidget);
    expect(
      _in('quest-next-raid-status', find.text('Checking progress')),
      findsOneWidget,
    );
    expect(
      _in('quest-next-raid', find.textContaining('Next raid: Woods')),
      findsNothing,
    );
    await tester.runAsync(() async {
      gate.release();
      await wipe;
      await h.log.settled;
      await h.when(() => h.manual.projectionCurrent);
    });
    await tester.pumpAndSettle();
    expect(find.text('Active 0'), findsOneWidget);
    expect(_key('quest-list-row-available'), findsNothing);
  });

  testWidgets('Refresh keeps an eligible result', (tester) async {
    final h = QuestTestRig();
    final list = await _mount(
      tester,
      h,
      lookup: QuestMapLookup(
        loadSource: (_) async => preparedJsonBytes({
          'data': {'maps': <String, Object?>{}},
        }),
      ),
    );
    await tester.runAsync(() => list.updateMapInventory(_pack, loading: false));
    await tester.pump();
    expect(
      _in('quest-next-raid', find.textContaining('Next raid: Woods')),
      findsOneWidget,
    );
    final candidate = Completer<CatalogSnapshot>();
    h.catalogInputs.candidate = candidate.future;
    final refresh = h.catalog.refresh();
    await tester.pump();
    expect(
      _in('quest-next-raid', find.textContaining('Next raid: Woods')),
      findsOneWidget,
    );
    expect(
      _in('quest-next-raid', find.text('Checking progress')),
      findsNothing,
    );
    candidate.complete(_catalog);
    await refresh;
    await tester.pump();
  });
}
