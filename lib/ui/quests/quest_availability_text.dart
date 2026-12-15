import 'package:targrid_progress/targrid_progress.dart';

import '../../application/quest_state_projection.dart';
import '../../domain/local_progress.dart';
import '../../domain/number_text.dart';

/// Describes the winner without mistaking displayed availability for a record.
String questRecordedSummary(QuestReadState state) {
  final word = switch (state.recordedState) {
    ProgressTaskStatus.started => QuestDisplayState.active.word,
    ProgressTaskStatus.finished => QuestDisplayState.done.word,
    ProgressTaskStatus.failed => QuestDisplayState.failed.word,
    null => 'Unknown',
  };
  return switch (state.source) {
    ProgressSource.log => '$word · From game logs',
    ProgressSource.manual => '$word · Set by hand',
    null => word,
  };
}

/// Names a group status only when it is separate from the recorded state.
String? questEntryWord(QuestReadState state) => switch (state.displayState) {
  final display?
      when display == QuestDisplayState.available ||
          display == QuestDisplayState.locked =>
    display.word,
  _ => null,
};

/// Labels checked blockers before unchecked facts, optionally for a Tree node.
Iterable<String> questLockReasons(
  QuestStateProjection projection,
  QuestReadState state, {
  bool compact = false,
}) sync* {
  if (state.group != QuestStatusGroup.locked) return;
  final availability = state.availability;
  if (availability == null) {
    yield compact ? 'Progress unavailable' : projection.unavailableReason!;
    return;
  }
  String? trader(String id) {
    final name = projection.traders[id]?.name;
    return name == id ? null : name;
  }

  String? quest(String id) {
    final name = projection.byId[id]?.task.name;
    return name == id ? null : name;
  }

  for (final (:checked, :unchecked) in _orderedLockFacts(availability)) {
    if (checked != null) {
      yield compact
          ? _compactChecked(checked, trader, quest)
          : checkedQuestReason(
              checked,
              trader: trader,
              quest: quest,
              loyalty: (id) => projection.loyaltyByTrader[id]?.currentLevel,
            );
    } else {
      yield compact
          ? _compactUnchecked(unchecked!, trader, quest)
          : uncheckedQuestReason(unchecked!, trader: trader, quest: quest);
    }
  }
}

Iterable<({CheckedReason? checked, UncheckedReason? unchecked})>
_orderedLockFacts(TaskAvailability availability) sync* {
  for (final reason in availability.checked) {
    yield (checked: reason, unchecked: null);
  }
  for (final reason in availability.unchecked) {
    yield (checked: null, unchecked: reason);
  }
}

/// Headings for counts of quests with the same primary lock reason.
enum QuestLockBucket {
  playerLevel('Need a higher level'),
  traderLevel('Need a trader level'),
  prerequisite('Prerequisite quests'),
  alternative('Blocked by another quest'),
  faction('Other faction'),
  mode('Other game mode'),
  edition('Other game edition'),
  playerLevelUnchecked('Player level unchecked'),
  traderLevelUnchecked('Trader level unchecked'),
  standing('Standing unchecked'),
  prerequisiteUnchecked('Prerequisites unchecked'),
  alternativeUnchecked('Alternative quests unchecked'),
  factionUnchecked('Faction unchecked'),
  editionUnchecked('Edition unchecked'),
  dialogue('Talk to a trader'),
  delay('Wait unchecked'),
  condition('In-game condition unchecked'),
  prestige('Prestige unchecked'),
  other('Other requirements unchecked');

  const QuestLockBucket(this.label);

  /// The summary label for this kind of lock.
  final String label;
}

/// Classifies the same first lock reason shown in List and Tree.
QuestLockBucket? questPrimaryLockBucket(QuestReadState state) {
  final availability = state.availability;
  if (state.group != QuestStatusGroup.locked || availability == null) {
    return null;
  }
  final (:checked, :unchecked) = _orderedLockFacts(availability).first;
  if (checked != null) {
    return switch (checked) {
      Finished() || Failed() => null,
      LevelTooLow() => QuestLockBucket.playerLevel,
      LoyaltyTooLow() => QuestLockBucket.traderLevel,
      PrerequisiteNotMet() => QuestLockBucket.prerequisite,
      AlternativeTaken() ||
      AlternativeAccepted() => QuestLockBucket.alternative,
      WrongFaction() => QuestLockBucket.faction,
      WrongGameMode() => QuestLockBucket.mode,
      EditionNotPermitted() => QuestLockBucket.edition,
    };
  }
  return switch (unchecked!) {
    LevelUnset() ||
    LevelRequirementUnknown() => QuestLockBucket.playerLevelUnchecked,
    LoyaltyUnset() ||
    LoyaltyRequirementUnknown() ||
    TraderRequirementsUnknown() => QuestLockBucket.traderLevelUnchecked,
    ReputationRequirement() => QuestLockBucket.standing,
    PrerequisitesUnknown() ||
    PrerequisiteStatusUnknown() ||
    ActivePrerequisiteFinished() => QuestLockBucket.prerequisiteUnchecked,
    AlternativesUnknown() ||
    AlternativeStatusUnknown() => QuestLockBucket.alternativeUnchecked,
    FactionUnset() || FactionUnknown() => QuestLockBucket.factionUnchecked,
    EditionUnset() || EditionUnrecognised() => QuestLockBucket.editionUnchecked,
    TraderDialogue() => QuestLockBucket.dialogue,
    AvailabilityDelay() || AvailabilityDelayUnknown() => QuestLockBucket.delay,
    GlobalVariable() => QuestLockBucket.condition,
    PrestigeRequired() => QuestLockBucket.prestige,
    OtherRequirementUnknownType() ||
    OtherRequirementsUnknown() => QuestLockBucket.other,
  };
}

String _compactChecked(
  CheckedReason reason,
  String? Function(String) trader,
  String? Function(String) quest,
) => switch (reason) {
  Finished() => 'Finished',
  Failed() => 'Failed',
  LevelTooLow(:final required) => 'Level ${formatCount(required)}',
  LoyaltyTooLow(:final traderId, :final comparison, :final required) =>
    _compactLoyalty(trader(traderId), comparison, required),
  PrerequisiteNotMet(:final taskId, :final needed) =>
    '${_prerequisiteAction(needed)} ${quest(taskId) ?? 'a prerequisite'}',
  AlternativeTaken(:final taskId) || AlternativeAccepted(:final taskId) =>
    'Blocked by ${quest(taskId) ?? 'another quest'}',
  WrongFaction(:final required) => '${required.name.toUpperCase()} only',
  WrongGameMode() => 'Other game mode',
  EditionNotPermitted() => 'Other edition',
};

String _prerequisiteAction(Set<TaskStatus> needed) {
  if (needed.contains(TaskStatus.active)) return 'Start';
  if (!needed.contains(TaskStatus.failed)) return 'After';
  return needed.contains(TaskStatus.complete) ? 'Finish or fail' : 'Fail';
}

String _compactUnchecked(
  UncheckedReason reason,
  String? Function(String) trader,
  String? Function(String) quest,
) => switch (reason) {
  LevelUnset(:final required) => 'Level ${formatCount(required)}',
  LevelRequirementUnknown() => 'Level unknown',
  LoyaltyUnset(:final traderId, :final comparison, :final required) =>
    _compactLoyalty(trader(traderId), comparison, required),
  LoyaltyRequirementUnknown() => 'Loyalty unknown',
  TraderRequirementsUnknown() => 'Trader gates unknown',
  ReputationRequirement(:final traderId) =>
    'Standing: ${trader(traderId) ?? 'trader'}',
  PrerequisitesUnknown() => 'Prerequisites unknown',
  PrerequisiteStatusUnknown(:final taskId) =>
    'Check ${quest(taskId) ?? 'prerequisite'}',
  ActivePrerequisiteFinished(:final taskId) =>
    'Check ${quest(taskId) ?? 'active prerequisite'}',
  AlternativesUnknown() => 'Alternatives unknown',
  AlternativeStatusUnknown(:final taskId) =>
    'Check ${quest(taskId) ?? 'alternative'}',
  FactionUnset(:final required) => '${required.name.toUpperCase()} only',
  FactionUnknown() => 'Faction unknown',
  EditionUnset() || EditionUnrecognised() => 'Edition unchecked',
  GlobalVariable() => 'Game condition unchecked',
  TraderDialogue(:final traderIds) =>
    traderIds != null && traderIds.length == 1
        ? 'Talk to ${trader(traderIds.single) ?? 'trader'}'
        : 'Trader dialogue',
  OtherRequirementUnknownType() ||
  OtherRequirementsUnknown() => 'Other gates unknown',
  AvailabilityDelay() => 'Wait unchecked',
  AvailabilityDelayUnknown() => 'Wait unknown',
  PrestigeRequired() => 'Prestige unchecked',
};

String _compactLoyalty(String? trader, Comparison comparison, num level) {
  final operator = switch (comparison) {
    Comparison.atLeast || Comparison.unknown => '',
    Comparison.greaterThan => '>',
    Comparison.atMost => '≤',
    Comparison.lessThan => '<',
    Comparison.equal => '=',
  };
  return '${trader ?? 'Trader'} LL$operator${formatCount(level)}';
}

/// Describes a checked task result without exposing catalog identifiers.
String checkedQuestReason(
  CheckedReason reason, {
  required String? Function(String) trader,
  required String? Function(String) quest,
  int? Function(String)? loyalty,
}) => switch (reason) {
  Finished() => 'Quest finished.',
  Failed() => 'Quest failed.',
  LevelTooLow(:final required, :final actual) =>
    'Requires player level ${formatCount(required)}. Your level is ${formatCount(actual)}.',
  LoyaltyTooLow(:final traderId, :final comparison, :final required) =>
    'Requires ${_loyalty(trader(traderId), comparison, required)}.${_yourLoyalty(loyalty?.call(traderId))}',
  PrerequisiteNotMet(:final taskId, :final needed) =>
    'Requires ${quest(taskId) ?? 'a prerequisite quest'} ${needed.map(_status).join(' or ')}.',
  AlternativeTaken(:final taskId) =>
    'Blocked by ${quest(taskId) ?? 'another quest'}.',
  AlternativeAccepted(:final taskId) =>
    'Starting ${quest(taskId) ?? 'another quest'} locks this choice.',
  WrongFaction(:final required) =>
    'Requires the ${required.name.toUpperCase()} faction.',
  WrongGameMode() => 'Not available in this game mode.',
  EditionNotPermitted() => 'Not available in your game edition.',
};

/// Describes what the availability rules could not verify.
String uncheckedQuestReason(
  UncheckedReason reason, {
  required String? Function(String) trader,
  required String? Function(String) quest,
}) => switch (reason) {
  LevelUnset(:final required) =>
    'Needs player level ${formatCount(required)}. Your level is unknown.',
  LevelRequirementUnknown() => 'The required player level is unknown.',
  LoyaltyUnset(:final traderId, :final comparison, :final required) =>
    'Needs ${_loyalty(trader(traderId), comparison, required)}. Your loyalty is unchecked.',
  LoyaltyRequirementUnknown(:final traderId) =>
    'The loyalty requirement for ${trader(traderId) ?? 'this trader'} is unknown.',
  TraderRequirementsUnknown() => 'Trader requirements are unknown.',
  ReputationRequirement(:final traderId) =>
    'Standing with ${trader(traderId) ?? 'the required trader'} is unchecked.',
  PrerequisitesUnknown() => 'Prerequisite quests are unknown.',
  PrerequisiteStatusUnknown(:final taskId) =>
    'The status needed for ${quest(taskId) ?? 'a prerequisite quest'} is unknown.',
  ActivePrerequisiteFinished(:final taskId) =>
    'Cannot check whether ${quest(taskId) ?? 'a finished prerequisite'} opened this quest while active.',
  AlternativesUnknown() => 'Alternative quests are unknown.',
  AlternativeStatusUnknown(:final taskId) =>
    'Cannot check whether ${quest(taskId) ?? 'another quest'} locks this choice.',
  FactionUnset(:final required) =>
    'Needs the ${required.name.toUpperCase()} faction. Your faction is unknown.',
  FactionUnknown() => 'The required faction is unknown.',
  EditionUnset() => 'Your game edition is unknown.',
  EditionUnrecognised() => 'Your recorded game edition could not be checked.',
  GlobalVariable() => 'An in-game condition could not be checked.',
  TraderDialogue(:final traderIds) => _dialogue(traderIds, trader),
  OtherRequirementUnknownType() ||
  OtherRequirementsUnknown() => 'Other quest requirements are unknown.',
  AvailabilityDelay() => 'The quest has a wait that Targrid cannot check.',
  AvailabilityDelayUnknown() => 'The wait before this quest opens is unknown.',
  PrestigeRequired() => 'The prestige requirement is unchecked.',
};

String _dialogue(List<String>? ids, String? Function(String) trader) {
  final names = ids?.map(trader).nonNulls.toSet() ?? const <String>{};
  return 'Talk to ${names.isEmpty ? 'the trader' : names.join(' or ')} to check this quest.';
}

String _loyalty(String? trader, Comparison comparison, num level) {
  final comparisonText = switch (comparison) {
    Comparison.atLeast => 'at least ',
    Comparison.greaterThan => 'above ',
    Comparison.atMost => 'at most ',
    Comparison.lessThan => 'below ',
    Comparison.equal => 'exactly ',
    Comparison.unknown => '',
  };
  return '${trader ?? 'trader'} loyalty $comparisonText${formatCount(level)}';
}

String _yourLoyalty(int? level) =>
    level == null ? '' : ' Your loyalty is ${formatCount(level)}.';

String _status(TaskStatus status) => switch (status) {
  TaskStatus.active => 'active',
  TaskStatus.complete => 'finished',
  TaskStatus.failed => 'failed',
  TaskStatus.unknown => 'in the required state',
};
