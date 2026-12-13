# Proposal

## Why

Trader names are harder to scan when they look the same in every row. M14 change 3 gives traders a recognizable badge across the existing quest views and advances M14's real-font layout and CI criteria. The in-game quest-list check stays at milestone close, after the List tab ships.

## What Changes

- Show trader initials in a circular badge. Use the catalog portrait in the same space when the picture cache can supply it.
- Pair a quest-state ring with the written status in the quest inspector and node menu, and add a written “Started” label with the ring in the Map checklist. Leave tree nodes unchanged until the tree redesign rather than reduce their name space. Do not assign a status to a trader or infer an unlock from missing progress.
- Show initials in quest palette results without making portrait requests.
- Out of scope: the List tab, quest pictures, availability projection, and the tree and progress redesigns.

## Capabilities

### New Capabilities

- `trader-badges`: Trader identity, portrait fallback and when quest state appears on a badge.

### Modified Capabilities

None. The existing picture-cache limits and quest rules stay in force.

## Impact

Quests, the Map inspector's quest and trader controls, and quest results in the command palette. Uses the existing mode catalog and `PictureCache`; no new hosts, dependencies or persisted settings.

## Decision Making

DECISION_MAKING: important
- **Source:** setting

### S1: Scope of the first badges

- **Choice:** Add badges to existing quest-related views only. Use existing recorded state; leave availability and the List tab to M14 change 5. Keep palette badges initials-only.
- **Rejected:** Derive trader state, add availability rules here, or make palette results request portraits.
- **Reversal cost:** Low.
- **Important:** Yes; changes what the player sees and which views request pictures.
- **Chosen by:** user.

## Release Notes

Trader badges make the Quests views and Map quest controls easier to scan.

### Added

- Trader badges show initials until a portrait is ready. Where a quest's state is known, a ring and a label show it together. Quest search in the command palette uses initials without downloading portraits.
