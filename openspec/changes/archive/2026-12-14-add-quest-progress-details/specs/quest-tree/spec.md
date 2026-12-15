# Spec Delta

## ADDED Requirements

### Requirement: Progress shows the recorded player level and open Kappa work

Progress SHALL show the same current-mode, current-wipe level as Settings, or Unknown. Open Kappa counts SHALL use affirmative Kappa flags and the same statuses and primary lock reasons as List and Tree. A quest SHALL count once in Available now, Active or its primary lock group. Done quests, including terminal failures, SHALL not count as open.

#### Scenario: Open work agrees with the other views
- **WHEN** Kappa quests include an available quest, a started quest, locks with multiple reasons, a restartable failure and a terminal quest
- **THEN** Progress counts each open quest once using its List group, and counts each locked quest by the first checked reason or, if none, the first unchecked reason shown in List
- **AND** an unchecked requirement is not described as failed, and non-required and unchecked Kappa flags do not contribute

#### Scenario: Level is set or unset
- **WHEN** Settings has a recorded level in the current wipe or the level is unset
- **THEN** Progress shows that level or Unknown, respectively, and does not offer a level edit

#### Scenario: Current progress cannot be evaluated
- **WHEN** the current mode or wipe is unreadable or still loading
- **THEN** Progress shows the level and open counts as unknown, keeps its existing reason, and does not show the previous mode's or wipe's values

### Requirement: Progress tracks Collector items found separately from hand-ins

Progress SHALL offer an initially closed checklist of current-mode Collector items. Count found marks and attributable complete hand-ins once per item. A mark SHALL NOT imply a hand-in. Accessible row names include the hand-in state. An open list explains unrecorded hand-ins once. Only records get row text: recorded complete, recorded incomplete or Unknown if the objective ID is shared. Report Collector finished without claiming which items were marked.

#### Scenario: Keep track of found items
- **WHEN** the mode has a usable Collector list and the player has not marked any items and no hand-in is recorded complete
- **THEN** the line reads "None marked yet", not zero items found
- **WHEN** the player opens the list and marks one row found
- **THEN** the count shows one of the catalog-derived total after the mark is saved
- **AND** unrecorded hand-ins are named Unknown for assistive technology and explained once under the Collector header: "Hand-ins are unknown unless you recorded them. The game logs don't include them."

#### Scenario: A recorded hand-in counts as found
- **WHEN** the current wipe contains an explicitly complete objective whose ID belongs only to Collector, with or without a found mark for the item
- **THEN** that row counts once as found, shows its hand-in as recorded complete and cannot be unchecked
- **WHEN** a found mark on that row is undone
- **THEN** the recorded hand-in still counts the row as found

#### Scenario: An incomplete record is not a missing record
- **WHEN** the objective ID belongs only to Collector and has an explicit incomplete record in the current wipe
- **THEN** Progress says it is recorded incomplete, not Unknown, and that record does not count toward the found total

#### Scenario: A hand-in ID is shared by tasks
- **WHEN** Collector and another task share an objective ID and the wipe contains a completion record for that ID
- **THEN** Progress keeps the Collector item row and shows its hand-in as Unknown without counting the ambiguous record
- **WHEN** the player marks that item found
- **THEN** the mark counts as found and the hand-in stays Unknown

#### Scenario: Catalog or progress is missing
- **WHEN** the mode has no usable Collector item list
- **THEN** Progress says the items are unavailable for this mode and offers no list action
- **WHEN** a usable catalog is present but its local progress cannot be read
- **THEN** Progress shows the found state as Unknown and offers no edits or compensation actions

#### Scenario: Collector itself was recorded finished
- **WHEN** the shared quest state has Collector recorded as finished
- **THEN** the card shows that Collector is finished without implying its individual items were marked or their hand-ins recorded

### Requirement: Collector shows an exact list of items

A list SHALL be usable only when exactly one quest has the normalized name `collector` and has at least one objective that is not explicitly optional. Each such objective SHALL be a hand-in of one unit of one distinct item present in the mode's item data. An objective whose optional flag is unknown SHALL count as required.

#### Scenario: A distinct item for every required objective
- **WHEN** one Collector quest has two valid hand-ins, one with an unknown optional flag, and one explicitly optional objective
- **THEN** the checklist has two rows with a total of two, excluding the explicitly optional objective

#### Scenario: Collector list cannot be represented exactly
- **WHEN** the quest is missing, ambiguous or has no required items, or a required objective has an unknown or different quantity, several items, a missing item or a repeated item
- **THEN** Progress says the items are unavailable for this mode and shows no partial count or list

### Requirement: Collector checklist order stays stable while it is open

The checklist SHALL open only with current progress, unmarked items first, alphabetically within each group. A row shows a picture or placeholder, a wrapping name and one checkbox. Plain one-line rows are 44–48 px high. The right edge reserves space for the named Undo or Redo icon button. Marks and compensation SHALL NOT move rows or rewrap names; errors may add a line. Acquire pictures only while shown.

#### Scenario: Open and mark an item by keyboard
- **WHEN** the player opens the list and activates an unmarked row with the keyboard
- **THEN** the row acts as one named checkbox and stays in its position with focus after the saved mark is read back
- **WHEN** the player closes and opens the list again
- **THEN** the row is in the marked group in alphabetical order

#### Scenario: Only the last changed row offers compensation
- **WHEN** the player saves a mark or unmark and then saves another on a different row in the same open list
- **THEN** only the second row has an Undo icon button, with a tooltip and accessible name, without changing any row's position, height or wrapping
- **WHEN** the player reopens the checklist
- **THEN** no row offers compensation until another mark is changed

#### Scenario: Undo and Redo by keyboard
- **WHEN** the player activates Undo and then Redo on a row by keyboard
- **THEN** repeated activation is ignored while the previous action is pending, no row moves, and focus stays on that row's action after each readback

#### Scenario: Scope or list changes while open
- **WHEN** the mode changes, the wipe is replaced or the listed items change
- **THEN** the checklist closes and shows no earlier values
- **WHEN** the first mark creates a wipe where there was none
- **THEN** the checklist stays open in the same order

#### Scenario: Progress becomes readable after a failed read
- **WHEN** the checklist is closed and current progress is loading or cannot be read
- **THEN** the line shows Unknown, looks unavailable, stays focusable and shows and announces why it cannot open
- **WHEN** the same progress becomes readable
- **THEN** the line can open the checklist using the saved marks to group the rows
- **WHEN** a read fails and recovers while the checklist is already open for the same scope and items
- **THEN** the rows stay in order, their found checkboxes are indeterminate and named "Found: Unknown", and edits stay disabled until progress is current again

#### Scenario: Scroll or resize with long item names
- **WHEN** the checklist has long names and more rows than fit at 960 px or full width
- **THEN** names and controls fit in one column at 960 px and two when the wide card can fit them, all rows are vertically reachable, and no fully clipped or collapsed item starts or keeps a picture request

## MODIFIED Requirements

### Requirement: Quests has a Progress view

Quests SHALL first open on List. The top bar SHALL offer List, Tree and Progress in that order, using Geist. Progress SHALL show goal requirements and counts when available, followed by trader loyalty for the effective mode. Switching views SHALL preserve the tree's trader, selection, reward filter and scroll position. Progress SHALL NOT show Tree's toolbar or offer edits to quest state or trader loyalty. Only manual Lightkeeper access and Collector found marks can edit progress here.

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

### Requirement: Goal text distinguishes listed quests from unavailable requirements

Kappa SHALL show recorded finishes out of listed quests and its unchecked quest count. It SHALL say that trader loyalty, player level and Collector’s item hand-ins are separate and do not count. Lightkeeper SHALL show its existing quest counts when requirement data is available, and "Requirements unavailable for this mode" instead of any quest counts when it is not. This view SHALL NOT offer a Lightkeeper path action.

#### Scenario: Kappa counts recorded finishes only
- **WHEN** a fixture lists four Kappa quests with one log finish, one manual finish, one failure and one without a recorded state
- **THEN** Kappa shows "2 of 4 listed quests finished" and names the three excluded requirements

#### Scenario: Lightkeeper root missing
- **WHEN** the mode’s task catalog has no affirmative Lightkeeper flag and the current wipe has recorded quest finishes
- **THEN** Lightkeeper says "Requirements unavailable for this mode" and shows no zero out of zero, unchecked quest count or path action

### Requirement: Progress cards show known quest counts

Progress SHALL show Kappa and Lightkeeper in separate cards with their written counts and unchecked states. Headline bars SHALL represent known finishes out of a positive count of listed or required quests. The completion color applies only when all of those quests are finished and no flags are unchecked. It does not indicate an unlock. Manual Lightkeeper access SHALL remain independent of the requirement flags and follow the first-write guard defined in Manual progress.

#### Scenario: Known goal counts
- **WHEN** Progress has one recorded finish out of four listed Kappa quests and two recorded finishes out of two required Lightkeeper quests, with no unchecked flags
- **THEN** the cards show the written counts, a quarter-length Kappa fill and a complete Lightkeeper fill

#### Scenario: All listed quests finished with unchecked flags
- **WHEN** all listed Kappa quests are finished but some goal flags are unchecked
- **THEN** the fill shows the ratio of listed quests finished without the completion color, and the card still prints the unchecked count

#### Scenario: A fraction cannot be shown
- **WHEN** a goal has unknown finished progress, unavailable requirements, or zero known required quests
- **THEN** that card shows the existing state or count in words without a progress bar
