# Spec Delta

## MODIFIED Requirements

### Requirement: Targrid has its own local data

Targrid SHALL use `%LOCALAPPDATA%\Targrid\targrid.sqlite` for its database and the same product directory for caches and scan logs. It SHALL NOT read, copy, move or delete the previous product's `%LOCALAPPDATA%\Blackgrid` profile or use it as a fallback.

#### Scenario: First launch with no local profiles
- **WHEN** Targrid first starts and there is no Targrid or Blackgrid profile
- **THEN** it creates `%LOCALAPPDATA%\Targrid\targrid.sqlite` with no saved settings, pins, or history from an earlier app session

#### Scenario: Blackgrid profile exists at first launch
- **WHEN** a Blackgrid profile holds saved settings, progress, pins, history and diagnostic files and no Targrid profile exists
- **THEN** Targrid starts with defaults and no records from Blackgrid, creates its own database, and leaves the Blackgrid directory and its contents untouched

#### Scenario: Both profiles exist
- **WHEN** the two profiles exist and the Targrid database has saved settings and history
- **THEN** Targrid reads its own data and leaves the Blackgrid profile untouched

#### Scenario: Targrid profile cannot be opened
- **WHEN** Targrid cannot create or open its profile and a Blackgrid profile is present
- **THEN** Targrid shows the local-storage error and does not open or modify the Blackgrid profile
