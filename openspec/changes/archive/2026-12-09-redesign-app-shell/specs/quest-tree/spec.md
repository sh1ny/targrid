# Spec Delta

## MODIFIED Requirements

### Requirement: Search finds quests and reward items
The area's search field SHALL list matching quests by name and matching items that some quest rewards, as two labelled groups. Picking a quest SHALL make its trader current, select it and scroll it into view. Picking an item SHALL apply a reward filter. Typing SHALL NOT change the current item advice, selected item or history. Ctrl F SHALL focus the field while Quests is shown.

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

### Requirement: An invalid graph is an error only in Quests
When the mode's quest graph cannot be built, the area SHALL show an error banner "Quest prerequisites in this data can't be drawn". The banner gives the cause in plain words, says prices, item advice and quest progress are not affected, and offers "Open item data in Settings". Map, Scanner, their answers and Settings' progress panel SHALL keep working.

#### Scenario: Cycle in the data
- **GIVEN** the catalog's prerequisites form a cycle
- **WHEN** Quests is shown
- **THEN** the error banner shows with the cycle cause, no graph is drawn, and switching to Map shows the map and its quest checklist as before

#### Scenario: Data fixed by a refresh
- **GIVEN** the error banner is shown
- **WHEN** a refresh brings a valid catalog for the same mode
- **THEN** the banner disappears and the current trader's graph is drawn

### Requirement: Quests has a Progress view

Quests SHALL open on Tree by default and offer Progress next to it in the top bar, both as Geist view tabs. Progress SHALL show goal requirements and counts when available, followed by trader loyalty for the effective mode. Switching views SHALL preserve the tree's trader, selection, reward filter and scroll position. Progress SHALL NOT show Tree's toolbar or offer edits to quest state or trader loyalty. The manual Lightkeeper access control is the only progress edit in this view.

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
