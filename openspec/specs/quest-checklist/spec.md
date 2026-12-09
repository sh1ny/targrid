# quest-checklist Specification

## Purpose
Lets the player see the quests they have started in the current game mode, record objective progress as local manual events, and have the map's quest markers follow that progress.

## Requirements

### Requirement: Quests lists the mode's started tasks
The Map inspector's Raid tab SHALL list started tasks of the effective mode's catalog and active wipe only when at least one of their objectives has a quest item or quest objective marker on the selected map. Map association SHALL use both the task ID and objective ID carried by the current map's marker inventory, regardless of floor, search, viewport, or marker visibility. Multiple positions for one objective SHALL NOT duplicate its checklist row. The checklist SHALL order quests by trader and then by task name, with unknown traders last. Started IDs the catalog does not list SHALL stay in the store and not be shown.

#### Scenario: Current map's quests first
- **GIVEN** a started quest has one objective on Customs and one on Woods, and another started quest has no objectives on Customs
- **WHEN** the player opens Raid on Customs
- **THEN** only the Customs objective of the first quest appears, and switching to Woods replaces it with the Woods objectives

#### Scenario: Map membership uses both IDs
- **GIVEN** two started tasks share an objective ID and only one task has a marker for it on the selected map
- **WHEN** Raid shows the checklist
- **THEN** only the matching task's objective appears; the underlying progress value stays shared

#### Scenario: Marker filters and floors do not scope the checklist
- **WHEN** a current-map objective's group is switched off, its floor is hidden, it is offscreen, or the quest filters remove its marker
- **THEN** the objective still appears in Raid; multiple positions for it still produce only one row for that task

#### Scenario: No quest markers loaded
- **WHEN** the selected map's inventory is loaded and no quest marker identifies any objective of a started task
- **THEN** Raid shows no objective controls and says no started quest has objectives on this map

#### Scenario: Selected map metadata is still loading
- **GIVEN** a started task in the effective mode has an objective on the selected map
- **WHEN** the player opens Raid while the inventory loads
- **THEN** Raid shows loading rather than a no-match result or objective controls
- **AND** the matching row appears when the inventory binds, without reopening the tab

#### Scenario: Map list could not be opened
- **WHEN** the map pack fails to load and a started task exists
- **THEN** Raid explains that map data could not be opened and suggests restarting Targrid, without showing a no-match result or objective controls

#### Scenario: Unsupported map
- **WHEN** a started task exists and the selected map has no inventory in the loaded pack
- **THEN** Raid suggests choosing a supported map and shows neither objective controls nor a no-match result

#### Scenario: Missing artwork
- **WHEN** a supported map's inventory is bound but its artwork is unavailable
- **THEN** Raid still lists the map's matching objectives

#### Scenario: Finished and failed tasks are not listed
- **WHEN** a listed task becomes finished or failed in the active wipe
- **THEN** it leaves the checklist without a restart

#### Scenario: No started task
- **WHEN** the mode's active wipe has no started task, or the mode has no active wipe
- **THEN** the checklist says no quest is started and how to start one

#### Scenario: Unknown task ID
- **WHEN** the wipe holds a started task whose ID the catalog does not list
- **THEN** that task is not shown, and its event stays in the store

### Requirement: Objectives show their progress
Each listed task SHALL show its current-map objectives in catalog order with their English description and an optional mark for optional objectives. A target count over 1 SHALL show the current count and target with thousands separators and tabular digits. An objective SHALL read done when its completion is set to true or its count has reached its target. An objective with no recorded value SHALL read not done with a count of 0.

#### Scenario: Counter objective
- **GIVEN** a current-map objective has a target of 5,000 and a recorded count of 1,234
- **WHEN** Raid shows its task
- **THEN** the objective shows 1,234/5,000 and reads not done

#### Scenario: Count reached
- **WHEN** the recorded count equals the target for a listed objective
- **THEN** it reads done and stays listed while the task is started

#### Scenario: Missing description
- **WHEN** a listed objective has no English description in the catalog
- **THEN** it shows its objective type instead, and still offers its controls

### Requirement: Ticking records objective completion
An objective with no target count over 1 SHALL offer a tick that records its completion as true or, when done, as false. An objective with a target count over 1 SHALL offer + and - controls that record the count one higher or lower, bounded by 0 and the target, and a tick that records the count as the target; it SHALL offer no untick. Every click SHALL append exactly one manual event to the mode's active wipe.

#### Scenario: Tick a single objective
- **WHEN** the player ticks a not-done objective without a counter
- **THEN** one manual event setting its completion to true is recorded and the objective reads done

#### Scenario: Counter reaches its target
- **GIVEN** a counter objective at 4/5
- **WHEN** the player clicks +
- **THEN** one manual event setting its count to 5 is recorded, the objective reads done, and + is disabled

#### Scenario: Tick a counter objective
- **GIVEN** a counter objective at 2/5
- **WHEN** the player ticks it
- **THEN** one manual event setting its count to 5 is recorded and the objective reads done

#### Scenario: Counter bounds
- **WHEN** a counter objective is at 0
- **THEN** - is disabled and no event can be recorded below 0

### Requirement: Ticks never finish a task
Recording objective progress SHALL NOT change any task's state. A task SHALL stay listed while it is started and has a matching objective, even when every listed objective reads done.

#### Scenario: Every objective done
- **WHEN** the player ticks a started task's last not-done objective on this map
- **THEN** no task-state event is recorded and the task stays listed in Raid

#### Scenario: Turn-in from the logs
- **WHEN** the game logs then record the task as finished
- **THEN** the task leaves the Raid checklist and its objective values stay in the store

### Requirement: Objective progress uses the manual-entry rules
Objective events SHALL follow the manual progress rules: one event per entry in the effective mode's active wipe, a new wipe created first when the mode has none, entries queued behind other progress work, failures shown without retry, and Undo of the last manual change and Redo of an undo for each objective's value.

#### Scenario: Undo a counter step
- **GIVEN** the player clicked + on an objective from 2/5 to 3/5
- **WHEN** they choose Undo on that objective
- **THEN** a manual undo event restores the count to 2, and Redo is offered

#### Scenario: Storage failure
- **WHEN** recording a tick fails with a storage failure
- **THEN** nothing is recorded, the objective keeps its previous state and the row shows the failure's reason

#### Scenario: Entry during replay
- **WHEN** the player ticks an objective while a log replay is running
- **THEN** the tick waits for the replay and is then recorded, not refused

### Requirement: Shared objectives share one value
An objective whose ID the catalog marks as shared between tasks SHALL read and record the same value wherever it is listed. Its row SHALL name the other started or unstarted tasks that share it, whether or not those tasks are listed on the current map.

#### Scenario: Tick a shared objective
- **GIVEN** started tasks A and B have current-map markers for their shared objective O
- **WHEN** the player ticks O under A
- **THEN** O reads done under A and under B, and both rows name the other task

#### Scenario: Shared with an unlisted task
- **WHEN** O is shared with a task that is not listed on the current map or not started
- **THEN** O's row under the listed task still names that task

### Requirement: Quests follows the effective mode and fresh values
The Raid checklist SHALL show the effective mode's active wipe and SHALL read its values again after each entry, undo, log event, replay, new wipe, catalog change or mode switch. Its map membership SHALL follow selected-map and marker inventory changes. While local progress is not loaded, the wipe is unavailable or the mode has no task catalog, the section SHALL show that reason and offer no controls. With started tasks, the checklist SHALL distinguish loading or unavailable map metadata from a loaded map with no matches and show a next step when the data is unavailable. It SHALL NOT continue showing objective controls from the previous mode or map.

#### Scenario: Mode switch
- **WHEN** the game's detected mode changes from PvP to PvE
- **THEN** after the current data arrives, Raid lists the selected map's objectives for PvE's started tasks with PvE's values; it never offers stale PvP controls

#### Scenario: Catalog unavailable
- **WHEN** the effective mode has no task catalog
- **THEN** Raid shows that the quest data is not available yet and offers no tick or counter

#### Scenario: Unavailable wipe
- **WHEN** the mode's wipe is unavailable because its history is damaged
- **THEN** Raid shows that reason and offers no controls, and no event is recorded

### Requirement: Quest markers follow active quests
Unless Show all quests is on, a quest objective or quest item marker SHALL be drawn only when its task is started in the effective mode's active wipe and its objective is not done. When that wipe has no started task, or local progress is not loaded or unavailable, every quest marker SHALL be eligible as before this change. The category rows, quest name and trader filters SHALL still apply.

#### Scenario: Ticked objective leaves the map
- **GIVEN** Show all quests is off and task A is started with objective O on Customs
- **WHEN** the player ticks O
- **THEN** O's markers are no longer drawn and A's other not-done objectives' markers still are

#### Scenario: Not-started task hidden
- **WHEN** Show all quests is off and task C is not started
- **THEN** C's quest markers are not drawn

#### Scenario: Nothing started
- **WHEN** Show all quests is off and the wipe has no started task
- **THEN** every quest marker is drawn as before this change

#### Scenario: Show all quests
- **WHEN** the player turns Show all quests on
- **THEN** every quest marker is eligible again, subject to the category rows and the quest name and trader filters
