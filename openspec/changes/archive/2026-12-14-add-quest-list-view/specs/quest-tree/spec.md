# Quest Tree delta

## MODIFIED Requirements

### Requirement: Quests area shows one trader's quests
The Tree view SHALL show a chip per trader with its number of quests. One chip is current. The graph pane SHALL show that trader's quests under the trader's name, with counts of quests in chains, standalone quests and quests from other traders. The current trader SHALL start as the first chip.

#### Scenario: Default trader on first show
- **GIVEN** the regular-mode catalog is loaded
- **WHEN** the player opens Tree for the first time in the session
- **THEN** the first trader chip in catalog order is current, its quest count matches the catalog, and the pane title shows that trader's name

#### Scenario: Switching trader keeps the area
- **WHEN** the player picks Mechanic, opens Map, then returns to Quests
- **THEN** Mechanic is still current, and the graph pane keeps its scroll position and selected quest

### Requirement: The quest menu sets a quest's state by hand
Right-click, the Menu key or Shift F10 on a quest SHALL select it and open a menu. The menu shows the quest's name, availability with its reason when locked, and recorded state with its source. It then offers: Mark started, Mark finished, Mark failed (a check on the current state), Clear state, the undo or redo of the newest manual change when that change is the winner, "Open in <trader>'s quests" for external quests, and Show details. A footnote says the game logs can change the state later.

#### Scenario: Marking a quest finished
- **WHEN** the player chooses Mark finished on an Unknown quest
- **THEN** a manual finished record is appended through local progress, the node shows "Saving…" until it is written, then shows Finished, and the menu's header reads "Done · Set by hand" when reopened

#### Scenario: Clear and undo
- **GIVEN** the quest's winner is a manual Finished record
- **WHEN** the player chooses Clear state, then reopens the menu and chooses Undo last change
- **THEN** the node shows Unknown after the clear and Finished after the undo

#### Scenario: Mark or Clear fails
- **WHEN** appending a Mark or Clear record fails, from the menu or the inspector
- **THEN** the node and the inspector keep the previous state with a "Not saved" mark, and a toast reads "Couldn't save <quest>: <message>" with Retry, which repeats the same Mark or Clear in the same mode and wipe

#### Scenario: Undo conflict
- **WHEN** Undo last change fails because the newest record changed
- **THEN** a toast reads "Couldn't undo <quest>: <message>" with no Retry and no "Not saved" mark, and reopening the menu offers the actions for the new newest record

#### Scenario: Undo storage failure
- **WHEN** Undo last change fails because local progress could not be written
- **THEN** a toast reads "Couldn't undo <quest>: <message>", nothing changes, and the menu offers Undo last change again while local progress is still usable, or shows it disabled with the reason when it is not

#### Scenario: First save creates the wipe, then fails
- **GIVEN** PvE has no wipe
- **WHEN** Mark started creates PvE's wipe and then fails to save the record, and local progress is still usable
- **THEN** the "Not saved" mark and the toast appear, and Retry is accepted even before that wipe's progress has been read, and saves the record into that new wipe once the read ahead of it finishes

#### Scenario: Scope changes while the menu is open
- **GIVEN** the menu is open for a quest in PvP
- **WHEN** the game mode, the active wipe or the catalog changes before a pick
- **THEN** the menu closes and no record is appended

#### Scenario: Stale pick after a mode change
- **GIVEN** a Mark from the PvP menu is waiting behind another write
- **WHEN** the effective mode changes to PvE before it runs, even if it changes back to PvP before then
- **THEN** no record is appended in either mode

#### Scenario: Undo acts on the change the player saw
- **GIVEN** the menu offers Undo last change for a manual Finished record
- **WHEN** a newer record replaces it before the pick takes effect
- **THEN** nothing is undone or redone, and the menu shows the new record's actions when reopened

#### Scenario: Stale pick after a wipe change
- **GIVEN** PvP's active wipe changed and the progress read for the new wipe has not finished
- **WHEN** a pick, an inspector control or a Retry made for the old wipe is submitted
- **THEN** no record is appended to either wipe, and no failure, mark or Retry appears for the new wipe

#### Scenario: Entries disabled
- **GIVEN** local progress gives a reason entries cannot be made
- **WHEN** the menu opens
- **THEN** the state items and Clear are disabled, and the footnote shows that reason

#### Scenario: Escape returns focus
- **WHEN** the menu is open and the player presses Escape
- **THEN** the menu closes, focus returns to the quest's node, and the quest stays selected

### Requirement: Manual states persist and the newest change wins
A state set in the Quests area SHALL be the same record as one set in Settings' Your progress panel. It SHALL survive a restart. A newer record, manual or from game logs, SHALL replace it.

#### Scenario: Survives a restart
- **GIVEN** the player marks a quest started in the Quests area
- **WHEN** the app restarts over the same progress database
- **THEN** the recorded state is Started, and the menu and inspector show "Active · Set by hand"

#### Scenario: Newer log record wins
- **GIVEN** a quest was marked finished by hand
- **WHEN** a later game-log record says it failed
- **THEN** the recorded state is Failed, and the menu and inspector show "Failed · From game logs"

#### Scenario: Older log record loses
- **GIVEN** a quest was marked started by hand after a log record said it failed
- **WHEN** progress is reread
- **THEN** the recorded state stays Started, and the menu and inspector show "Active · Set by hand"

### Requirement: Inspector shows the selected quest

The Quests inspector SHALL show the quest selected in List or Tree. It SHALL show its trader, Kappa and Lightkeeper tags, availability and lock reasons, recorded state with source and controls, unlock path, direct unlocks with their required states, and start and finish item rewards. An unknown flag SHALL read "not checked" with a dashed tag. If Lightkeeper requirements are unavailable for the mode, its tag SHALL read "Lightkeeper: not checked" with a dashed border, not "Lightkeeper: not required". With no selection and no reward filter it SHALL say "No quest selected". Goal totals and the full trader loyalty list SHALL stay in Progress. A selected quest can show its trader's known loyalty and next level requirements without claiming standing is met.

#### Scenario: Full details
- **WHEN** Gunsmith Part 13 is selected
- **THEN** the inspector lists 12 quests before it in unlock order, each with its recorded state and "needed finished", what it unlocks, and its rewards by phase

#### Scenario: Unknown flags and rewards
- **GIVEN** a quest with an unknown Kappa flag and unknown finish rewards
- **WHEN** it is selected
- **THEN** the Kappa tag reads "Kappa: not checked" with a dashed border, and the finish rewards read "Finish rewards are not known"

#### Scenario: Lightkeeper requirements are unavailable
- **WHEN** a quest flagged false for Lightkeeper is selected and no quest in that mode is flagged true
- **THEN** its Lightkeeper tag reads "Lightkeeper: not checked" with a dashed border, not "Lightkeeper: not required"

#### Scenario: Reward item missing from item data
- **GIVEN** a reward item ID with no entry in the item catalog
- **WHEN** the rewards are listed
- **THEN** the row reads "Item not in item data" instead of a name

#### Scenario: Prerequisite needing a status other than finished
- **WHEN** an unlock edge accepts only active or failed
- **THEN** its edge is dashed, and the inspector row says "needs it active" or "needs it failed"

#### Scenario: Locked quest has the same reason in both views
- **WHEN** a trader level locks a quest the player views in List and then opens from Tree
- **THEN** the List row, node menu and quest inspector show the same availability and trader requirement, and the menu and inspector both preserve any recorded state and source

### Requirement: An invalid graph is an error only in Quests
When the mode's quest graph cannot be built, Tree SHALL show an error banner "Quest prerequisites in this data can't be drawn". The banner gives the cause in plain words, says prices, item advice and quest progress are not affected, and offers "Open item data in Settings". Map, Scanner, their answers and Settings' progress panel SHALL keep working.

#### Scenario: Cycle in the data
- **GIVEN** the catalog's prerequisites form a cycle
- **WHEN** Tree is shown
- **THEN** the error banner shows with the cycle cause, no graph is drawn, and switching to Map shows the map and its quest checklist as before

#### Scenario: Data fixed by a refresh
- **GIVEN** the error banner is shown
- **WHEN** a refresh brings a valid catalog for the same mode
- **THEN** the banner disappears and the current trader's graph is drawn

### Requirement: Quests has a Progress view

Quests SHALL first open on List. The top bar SHALL offer List, Tree and Progress in that order, using Geist. Progress SHALL show goal requirements and counts when available, followed by trader loyalty for the effective mode. Switching views SHALL preserve the tree's trader, selection, reward filter and scroll position. Progress SHALL NOT show Tree's toolbar or offer edits to quest state or trader loyalty. The manual Lightkeeper access control is the only progress edit in this view.

#### Scenario: Switch views and return
- **GIVEN** a quest is selected in Tree and its canvas is scrolled
- **WHEN** the player opens Progress and then returns to Tree
- **THEN** Progress displays the Kappa, Lightkeeper and loyalty sections, and Tree returns to the same selection and scroll position

#### Scenario: Missing catalog
- **WHEN** Progress has no catalog for the effective mode
- **THEN** it says why rather than showing counts or trader levels for another mode

#### Scenario: Unreadable progress with catalog data
- **WHEN** Progress has the effective mode's catalog but its progress read fails
- **THEN** the available catalog counts are still visible but finished counts and current loyalty are unknown, with a reason explaining that progress could not be read

#### Scenario: The graph cannot be drawn
- **WHEN** a prerequisite cycle makes Tree unavailable but the current mode's catalog and progress are present
- **THEN** Progress still shows the goal requirements and trader rows drawn from those inputs

#### Scenario: Graph error and unreadable progress
- **WHEN** a prerequisite cycle makes Tree unavailable and the current mode's progress read has failed
- **THEN** Progress shows available catalog required and unchecked counts, unknown finished counts and current loyalty, and the progress-unavailable reason

#### Scenario: Open List and return to the mounted Tree
- **WHEN** the player first opens Quests, opens Tree, selects a quest, visits List and returns to Tree
- **THEN** List is the initial view, and Tree keeps its selected quest and canvas position

### Requirement: Quest recovery keeps the appropriate view available
Quests SHALL distinguish unavailable task data, an invalid graph and unreadable saved progress. The Tree error SHALL keep its existing Item and map data action and the Progress view SHALL keep usable counts. An unreadable progress banner SHALL explain what is unavailable and where to check it. An empty inspector SHALL direct the player to pick a quest from List or Tree.

#### Scenario: No quest selected
- **WHEN** the quest inspector is open without a selection or reward filter
- **THEN** it reads "No quest selected" and tells the player to choose one on List or Tree

#### Scenario: Progress cannot be read with quest data present
- **WHEN** the current mode's quest data is usable but its local progress read failed
- **THEN** Progress keeps its known requirements and marks the player's progress unknown, with an inline warning that names the read failure and the next step

#### Scenario: Graph failure is limited to the Tree
- **WHEN** the graph cannot be drawn while the mode's quest data and progress are present
- **THEN** the Tree shows its existing recovery action and Progress still shows its counts and loyalty rows

### Requirement: Area states explain missing data
When it cannot draw a graph, Tree SHALL say why in the pane, with the trader chips and search disabled. While the catalog loads it SHALL read "Loading quest data" and show static loading rows. With no task data for the mode it SHALL read "No quest data for <mode> yet" with an "Open item data in Settings" action. With an unknown mode it SHALL read "Choose a game mode" and point to the top bar. A trader with no quests SHALL name the trader and mode and suggest choosing another trader.

#### Scenario: No quest data
- **GIVEN** the effective mode has no task catalog
- **WHEN** Tree is shown
- **THEN** the pane reads "No quest data for PvP yet", and its action opens Settings at Item and map data

#### Scenario: Unknown mode
- **GIVEN** the game mode is unknown
- **WHEN** Tree is shown
- **THEN** the pane reads "Choose a game mode", points to the mode control in the top bar, and no chips or graph appear

#### Scenario: Loading
- **WHEN** a mode change is waiting for its catalog and Tree is shown
- **THEN** the pane reads "Loading quest data" with static rows, and the previous mode's graph is not shown

#### Scenario: Catalog with no quests
- **GIVEN** the mode's catalog loads with an empty task list
- **WHEN** Tree is shown
- **THEN** the pane reads "No quest data for <mode> yet" with its Settings action, and no chips appear

#### Scenario: Refresh in the same mode
- **WHEN** a refresh of the current mode's catalog is in progress and Tree is shown
- **THEN** the current graph stays drawn until the new data arrives

### Requirement: Unreadable progress keeps the graph
When local progress cannot be read for the mode, Tree SHALL still draw the graph, show every quest as Unknown, and show a warning banner "Progress can't be read for <mode>" with the reason. State changes SHALL be disabled until progress can be read.

#### Scenario: Progress file locked
- **GIVEN** local progress reports it could not be loaded
- **WHEN** Tree is shown
- **THEN** the graph is drawn, every node shows Unknown, the warning banner gives the reason, and the menu's state items are disabled

#### Scenario: Read fails after a known state
- **GIVEN** a Tree node is shown Finished
- **WHEN** the next progress read fails, and a later read succeeds
- **THEN** the node, inspector, path rows and reward rows show Unknown with the banner while the read is failing
- **AND** the node, path and reward rows show Finished and the inspector shows Done after the good read

### Requirement: Quest navigation from Progress returns to Tree

When List or Progress is shown, Ctrl F or an inspector action that opens a quest in Tree SHALL show Tree before focusing search or revealing the quest. Switching views without invoking Tree navigation SHALL NOT move focus into Tree while it is hidden.

#### Scenario: An inspector quest link returns to Tree
- **GIVEN** Progress is shown and the inspector shows a quest-opening action
- **WHEN** the player chooses it
- **THEN** Quests shows Tree with the action's trader and quest selected and the quest revealed

#### Scenario: Ctrl F returns to Tree
- **GIVEN** Progress is shown and the quest catalog is ready
- **WHEN** the player presses Ctrl F
- **THEN** Quests shows Tree with its quest search focused

#### Scenario: An ordinary switch keeps Tree hidden
- **WHEN** the player switches to Progress without invoking Tree navigation
- **THEN** Tree's toolbar and canvas are hidden and Tree cannot receive keyboard focus

#### Scenario: Tree destinations work from List
- **GIVEN** List is shown and the quest catalog is ready
- **WHEN** the player presses Ctrl F or activates an inspector link to a quest in Tree
- **THEN** Tree opens with search focused or with the requested quest selected and revealed, respectively
