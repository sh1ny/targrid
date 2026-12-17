# Proposal

## Why

The Other ideas menu in Quests > List reads as one block of text ([#252](https://github.com/sh1ny/targrid/issues/252)). Each entry is one run of text in one weight and color, most entries wrap, and the gap between two entries is about the same as the gap between two lines of one entry. The owner found it while testing M14 and wants it fixed before the milestone closes. It supports M14's user-checked criterion that the suggestions make sense in play. The owner judges that criterion at the milestone close, because it needs the game.

## What Changes

- Each Other ideas entry shows the map name on its own line. The counts and traders go below it in the quieter detail style of the next-raid row.
- The space between two entries is clearly larger than the space between the lines inside one entry, including when the details wrap and at 200% text size.
- The compact trader picker has the same problem: up to three lines per entry, no space around them and all text in the same color. Its entries get the same treatment.
- DESIGN.md describes menu entries that carry details.

Out of scope: single-line menus (map, game mode, Settings pickers, Quests view), what the entries say, the order of the suggestions, and the wide trader list.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `quest-list`: entries with details in the List menus are distinct without hovering.

## Impact

`lib/ui/quests/quest_list_view.dart`, its tests and DESIGN.md. No data, setting, dependency or shared control changes.

## Decision Making

DECISION_MAKING: important
- **Source:** setting. The owner approved the look before planning and asked for internal mechanics to be recorded here instead of asked one by one.

### S1: Include the compact trader picker

- **Choice:** Give the compact trader picker's entries the same spacing and quieter details.
- **Rejected:** Fix only Other ideas. The picker has the same fault in the same file.
- **Reversal cost:** low.
- **Important:** yes, changes what the player sees.
- **Chosen by:** user ("fix it in the same change if it has the same problem").

## Release Notes

The menus in Quests > List are easier to scan.

### Fixed

- Entries in the Other ideas menu and the narrow-window trader picker no longer run together: each name stands on its own line, with its details below in a quieter color and more space between entries (#252).
