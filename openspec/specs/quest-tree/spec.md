# quest-tree Specification

## Purpose
The Quests area draws each trader's quests as a prerequisite graph. The player can trace the path that unlocks a quest, find the quests that reward an item, and set a quest's recorded state by hand.

## Requirements

### Requirement: Quests area shows one trader's quests
The Tree view SHALL show one trader picker, with a quest count for each option. In Whole trader, the graph pane SHALL show that trader's quests under the trader's name, with counts of quests in chains, standalone quests and quests from other traders. The current trader SHALL start as the first option.

#### Scenario: Singular quest counts
- **WHEN** a trader header or section counts one quest
- **THEN** the count says “1 quest”, not “1 quests”

#### Scenario: Default trader on first show
- **GIVEN** the regular-mode catalog is loaded
- **WHEN** the player opens Tree for the first time in the session
- **THEN** the first trader in catalog order is current, its quest count matches the catalog, and the pane title shows that trader's name

#### Scenario: Switching trader keeps the area
- **WHEN** the player picks Mechanic, opens Map, then returns to Quests
- **THEN** Mechanic is still current, and the graph pane keeps its scroll position and selected quest

### Requirement: Every quest is under one trader chip
The options SHALL be the traders the effective mode's catalog lists that have at least one quest, in catalog order, then a final Other option for quests whose trader is missing or not listed. Every quest SHALL be under exactly one option.

#### Scenario: Quest with no trader
- **GIVEN** the catalog has a quest without a trader and a quest whose trader is not in the catalog's trader list
- **WHEN** the area shows its options
- **THEN** a final "Other" option lists both with their edges, and no quest is left out of every option

#### Scenario: Link between two groups under Other
- **GIVEN** a quest with no trader needs a quest whose trader is not listed
- **WHEN** the Other option is current
- **THEN** both quests are drawn as Other's own quests, joined by one edge, in catalog order

#### Scenario: Search reaches an Other quest
- **WHEN** the player picks from search a quest whose trader is not listed
- **THEN** the Other option becomes current and the quest is selected and visible

### Requirement: Quests view state is kept per mode
The current graph view, trader, selected quest, focused quest and reward filter SHALL be kept per game mode for the session and SHALL NOT be persisted. A mode change SHALL show the new mode's state, pruned against its catalog.

#### Scenario: Current trader missing after a mode change
- **GIVEN** the current trader has no entry in the new mode's catalog
- **WHEN** the effective mode changes
- **THEN** the first trader of the new mode becomes current and no selection or reward filter from the old mode is shown

#### Scenario: Mode round trip
- **GIVEN** in PvP, Mechanic is current, Airmail is selected and a reward filter is active
- **WHEN** the mode changes to PvE and back to PvP with the same catalog
- **THEN** Mechanic is current, Airmail is selected and the filter is active again

### Requirement: Trader graph separates chains from standalone quests
The pane SHALL draw each connected group of drawn quests as a chain read left to right, with every prerequisite in an earlier column than the quests that need it. Chains SHALL be ordered by size, largest first, with ties in catalog order. Quests with no prerequisite and no dependent in the view SHALL sit in a "Standalone" grid below the chains, in catalog order, wrapping to the pane width.

#### Scenario: Prerequisite order in a chain
- **WHEN** the regular-mode Mechanic view is drawn
- **THEN** every edge runs from a quest in an earlier column to a quest in a later column, and the Gunsmith chain reads Part 1 to Part 13 left to right

#### Scenario: Standalone quests
- **WHEN** a trader view has quests with no edge in that view
- **THEN** they appear only in the Standalone grid, under a label that gives their count, and the grid needs no horizontal scrolling at 960 by 720 logical pixels

#### Scenario: Trader with no chains
- **GIVEN** a trader whose view has no edge: no quest needs another of its quests or a quest from another trader
- **WHEN** that trader is current
- **THEN** no chain section is drawn and every quest is in the Standalone grid

#### Scenario: Only an external prerequisite
- **GIVEN** a quest whose only prerequisite belongs to another trader
- **WHEN** its trader is current
- **THEN** the quest and the external node form a chain and the quest is not in the Standalone grid

### Requirement: Oversized chains fall back to a grid
When drawing a view's links would need more than 2,000 gutter crossings, the pane SHALL draw every quest of that view in one "All quests" grid with no edges and say "Too many links to draw for <trader>. The unlock path is in the inspector." In Around selected and Kappa path, the notice SHALL name the active view rather than a trader. This SHALL replace the chain and Standalone layout and their header counts for that view.

#### Scenario: Sparse long chain
- **GIVEN** a trader view of 100 quests in one chain whose second quest is also a prerequisite of every later quest except its direct dependent
- **WHEN** that trader is current
- **THEN** all 100 quests are in the grid, no edge is drawn, the notice is shown, and selecting a quest still lists its path in the inspector

#### Scenario: Dense two-column view
- **GIVEN** a trader view where 40 of its quests each need the same 60 quests from other traders
- **WHEN** that trader is current
- **THEN** the view falls back to the grid with the notice, the header says the links are not drawn, the header's quest count excludes quests from other traders, and the grid's count includes them

### Requirement: Nodes and edges never overlap
The drawing SHALL keep every quest node, section label and edge apart: no two nodes overlap, no edge passes through a node, and an edge touches only its own two nodes at their facing sides. Quest names that do not fit SHALL be shortened with an ellipsis inside the node, and the full name SHALL be available as a tooltip and in the inspector. This SHALL hold with the real Geist and Literata fonts at 960 × 720, 1,081 × 720 with the inspector docked, and 1,920 × 1,080 logical pixels.

#### Scenario: Every trader at both widths
- **GIVEN** the frozen regular, PvE and PvP-season quest data and the real fonts
- **WHEN** each trader's graph is laid out in the area at 960 × 720, 1,081 × 720 with the inspector docked, and 1,920 × 1,080 logical pixels
- **THEN** no two node rectangles intersect, no edge's drawn bounds cross a node other than its endpoints, no section label intersects a node, and every name's painted text lies inside its node, and the picker and search are reachable

#### Scenario: Edge spanning several columns
- **GIVEN** a quest whose prerequisite is two or more columns earlier
- **WHEN** the edge is drawn
- **THEN** it passes through free slots in the columns between, and those slots hold no node

#### Scenario: Long quest name
- **WHEN** a quest name needs more than one line at the node width
- **THEN** the node shows one line ending in an ellipsis, its height does not change, and hovering the node shows the full name

### Requirement: Prerequisites from other traders appear in place
A prerequisite owned by another trader SHALL appear in the dependent trader's view as a node with the owning trader's badge and written name when known. A dashed node border SHALL mean Locked, not another trader. Choosing "Open in <trader>'s quests" SHALL switch to Whole trader for that trader, select the quest, scroll it into view and focus it.

#### Scenario: Cross-trader prerequisite
- **GIVEN** Mechanic's Airmail needs Therapist's Quality Standard
- **WHEN** Mechanic is current
- **THEN** Quality Standard is a node badged and labelled "Therapist" with an edge to Airmail, and Mechanic's quest count does not include it

#### Scenario: Opening the owning trader
- **WHEN** the player chooses "Open in Therapist's quests" on that node
- **THEN** Therapist becomes current, Quality Standard is selected and fully visible in the pane

#### Scenario: Owning trader not in the catalog
- **GIVEN** an external prerequisite whose trader has no catalog entry
- **WHEN** it is drawn
- **THEN** the label reads "Other trader" and the open action is absent

### Requirement: Selecting a quest traces its unlock path
Selecting a quest SHALL highlight its prerequisites and their links in the current view, dim everything off the path except the immediate unlocks and their links in Around selected, and list the full known path across traders in the inspector. Only the selected quest SHALL use Ember fill. Path emphasis SHALL be distinct from keyboard focus and preserve Locked and Failed treatments. Escape or a click on empty canvas SHALL clear the selection.

#### Scenario: Path highlight
- **WHEN** the player selects Gunsmith Part 13
- **THEN** Parts 1 to 12 and the 12 edges from Part 1 up to Part 13 (11 between Parts 1 and 12, and the edge into Part 13) are marked as the path, Part 13 is marked selected, and every other node and edge is dimmed
- **AND** path links use a 2 px Ember stroke and path nodes use a 1 px Ember Thread border, distinct from the 2 px offset Ember outline reserved for focus

#### Scenario: Locked and failed path nodes
- **WHEN** a selected path includes a Locked prerequisite and a Failed prerequisite
- **THEN** the Locked path node has a dashed Ember Thread border, the Failed path node retains its error border and mark, and both path links retain their path emphasis

#### Scenario: Path through another trader
- **GIVEN** A and B belong to Prapor, C belongs to Mechanic, and A unlocks B, which unlocks C
- **WHEN** C is selected in Mechanic's view
- **THEN** B and the edge B to C are marked as path, A is not drawn, and the inspector lists A then B, each with "Prapor" and A with "in Prapor's quests"

#### Scenario: Unknown prerequisites on the path
- **GIVEN** the selected quest, or a quest on its path, has an unknown prerequisite list
- **WHEN** the inspector shows the path
- **THEN** it lists the known part and a note naming the quests whose prerequisites are not known, and never says the quest has no prerequisite

#### Scenario: An unlock path has no recorded state for a quest
- **WHEN** a prerequisite has no recorded state but the shared projection shows it as Available or Locked
- **THEN** the inspector path row shows that state and still explains the state needed by the next quest

#### Scenario: Clearing the selection
- **GIVEN** a quest is selected
- **WHEN** the player presses Escape with no menu open, or clicks empty canvas
- **THEN** no quest is selected and no path dimming remains; with a reward filter active, the filter dimming returns

#### Scenario: Selected quest leaves the data
- **GIVEN** a quest is selected
- **WHEN** a catalog refresh removes that quest, or moves it to another trader so it is no longer drawn in the current view
- **THEN** no quest is visibly selected and no path stays marked; a quest still in the catalog remains the center for Around selected, and a removed quest does not

### Requirement: Nodes show the recorded quest state
Nodes SHALL match List's state word, trader badge ring and first lock reason, shortened for Tree. Without a lock reason they SHALL show the known recorded objective count. Done SHALL recede, Locked SHALL use dashes, and Failed SHALL keep its error mark and border. The legend SHALL explain these treatments. Saving… or Not saved SHALL precede state, external trader and lock reason or objective count, in that order, and be in the accessible label. The reward badge SHALL sit on the name line.

#### Scenario: Short lock reasons show the useful part first
- **GIVEN** locked quests that need a player level, a named prerequisite, or a trader loyalty level
- **THEN** Tree nodes use short forms such as “Level 20”, “After Check the reserve”, and “Prapor LL2”; the player and loyalty levels fit at 960, 1081 docked, and 1920 logical pixels with the bundled fonts
- **AND** the tooltip, accessibility hint, menu, List, and inspector keep the full reason

#### Scenario: Mixed recorded states and confirmed availability
- **WHEN** a trader has Done, Active, Available, Locked and Failed quests
- **THEN** each node shows its projected word and matching treatment, and a known trader uses the same badge as List

#### Scenario: States from the store
- **GIVEN** progress records one quest started from logs, one finished by hand and one failed
- **WHEN** their trader is shown
- **THEN** their nodes show Active, Done and Failed respectively, as in List and the inspector

#### Scenario: Cleared state
- **GIVEN** a quest's newest record is a clear
- **WHEN** its node is drawn
- **THEN** it shows the projected availability without claiming a recorded state

#### Scenario: Missing progress and unchecked gates
- **WHEN** a quest's progress cannot be read or an entry gate cannot be checked
- **THEN** the node does not say Available unless the shared projection confirms it, and shows its first lock explanation when locked
- **AND** unreadable progress has no badge ring

#### Scenario: Only recorded objective progress is shown
- **WHEN** a node has no lock reason and its objective progress is recorded, has a recorded zero, or is entirely unrecorded
- **THEN** it shows the recorded completed count out of the known total, including zero, or just its state when progress is unrecorded

#### Scenario: Long node text
- **WHEN** the quest name or secondary text does not fit
- **THEN** text does not shift the node or enter a neighboring slot, and full text is available through the node tooltip and inspector

#### Scenario: Several details compete for space
- **WHEN** an external locked quest with a reward badge and a pending or failed save is drawn at 960 px with the bundled fonts
- **THEN** Saving… or Not saved and Locked remain visible in that order; the trader name takes priority over the lock explanation in the remaining space, and the full text is available on inspection

### Requirement: Search finds quests and reward items
The area's search field SHALL list matching quests by name and matching items that some quest rewards, as two labelled groups. Picking a quest SHALL make its trader current, select it, reveal it and focus it. Around selected SHALL recenter on it. Kappa path SHALL remain active if the result is drawn there; otherwise the jump SHALL open Whole trader. A jump changing the view updates its control without an extra notice. Picking an item SHALL apply a reward filter. Typing SHALL NOT change the current item advice, selected item or history. Ctrl F SHALL focus the field while Quests is shown.

#### Scenario: Quest result in another trader
- **WHEN** the player types "airmail" and picks the quest
- **THEN** Mechanic becomes current, Airmail is selected and visible, and the field clears

#### Scenario: Item result
- **WHEN** the player types "ms2000" and picks the MS2000 marker
- **THEN** the reward filter for that item is applied and the field clears

#### Scenario: No match
- **WHEN** the query matches no quest and no rewarded item
- **THEN** the list says "No quest or reward item matches" and nothing is selected

#### Scenario: Item that no quest rewards
- **WHEN** the query matches an item only in the item catalog and no quest rewards it
- **THEN** it does not appear in the item group

### Requirement: Search results work by keyboard
Down, Up and Enter SHALL move through and pick results in both groups. The results list SHALL fit in the window below the field and scroll when it is longer.

#### Scenario: Picking by keyboard at 960 pixels
- **GIVEN** the window is 960 by 720 and a query fills both groups
- **WHEN** the player presses Down until the last result and then Enter
- **THEN** every result was visible when active, and the last one is picked

### Requirement: Reward filter marks the quests that reward an item
The reward filter SHALL show a chip "Rewards <item> · N quests" with a clear button. It SHALL badge every rewarding quest in the view with the summed quantity and, while no quest is selected, dim the rest. The picker SHALL show the selected trader’s match count and every option’s match count, including zero, while a reward filter is active, and the pane SHALL scroll to the first match owned by the current trader in Whole trader, or the first drawn match in a narrowed view, if any. In Whole trader, the pane's no-trader-match message keeps naming that trader; a narrowed view instead reports its drawn match count. With no quest selected, the inspector SHALL list all matches by trader, each grant with its phase and quantity.

#### Scenario: Filter across traders
- **WHEN** the filter for an item rewarded by 10 quests is applied
- **THEN** the chip reads "Rewards <item name> · 10 quests", the picker options’ match counts add up to 10, and the inspector lists all 10 by trader

#### Scenario: Quantity unknown
- **GIVEN** a quest that grants the item once on start with quantity 1 and once on finish with an unknown quantity
- **WHEN** it is badged and listed
- **THEN** the badge reads "×?", the inspector lists "On start ×1" and "On finish, amount unknown", and the quest counts once in its trader’s count

#### Scenario: Selection and filter together
- **GIVEN** a reward filter is active
- **WHEN** the player selects a quest, then clears the selection
- **THEN** while selected, path dimming applies and badges stay on every match; after clearing, the non-matching quests dim again

#### Scenario: Trader with no match
- **GIVEN** a reward filter is active
- **WHEN** the player picks a trader with no matching quest
- **THEN** the pane does not scroll and its header reads "No quests from <trader> reward <item>"

#### Scenario: Unknown reward phase
- **GIVEN** a quest whose start rewards are unknown
- **WHEN** a filter is applied
- **THEN** that quest is not counted as a match from its start rewards, and its inspector Rewards section says "Start rewards are not known"

#### Scenario: Clearing the filter
- **WHEN** the player clears the chip, or picks a quest from search
- **THEN** no reward badge or filter dimming remains, and the picker stops showing match counts; a selected quest keeps its path dimming

### Requirement: The quest menu sets a quest's state by hand
Right-click, the Menu key or Shift F10 on a quest SHALL select it and open a menu. The menu shows the quest's name, availability with its reason when locked, and recorded state with its source. It then offers: Mark started, Mark finished, Mark failed (a check on the current state), Clear state, the undo or redo of the newest manual change when that change is the winner, "Open in <trader>'s quests" for external quests in Whole trader and for every quest with a listed trader in a narrowed view, and Show details. A footnote says the game logs can change the state later.

#### Scenario: Marking a quest finished
- **WHEN** the player chooses Mark finished on a quest with no recorded state
- **THEN** a manual finished record is appended through local progress, the node shows "Saving…" until it is written, then shows Done, and the menu's header reads "Done · Set by hand" when reopened

#### Scenario: Clear and undo
- **GIVEN** the quest's winner is a manual Finished record
- **WHEN** the player chooses Clear state, then reopens the menu and chooses Undo last change
- **THEN** the node shows its projected availability after the clear and Done after the undo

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

The Quests inspector SHALL show the quest selected in List or Tree. It SHALL show its trader with a star labelled "Kappa" beside the trader metadata for required membership, including on Kappa path, with one accessible name "Needed for Kappa". Affirmative Lightkeeper membership and unchecked goal flags SHALL use tags, with non-applicable tags shown only on Kappa path. It SHALL show availability and lock reasons, recorded state with source and controls, unlock path, direct unlocks with their required states, and start and finish item rewards. An unknown flag SHALL read "not checked" with a dashed tag, except the Kappa tag in Kappa path SHALL read "Kappa: Unknown" when its flag is unknown. If Lightkeeper requirements are unavailable for the mode, its tag SHALL read "Lightkeeper: not checked" with a dashed border, not "Lightkeeper: not required". With no selection and no reward filter it SHALL say "No quest selected". Goal totals and the full trader loyalty list SHALL stay in Progress. A selected quest can show its trader's known loyalty and next level requirements without claiming standing is met.

#### Scenario: Full details
- **WHEN** Gunsmith Part 13 is selected
- **THEN** the inspector lists 12 quests before it in unlock order, each with its recorded state and "needed finished", what it unlocks, and its rewards by phase

#### Scenario: Kappa membership has one spoken label
- **WHEN** a quest needed for Kappa is selected in List or Tree, including on Kappa path
- **THEN** the inspector shows a star and the word "Kappa" beside the trader metadata, with the single spoken label "Needed for Kappa"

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

### Requirement: Unlock path rows show the status each quest needs
Each row of the inspector's unlock path SHALL show the quest's recorded state and the status the path needs from it. The path SHALL NOT show a count of unfinished quests.

#### Scenario: Path needs different statuses
- **GIVEN** Out of Curiosity needs Chemical Part 4 active and Loyalty Buyout needs it failed
- **WHEN** a quest whose path holds both is selected
- **THEN** Chemical Part 4's row names each quest with the status it needs, and no count of unfinished quests is shown

### Requirement: Area states explain missing data
When it cannot draw a graph, Tree SHALL say why in the pane, with the trader picker and search disabled. While the catalog loads it SHALL read "Loading quest data" and show static loading rows. With no task data for the mode it SHALL read "No quest data for <mode> yet" with an "Open item data in Settings" action. With an unknown mode it SHALL read "Choose a game mode" and point to the top bar. A trader with no quests SHALL name the trader and mode and suggest choosing another trader.

#### Scenario: No quest data
- **GIVEN** the effective mode has no task catalog
- **WHEN** Tree is shown
- **THEN** the pane reads "No quest data for PvP yet", and its action opens Settings at Item and map data

#### Scenario: Unknown mode
- **GIVEN** the game mode is unknown
- **WHEN** Tree is shown
- **THEN** the pane reads "Choose a game mode", points to the mode control in the top bar, and no trader picker or graph appear

#### Scenario: Loading
- **WHEN** a mode change is waiting for its catalog and Tree is shown
- **THEN** the pane reads "Loading quest data" with static rows, and the previous mode's graph is not shown

#### Scenario: Catalog with no quests
- **GIVEN** the mode's catalog loads with an empty task list
- **WHEN** Tree is shown
- **THEN** the pane reads "No quest data for <mode> yet" with its Settings action, and neither trader picker nor graph appears

#### Scenario: Refresh in the same mode
- **WHEN** a refresh of the current mode's catalog is in progress and Tree is shown
- **THEN** the current graph stays drawn until the new data arrives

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

### Requirement: Unreadable progress keeps the graph
When local progress cannot be read for the mode, Tree SHALL still draw the graph, show nodes as Locked with the projected explanation and a dashed border but no ring, and show a warning banner "Progress can't be read for <mode>" with the reason. State changes SHALL be disabled until progress can be read.

#### Scenario: Progress file locked
- **GIVEN** local progress reports it could not be loaded
- **WHEN** Tree is shown
- **THEN** the graph is drawn, every node says Locked with a reason and a dashed border but no ring, the warning banner gives the reason, and the menu's state items are disabled

#### Scenario: Read fails after a known state
- **GIVEN** a Tree node is shown Done
- **WHEN** the next progress read fails, and a later read succeeds
- **THEN** the node shows Locked with an explanation, and the inspector’s recorded state, path rows and reward rows show Unknown with the banner while the read is failing
- **AND** the node and inspector show Done, and the path and reward rows show Finished after the good read

### Requirement: Keyboard reaches every quest and action
The graph SHALL be one tab stop from which every quest can be reached by keyboard. Down and Up step through all quests column by column, top to bottom, and Home and End go to the first and last. Right and Left follow an edge to the nearest dependent or prerequisite, or else move to the nearest quest in the next or previous column. Enter or Space selects. The trader picker SHALL be one tab stop.

#### Scenario: Moving along a chain
- **GIVEN** the graph has focus on Gunsmith Part 3
- **WHEN** the player presses Right, then Left twice
- **THEN** focus moves to Part 4, back to Part 3, then to Part 2, and each focused node shows the focus outline and is scrolled into view

#### Scenario: Every quest reachable
- **GIVEN** a trader with a branching chain and a Standalone grid of several columns
- **WHEN** the player focuses the graph, presses Home, then presses Down repeatedly
- **THEN** focus visits every quest exactly once before it stops at the last one

#### Scenario: No neighbour
- **GIVEN** focus is on a quest in the rightmost column
- **WHEN** the player presses Right
- **THEN** focus stays on that quest

#### Scenario: Focused Tree is hidden and shown again
- **GIVEN** keyboard focus is on a node
- **WHEN** the player opens Map and returns to Tree
- **THEN** the next arrow key moves from that node and reveals the destination

### Requirement: Quest menu and labels work without a pointer
The Menu key or Shift F10 SHALL open the quest menu with focus on its first enabled item, and arrow keys and Enter SHALL pick an item. Each node SHALL announce its name, trader if external, and its projected state word.

#### Scenario: Picking by keyboard
- **WHEN** the player presses Shift F10 on a quest, then Down to Mark finished and Enter
- **THEN** a manual finished record is appended for that quest

#### Scenario: Screen reader label
- **WHEN** focus reaches Therapist's locked Quality Standard in Mechanic's view
- **THEN** its label reads "Quality Standard, Therapist, Locked"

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

### Requirement: Quest navigation from Progress returns to Tree

Ctrl F and Find in Quests SHALL show Tree before focusing search. Find from Progress SHALL close an overlay that would cover search but SHALL keep a docked inspector open. While an overlay already covers List or Tree, Ctrl F SHALL do nothing and the palette SHALL NOT offer Find in Quests. An inspector action on List that opens a quest in Tree SHALL show Tree before revealing the quest. Switching views without invoking Tree navigation SHALL NOT move focus into Tree while it is hidden.

#### Scenario: An inspector quest link returns to Tree
- **GIVEN** List shows a selected quest in its inspector
- **WHEN** the player chooses its Open in Tree action
- **THEN** Tree opens with that quest and trader selected and the quest revealed

#### Scenario: Find takes precedence over a covering overlay
- **GIVEN** List had an open inspector at 960 px before the player switched to Progress
- **WHEN** the player presses Ctrl F or chooses Find in Quests
- **THEN** Tree opens without the overlay and search receives focus

#### Scenario: A visible overlay keeps Find unavailable
- **WHEN** the inspector overlay is open on List or Tree at 960 px and the player presses Ctrl F or opens the palette
- **THEN** the overlay stays open with focus inside it after Ctrl F, and the palette does not list Find in Quests

#### Scenario: Find preserves a docked inspector
- **WHEN** the player uses Find from Progress after leaving an open docked inspector
- **THEN** Tree opens with search focused and the inspector docked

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

### Requirement: Loyalty lists requirements without verifying standing

For each trader with multiple catalog levels, Progress SHALL show the recorded level and, if there is a known target, the next level's required player level and standing. It SHALL show when the level is unknown or there is no next level. Standing SHALL be labelled unchecked, never met. Progress SHALL NOT show money spent or offer a standing editor.

#### Scenario: Next level requirements are readable
- **WHEN** the fixture has loyalty 1 and level 2 needs player level 15 and standing 0.20
- **THEN** the trader shows current level 1, next level 2, required player level 15 and standing 0.20 marked unchecked
- **AND** no money-spent entry or standing input is shown

#### Scenario: No standing evidence
- **WHEN** a next level's standing threshold is zero or missing, or scav cooldown settings contain a Fence reputation
- **THEN** the displayed requirement is zero or unknown as applicable and the standing status remains unchecked

#### Scenario: No target
- **WHEN** the trader's level is not known or is already the last listed level
- **THEN** the view shows Unknown or the recorded highest level, respectively, and does not list hypothetical requirements

### Requirement: Progress fits both Quests widths with the real fonts

Progress SHALL fit the Quests pane with the bundled Geist and Literata fonts at 960 by 720, 1081 by 720, 1660 by 870 and 1920 by 1080 logical pixels. Goal cards SHALL stack at 960 px and sit side by side when the pane fits them. The table SHALL keep trader identity, current level and next-level requirements when optional columns hide. Labels SHALL wrap rather than overlap. Requirements below the pane SHALL remain reachable by vertical scrolling.

#### Scenario: Both real-font widths
- **WHEN** the player opens Progress at each specified size
- **THEN** the view control fits, the cards follow the available pane width, and text and requirements do not overlap or overflow horizontally

#### Scenario: Narrowest docked pane
- **WHEN** the player opens Progress at 1081 by 720 after leaving List or Tree with its inspector open
- **THEN** each row shows the trader, current level and next-level requirements, including the unchecked standing threshold, without horizontal scrolling

#### Scenario: Long names or many traders
- **WHEN** a trader name wraps or the trader rows do not fit in the viewport
- **THEN** names and requirements stay separate, the full trader name is available, and the final row is reachable by scrolling

### Requirement: Goal text distinguishes listed quests from unavailable requirements

Kappa SHALL show recorded finishes out of listed quests and print the unchecked quest count only when positive. Accessible count information SHALL explain that trader loyalty, player level and Collector’s item hand-ins are separate and do not count. Lightkeeper SHALL show its existing quest counts when requirement data is available, and "Requirements unavailable for this mode" instead of any quest counts when it is not. This view SHALL NOT offer a Lightkeeper path action.

#### Scenario: Kappa counts recorded finishes only
- **WHEN** a fixture lists four Kappa quests with one log finish, one manual finish, one failure and one without a recorded state
- **THEN** Kappa shows "2 of 4" with the accessible label "2 of 4 listed quests finished"; an information control names the three excluded requirements without printing a zero unchecked count

#### Scenario: Lightkeeper root missing
- **WHEN** the mode’s task catalog has no affirmative Lightkeeper flag and the current wipe has recorded quest finishes
- **THEN** Lightkeeper says "Requirements unavailable for this mode" and shows no zero out of zero, unchecked quest count or path action

### Requirement: The player can record Lightkeeper access in Progress

Progress SHALL offer "I have Lightkeeper access" and show saved values as player-entered, not verified. The checkbox SHALL work without Lightkeeper requirement data when the mode's catalog and current progress are readable. The last manual change SHALL offer Undo and Redo. Access SHALL NOT change quest state or trader loyalty. A failed access write or Undo SHALL show its reason in the goal and keep the previous value shown.

#### Scenario: Set and undo access
- **WHEN** the player checks access with no prior value, then chooses Undo
- **THEN** the checkbox first shows checked and player-entered, then returns to the unset, unchecked state without changing the displayed quest progress
- **AND** Lightkeeper does not appear in the trader loyalty list

#### Scenario: Unchecking is a manual value
- **WHEN** the player unchecks a previously checked access value
- **THEN** it shows unchecked and player-entered, distinct from unset, and Undo restores checked

#### Scenario: No readable current wipe
- **WHEN** the current mode's catalog is shown but its local progress projection is stale, loading or unreadable
- **THEN** the checkbox and Undo and Redo actions are not actionable, and the pane does not show another mode's or wipe's access as current

#### Scenario: Saved but not yet reread
- **WHEN** an access write or Undo has committed and the read started after it has not landed
- **THEN** the checkbox and Undo and Redo remain disabled; the previous value is not offered for another action

#### Scenario: Access write fails
- **WHEN** the store reports a storage failure or busy for an access edit
- **THEN** the Lightkeeper goal shows that reason, no event is recorded and the previously shown access value remains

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

### Requirement: Progress cards show known quest counts

Progress SHALL show Kappa and Lightkeeper in separate cards with their written counts and unchecked states, omitting a zero unchecked count. Headline bars SHALL represent known finishes out of a positive count of listed or required quests. The completion color applies only when all of those quests are finished and no flags are unchecked. It does not indicate an unlock. Manual Lightkeeper access SHALL remain independent of the requirement flags and follow the first-write guard defined in Manual progress.

#### Scenario: Known goal counts
- **WHEN** Progress has one recorded finish out of four listed Kappa quests and two recorded finishes out of two required Lightkeeper quests, with no unchecked flags
- **THEN** the cards show the written counts, a quarter-length Kappa fill and a complete Lightkeeper fill

#### Scenario: All listed quests finished with unchecked flags
- **WHEN** all listed Kappa quests are finished but some goal flags are unchecked
- **THEN** the fill shows the ratio of listed quests finished without the completion color, and the card still prints the unchecked count

#### Scenario: A fraction cannot be shown
- **WHEN** a goal has unknown finished progress, unavailable requirements, or zero known required quests
- **THEN** that card shows the existing state or count in words without a progress bar

### Requirement: Progress compares loyalty in a read-only data table

Progress SHALL show existing loyalty facts in catalog order in a read-only X17 table with a sticky header, trader badges and names. It SHALL print recorded loyalty and draw pips for actual ranks when space permits. It SHALL explain unchecked standing and show the next-level requirements. A badge covered by the sticky header SHALL count as hidden for portrait downloads. The table SHALL NOT sort, select or open a trader, or offer new edits.

#### Scenario: Recorded and unknown loyalty
- **WHEN** one trader has listed ranks 0, 2 and 4 and recorded rank 0, and a second has no recorded rank
- **THEN** the first shows rank 0, one filled pip out of three, and rank 2 with its available requirements and unchecked standing
- **AND** the second shows Unknown without pips or a next-level target

#### Scenario: Scroll the trader table
- **WHEN** the player scrolls through enough traders for earlier rows to leave the view
- **THEN** the header is still visible above the current rows, the final row is reachable, and no horizontal scrolling is needed

#### Scenario: Standing is unchecked
- **WHEN** the table shows a next-level standing threshold, including zero or unknown
- **THEN** the row prints that threshold and says standing is unchecked, and the table explains that the game logs do not record standing

#### Scenario: The sticky header covers a badge
- **WHEN** the sticky header fully covers a portrait-enabled trader badge in a scrolled table
- **THEN** the covered badge does not start a portrait download and releases any hold it has
- **AND** it can show its portrait again after it scrolls back into view

### Requirement: Wide panes show the viewport in a minimap
The Tree SHALL show a 168 × 92 logical px read-only minimap outside the scrolling canvas viewport when the available pane is at least 1,080 logical px wide. It SHALL show the drawing and its visible viewport, follow scrolling on both axes, and stay out of keyboard focus and the accessibility tree.

#### Scenario: Wide graph and scrolling
- **WHEN** the Tree opens in a 1920 × 1080 window with the inspector docked and the player scrolls either axis
- **THEN** the minimap is visible and its viewport box moves to match the graph viewport

#### Scenario: Narrow and wide pane boundary
- **WHEN** the pane is below 1,080 logical px, including at a 960 × 720 window, or is at least 1,080 logical px wide
- **THEN** it has no minimap below the threshold; at or above the threshold, the minimap and scrolling viewport do not overlap and the last node can scroll fully into view

### Requirement: Tree drawing work stays bounded
Tree SHALL only lay out or prepare its drawing when the Quests area and Tree tab are selected and Settings is closed. An inspector scrim does not hide the Tree. Conditional links that exceed the dash-work limit SHALL draw as plain strokes without dropping prerequisite facts from the inspector. This SHALL NOT replace the existing fallback for more than 2,000 gutter crossings.

#### Scenario: Catalog or width changes outside Tree
- **WHEN** a different area or Quests view is shown and the catalog or pane width changes
- **THEN** the canvas does not do layout or path work until Tree is shown, then uses current inputs
- **AND** returning to an unchanged view preserves its scroll and selection

#### Scenario: Long conditional links exceed dash work
- **WHEN** the graph fits the gutter budget but conditional links exceed the dash-work limit
- **THEN** the links still draw as plain strokes where needed, and the inspector still names the required prerequisite states

#### Scenario: Conditional link fits the budget
- **WHEN** a link with known accepted states excluding Finished fits within the dash budget
- **THEN** the link is dashed whether or not its destination is locked

#### Scenario: Settings covers Tree
- **WHEN** the catalog refreshes and the window resizes while Settings covers Tree
- **THEN** no hidden canvas work runs; closing Settings draws the current catalog at the current width

### Requirement: Tree offers three graph views
Tree SHALL offer Whole trader, the default, Around selected and Kappa path. Changing graph views SHALL NOT change the chosen Whole trader scope. Arrow navigation, the selected path, node menus, state edits and the minimap SHALL operate on the drawn graph. Explicit quest jumps SHALL still reveal their targets.

#### Scenario: Focused graph
- **WHEN** the player opens Around selected with a valid selection
- **THEN** the graph shows the selected quest, its full known prerequisite chain and immediate unlocks, including relevant quests from other traders
- **AND** selecting a visible quest recenters the view on that quest without changing the Whole trader scope

#### Scenario: No valid selection or no known links
- **WHEN** Around selected has no valid selection
- **THEN** it prompts the player to choose a quest in Whole trader and leaves the view controls available
- **WHEN** the selected quest has no known links
- **THEN** it appears alone with a note that the data has no linked quests, unless its prerequisite list is unknown
- **AND** if the list is unknown the view says the prerequisites are unknown, not that there are no links

#### Scenario: Opening a menu in Around selected
- **WHEN** the player right-clicks an unlock, or focuses it and presses the Menu key
- **THEN** the menu stays anchored to that quest; after dismissal the view recenters on the quest if the mode, catalog and selection have not changed

#### Scenario: Visible unlocks
- **WHEN** Around selected draws the selected quest's immediate unlocks
- **THEN** the unlocks and their links stay readable without using prerequisite-path emphasis

#### Scenario: Narrowed graph movement and jumps
- **WHEN** the player moves with the arrow keys in a narrowed graph
- **THEN** keyboard focus moves only among drawn nodes
- **WHEN** the player explicitly opens a quest outside the current Kappa path
- **THEN** Whole trader opens for its trader and the quest is selected, visible and focused without an extra notice

#### Scenario: Explicit search jump keeps a useful narrowed view
- **WHEN** the player picks a quest from search in Around selected, or picks a quest already drawn in Kappa path
- **THEN** the view stays active, its saved trader becomes the result's trader, and the result is selected, visible and focused

#### Scenario: Trader pick and return to Around selected
- **WHEN** the player picks a trader in either narrowed view
- **THEN** Whole trader opens for that trader and its view control reflects the change
- **WHEN** an ordinary view switch or trader pick hides a valid selected quest
- **THEN** the hidden quest has no visible selection or focus, no path dimming is applied, and the inspector does not show the hidden quest
- **AND** the quest remains the center when the player next opens Around selected

### Requirement: Narrowed Tree views identify each quest's trader
In Around selected and Kappa path, every node SHALL show its trader's written name, or “Other trader” when unknown. The node menu and Tree inspector SHALL offer “Open in <trader>'s quests” for every quest whose trader is listed.

#### Scenario: Trader unknown in a narrowed view
- **WHEN** a drawn quest belongs to an unlisted trader
- **THEN** the node displays “Other trader” and has no owning-trader jump

#### Scenario: Owning trader jump from Kappa path
- **WHEN** the player opens a Kappa path quest in its owning trader's quests
- **THEN** Whole trader opens for that trader, and the requested quest is selected, visible and focused

### Requirement: Kappa path shows catalog evidence without guessing
Kappa path SHALL show quests marked for Kappa and their known prerequisites across traders, including Done quests. It SHALL distinguish prerequisite-only, required and unknown flags in words. The view SHALL use the existing quest projection without modifying quest facts, reevaluating progress or changing Progress totals.

#### Scenario: Known path
- **WHEN** Kappa path contains a Done quest and a prerequisite not marked for Kappa
- **THEN** the Done quest stays visible in its Done state and the prerequisite is explicitly described as not itself marked for Kappa

#### Scenario: Unknown flags and missing coverage
- **WHEN** an unknown-flag quest is on the known path
- **THEN** it appears with Kappa status Unknown
- **AND** an unknown-flag quest outside the path is omitted, with one line reporting the count of omitted unknowns
- **WHEN** no quest is marked for Kappa for the current mode
- **THEN** the view says so instead of showing an empty canvas

#### Scenario: A prerequisite list is unknown
- **WHEN** the Kappa path includes a quest whose prerequisite list is unknown
- **THEN** the view explains that some prerequisites are unknown and the inspector names the affected quest when it is on the selected path

### Requirement: Tree zoom uses the drawn geometry
The Tree SHALL provide named Zoom in, Zoom out and Fit controls. Fit SHALL show the full drawn graph. Zoom SHALL scale the node and its hit target together without scaling the controls or minimap; the minimap viewport outline SHALL follow the visible region of the active view. Zoom, reward and progress changes SHALL NOT rebuild the routed graph or dashes while the geometry inputs stay unchanged.

#### Scenario: Zoomed graph
- **WHEN** the player zooms in from Fit and scrolls the active graph
- **THEN** the nodes and their text enlarge together, their menus are reachable at their drawn locations and the minimap outline shows the smaller visible portion and its location

#### Scenario: Bounds and layout
- **WHEN** zoom reaches a limit or the viewport changes at Fit
- **THEN** a manual scale stays within 50–200% and Fit uses the resulting viewport with no negative offsets
- **AND** with the bundled fonts at 960 px and full width the view and zoom controls remain reachable without overlap in both themes

### Requirement: Tree zoom uses bounded manual steps
Tree SHALL open at 100%. Each manual step SHALL multiply or divide the scale by 1.25 within 50–200%. Fit SHALL NOT exceed 100% and MAY go below 50%; from there Zoom in SHALL go to 50% and Zoom out SHALL be disabled.

#### Scenario: Graph fits below the manual minimum
- **WHEN** fitting the full graph requires a scale below 50%
- **THEN** Fit displays the whole graph, Zoom out is disabled and Zoom in sets the scale to 50%

#### Scenario: Manual step reaches a bound
- **WHEN** the player repeatedly zooms in or out in manual mode
- **THEN** the scale advances by the stated step until it reaches 200% or 50%, respectively

#### Scenario: Switching views or resizing while fitted
- **WHEN** the graph view, drawn graph or viewport changes
- **THEN** an active Fit is recalculated, while a manual scale is kept

### Requirement: Chains start without empty rows
The Tree SHALL place each chain at the start of its allocated band without empty leading rows, keeping the order and spacing of nodes and links within that chain.

#### Scenario: Alignment moves every first slot down
- **WHEN** the node alignment would leave a completely empty row before the start of a chain
- **THEN** the chain and all its routes move up together and the next section starts after the compacted bounds

#### Scenario: Link crosses an empty slot
- **WHEN** a prerequisite link uses an interior pass-through slot
- **THEN** the leading-row adjustment preserves the reserved route and its clearances

### Requirement: Reward search distinguishes drawing from match totals
The Tree SHALL preserve catalog-wide reward totals, trader picker totals and the full reward inspector list when a graph view hides matches. It SHALL report matches in the drawn graph separately, mark visible matches and only attempt to scroll to a drawn match.

#### Scenario: Hidden and visible matches
- **WHEN** a reward filter matches quests both in and outside the current graph
- **THEN** the total and per-trader counts stay unchanged, the view reports the visible count, and only drawn matches are marked or scrolled to

#### Scenario: No drawn match
- **WHEN** the reward exists in the catalog but none of its matches are drawn
- **THEN** the Tree reports no matches in the view and does not scroll to a hidden quest

### Requirement: Tree keeps dimmed quests readable
Tree SHALL distinguish path and reward emphasis without making dimmed quest text unreadable in either Ember room. Its canvas SHALL use a faint dotted grid. Narrower column gutters SHALL still contain the link curves; crossings through columns SHALL use empty slots only.

#### Scenario: Selection dims unrelated quests
- **WHEN** a selected path leaves other quests dimmed
- **THEN** their names and secondary text meet at least 4.5:1 contrast against their rendered background in both Ember rooms

#### Scenario: A link spans occupied columns
- **WHEN** an edge requires both gutter curves and crossings between distant columns
- **THEN** curve control points stay inside the corresponding gutters and straight segments cross only reserved empty slots

### Requirement: Tree focus and pointer selection remain distinct
Tree SHALL show a separate focus outline for keyboard focus, not for pointer-only selection. The pointer SHALL still select a quest and highlight its path. Keyboard actions SHALL remain available after pointer selection.

#### Scenario: Keyboard movement
- **WHEN** the player moves focus between nodes using the keyboard
- **THEN** the focus outline follows the focused node without changing which quest is selected

#### Scenario: Keyboard activation keeps focus visible
- **WHEN** the player selects the focused node with Enter
- **THEN** the node shows the separate keyboard outline as well as its selected edge

#### Scenario: A click follows keyboard navigation
- **WHEN** the player selects a quest with the pointer after using the keyboard
- **THEN** the selected quest shows its selected edge without a keyboard focus outline, and keyboard navigation and the node menu remain available
