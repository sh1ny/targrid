## MODIFIED Requirements

### Requirement: The scav cooldown counts down to ready
The scav cooldown shown SHALL be the active app mode's: the start plus the length, minus the current time. It SHALL show the remaining time while above zero and "ready" once it reaches zero or when that mode has no start. A change of reputation, item data or progress SHALL change the remaining time at once.

#### Scenario: Counting down
- **WHEN** the seasonal start is 20:05:00, the length is 25:00 and the clock reads 20:20:30
- **THEN** the scav entry shows 9:30

#### Scenario: Ready
- **WHEN** the seasonal start is 20:05:00, the length is 25:00 and the clock reads 20:31:00
- **THEN** the scav entry shows ready

#### Scenario: Reputation changed while counting
- **WHEN** the scav entry shows 9:30 with modifier 1 and the Fence reputation is raised to a level with modifier 0.8
- **THEN** the scav entry shows 4:30 at the next display update

#### Scenario: Mode switched
- **WHEN** a seasonal cooldown is running and the active mode changes to PvE, which has no start
- **THEN** the scav entry shows ready for PvE and the seasonal start is kept

#### Scenario: Mode from the logs
- **WHEN** no mode is chosen, the logs detect PvP, and a PvP cooldown is running
- **THEN** the scav entry shows the PvP countdown

#### Scenario: No mode known
- **WHEN** the logs detect no mode and no mode is chosen
- **THEN** the scav entry shows "unknown" with the reason that no mode is known
