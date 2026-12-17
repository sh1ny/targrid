import 'dart:async';

import 'package:targrid/application/catalog_controller.dart';
import 'package:targrid/application/local_progress_access.dart';
import 'package:targrid/application/manual_progress_controller.dart';
import 'package:targrid/application/picture_cache.dart';
import 'package:targrid/application/progress_reader.dart';
import 'package:targrid/data/quest_corrections.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/local_progress.dart';
import 'package:targrid/domain/local_progress_store.dart';
import 'package:targrid/domain/progress_wipe_store.dart';
import 'package:targrid/ui/ember/ember_theme.dart';
import 'package:targrid/ui/ember/ember_icon.dart';
import 'package:targrid/ui/map_quests_section.dart';
import 'package:targrid/ui/trader_badge.dart';
import 'package:targrid_progress/targrid_progress.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_item_icon_cache.dart';

const _mode = GameMode.pvp;
const _praporPortrait = 'https://assets.tarkov.dev/prapor.png';

ProgressTarget _taskState(String id) => ProgressTarget(
  kind: ProgressEntityKind.task,
  id: id,
  field: ProgressField.state,
);

class _Catalog extends ChangeNotifier implements ProgressCatalogSource {
  _Catalog(List<CatalogTask> tasks, {required bool available}) {
    if (available) {
      snapshot = CatalogSnapshot(
        mode: _mode,
        revision: 'fixture',
        observedAt: DateTime(2026, 11, 1),
        items: const {},
        traders: const {},
        requirements: const [],
        progressCatalog: ProgressCatalog(
          tasks: tasks,
          stations: const [],
          traders: [
            CatalogTraderLevels(
              id: 'prapor',
              name: 'Prapor',
              portraitLink: _praporPortrait,
            ),
            CatalogTraderLevels(id: 'mechanic', name: 'Mechanic'),
          ],
        ),
      );
    }
  }

  @override
  GameMode mode = _mode;
  @override
  CatalogSnapshot? snapshot;
  @override
  CatalogStatus get status => CatalogStatus.current;
  @override
  QuestCatalogView? get questView => null;

  void changed() => notifyListeners();
}

/// A hand-written progress store that records what the controller asks of it.
class _Access extends ChangeNotifier implements LocalProgressAccess {
  @override
  bool loaded = true;
  @override
  String? loadError;
  @override
  int progressRevision = 0;
  @override
  final Map<GameMode, ProgressWipe> wipes = {};
  @override
  final Set<GameMode> unavailableModes = {};

  final Map<ProgressTarget, ProgressEvent> heads = {};
  final Map<String, ProgressEvent> events = {};
  final Map<String, ProgressValue> previous = {};
  final writes = <(ProgressTarget, ProgressValue)>[];
  final undone = <String>[];
  ProgressTarget? failTarget;
  Future<void>? nextRead;
  int _nextId = 0;

  void addWipe([GameMode mode = _mode]) {
    wipes[mode] = ProgressWipe(
      mode: mode,
      cycleId: 'cycle',
      startDate: DateTime(2026, 11, 1),
      lastFolder: null,
      updatedAtMs: 0,
    );
    notifyListeners();
  }

  ProgressEvent seed(
    ProgressTarget target,
    ProgressValue value, {
    ProgressSource source = ProgressSource.manual,
    String? undoOf,
    GameMode mode = _mode,
  }) {
    if (!wipes.containsKey(mode)) addWipe(mode);
    final event = ProgressEvent(
      eventId: 'event-${_nextId++}',
      deviceId: 'device',
      occurredAtMs: _nextId,
      scope: wipes[mode]!.scope,
      source: source,
      target: target,
      value: value,
      undoOf: undoOf,
    );
    previous[event.eventId] = heads[target]?.value ?? const ProgressUnset();
    heads[target] = event;
    events[event.eventId] = event;
    return event;
  }

  void makeUnavailable(GameMode mode) {
    unavailableModes.add(mode);
    _changed();
  }

  void _changed() {
    progressRevision++;
    notifyListeners();
  }

  @override
  Future<ProgressResult<LocalProgressSnapshot>> readCurrent(
    GameMode mode,
  ) async {
    final gate = nextRead;
    nextRead = null;
    if (gate != null) await gate;
    return ProgressSuccess(
      LocalProgressSnapshot(scope: wipes[mode]?.scope, winners: Map.of(heads)),
    );
  }

  @override
  Future<ProgressResult<ProgressEvent>> appendManual(
    GameMode mode,
    ProgressTarget target,
    ProgressValue value, {
    ProgressWriteFence? fence,
  }) async {
    writes.add((target, value));
    if (target == failTarget) {
      return const ProgressFailure(ProgressStorageFailure('disk full'));
    }
    final event = seed(target, value);
    _changed();
    return ProgressSuccess(event);
  }

  @override
  Future<ProgressResult<ProgressEvent>> undo(
    GameMode mode,
    String cycleId,
    String targetEventId, {
    ProgressWriteFence? fence,
    QuestUndoAnchor? questUndo,
  }) async {
    undone.add(targetEventId);
    final target = events[targetEventId]!;
    final event = seed(
      target.target,
      previous[targetEventId]!,
      undoOf: targetEventId,
    );
    _changed();
    return ProgressSuccess(event);
  }

  @override
  Future<ProgressResult<ProgressEvent>> redo(
    GameMode mode,
    String cycleId,
    String undoEventId, {
    ProgressWriteFence? fence,
    QuestUndoAnchor? questUndo,
  }) async {
    final original = events[events[undoEventId]!.undoOf]!;
    final event = seed(original.target, original.value);
    _changed();
    return ProgressSuccess(event);
  }
}

class _Rig {
  _Rig({List<CatalogTask>? tasks, bool catalog = true})
    : catalog = _Catalog(tasks ?? _tasks(), available: catalog) {
    controller = ManualProgressController(access: access, reader: reader);
  }

  final _Access access = _Access();
  final _Catalog catalog;
  late final reader = ProgressReader(access: access, catalog: catalog);
  late final ManualProgressController controller;

  void start(String taskId) => access.seed(
    _taskState(taskId),
    const ProgressTaskState(ProgressTaskStatus.started),
  );

  void dispose() {
    controller.dispose();
    reader.dispose();
    access.dispose();
    catalog.dispose();
  }
}

List<CatalogTask> _tasks() => [
  CatalogTask(
    id: 'alpha',
    name: 'Alpha',
    traderId: 'prapor',
    objectives: [
      TaskObjective(id: 'visit', description: 'Visit the dorms'),
      TaskObjective(
        id: 'scavs',
        description: 'Eliminate Scavs on Customs',
        count: 5,
      ),
      TaskObjective(id: 'bonus', description: 'Find the key', optional: true),
      TaskObjective(id: 'both', description: 'Plant the beacon'),
    ],
  ),
  CatalogTask(
    id: 'beta',
    name: 'Beta',
    traderId: 'mechanic',
    objectives: [
      TaskObjective(id: 'both', description: 'Plant the beacon'),
      TaskObjective(id: 'bare', rawType: 'findQuestItem'),
    ],
  ),
  CatalogTask(id: 'gamma', name: 'Gamma', traderId: 'prapor'),
];

ProgressTarget _count(String id) => ProgressTarget(
  kind: ProgressEntityKind.objective,
  id: id,
  field: ProgressField.count,
);

ProgressTarget _complete(String id) => ProgressTarget(
  kind: ProgressEntityKind.objective,
  id: id,
  field: ProgressField.complete,
);

Finder _objective(String task, String id) =>
    find.byKey(ValueKey('quest-objective-$task-$id'));
Finder _tick(String task, String id) =>
    find.byKey(ValueKey('quest-tick-$task-$id'));
Finder _plus(String task, String id) =>
    find.byKey(ValueKey('quest-plus-$task-$id'));
Finder _minus(String task, String id) =>
    find.byKey(ValueKey('quest-minus-$task-$id'));
Finder _undo(String task, String id) =>
    find.byKey(ValueKey('quest-undo-$task-$id'));
Finder _within(Finder row, String text) =>
    find.descendant(of: row, matching: find.text(text));

Finder get _anyControl => find.byWidgetPredicate(
  (widget) => switch (widget.key) {
    ValueKey<String>(:final value) =>
      value.startsWith('quest-tick-') ||
          value.startsWith('quest-plus-') ||
          value.startsWith('quest-minus-') ||
          value.startsWith('quest-undo-'),
    _ => false,
  },
);

Future<void> _pump(
  WidgetTester tester,
  _Rig rig, {
  Map<String, Set<String>>? objectivesByTask,
  PictureCache? pictures,
}) async {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(rig.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: blackgridTheme(Brightness.dark),
      home: Scaffold(
        body: SingleChildScrollView(
          child: QuestsSection(
            controller: rig.controller,
            pictures: pictures,
            objectivesByTask:
                objectivesByTask ??
                {
                  for (final task
                      in rig.catalog.snapshot?.progressCatalog?.tasks ??
                          const <CatalogTask>[])
                    task.id: {
                      for (final objective in task.objectives) objective.id,
                    },
                },
            inventory: QuestMapInventory.ready,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

bool _done(WidgetTester tester, String task, String id) => find
    .descendant(of: _tick(task, id), matching: find.byType(EmberIcon))
    .evaluate()
    .isNotEmpty;

void main() {
  testWidgets(
    'a Map quest skeleton reserves the height of a one-objective block',
    (tester) async {
      final rig = _Rig()..start('alpha');
      const objectives = {
        'alpha': {'visit'},
      };
      await _pump(tester, rig, objectivesByTask: objectives);
      final loaded = tester
          .getSize(find.byKey(const ValueKey('quest-task-alpha')))
          .height;
      await tester.pumpWidget(
        MaterialApp(
          theme: blackgridTheme(Brightness.dark),
          home: Scaffold(
            body: QuestsSection(
              controller: rig.controller,
              objectivesByTask: objectives,
              inventory: QuestMapInventory.loading,
            ),
          ),
        ),
      );
      final rows = find
          .ancestor(
            of: find.text('Loading map data…'),
            matching: find.byType(Column),
          )
          .first;
      final row = find.descendant(of: rows, matching: find.byType(Row)).first;
      expect(tester.getSize(row).height, loaded);
    },
  );

  testWidgets(
    'the Map checklist names the Started state and requests its trader portrait',
    (tester) async {
      final rig = _Rig()..start('alpha');
      final cache = FakeItemIconCache();
      await _pump(tester, rig, pictures: cache);
      expect(cache.traderAcquires, [('prapor', _praporPortrait)]);
      final row = find.byKey(const ValueKey('quest-task-alpha'));
      expect(
        find.descendant(of: row, matching: find.byType(TraderBadge)),
        findsOneWidget,
      );
      expect(_within(row, 'Started'), findsOneWidget);
      expect(
        find.descendant(
          of: row,
          matching: find.byKey(const ValueKey('trader-badge-ring')),
        ),
        findsOneWidget,
      );
    },
  );
  testWidgets('a bound map with no matches does not fall back to other maps', (
    tester,
  ) async {
    final rig = _Rig()..start('alpha');
    await _pump(tester, rig, objectivesByTask: const {});
    expect(find.text('No quest objectives on this map'), findsOneWidget);
    expect(find.text('Alpha'), findsNothing);
    expect(_anyControl, findsNothing);
  });

  testWidgets('finishing the listed objectives does not finish the task', (
    tester,
  ) async {
    final rig = _Rig()..start('alpha');
    await _pump(
      tester,
      rig,
      objectivesByTask: const {
        'alpha': {'visit'},
      },
    );
    await tester.tap(_tick('alpha', 'visit'));
    await tester.pumpAndSettle();
    expect(_done(tester, 'alpha', 'visit'), isTrue);
    expect(_objective('alpha', 'scavs'), findsNothing);
    expect(rig.access.writes, [
      (_complete('visit'), const ProgressBoolean(true)),
    ]);
  });

  testWidgets('a shared objective updates under both mapped tasks', (
    tester,
  ) async {
    final rig = _Rig()
      ..start('alpha')
      ..start('beta');
    await _pump(
      tester,
      rig,
      objectivesByTask: const {
        'alpha': {'both'},
        'beta': {'both'},
      },
    );
    await tester.tap(_tick('alpha', 'both'));
    await tester.pumpAndSettle();
    expect(_done(tester, 'alpha', 'both'), isTrue);
    expect(_done(tester, 'beta', 'both'), isTrue);
    expect(_objective('alpha', 'visit'), findsNothing);
    expect(_objective('beta', 'bare'), findsNothing);
  });

  testWidgets('changing mode replaces the active checklist and its values', (
    tester,
  ) async {
    final rig = _Rig()..start('alpha');
    await _pump(
      tester,
      rig,
      objectivesByTask: const {
        'alpha': {'visit'},
        'beta': {'both'},
      },
    );
    expect(_objective('alpha', 'visit'), findsOneWidget);
    expect(_objective('beta', 'both'), findsNothing);

    final release = Completer<void>();
    rig.access.heads.clear();
    rig.access.seed(
      _taskState('beta'),
      const ProgressTaskState(ProgressTaskStatus.started),
      mode: GameMode.pve,
    );
    rig.access.seed(
      _complete('both'),
      const ProgressBoolean(true),
      mode: GameMode.pve,
    );
    final saved = rig.catalog.snapshot!;
    rig.catalog.mode = GameMode.pve;
    rig.catalog.snapshot = CatalogSnapshot(
      mode: GameMode.pve,
      revision: saved.revision,
      observedAt: saved.observedAt,
      items: saved.items,
      traders: saved.traders,
      requirements: saved.requirements,
      progressCatalog: saved.progressCatalog,
    );
    rig.access.nextRead = release.future;
    rig.catalog.changed();
    await tester.pump();
    expect(_anyControl, findsNothing);
    release.complete();
    await tester.pumpAndSettle();
    expect(_objective('alpha', 'visit'), findsNothing);
    expect(_done(tester, 'beta', 'both'), isTrue);
    expect(_objective('beta', 'bare'), findsNothing);
  });

  testWidgets('no started quest shows how to start one', (tester) async {
    final rig = _Rig();
    await _pump(tester, rig);

    expect(find.textContaining('No quest is started'), findsOneWidget);
    expect(find.textContaining('Your progress'), findsOneWidget);
    expect(_anyControl, findsNothing);
  });

  testWidgets(
    'an objective without a description shows its type and keeps its controls',
    (tester) async {
      final rig = _Rig()..start('beta');
      await _pump(tester, rig);

      expect(_within(_objective('beta', 'bare'), 'findQuestItem'), findsOne);
      final tick = tester.widget<IconButton>(_tick('beta', 'bare'));
      expect(tick.onPressed, isNotNull);
    },
  );

  testWidgets(
    'without a task catalog Quests shows the reason and no controls',
    (tester) async {
      final rig = _Rig(catalog: false)..start('alpha');
      await _pump(tester, rig);

      expect(
        find.textContaining('Quest data is not available'),
        findsOneWidget,
      );
      expect(find.text('Alpha'), findsNothing);
      expect(_anyControl, findsNothing);
      expect(rig.access.writes, isEmpty);
    },
  );

  testWidgets('an unavailable wipe shows its reason and no controls', (
    tester,
  ) async {
    final rig = _Rig()..start('alpha');
    rig.access.makeUnavailable(_mode);
    await _pump(tester, rig);

    expect(find.text(rig.controller.disabledReason!), findsOneWidget);
    expect(_anyControl, findsNothing);
    expect(rig.access.writes, isEmpty);
  });

  testWidgets('mapped tasks show only their matched objectives and counts', (
    tester,
  ) async {
    final rig = _Rig()
      ..start('alpha')
      ..start('beta');
    rig.access.seed(_count('scavs'), const ProgressInteger(3));
    await _pump(
      tester,
      rig,
      objectivesByTask: const {
        'alpha': {'scavs', 'bonus', 'both'},
        'beta': {'both'},
      },
    );

    expect(find.text('Gamma'), findsNothing, reason: 'not started');
    expect(
      tester.getTopLeft(find.text('Beta')).dy,
      lessThan(tester.getTopLeft(find.text('Alpha')).dy),
    );
    final scavs = _objective('alpha', 'scavs');
    expect(_within(scavs, 'Eliminate Scavs on Customs'), findsOneWidget);
    expect(_within(scavs, '3/5'), findsOneWidget);
    expect(_done(tester, 'alpha', 'scavs'), isFalse);
    expect(_objective('alpha', 'visit'), findsNothing);
    expect(_within(_objective('alpha', 'bonus'), 'Optional'), findsOneWidget);
    expect(find.text('On this map'), findsNothing);
    expect(find.textContaining('Beta'), findsWidgets);
    expect(
      find.descendant(
        of: _objective('alpha', 'both'),
        matching: find.textContaining('Beta'),
      ),
      findsOneWidget,
      reason: 'the shared objective names the other task',
    );
  });

  testWidgets('large objective counts group without changing the step', (
    tester,
  ) async {
    final rig = _Rig(
      tasks: [
        CatalogTask(
          id: 'alpha',
          name: 'Alpha',
          traderId: 'prapor',
          objectives: [
            TaskObjective(
              id: 'scavs',
              description: 'Eliminate Scavs',
              count: 2400,
            ),
          ],
        ),
      ],
    )..start('alpha');
    rig.access.seed(_count('scavs'), const ProgressInteger(1234));
    await _pump(tester, rig);

    final row = _objective('alpha', 'scavs');
    expect(_within(row, '1,234/2,400'), findsOneWidget);
    await tester.tap(_plus('alpha', 'scavs'));
    await tester.pumpAndSettle();
    expect(_within(row, '1,235/2,400'), findsOneWidget);
  });

  testWidgets('the first progress read does not look like an empty checklist', (
    tester,
  ) async {
    final rig = _Rig()..start('alpha');
    final read = Completer<void>();
    rig.access.nextRead = read.future;
    try {
      await _pump(tester, rig);
      expect(find.text('Loading local progress…'), findsOneWidget);
      expect(find.text('No quest is started.'), findsNothing);
    } finally {
      read.complete();
    }
    await tester.pumpAndSettle();
    expect(_objective('alpha', 'visit'), findsOneWidget);
  });

  testWidgets(
    'the checklist stays mounted and focused during an objective reread',
    (tester) async {
      final rig = _Rig()..start('alpha');
      await _pump(tester, rig);
      final row = _objective('alpha', 'visit');
      final element = tester.element(row);
      final focus = Focus.of(
        tester.element(
          find.descendant(
            of: _tick('alpha', 'scavs'),
            matching: find.byType(Container),
          ),
        ),
      );
      focus.requestFocus();
      await tester.pump();
      expect(focus.hasPrimaryFocus, isTrue);

      final read = Completer<void>();
      rig.access.nextRead = read.future;
      try {
        tester.widget<IconButton>(_tick('alpha', 'visit')).onPressed!();
        await tester.pump();
        expect(rig.controller.loading, isTrue);
        expect(row, findsOneWidget);
        expect(tester.element(row), same(element));
        expect(focus.hasPrimaryFocus, isTrue);
        expect(find.text('Loading local progress…'), findsNothing);
      } finally {
        read.complete();
      }
      await tester.pumpAndSettle();
      expect(_done(tester, 'alpha', 'visit'), isTrue);
    },
  );

  testWidgets('tick, plus, minus and Undo reach the controller', (
    tester,
  ) async {
    final rig = _Rig()..start('alpha');
    rig.access.seed(_count('scavs'), const ProgressInteger(2));
    await _pump(tester, rig);

    await tester.tap(_tick('alpha', 'visit'));
    await tester.pumpAndSettle();
    expect(rig.access.writes.last, (
      _complete('visit'),
      const ProgressBoolean(true),
    ));
    expect(_done(tester, 'alpha', 'visit'), isTrue);

    await tester.tap(_plus('alpha', 'scavs'));
    await tester.pumpAndSettle();
    expect(rig.access.writes.last, (_count('scavs'), const ProgressInteger(3)));
    expect(_within(_objective('alpha', 'scavs'), '3/5'), findsOneWidget);

    await tester.tap(_minus('alpha', 'scavs'));
    await tester.pumpAndSettle();
    expect(rig.access.writes.last, (_count('scavs'), const ProgressInteger(2)));

    await tester.tap(_tick('alpha', 'scavs'));
    await tester.pumpAndSettle();
    expect(rig.access.writes.last, (_count('scavs'), const ProgressInteger(5)));
    expect(_done(tester, 'alpha', 'scavs'), isTrue);
    expect(rig.access.writes, hasLength(4));

    expect(_within(_objective('alpha', 'visit'), 'Undo'), findsOneWidget);
    await tester.tap(_undo('alpha', 'visit'));
    await tester.pumpAndSettle();
    expect(rig.access.undone, hasLength(1));
    expect(_done(tester, 'alpha', 'visit'), isFalse);
    expect(_within(_objective('alpha', 'visit'), 'Redo'), findsOneWidget);
  });

  testWidgets('a failed entry shows its reason on the objective row', (
    tester,
  ) async {
    final rig = _Rig()..start('alpha');
    rig.access.failTarget = _complete('visit');
    await _pump(tester, rig);

    await tester.tap(_tick('alpha', 'visit'));
    await tester.pumpAndSettle();

    expect(_within(_objective('alpha', 'visit'), 'disk full'), findsOneWidget);
    expect(_done(tester, 'alpha', 'visit'), isFalse);
  });
}
