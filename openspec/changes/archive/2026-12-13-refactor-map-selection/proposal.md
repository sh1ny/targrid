# Refactor map selection

## Why

Map stores the selected pin separately from the selected marker. A fixture reproduces the result: hiding the selected pin removes its action bar, but the next Escape still clears the invisible pin instead of dismissing the answer card. Markers controls also refuse preferences while Settings is saving, even though its writer already queues them.

This is M14 change 6, started alongside the quest work on the owner's go-ahead. Its offline checks cover Map only; it has no separate milestone exit criterion or live-game check.

## What Changes

- Use one Map selection for either a marker or a saved pin. Leaving the current map, removing the selected pin, or hiding it clears the selection. Search still dims pins without hiding them.
- Let Markers controls accept another edit while one is saving, as Settings does. Map draws from committed preferences, and the existing save error stays visible on failure.
- Give M16's guide one selection to read later. Do not build the guide or change Quests, progress, the picture cache, Map layout, or the busy rules for pin actions and the map picker.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `map-controls`: define when a saved-pin selection replaces another selection, when it clears, and what the next Escape does.
- `marker-preferences`: keep the saved filters editable during a write and specify pending, committed and failed edits.

## Impact

Map controller, workspace, Map settings wiring in `app_services.dart`, Markers inspector controls, their offline tests, and the Markers behavior in DESIGN.md. No storage, artwork, settings writer or frame changes.

## Decision Making

DECISION_MAKING: important
Source: user, "Internal mechanics (module shape, names, ordering): take your recommendation, record it as a decision in design.md, and list the important ones in your build go-ahead question instead of asking one by one."

### S1. M14 scope

- Choice: Fix pin selection and queue Markers edits now, independent of the M14 quest changes.
- Rejected: Wait for guidance in M16 or bring guide behavior and other Map controls into this change.
- Reversal cost: Low. The change touches Map and uses the existing Settings writer.
- Important: yes (visible behavior and a reader for a later change).
- Chosen by: user.

## Release Notes

The Map keeps one selected marker or pin at a time. Markers controls accept another edit while the previous one saves.

### Fixed

- A selected pin clears when you leave its map, remove the pin, or turn off Saved pins. It no longer takes the next Escape press after it disappears.
