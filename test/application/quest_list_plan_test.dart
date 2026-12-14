import 'package:flutter_test/flutter_test.dart';
import 'package:targrid/application/quest_checklist.dart';
import 'package:targrid/application/quest_list_plan.dart';
import 'package:targrid/application/quest_state_projection.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/local_progress.dart';
import 'package:targrid/maps/prepared_map.dart';
import 'package:targrid/maps/quest_map_lookup.dart';
import 'package:targrid_progress/targrid_progress.dart';

import '../support/prepared_pack_manifest.dart';

const _scope = ProgressScope(mode: GameMode.pvp, cycleId: 'test');

CatalogTask _task(
  String id,
  List<TaskObjective> objectives, {
  String? primary,
  String? trader = 'prapor',
  int level = 0,
}) => CatalogTask(
  id: id,
  name: id,
  traderId: trader,
  mapId: primary,
  minPlayerLevel: level,
  faction: TaskFaction.any,
  availableDelaySecondsMin: 0,
  availableDelaySecondsMax: 0,
  prerequisites: const [],
  alternatives: const [],
  traderRequirements: const [],
  otherRequirements: const [],
  objectives: objectives,
);

TaskObjective _objective(
  String id,
  List<String>? maps, {
  bool? optional = false,
  int? count,
}) => TaskObjective(id: id, mapIds: maps, optional: optional, count: count);

ProgressEvent _event(ProgressTarget target, ProgressValue value) =>
    ProgressEvent(
      eventId: target.id,
      deviceId: 'test',
      occurredAtMs: 1,
      scope: _scope,
      source: ProgressSource.manual,
      target: target,
      value: value,
    );

ProgressEvent _state(String id, ProgressTaskStatus status) => _event(
  ProgressTarget(
    kind: ProgressEntityKind.task,
    id: id,
    field: ProgressField.state,
  ),
  ProgressTaskState(status),
);

QuestStateProjection _project(
  List<CatalogTask> tasks,
  Map<ProgressTarget, ProgressEvent>? winners,
) => QuestStateProjection.build(
  catalog: ProgressCatalog(
    tasks: tasks,
    stations: const [],
    traders: [
      CatalogTraderLevels(id: 'prapor', name: 'Prapor', levels: const []),
    ],
  ),
  mode: GameMode.pvp,
  winners: winners,
)!;

void main() {
  late QuestMapIndex maps;
  setUpAll(() async {
    final lookup = QuestMapLookup(
      loadSource: (_) async => preparedJsonBytes({
        'data': {
          'maps': {
            'customs': {'normalizedName': 'customs', 'id': 'raw-customs'},
          },
        },
      }),
    );
    try {
      await lookup.update(
        PreparedMapPack(
          version: 'fixture',
          assetRoot: '',
          maps: [
            for (final (id, name) in [
              ('woods', 'Woods'),
              ('factory', 'Factory'),
              ('ground-zero', 'Ground Zero'),
              ('customs', 'Customs'),
            ])
              PreparedMap.fromJson({
                ...minimalPreparedMap(id),
                'sourceKey': id,
                'name': name,
              }, assetRoot: ''),
          ],
        ),
      );
      maps = lookup.current!;
    } finally {
      lookup.dispose();
    }
  });

  test('Group and filter a quest with several maps', () {
    final plan = QuestListPlan.build(
      projection: _project([
        _task('multi', [
          _objective('multi-o', ['woods', 'raw-customs', 'woods']),
        ], primary: 'woods'),
        _task('no-primary', [
          _objective('o', ['woods', 'factory']),
        ]),
        _task('sole', [
          _objective('o2', ['woods', 'Woods', 'woods']),
        ]),
      ], const {}),
      maps: maps,
    );
    expect(plan.placement('multi').map?.id, 'woods');
    final customs = maps.resolve('customs')!;
    expect(plan.matchesMap('multi', customs), isTrue);
    expect(plan.placement('multi', filteredMap: customs).map, customs);
    expect(plan.matchesMap('sole', customs), isFalse);
    expect(plan.placement('no-primary').multiple, isTrue);
    expect(plan.placement('no-primary').map, isNull);
    expect(plan.placement('sole').map?.id, 'woods');
  });

  test('Grouping without a known map', () {
    final plan = QuestListPlan.build(
      projection: _project([
        _task('name-only', [
          _objective('display', ['Woods']),
        ], primary: 'Missing'),
        _task('anywhere', [
          _objective('any', ['any']),
        ]),
      ], const {}),
      maps: maps,
    );
    for (final id in ['name-only', 'anywhere']) {
      expect(plan.placement(id).map, isNull);
      expect(plan.placement(id).multiple, isFalse);
      expect(plan.matchesMap(id, maps.resolve('woods')!), isFalse);
    }
  });

  test('Rank stable maps by unique quests', () {
    final tasks = [
      // Introduce Ground Zero before Woods, opposite to the fixed map order.
      _task('active-b', [
        _objective('b', ['ground-zero', 'factory']),
      ]),
      _task('active-a', [
        _objective('a1', ['woods', 'factory', 'factory']),
        _objective('a2', ['factory']),
      ]),
      _task('pickup', [
        _objective('c', ['ground-zero', 'woods']),
      ]),
      _task('locked', [
        _objective('d', ['woods']),
      ], level: 20),
      _task('done', [
        _objective('e', ['woods']),
      ]),
      _task('completed', [
        _objective('complete', ['woods']),
        _objective('counter', ['woods'], count: 3),
      ]),
    ];
    final winners = {
      for (final e in [
        _state('active-a', ProgressTaskStatus.started),
        _state('active-b', ProgressTaskStatus.started),
        _state('done', ProgressTaskStatus.finished),
        _state('completed', ProgressTaskStatus.started),
        _event(
          objectiveCompleteRegister('complete'),
          const ProgressBoolean(true),
        ),
        _event(objectiveCountRegister('counter'), const ProgressInteger(3)),
      ])
        e.target: e,
    };
    final plan = QuestListPlan.build(
      projection: _project(tasks, winners),
      maps: maps,
    );
    expect(plan.raidStatus, QuestRaidStatus.ready);
    expect(plan.raidMaps.map((r) => (r.map.id, r.active, r.pickups)), [
      ('factory', 2, 0),
      ('woods', 1, 1),
      ('ground-zero', 1, 1),
    ]);
    expect(plan.raidMaps[1].pickupTraders, ['Prapor']);
  });

  test('Missing evidence and empty suggestions', () {
    final tasks = [
      _task('anywhere', [
        _objective('any', ['any']),
        _objective('null', null),
      ], primary: 'woods'),
    ];
    final current = _project(tasks, const {});
    final missing = _project(tasks, null);
    QuestRaidStatus status(
      QuestStateProjection projection, {
      QuestMapIndex? index,
      bool checkingProgress = false,
      bool checkingMaps = false,
    }) => QuestListPlan.build(
      projection: projection,
      maps: index,
      checkingProgress: checkingProgress,
      checkingMaps: checkingMaps,
    ).raidStatus;
    expect(
      status(missing, checkingProgress: true),
      QuestRaidStatus.checkingProgress,
    );
    expect(status(missing, index: maps), QuestRaidStatus.progressUnavailable);
    expect(status(current, checkingMaps: true), QuestRaidStatus.checkingMaps);
    expect(status(current), QuestRaidStatus.mapsUnavailable);
    final ready = QuestListPlan.build(projection: current, maps: maps);
    expect(ready.raidStatus, QuestRaidStatus.ready);
    expect(ready.raidMaps, isEmpty);
    expect(ready.placement('anywhere').map?.id, 'woods');
  });

  test('Catalog lists a map without a pin', () {
    final plan = QuestListPlan.build(
      projection: _project([
        _task('unpinned', [
          _objective('a', ['raw-customs']),
        ], trader: 'missing-trader'),
        _task('case-guess', [
          _objective('b', ['Customs']),
        ]),
      ], const {}),
      maps: maps,
    );
    expect(plan.raidMaps.map((r) => (r.map.id, r.pickups)), [('customs', 1)]);
    expect(plan.raidMaps.single.pickupTraders, isEmpty);
  });

  test('Only required objectives count', () {
    final plan = QuestListPlan.build(
      projection: _project([
        _task('options', [
          _objective('optional', ['woods', 'factory'], optional: true),
          _objective('unknown-optional', ['factory'], optional: null),
          _objective('required', ['woods']),
        ]),
        _task('only-optional', [
          _objective('b', ['woods'], optional: true),
        ]),
      ], const {}),
      maps: maps,
    );
    expect(plan.raidMaps.map((r) => (r.map.id, r.pickups)), [('woods', 1)]);
  });
}
