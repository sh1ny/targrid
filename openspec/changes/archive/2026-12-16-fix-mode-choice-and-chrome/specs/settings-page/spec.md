## ADDED Requirements

### Requirement: The sidebar shows the current Settings section
Settings SHALL mark one current section with the Segment On fill, an 8 px radius, Ink text and selected accessibility semantics. A click or link SHALL select its destination. On ordinary content scroll, select the last title at or above the top edge, General if none, or the last section at the bottom. Do not move keyboard focus on scroll.

#### Scenario: Scroll to another section
- **WHEN** the player scrolls the Settings content from General to Game files
- **THEN** the highlight and selected semantics move to Game files without moving focus

#### Scenario: Keyboard focus scrolls to another section
- **WHEN** keyboard focus scrolls the content until another section's title reaches the top edge
- **THEN** that section is highlighted and focus stays on the control

#### Scenario: Return to the top
- **WHEN** the player scrolls down and then back to the top of Settings
- **THEN** General holds the highlight and selected semantics

#### Scenario: Choose a section near the bottom
- **WHEN** the player chooses Shortcuts or Diagnostics and it cannot reach the top of the viewport
- **THEN** the chosen section still holds the highlight and selected semantics after scrolling stops

### Requirement: General and the mode chip share the active game mode
General SHALL show the active game mode when no save is pending. A mode chosen in General SHALL follow the same precedence rule as one chosen from the top bar. The help text SHALL explain that a choice stays until the game reports its mode again.

#### Scenario: Make a choice after detection
- **GIVEN** the game log last reported PvP
- **WHEN** the player chooses Seasonal in General and the save succeeds
- **THEN** General and the mode chip show Seasonal

#### Scenario: A later report replaces the choice
- **GIVEN** the current mode is a manual Seasonal choice
- **WHEN** the game writes a new PvP mode record
- **THEN** General and the mode chip show PvP

#### Scenario: General uses an available report
- **GIVEN** a saved Seasonal pick and a previously read PvP report
- **WHEN** the player chooses Use game log in General
- **THEN** PvP is active and the saved choice and time are cleared

#### Scenario: General uses the game log without a report
- **GIVEN** a saved pick and no recognized report in this run
- **WHEN** the player chooses Use game log in General
- **THEN** no mode is selected, the saved choice and time are cleared and the action is disabled

#### Scenario: Mode report arrives while the catalog is still loading
- **GIVEN** General saved a choice and its catalog has not finished loading
- **WHEN** a later valid report supplies another mode
- **THEN** General reflects the reported mode and does not show a save error for the choice that was committed
