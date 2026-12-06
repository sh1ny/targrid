# Queue Settings edits

## Why

M13 moves Settings into the app rail and adds sections. Give each existing section its own interface now and meet the milestone's agent exit criterion: Settings tests prove that a second edit during a save is queued and applied.

## What Changes

- Save a second edit after the save already in progress, without losing either edit. The edited control shows the pending choice so the player can change it again before the save finishes.
- Give ordinary preference edits one write path. Leave log and screenshot input rules, scan activation, and hotkey registration with their current owners.
- Give the existing Settings sections their own widget interfaces. Keep section order, links, focus, validation and error messages.
- Keep the current Maps UI and artwork behavior. Map artwork ownership, the new app frame, and new settings are outside this change.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `settings-page`: Accept an edit without waiting for the current save to finish. Keep the previous value when a save fails.

## Impact

`SettingsController` and its preference writers, including `ScanCoordinator`, the Map marker controls, and `AppServices` mode, import and shutdown handling. The import dialog keeps its commit and reload messages. The section widgets under `lib/ui/settings/` change where they get their inputs. No change to the SQLite schema, stored settings format, native interfaces or dependencies.

## Decision Making

DECISION_MAKING: important

Source: setting

### S1. Overlapping edits

- Choice: Queue a second edit made during a settings save.
- Rejected: Refuse the edit until the current save finishes.
- Reversal cost: low.
- Important: yes, changes when the player can edit settings.
- Chosen by: user.

### S2. Section scope

- Choice: Split the existing Settings sections from the page without changing artwork behavior or moving Settings into the rail.
- Rejected: Combine the work with the artwork or app frame change.
- Reversal cost: low.
- Important: yes, sets the scope of later M13 changes.
- Chosen by: user.

## Release Notes

Targrid saves a second Settings edit after the current save finishes. You no longer have to wait for one edit to finish before making another.

### Fixed

- Keep both changes when you edit a second setting during a save.
