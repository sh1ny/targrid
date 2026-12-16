# Workspace shell delta

## ADDED Requirements

### Requirement: Quests and Map use the workspace edges
Quests and Map SHALL meet the work column edges without an outer card or margin. Where panes meet, they SHALL be separated by a hairline. Scanner SHALL retain its existing workspace treatment.

#### Scenario: Wide docked workspace
- **WHEN** the player opens Quests or Map with the inspector docked
- **THEN** the view meets the rail, top bar, status bar and inspector edges without a rounded outer card, and the Tree uses a full-width toolbar with a bottom hairline, 12 px vertical and 16 px side padding above the edge-to-edge graph

#### Scenario: Overlay and adjacent area
- **WHEN** the inspector opens as an overlay at 960 px and the player later switches to Scanner
- **THEN** Quests and Map keep their edge-to-edge bounds when the overlay is dismissed, and Scanner keeps its existing inset

### Requirement: Frame chrome exposes its active state and fits its labels
The frame SHALL use X16 rail item padding and gap without additional vertical wrapping. The wordmark SHALL use 0.16 em tracking. Search SHALL show the full label when it fits, shorten it as needed, and keep the same action and accessible name through compaction. The Inspector toggle SHALL use the Hover fill while enabled and open.

#### Scenario: Wide frame
- **WHEN** the frame has room for the wordmark and full Search label
- **THEN** the rail keeps its 2 px item gaps, the wordmark uses increased tracking, Search reads “Search items, quests, maps and commands”, and the Inspector toggle shows its open state

#### Scenario: Narrow frame or unavailable inspector
- **WHEN** Search compacts or Settings makes the Inspector unavailable
- **THEN** Search still opens the same palette without clipped text, and the disabled Inspector does not show the open fill

#### Scenario: Focused rail item remains outlined
- **WHEN** keyboard focus moves through the rail items, including when the upper group scrolls
- **THEN** all four sides of the focus outline stay visible and item gaps stay 2 px
