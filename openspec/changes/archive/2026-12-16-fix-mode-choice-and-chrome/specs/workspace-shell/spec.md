## ADDED Requirements

### Requirement: The timer chip keeps even insets at every density
The raid timer chip SHALL use equal left and right insets in every density. Each label and its bolder value SHALL share a baseline. The top bar SHALL use the rendered chip width when deciding whether to compact or wrap.

#### Scenario: All three timers are visible
- **WHEN** the wide top bar shows all three timers
- **THEN** the last value has the same inset as the clock icon and each label and value share a baseline

#### Scenario: A full timer chip does not fit
- **WHEN** the bar compacts the chip, including to a clock icon alone
- **THEN** the chip preserves equal end insets and fits in the space reserved for it

### Requirement: Popup menus use Ember styling
Popup menus in the top bar and Quests SHALL use a Lifted Card with a 12 px radius, 6 px padding and compact rows with an 8 px radius. The game mode menu SHALL open below the chip and mark the active mode.

#### Scenario: Open the mode menu
- **WHEN** the player opens the mode chip while PvP is active
- **THEN** the popup opens below the chip and marks PvP as current

#### Scenario: Use game log with a report
- **GIVEN** a saved Seasonal pick and a previously read PvP report
- **WHEN** the player chooses Use game log in the top bar menu
- **THEN** the saved choice and time are cleared, PvP is active and the mark is on PvP

#### Scenario: Use game log without a report
- **GIVEN** a saved pick and no recognized report in this run
- **WHEN** the player chooses Use game log in the top bar menu
- **THEN** the saved choice and time are cleared, the chip shows Unknown and the action is disabled

#### Scenario: Dismiss or use a Quests popup
- **WHEN** the player dismisses a Quests popup with Escape or reopens it and chooses an option
- **THEN** dismissal leaves the previous choice intact and choosing an option still applies that choice
