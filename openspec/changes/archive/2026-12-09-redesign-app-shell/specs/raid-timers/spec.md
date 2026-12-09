# Spec Delta

## MODIFIED Requirements

### Requirement: Timers show in one chip in Targrid's window only
One chip in the top bar SHALL show each enabled timer with its existing value: In raid or Last raid, Run-through and Scav. Times SHALL read m:ss under an hour and h:mm:ss otherwise. The chip SHALL take no space if none is shown. Full labels and unknown reasons SHALL remain in the tooltip and accessible label. Activating the chip SHALL open Raid timers in Settings. Nothing SHALL draw outside the app window.

#### Scenario: All timers on in a raid
- **WHEN** all timers are on, time in raid is 12:34, the run-through countdown is 0:00 and the scav cooldown is ready
- **THEN** the chip shows "In raid 12:34", "Run-through done" and "Scav ready" on Map, and the same on Scanner

#### Scenario: Counting run-through warns in ink
- **WHEN** the run-through timer is counting down
- **THEN** its timer value uses `warn-ink` in both Ember rooms until the count ends

#### Scenario: Long raid
- **WHEN** time in raid is 1 h 2 min 5 s
- **THEN** the chip shows "In raid 1:02:05"

#### Scenario: Timers off
- **WHEN** the timers are turned off
- **THEN** no timer chip is shown on Map or Scanner and no periodic update runs

#### Scenario: Only the scav cooldown chosen
- **WHEN** the timers are on and only the scav cooldown is chosen
- **THEN** the chip shows only the scav entry

#### Scenario: Last raid and unknown scav values
- **WHEN** the player enables only Last raid with a known value, then only Scav with an unknown cooldown
- **THEN** the chip first shows Last raid and its elapsed time, then "Scav unknown" and the reason in the full label

#### Scenario: All three entries survive compaction
- **WHEN** Map or Scanner is at 960 × 720 with all three timers enabled and the clock slot shrinks
- **THEN** all three values remain visible, Run-through shortens before In raid or Last raid if needed, and the tooltip and accessible label give the full values and words

#### Scenario: The interim chip opens settings
- **WHEN** the player activates the clock chip
- **THEN** the Raid timers section opens and gets focus instead of showing a separate clock popover

## RENAMED Requirements

- FROM: `### Requirement: Timers show in a strip in Blackgrid's window only`
- TO: `### Requirement: Timers show in one chip in Targrid's window only`
