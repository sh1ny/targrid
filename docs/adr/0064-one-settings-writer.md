# 0064 - One Settings writer and separate section interfaces

- Status: accepted
- Date: 2026-12-06
- Source: `refactor-settings-write-path`, design D1–D4
- Amends: ADR 0002 for Settings shutdown; ADR 0031 for the removal of busy refusal on preference edits.

## Context and problem

Settings stores a single preferences row. Refusing a second edit during a save loses that edit. Queuing a copy of the whole row instead can overwrite the first edit. Settings will move into the rail and gain sections in M13.

## Decision

- `SettingsController` admits preference edits in submission order. It applies each edit to the last successfully saved settings, publishes after the write succeeds and returns that edit's result. An edit does not write settings it did not request, except to merge pending cooldown starts.
- The explicit legacy import shares write admission. Its existing transaction still commits preferences, pins, activity and the import receipt together. The writer reads preferences and pins back before admitting the next preference write. If preferences could not be read, the next preference edit must read them before it can write. Automatic cooldown writes do not replace an unreadable or unreloaded record.
- Pin actions keep their busy rules. Log input, effective game mode, live scan, native hotkey registration and map artwork keep their feature owners. No database or native interface changes.
- The Settings page composes independently callable section widgets. It owns navigation and focus; sections accept only the values, callbacks and feature controllers they need. The edited control shows its latest pending choice. Feature controllers continue to use committed preferences.
- App shutdown closes admission after the scanner and raid timer sources stop. The Settings controller finishes admitted writes before it is disposed and SQLite closes.

## Consequences

Each edit gets an independent result. A failed edit leaves the previous saved value in use and does not discard the next edit. Pending choices are not durable before the corresponding transaction commits. The existing section interfaces can move to the rail without adding another preference writer.
