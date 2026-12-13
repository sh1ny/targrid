import 'package:flutter_test/flutter_test.dart';
import 'package:targrid/application/manual_progress_controller.dart'
    show playerEditionTarget, playerFactionTarget, playerLevelTarget;
import 'package:targrid/application/quest_state_projection.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/local_progress.dart';
import 'package:targrid_progress/targrid_progress.dart';

import '../support/quest_tree_fixtures.dart';

CatalogTask _quest(
  String id, {
  bool? restartable,
  int? minimum = 0,
  TaskFaction faction = TaskFaction.any,
}) => CatalogTask(
  id: id,
  name: id,
  minPlayerLevel: minimum,
  restartable: restartable,
  faction: faction,
  traderId: 'fence',
  kappaRequired: true,
  lightkeeperRequired: false,
  availableDelaySecondsMin: 0,
  availableDelaySecondsMax: 0,
  traderRequirements: const [],
  prerequisites: const [],
  alternatives: const [],
  otherRequirements: const [],
);

const _fence = ProgressTarget(
  kind: ProgressEntityKind.trader,
  id: 'fence',
  field: ProgressField.loyalty,
);

ProgressEvent _event(
  ProgressTarget target,
  ProgressValue value, {
  ProgressSource source = ProgressSource.manual,
}) => ProgressEvent(
  eventId: '${target.id}:${target.field.name}',
  deviceId: 'test',
  occurredAtMs: 1,
  scope: const ProgressScope(mode: GameMode.pvp, cycleId: 'test'),
  source: source,
  target: target,
  value: value,
);

ProgressEvent _task(String id, ProgressValue value, {bool log = false}) =>
    _event(
      ProgressTarget(
        kind: ProgressEntityKind.task,
        id: id,
        field: ProgressField.state,
      ),
      value,
      source: log ? ProgressSource.log : ProgressSource.manual,
    );

ProgressCatalog _catalog(List<CatalogTask> tasks) => ProgressCatalog(
  tasks: tasks,
  stations: const [],
  traders: [
    CatalogTraderLevels(id: 'fence', name: 'Fence', levels: [0, 1]),
  ],
);

QuestStateProjection _project(
  ProgressCatalog catalog, {
  GameMode mode = GameMode.pvp,
  Iterable<ProgressEvent>? events = const [],
}) => QuestStateProjection.build(
  catalog: catalog,
  mode: mode,
  winners: events == null ? null : {for (final e in events) e.target: e},
  unavailableReason: events == null ? 'Progress could not be read.' : null,
)!;

void main() {
  test('Catalog partitions once', () {
    final tasks = <CatalogTask>[
      _quest('available'),
      _quest('active', minimum: 50),
      _quest('locked', minimum: 50),
      _quest('done', minimum: 50),
    ];
    final state = _project(
      _catalog(tasks),
      events: [
        _task(
          'active',
          const ProgressTaskState(ProgressTaskStatus.started),
          log: true,
        ),
        _task('done', const ProgressTaskState(ProgressTaskStatus.finished)),
        _event(_fence, const ProgressInteger(0)),
      ],
    );
    expect(state.byId.map((id, row) => MapEntry(id, row.group)), {
      'available': QuestStatusGroup.availableNow,
      'active': QuestStatusGroup.active,
      'locked': QuestStatusGroup.locked,
      'done': QuestStatusGroup.done,
    });
    final active = state.byId['active']!;
    expect(active.source, ProgressSource.log);
    expect(active.kappa, QuestGoalMembership.required);
    expect(active.lightkeeper, QuestGoalMembership.unchecked);
    expect(active.loyalty?.currentLevel, 0);
    expect(active.loyalty?.next?.level, 1);
    expect(state.byId['locked']!.availability!.unchecked, [
      const LevelUnset(required: 50),
    ]);
  });

  test(
    'frozen catalog IDs are covered and every Locked quest has evidence',
    () {
      final fixtures = questTreeFixtures();
      for (final (mode, key) in [
        (GameMode.pvp, 'regular'),
        (GameMode.pve, 'pve'),
        (GameMode.seasonal, 'pvp-season'),
      ]) {
        final catalog = fixtures[key]!;
        final state = _project(catalog, mode: mode);
        expect(
          state.byId.keys,
          orderedEquals(catalog.tasks.map((quest) => quest.id)),
        );
        for (final row in state.byId.values.where(
          (row) => row.group == QuestStatusGroup.locked,
        )) {
          final gates = row.availability!;
          expect(
            gates.checked.isNotEmpty || gates.unchecked.isNotEmpty,
            isTrue,
            reason: row.task.name,
          );
        }
      }
    },
  );

  test('Recorded level, faction and edition determine availability', () {
    const editionGatedId = '666314b4d7f171c4c20226c3';
    final catalog = _catalog([
      _quest(editionGatedId, minimum: 10, faction: TaskFaction.bear),
    ]);
    QuestReadState project(int level, String faction, String edition) =>
        _project(
          catalog,
          events: [
            _event(playerLevelTarget, ProgressInteger(level)),
            _event(playerFactionTarget, ProgressText(faction)),
            _event(playerEditionTarget, ProgressText(edition)),
          ],
        ).byId[editionGatedId]!;

    final allowed = project(10, 'bear', 'unheard');
    expect(allowed.group, QuestStatusGroup.availableNow);
    expect(allowed.availability!.checked, isEmpty);
    expect(allowed.availability!.unchecked, isEmpty);

    final blocked = project(9, 'usec', 'standard');
    expect(blocked.group, QuestStatusGroup.locked);
    expect(
      blocked.availability!.checked,
      unorderedEquals([
        const LevelTooLow(required: 10, actual: 9),
        const WrongFaction(required: TaskFaction.bear),
        const EditionNotPermitted(edition: 'standard'),
      ]),
    );
    expect(blocked.availability!.unchecked, isEmpty);
  });

  test('Recorded failures keep their state', () {
    final tasks = [
      _quest('terminal', restartable: false),
      _quest('unknown'),
      _quest('restart', restartable: true),
      _quest('restart-locked', restartable: true, minimum: 20),
    ];
    final rows = _project(
      _catalog(tasks),
      events: [
        for (final q in tasks)
          _task(q.id, const ProgressTaskState(ProgressTaskStatus.failed)),
      ],
    ).byId;
    expect(rows['terminal']!.displayState, QuestDisplayState.failed);
    expect(rows['unknown']!.group, QuestStatusGroup.done);
    expect(rows['unknown']!.displayState, QuestDisplayState.failed);
    expect(rows['restart']!.group, QuestStatusGroup.availableNow);
    expect(rows['restart-locked']!.group, QuestStatusGroup.locked);
    expect(
      rows.values.map((row) => row.recordedState),
      everyElement(ProgressTaskStatus.failed),
    );
  });

  test('Missing record differs from unreadable progress', () {
    final catalog = _catalog([_quest('clear'), _quest('never-seen')]);
    final current = _project(
      catalog,
      events: [_task('clear', const ProgressUnset())],
    );
    expect(
      current.byId.values.map((row) => row.group),
      everyElement(QuestStatusGroup.availableNow),
    );
    expect(current.byId.values.map((row) => row.source), everyElement(isNull));
    expect(
      current.byId.values.map((row) => row.recordedState),
      everyElement(isNull),
    );
    final unknown = _project(catalog, events: null);
    expect(unknown.unavailableReason, 'Progress could not be read.');
    for (final row in unknown.byId.values) {
      expect(row.group, QuestStatusGroup.locked);
      expect(row.displayState, isNull);
      expect(row.availability, isNull);
      expect(row.recordedState, isNull);
      expect(row.source, isNull);
      expect(row.loyalty?.currentLevel, isNull);
    }
  });

  test(
    'a joined winner keeps its recorded source on the effective quest ID',
    () {
      final catalog = _catalog([_quest('official')]);
      final row = QuestStateProjection.build(
        catalog: catalog,
        mode: GameMode.pvp,
        winners: {
          const ProgressTarget(
            kind: ProgressEntityKind.task,
            id: 'official',
            field: ProgressField.state,
          ): _task(
            'retired',
            const ProgressTaskState(ProgressTaskStatus.finished),
            log: true,
          ),
        },
      )!.byId['official']!;
      expect(row.recordedState, ProgressTaskStatus.finished);
      expect(row.source, ProgressSource.log);
      expect(row.group, QuestStatusGroup.done);
    },
  );

  test('Quest identities are ambiguous', () {
    expect(
      QuestStateProjection.build(
        catalog: _catalog([
          _quest('duplicate'),
          _quest('duplicate', minimum: 20),
        ]),
        mode: GameMode.pvp,
        winners: const {},
      ),
      isNull,
    );
  });
}
