# Spec Delta

## MODIFIED Requirements

### Requirement: Times are shown in local time
History row ages and the Scanner answer block's and Map card's provenance lines SHALL be relative ages (workspace-shell). Other times shown outside the Diagnostics section of Settings SHALL be in the user's local time zone, as a time for today and a date and time for an earlier day, never as a UTC ISO 8601 string. A missing time SHALL be shown as unknown. UTC ISO 8601 times SHALL appear only inside Diagnostics.

#### Scenario: History row time
- **WHEN** a history row was observed 3 minutes ago
- **THEN** the row shows `3 min` and no `T` or `Z` ISO time

#### Scenario: Earlier day
- **WHEN** a history row was observed 2 days ago
- **THEN** the row shows `2 d`

#### Scenario: Missing flea quote time
- **WHEN** the flea quote has no source time
- **THEN** the Scanner answer block and Prices Updated row say (and the Map card says the same when it shows the Flea quote) "price time unknown"

#### Scenario: No UTC time in the inspector
- **WHEN** the Scanner's inspector is open with item data, a price time and progress all known
- **THEN** no text in the inspector contains an ISO 8601 time with `T` and `Z`
