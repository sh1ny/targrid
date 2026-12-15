import 'package:targrid/domain/catalog.dart';
import 'package:targrid_progress/targrid_progress.dart';

import 'quest_test_rig.dart';

final traders = [
  CatalogTraderLevels(id: 'therapist', name: 'Therapist'),
  CatalogTraderLevels(id: 'mechanic', name: 'Mechanic'),
];

final marker = CatalogItem(
  id: 'marker',
  name: 'MS2000 marker',
  shortName: 'MS2000',
  normalizedName: 'ms2000-marker',
);

CatalogTask quest(
  String id, {
  String? name,
  String? trader = 'therapist',
  List<TaskPrerequisite>? prerequisites = const [],
  List<CatalogItemReward>? start = const [],
  List<CatalogItemReward>? finish = const [],
  bool? kappa,
  bool? lightkeeper,
}) => CatalogTask(
  id: id,
  name: name ?? id,
  traderId: trader,
  prerequisites: prerequisites,
  startItemRewards: start,
  finishItemRewards: finish,
  kappaRequired: kappa,
  lightkeeperRequired: lightkeeper,
);

TaskPrerequisite needs(
  String id, [
  List<TaskStatus>? statuses = const [TaskStatus.complete],
]) => TaskPrerequisite(taskId: id, statuses: statuses);

CatalogSnapshot questScopeFixture({
  bool hasKappa = true,
  bool hasKnownParents = true,
}) {
  const reward = [CatalogItemReward(itemId: 'marker', quantity: 1)];
  return questSnapshot(
    traders: traders,
    items: [marker],
    tasks: [
      quest('root', kappa: false),
      quest('parent', prerequisites: hasKnownParents ? [needs('root')] : null),
      quest(
        'target',
        trader: 'mechanic',
        kappa: hasKappa,
        finish: reward,
        prerequisites: [needs('parent')],
      ),
      quest(
        'next',
        trader: 'mechanic',
        kappa: false,
        prerequisites: [needs('target'), needs('unrelated')],
      ),
      quest('unrelated', finish: reward),
      quest('isolated', kappa: false),
      quest(
        'unchecked',
        trader: 'missing-trader',
        kappa: false,
        prerequisites: null,
      ),
    ],
  );
}
