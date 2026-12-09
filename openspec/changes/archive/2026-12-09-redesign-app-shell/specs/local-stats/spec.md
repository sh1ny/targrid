# Spec Delta

## MODIFIED Requirements

### Requirement: The Stats dialog shows the current mode's stats
Stats on the rail SHALL open a dialog for the app's current mode showing flea sales, items sold, roubles earned and raids per map with their total, maps ordered by raid count. It SHALL show since when stats are counted: the last clear time, or "since stats began" when never cleared. With nothing stored for the mode it SHALL say "No raids or flea sales counted yet."

#### Scenario: Stats for the current mode
- **WHEN** the current mode is PvP with 3 Customs raids, 1 Woods raid and 2 sales, and the dialog opens
- **THEN** it shows Customs 3, then Woods 1, a total of 4 raids, and 2 flea sales, without PvE stats

#### Scenario: Empty stats
- **WHEN** the dialog opens for a mode with nothing stored
- **THEN** it shows "No raids or flea sales counted yet."

#### Scenario: Mode not known yet
- **WHEN** the dialog opens while the app's mode is unknown
- **THEN** it shows "Stats show once the game mode is known." and no totals, not those of raids and sales stored with no mode

#### Scenario: Mode changes while open
- **WHEN** the current mode changes from PvP to PvE while the dialog is open
- **THEN** the dialog shows the PvE stats

#### Scenario: New sale while open
- **WHEN** a sale is stored while the dialog is open
- **THEN** the shown sale count goes up by one
