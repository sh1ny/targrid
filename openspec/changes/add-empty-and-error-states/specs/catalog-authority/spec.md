## MODIFIED Requirements

### Requirement: Selecting a known mode starts one catalog refresh
When the app selects a known mode, at launch or by switching, and its cached load ends, the app SHALL start one catalog refresh without user action and without delaying startup or the switch, unless a later selection superseded it or its catalog is already `current`. `unknown` mode SHALL start none. The app thus contacts the catalog source on every launch and mode switch.

#### Scenario: Launch with a cached snapshot
- **WHEN** the app launches into a known mode whose cached snapshot loads, and the source returns a valid catalog
- **THEN** the cached snapshot is published `stale` first, the status is `loading` while the fetch is in flight, startup completes before the fetch returns, exactly one fetch is made for that mode, and the status then becomes `current`

#### Scenario: Launch with no cache
- **WHEN** the app launches into a known mode with no cached snapshot, and the source returns a valid catalog
- **THEN** the status is `missing` once the cached load ends, then `loading` while the fetch is in flight, exactly one fetch is made for that mode, and the status then becomes `current`

#### Scenario: Unreadable cache still refreshes
- **WHEN** the cached catalog for the selected known mode fails to load and no download has failed
- **THEN** the status is first `failed` with "Saved item data could not be opened.", then exactly one fetch is made, and its valid result makes the status `current`

#### Scenario: Unknown mode makes no request
- **WHEN** the selected mode is `unknown`, at launch or by switching
- **THEN** no catalog fetch is made and the status is `missing`

#### Scenario: Selection superseded during the cached load
- **WHEN** the user switches from mode A to mode B before A's cached load has ended
- **THEN** no fetch is made for A, and exactly one fetch is made for B

#### Scenario: Manual refresh already succeeded during the cached load
- **WHEN** the user presses Refresh while the selected mode's cached load is running, and that fetch publishes a `current` catalog before the cached load ends
- **THEN** no automatic fetch is made for that selection

#### Scenario: Manual refresh during the automatic one
- **WHEN** the user presses Refresh while the automatic refresh for the same mode is in flight
- **THEN** no second fetch is made, and both complete with the one fetch's result

#### Scenario: A late cache error does not replace a failed download
- **WHEN** the current mode's download fails before its initial cache read, and that cache read subsequently fails too
- **THEN** the catalog keeps the download's cause and no snapshot is shown
