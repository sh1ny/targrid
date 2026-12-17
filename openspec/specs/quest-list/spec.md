# quest-list Specification

## Purpose
Helps the player see which quests they can take or work on now, and find them by trader and map without reading the Tree.

## Requirements

### Requirement: Every quest has exactly one status group

List SHALL put each quest in one of Available now, Active, Locked and Done. It SHALL preserve recorded state and source. Pending or failed edits SHALL NOT count as recorded states or gates. Only M11's gates with none unchecked can confirm Available now. A recorded start takes precedence. Locked means the List cannot confirm availability, not that every gate failure is proven. Unreadable progress SHALL NOT go to the evaluator as an empty snapshot.

#### Scenario: Catalog partitions once
- **WHEN** List reads a current progress snapshot with recorded starts, finishes and unstarted quests with both passing and failing gates
- **THEN** each quest appears in exactly one of the four groups and each group count equals its membership

#### Scenario: Recorded failures keep their state
- **WHEN** a quest is recorded Failed and the catalog does not say it can restart
- **THEN** the quest appears in Done with the word Failed, not Done, for its recorded state
- **AND** a recorded Failed quest the catalog says can restart is evaluated under the existing entry gates and keeps Failed as its recorded state

#### Scenario: Missing record differs from unreadable progress
- **WHEN** a readable snapshot has no state for a quest, including after a Clear
- **THEN** the inspector shows Unknown as the recorded state, and the entry gates decide whether the List row shows Available or Locked without repeating Unknown
- **AND** without a readable current snapshot List treats every catalog quest as Locked with a reason, shows no old recorded states or sources, and makes no availability claim

### Requirement: Locked quests explain why

Every locked quest SHALL show a written reason in its List row and the shared quest details. Known blockers and unchecked facts SHALL remain distinct. The details SHALL list all applicable reasons. Missing names SHALL use readable fallback wording rather than catalog IDs.

#### Scenario: Season 1 locks name the requirement
- **WHEN** different quests are gated by trader loyalty, unconfirmed dialogue, and a taken alternative
- **THEN** their rows name the required trader and loyalty comparison, the trader to talk to if known, and the alternative quest if known, respectively
- **AND** the details distinguish an alternative already taken from a lock based on a recorded start

#### Scenario: An unchecked gate is not proof of failure
- **WHEN** a quest has an unchecked gate, even though no known gate blocks it, or a checked name is missing from this catalog
- **THEN** the row explains what could not be checked or names the kind of blocker without an ID, and the quest is not in Available now

### Requirement: Traders show local loyalty and available counts

List SHALL show All traders and the current catalog traders with their recorded loyalty and the number of quests in Available now. Trader and status counts SHALL use the same classification as the rows. A quest whose trader is missing or not listed SHALL remain reachable under Other and All traders.

#### Scenario: Trader filter and rank zero
- **WHEN** Fence has a recorded level of zero and two confirmed available quests, while another trader's level is unset
- **THEN** Fence shows loyalty level 0 and two available; the other trader shows an unknown level
- **AND** choosing Fence restricts the status counts and rows to Fence's quests

#### Scenario: Unreadable roster
- **WHEN** current local progress cannot be read but the catalog is available
- **THEN** trader loyalty and available counts are unknown rather than carried over or displayed as zero

### Requirement: List filters and map groups keep one row per quest

List SHALL open on Available now with By map on. It SHALL offer Kappa only, a map filter, and a way to turn grouping off. A quest with more than one explicit map SHALL match a filter for any of those maps but SHALL NOT repeat in the same list. Unknown Kappa membership SHALL NOT match Kappa only.

#### Scenario: Group and filter a quest with several maps
- **WHEN** a quest with a known primary map also has an objective explicitly on another map
- **THEN** it appears only once under the primary map with Any map selected, and only once under the selected map when filtered to the other map

#### Scenario: Grouping without a known map
- **WHEN** a quest has no known map or the chosen filters match nothing
- **THEN** the quest remains reachable without a map filter under an explicit no-known-map group, or the List says that the filters matched no quests, respectively
- **AND** no Map action is offered without a known destination

### Requirement: List rows and details stay reachable at both widths

With bundled Geist and Literata, List SHALL fit 960 × 720, 1,081 × 720 with the inspector docked, and 1,920 × 1,080 logical pixels without horizontal scrolling. The available pane width SHALL decide whether trader choices use a sidebar or a compact picker. Selecting a quest SHALL show it in the existing inspector without switching to Tree.

#### Scenario: Compact and wide layouts
- **WHEN** the player opens List at 960 × 720, at 1,081 × 720 with the inspector docked, and at 1,920 × 1,080, with a long quest name, a long lock reason and enough rows to scroll
- **THEN** status and trader controls are reachable, the lock reason can be read in details, the last row can be reached by scrolling, and the List has no horizontal overflow

#### Scenario: The inspector becomes an overlay
- **WHEN** the player opens a quest from the 960 px List and closes the inspector without switching areas
- **THEN** the inspector shows that quest, List stays selected, and focus returns to the row if it remains eligible or to the List region otherwise

### Requirement: Quest details show catalog pictures and recorded objectives

The inspector SHALL show the selected quest's catalog picture through the shared cache while visible. List rows SHALL NOT fetch quest pictures. The inspector SHALL list catalog objectives and their recorded progress without offering objective edits or inventing counts. A Map action SHALL navigate to a known map and SHALL NOT claim there is a marker there. The List row's Map button SHALL name its destination in its tooltip and accessible label, even when By map is off.

#### Scenario: Recorded count and completion show next to unknowns
- **WHEN** selected quest details have a known counter value of zero, a completed objective and an objective with no progress record
- **THEN** zero and completed state are shown as recorded, the completed objective is dimmed and struck through, and the unrecorded objective has an empty dashed mark with an accessible description
- **AND** one line above the objectives reports Progress not recorded for 1 of 3; no zero or completion is implied for that objective

#### Scenario: Current progress cannot be read
- **WHEN** the quest is known but the current progress read is pending or unavailable
- **THEN** objectives do not imply zero or completion, and the pane does not claim that records are absent

#### Scenario: Picture missing or rebound
- **WHEN** the picture is missing, refused or not ready, the inspector is hidden, or a different quest is selected
- **THEN** the details remain usable, the old picture does not appear on the new quest, and a hidden or rebound picture releases its lease

#### Scenario: Map action with no marker on the destination
- **GIVEN** a quest has a resolved map but no marker there
- **AND** the List row's Map button names the resolved map in its tooltip and accessible label
- **WHEN** the player activates Map for that quest
- **THEN** the app opens that map without selecting or claiming a quest marker

### Requirement: List explains unavailable inputs

List SHALL distinguish an unknown mode, pending quest data and a mode with no quest data. A graph that cannot be drawn SHALL NOT remove otherwise readable catalog rows or plan data supported by the same mode. List SHALL NOT borrow quest rows, counts or suggestions from another mode or wipe.

#### Scenario: A graph cannot be drawn
- **WHEN** the current mode's catalog is usable but a prerequisite graph cannot be drawn
- **THEN** List still browses the catalog and the inspector says the path cannot be drawn rather than replacing it with a different quest's path

#### Scenario: Mode switches while catalog or progress reads are pending
- **WHEN** the effective mode or wipe changes before a read completes
- **THEN** no previous mode's rows or previous wipe's states, counts or suggestions appear as current

#### Scenario: Quest identities are ambiguous
- **WHEN** a damaged catalog contains two rows with the same quest ID
- **THEN** List gives an Item and map data recovery action and does not present either row or a suggestion from that catalog

### Requirement: Inspector opens a quest in its real List group
Open in List in the quest inspector outside List SHALL select the current-mode quest in its actual List status group, scroll to the row and move keyboard focus to it. The action SHALL clear only filters that would hide the row and preserve grouping. It SHALL NOT change recorded quest state.

#### Scenario: Destination row is offscreen
- **WHEN** the player opens a quest whose actual group is not current and whose row is not mounted
- **THEN** List selects the actual group and the quest, removes conflicting trader, map or Kappa filters, preserves compatible filters and map grouping, and scrolls and focuses the exact row

#### Scenario: Compatible filters and hidden saved map
- **WHEN** the target matches the active trader and affirmative Kappa filters but a saved map filter cannot be resolved
- **THEN** List clears the saved map filter and preserves the trader and Kappa filters

#### Scenario: Stale or superseded navigation
- **WHEN** the target leaves the effective catalog, the mode changes, the player leaves List, or a later navigation supersedes a pending row reveal
- **THEN** the old request does not select or focus a different row or steal focus from the destination

#### Scenario: Target moves groups before the focus handoff
- **WHEN** new progress moves the quest to a different group while its row reveal is pending
- **THEN** the pending reveal is canceled; it does not switch groups again or focus a different quest

#### Scenario: Player interrupts a pending reveal
- **WHEN** the player scrolls, changes a List control, selects another row or moves focus while a reveal is pending
- **THEN** the reveal stops and does not scroll or take focus again

#### Scenario: End of a short or grouped list
- **WHEN** Open in List targets the first or last row
- **THEN** that row is visible and focused with the same scroll bounds as reaching it by scrolling, whether or not map grouping is on

### Requirement: List rows align quest work
List SHALL use compact two-line quest rows and loading placeholders of the same height. A row SHALL show the quest name, written state and applicable lock reason, align map and progress columns, and prioritize progress over the map tag when space is tight. The trader roster SHALL show names, loyalty and available counts in compact rows. List SHALL keep the next-raid suggestion independent of its filters.

#### Scenario: Wide List
- **WHEN** List shows quests with known destinations and recorded progress
- **THEN** map and progress columns align, and a confirmed available quest without recorded work can show Ready to start without gaining a recorded zero
- **AND** known required Kappa membership has a star with an accessible label

#### Scenario: Tight List
- **WHEN** the quest pane cannot fit all columns
- **THEN** it drops the map tag before the progress column and keeps a map action for a resolved destination
- **AND** selecting the row still makes its full lock reason readable in the inspector

#### Scenario: Larger text at the docked width
- **WHEN** List shows two-line quest rows at 150% text scale in a 1,081 px window with the inspector docked
- **THEN** the row height grows to keep both lines readable, and the same scaled extent is used by loading rows and keyboard reveal

#### Scenario: Larger text in the trader sidebar
- **WHEN** List shows the trader sidebar and a next-raid suggestion at 150% text scale in a 1,920 px window
- **THEN** trader and suggestion rows grow so their text is not clipped and their controls stay reachable

#### Scenario: Trader loyalty is known or missing
- **WHEN** one trader has level 3 and another has no recorded loyalty
- **THEN** the roster shows LL3 and LL ? respectively, with full spoken and tooltip descriptions, and labels what its counts represent

#### Scenario: Missing next-raid suggestion
- **WHEN** the needed inputs are available but there is no suggestion
- **THEN** List omits the suggestion row
- **AND** when an input is still needed, List keeps the existing explanatory status without repeating a recovery action

### Requirement: Empty-filter actions restore quests
When quest data is ready and filters leave the chosen status empty, List SHALL name the active filters. It SHALL offer the first single removal that restores rows in Kappa, map, trader order, or Clear filters if removing all three restores rows and no single removal does. It SHALL preserve status and grouping. If the status itself is empty, it SHALL say so without offering a button. It SHALL keep the existing status while quest data loads or is missing.

#### Scenario: Several single removals would work
- **WHEN** turning off Kappa only or removing the map filter would each reveal a quest in the current status
- **THEN** List offers Turn off Kappa only, and activating it restores rows without altering map, trader, status or grouping

#### Scenario: Several filters must change
- **WHEN** no one filter removal reveals a quest, but the unfiltered status has quests
- **THEN** List offers Clear filters, which clears Kappa, map and trader and restores rows in the selected status without changing grouping

#### Scenario: Status is genuinely empty
- **WHEN** no quest has the selected status even with every optional filter removed
- **THEN** List names the empty status, offers no recovery button, and does not change status

#### Scenario: Catalog or progress is not ready
- **WHEN** the catalog is still loading or unavailable, or a status other than Locked is selected while current progress is loading or unreadable
- **THEN** List shows the existing data state rather than treating missing rows as an empty filter result
- **AND** an empty Locked list still names its active filters and offers recovery under the normal rules

#### Scenario: Recovery moves focus to the List
- **WHEN** a player activates the recovery button with the keyboard
- **THEN** the List region receives focus when the button disappears

### Requirement: Inspector keeps quest navigation below objectives
The inspector SHALL group available quest navigation actions below the objectives, show phase-specific reward tags, and show the detailed loyalty line only when loyalty locks the quest. It SHALL use the same goal indicators as the Tree inspector.

#### Scenario: Quest with several navigation destinations
- **WHEN** a selected quest has navigation actions and rewards in both phases
- **THEN** navigation follows the objectives and both reward phases retain their own tags

#### Scenario: Flag does not apply or loyalty is not blocking
- **WHEN** an inspected quest is not required for a goal and is not locked by loyalty
- **THEN** the non-applicable flag is omitted except on Kappa path, and the detailed loyalty line is omitted

### Requirement: List menu entries with details are distinct
In the Other ideas menu and the compact trader picker, each entry SHALL show its name on its own line and its details below in the quieter detail style. The space between the text of two entries SHALL be larger than the space between the lines inside one entry. Each entry SHALL remain one menu item whose accessible name includes its name and all its details.

#### Scenario: Short and long trader lists
- **WHEN** the player opens Other ideas with one map that names several pickup traders and one that names none
- **THEN** each entry shows the map name on its own line and its counts below, followed by its traders when there are any
- **AND** the space between the two entries is larger than the space between the name and the details

#### Scenario: Wrapped details at larger text
- **WHEN** the details wrap onto more lines at 100% or 200% text scale
- **THEN** no text is clipped and the space to the next entry is larger than the space between the wrapped lines

#### Scenario: Choose an entry
- **WHEN** the player chooses an Other ideas entry with the pointer or the keyboard
- **THEN** the Map opens on that entry's map

#### Scenario: Screen reader reads an entry
- **WHEN** a screen reader reaches an Other ideas entry
- **THEN** it finds one menu item that reads the map name, the counts and the traders

#### Scenario: Compact trader picker
- **WHEN** the player opens the trader picker in a window too narrow for the trader list
- **THEN** each trader's name, loyalty and available count form one entry, and the space to the next entry is larger than the space between its lines
