import 'package:targrid_progress/targrid_progress.dart';

const listWoodsSourceId = '5704e3c2d2720bac5b8b4567';

CatalogTask listQuest(
  String id, {
  String? name,
  String? trader = 'therapist',
  int level = 0,
  bool? kappa = false,
  String? mapId,
  List<TaskObjective> objectives = const [],
  List<TaskPrerequisite> prerequisites = const [],
  List<TraderRequirement> traderRequirements = const [],
  bool? restartable,
  String? pictureLink,
}) => CatalogTask(
  id: id,
  name: name ?? id,
  traderId: trader,
  minPlayerLevel: level,
  kappaRequired: kappa,
  lightkeeperRequired: false,
  mapId: mapId,
  objectives: objectives,
  prerequisites: prerequisites,
  traderRequirements: traderRequirements,
  restartable: restartable,
  otherRequirements: const [],
  alternatives: const [],
  availableDelaySecondsMin: 0,
  availableDelaySecondsMax: 0,
  faction: TaskFaction.any,
  pictureLink: pictureLink,
);
