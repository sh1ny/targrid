import 'package:targrid/application/quest_list_session.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/local_progress.dart';
import 'package:targrid/maps/prepared_map.dart';
import 'package:targrid/maps/quest_map_lookup.dart';
import 'package:targrid_progress/targrid_progress.dart';
import 'package:test/test.dart';

import '../support/prepared_pack_manifest.dart';
import '../support/quest_list_fixtures.dart';
import '../support/quest_test_rig.dart';

CatalogSnapshot _catalog(GameMode mode) => questSnapshot(
  mode: mode,
  traders: [
    CatalogTraderLevels(id: 'fence', name: 'Fence', levels: [0, 1]),
  ],
  tasks: [
    listQuest(
      'available',
      trader: 'fence',
      kappa: true,
      objectives: [
        TaskObjective(id: 'o', mapIds: ['woods'], optional: false),
      ],
    ),
    listQuest('other', trader: 'fence'),
    listQuest('locked', trader: 'fence', level: 20),
  ],
);

void main() {
  late QuestTestRig rig;
  late QuestListSession list;

  setUp(() async {
    rig = QuestTestRig();
    await rig.start(_catalog(GameMode.pvp), attach: true);
    list = QuestListSession(
      quests: rig.quests,
      mapLookup: QuestMapLookup(
        loadSource: (_) async => preparedJsonBytes({
          'data': {'maps': <String, Object?>{}},
        }),
      ),
    );
  });

  tearDown(() async {
    list.dispose();
    await rig.close();
  });

  bool open(String id) =>
      list.openQuestInList(id, rig.quests.writeScope, isCurrent: () => true);

  test('quest-list: Compatible filters and hidden saved map', () async {
    final pack = PreparedMapPack(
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
    await list.updateMapInventory(pack, loading: false);
    final woods = list.plan!.maps.single;
    list.selectTrader((all: false, id: 'fence'));
    list.setKappaOnly(true);
    list.selectMap(woods);
    expect(open('available'), isTrue);
    expect(list.map, woods);
    await list.updateMapInventory(null, loading: true);
    expect(list.map, isNull);
    expect(open('available'), isTrue);
    await list.updateMapInventory(pack, loading: false);
    expect(list.map, isNull);
    expect(list.trader.id, 'fence');
    expect(list.kappaOnly, isTrue);
    expect(list.selection?.task.id, 'available');
  });

  test('quest-list: Stale or superseded navigation', () {
    expect(open('available'), isTrue);
    final first = list.reveal!;
    expect(open('locked'), isTrue);
    list.cancelReveal(first);
    expect(open('retired'), isFalse);
    expect(list.reveal?.questId, 'locked');
    var current = true;
    expect(
      list.openQuestInList(
        'available',
        rig.quests.writeScope,
        isCurrent: () => current,
      ),
      isTrue,
    );
    expect(list.reveal?.questId, 'available');
    current = false;
    expect(list.reveal, isNull);
  });

  test(
    'quest-list: A mode round trip invalidates pending navigation',
    () async {
      final scope = rig.quests.writeScope;
      expect(open('available'), isTrue);
      expect(list.reveal?.questId, 'available');
      await rig.start(_catalog(GameMode.pve));
      await rig.use(GameMode.pvp);
      await rig.when(
        () =>
            rig.quests.projectionCurrent &&
            list.plan?.projection.byId['available']?.group == list.status,
      );
      expect(list.reveal, isNull);
      expect(
        list.openQuestInList('locked', scope, isCurrent: () => true),
        isFalse,
      );
      expect(list.selection?.task.id, 'available');
    },
  );

  test('quest-list: Target moves groups before the focus handoff', () async {
    Future<void> record(String id, ProgressTaskStatus state) async {
      expect(
        await rig.quests.setState(id, state, fence: rig.manual.writeFence()),
        isNull,
      );
      await rig.when(
        () =>
            rig.quests.projectionCurrent &&
            rig.quests.recordedState(id) == state,
      );
    }

    await record('locked', ProgressTaskStatus.started);
    expect(open('available'), isTrue);
    final group = list.status;
    expect(list.reveal?.questId, 'available');
    final scope = rig.quests.writeScope;
    await record('available', ProgressTaskStatus.finished);
    expect(rig.quests.writeScope, scope);
    expect(list.reveal, isNull);
    expect(list.status, group);
  });

  test(
    'quest-list: Grouping and selection changes cancel pending navigation',
    () {
      expect(open('available'), isTrue);
      expect(list.reveal?.questId, 'available');
      list.setGroupByMap(!list.groupByMap);
      expect(list.reveal, isNull);
      expect(open('available'), isTrue);
      list.selectQuest('other');
      expect(list.reveal, isNull);
      expect(list.selection?.task.id, 'other');
    },
  );
}
