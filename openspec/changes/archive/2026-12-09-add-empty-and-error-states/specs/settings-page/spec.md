## MODIFIED Requirements

### Requirement: Item and map data section
Item and map data SHALL hold Refresh item data with one plain line on the item data's freshness, and Refresh map data with one plain line on the map data's freshness. Each refresh SHALL be disabled while it runs or while no game mode is known, and Refresh map data also while no map data is available. The catalog failure banner's "Refresh" SHALL replace that row's ordinary Refresh item data action while the banner is shown. A failed refresh SHALL appear inline in plain words.

#### Scenario: Refresh map data
- **WHEN** the mode is PvP and the player presses Refresh map data
- **THEN** the button reads "Refreshing map data…" and is disabled until the refresh ends

#### Scenario: Unknown mode
- **WHEN** no game mode is known
- **THEN** both refresh buttons are disabled and the section points the player to the mode control

#### Scenario: No map data available
- **WHEN** a game mode is known but no map data is available
- **THEN** Refresh map data is disabled, Refresh item data is enabled, and the map data notice says what to check instead of offering a request that cannot run

#### Scenario: Map data refresh fails
- **WHEN** the map data refresh fails
- **THEN** a banner says the map data refresh failed, the map keeps the data it had, and the existing Refresh map data control remains its retry when enabled

## ADDED Requirements

### Requirement: Item data failure reports the cause and what stayed available
The item data banner SHALL use the catalog's own failure message as its body. With a saved snapshot its title SHALL read "Item data out of date"; without one it SHALL read "No item data yet". A connection failure SHALL use the offline style. Refresh SHALL use the existing user-initiated refresh; displaying the banner SHALL NOT make a request or promise an automatic retry.

#### Scenario: An offline catalog refresh keeps a snapshot
- **WHEN** tarkov.dev cannot be reached and the current mode has saved item data
- **THEN** an inline neutral banner reads "Item data out of date" with the controller's unchanged failure and retention message, and offers only "Refresh" as the retry

#### Scenario: No cache and bad item data
- **WHEN** a known mode's catalog refresh fails with invalid or incomplete data and there is no snapshot
- **THEN** an inline error banner reads "No item data yet" with the controller's unchanged cause, and Refresh starts one existing manual refresh

#### Scenario: Saved item data cannot be opened
- **WHEN** the current mode's saved item data cannot be read and no download has failed
- **THEN** an inline error banner reads "No item data yet", says the saved item data could not be opened, and offers Refresh

#### Scenario: Stale status without a download failure
- **WHEN** the current mode is using a stale snapshot but no request failed
- **THEN** the section says the item data is out of date without reporting a connection or download failure
