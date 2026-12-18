# Proposal

## Why

The README's "What Targrid does" intro says Targrid has two areas, Map and Scanner, and that you switch between them at the top of the window. Since the frame redesign (#221 and later) that is wrong: Targrid opens on Map, Quests is a third area, and you switch areas in the left rail. The top-bar tabs only switch views inside Quests. This intro is the first instruction a new player reads, so the docs check on release candidate f96573b marked it a release blocker.

This is a release fix, not a roadmap item: it advances no exit criterion of M15 (scanning from screenshots), the current milestone. The branch `docs/readme-area-switcher` was created before the Specwright branch gate ran; the coordinator checked it by hand (no commits of its own, clean tree, at f96573b, the same commit as origin/main) and chose to continue on it.

## What Changes

- Rewrite the intro paragraph of "What Targrid does" in `README.md`: the areas are Map, Scanner and Quests, Targrid opens on Map, and you switch areas in the left rail or with the 1, 2 and 4 keys.
- Fix the UI row of the source-layout table, which still says "The window with two areas. Both areas stay mounted when you switch"; all three areas stay mounted.
- No code, spec or test changes.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. This is a docs-only change, so `.openspec.yaml` sets `skip_specs: true`.

## Impact

`README.md` only. Out of scope: the full Quests workflow section (#168) and the findings already filed as #261, #262 and #263.

## Decision Making

DECISION_MAKING: important
- **Source:** setting

### S1: Scope of the README fix

- **Choice:** Fix the intro and every other README line that describes how areas switch or how many there are (the UI table row); file anything else as an issue.
- **Rejected:** Writing the Quests workflow section now (that is #168, outside the release fix budget); fixing only line 13 (would leave the "two areas" table row contradicting it).
- **Reversal cost:** low
- **Important:** no; docs only, reversible, no contract or setting.
- **Chosen by:** agent

### S2: Mention the rail's coming-later entries

- **Choice:** Leave Market, Hideout and Loadout out of the intro; they are disabled in the rail and marked as coming later.
- **Rejected:** Listing them, which would promise areas a player cannot open.
- **Reversal cost:** low
- **Important:** no; docs wording only.
- **Chosen by:** agent

## Release Notes

The README now says where to switch areas.

### Fixed

- The README said Targrid has two areas switched at the top of the window. It now lists Map, Scanner and Quests, says Targrid opens on Map and that you switch areas in the left rail.
