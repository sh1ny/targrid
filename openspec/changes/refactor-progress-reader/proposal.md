# Proposal

## Why

Advice and Manual read the same progress store through separate loops and follow different mode signals. M14 change 1 gives the future quest list one mode-scoped read for recorded state and catalog data. The list, layout checks and in-game suggestion check stay with their later M14 changes.

## What Changes

- Use `catalog.mode` for one read loop. Publish raw winners, quest-identity-joined winners, advice facts and the current mode's catalog bundle together.
- Keep `ProgressAuthority` as the advice and timer view. Keep validation, write fences, and action feedback in Manual.
- Upgrade the local database once to store source names instead of enum ordinals. Keep every event, its precedence and the existing handling of damaged history.
- Move `QuestViewInput` out of `ui/`. Give graph failures types so Quests no longer branches on error text.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `local-progress`: The database upgrade preserves existing progress and translates the stored rank to a stable source name without repairing damaged history.

## Impact

The change affects the application progress controllers, the Drift ledger schema and quest graph interfaces. Quests, Scanner, Map, Stats and Settings keep their current behavior. No list, tree redesign, Progress restyling or live-game testing is in scope.

## Decision Making

DECISION_MAKING: important

- **Source:** Setting. The owner delegated internal design choices and reserved scope, ADR and player-facing changes.

### S1: Keep the player-facing behavior

- **Choice:** Consolidate the reader, migrate the stored rank, move the quest input type and type the graph failures. Keep ADR-0041's ledger and precedence and ADR-0046's applied mode and read behavior.
- **Rejected:** Build any part of the future per-quest projection or change availability and edit rules. Those changes belong to later M14 work.
- **Reversal cost:** High for the storage format once released.
- **Important:** Yes. This changes persisted data and sets the interface for the quest list.
- **Chosen by:** User, in the M14 roadmap and worker brief.

## Release Notes

No player-facing changes.

### Changed

- Targrid upgrades its local progress database without deleting events or changing which saved value wins.
