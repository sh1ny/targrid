## ADDED Requirements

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
The inspector SHALL group available quest navigation actions below the objectives and show rewards as tags under their existing phases. It SHALL show affirmative and unchecked goal flags, with all flags visible on Kappa path. It SHALL show the detailed loyalty line only when loyalty locks the quest.

#### Scenario: Quest with several navigation destinations
- **WHEN** a selected quest has navigation actions and rewards in both phases
- **THEN** navigation follows the objectives and both reward phases retain their own tags

#### Scenario: Flag does not apply or loyalty is not blocking
- **WHEN** an inspected quest is not required for a goal and is not locked by loyalty
- **THEN** the non-applicable flag is omitted except on Kappa path, and the detailed loyalty line is omitted

## MODIFIED Requirements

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
