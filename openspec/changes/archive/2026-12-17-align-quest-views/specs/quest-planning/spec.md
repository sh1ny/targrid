## ADDED Requirements

### Requirement: Progress distinguishes met level from unchecked standing
Progress SHALL show matched goal cards side by side when space allows and stack them otherwise, with trader loyalty in a separate panel. It SHALL show when the recorded player level meets the next loyalty threshold. Standing SHALL remain unchecked, with a dashed tag rather than a tick. A zero unchecked goal-flag count SHALL be omitted without changing the meaning of the finished count.

#### Scenario: Recorded level meets next loyalty requirement
- **WHEN** a trader's next loyalty requires a level the player has reached
- **THEN** a green tick identifies the level requirement alone; the standing requirement remains unchecked

#### Scenario: Level is below the requirement or unknown
- **WHEN** the current player level is below the requirement or absent
- **THEN** the level does not receive a met tick and absent values are not shown as zero

#### Scenario: Lightkeeper requirements unavailable
- **WHEN** the current catalog does not identify Lightkeeper's requirements
- **THEN** the card explains that the requirements are unavailable and still offers the existing manual access control

## MODIFIED Requirements

### Requirement: Next-raid suggestions rank explicit objective maps

The recommendation SHALL count each Active or confirmed Available quest once per exact known map with a required objective that is not recorded complete. Unknown or ambiguous map IDs SHALL NOT count and SHALL NOT be resolved by display name. It SHALL rank by total, then Active quests, then fixed map order. It SHALL separate Active quests from quests to pick up, naming known traders. It SHALL NOT predict raid time or certify inventory, completion or turn-in.

#### Scenario: Rank stable maps by unique quests
- **WHEN** a map has several remaining objectives from the same quest, and two maps tie on distinct eligible quests
- **THEN** each quest contributes once per map, the map with more Active quests ranks higher, and a remaining tie follows fixed map order regardless of catalog order
- **AND** the top suggestion and alternates distinguish Active quests from confirmed Available quests and identify known pickup traders

#### Scenario: Missing evidence and empty suggestions
- **WHEN** there is no eligible quest with an explicit, resolvable objective map and an objective not recorded complete
- **THEN** the suggestion row is absent and no fallback map is chosen
- **AND** quests with unchecked entry gates, objectives with no known map, any-map objectives, and completed objectives do not contribute to any map

#### Scenario: Catalog lists a map without a pin
- **WHEN** an eligible quest has an unfinished objective with a known map but no positional marker, and another quest has only a quest-level map
- **THEN** the first quest can count on its objective map and the second does not count on the strength of the quest-level map alone

#### Scenario: Only required objectives count
- **WHEN** one eligible quest has a required objective with no recorded progress and a known map, and other eligible quests have only optional or unknown-optional objectives there
- **THEN** only the quest with the required objective counts on the map

#### Scenario: Card names the unavailable input
- **WHEN** map identities or current progress is loading or unreadable
- **THEN** the card names the input and distinguishes loading from unreadable, instead of saying there is no suggestion
- **AND** if the List already explains the same failure, the card does not repeat the explanation or recovery action

#### Scenario: Refresh keeps an eligible result
- **WHEN** a refresh keeps usable map identities and current progress in the same scope
- **THEN** the card keeps its current suggestion instead of showing a checking state
