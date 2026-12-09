## MODIFIED Requirements

### Requirement: Area states explain missing data
When it cannot draw a graph, the area SHALL say why in the pane, with the trader chips and search disabled. While the catalog loads it SHALL read "Loading quest data" and show static loading rows. With no task data for the mode it SHALL read "No quest data for <mode> yet" with an "Open item data in Settings" action. With an unknown mode it SHALL read "Choose a game mode" and point to the top bar. A trader with no quests SHALL name the trader and mode and suggest choosing another trader.

#### Scenario: No quest data
- **GIVEN** the effective mode has no task catalog
- **WHEN** Quests is shown
- **THEN** the pane reads "No quest data for PvP yet", and its action opens Settings at Item and map data

#### Scenario: Unknown mode
- **GIVEN** the game mode is unknown
- **WHEN** Quests is shown
- **THEN** the pane reads "Choose a game mode", points to the mode control in the top bar, and no chips or graph appear

#### Scenario: Loading
- **WHEN** a mode change is waiting for its catalog
- **THEN** the pane reads "Loading quest data" with static rows, and the previous mode's graph is not shown

#### Scenario: Catalog with no quests
- **GIVEN** the mode's catalog loads with an empty task list
- **WHEN** Quests is shown
- **THEN** the pane reads "No quest data for <mode> yet" with its Settings action, and no chips appear

#### Scenario: Refresh in the same mode
- **WHEN** a refresh of the current mode's catalog is in progress
- **THEN** the current graph stays drawn until the new data arrives

## ADDED Requirements

### Requirement: Quest recovery keeps the appropriate view available
Quests SHALL distinguish unavailable task data, an invalid graph and unreadable saved progress. The Tree error SHALL keep its existing Item and map data action and the Progress view SHALL keep usable counts. An unreadable progress banner SHALL explain what is unavailable and where to check it. An empty inspector SHALL direct the player to pick a quest from the Tree.

#### Scenario: No quest selected
- **WHEN** the quest inspector is open without a selection or reward filter
- **THEN** it reads "No quest selected" and tells the player to choose one on the Tree

#### Scenario: Progress cannot be read with quest data present
- **WHEN** the current mode's quest data is usable but its local progress read failed
- **THEN** Progress keeps its known requirements and marks the player's progress unknown, with an inline warning that names the read failure and the next step

#### Scenario: Graph failure is limited to the Tree
- **WHEN** the graph cannot be drawn while the mode's quest data and progress are present
- **THEN** the Tree shows its existing recovery action and Progress still shows its counts and loyalty rows
