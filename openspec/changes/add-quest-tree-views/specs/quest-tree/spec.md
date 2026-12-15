# Quest Tree delta

## ADDED Requirements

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

## MODIFIED Requirements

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

### Requirement: Inspector shows the selected quest

The Quests inspector SHALL show the quest selected in List or Tree. It SHALL show its trader, Kappa and Lightkeeper tags, availability and lock reasons, recorded state with source and controls, unlock path, direct unlocks with their required states, and start and finish item rewards. An unknown flag SHALL read "not checked" with a dashed tag, except the Kappa tag in Kappa path SHALL read "Kappa: Unknown" when its flag is unknown. If Lightkeeper requirements are unavailable for the mode, its tag SHALL read "Lightkeeper: not checked" with a dashed border, not "Lightkeeper: not required". With no selection and no reward filter it SHALL say "No quest selected". Goal totals and the full trader loyalty list SHALL stay in Progress. A selected quest can show its trader's known loyalty and next level requirements without claiming standing is met.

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
