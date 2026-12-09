# Proposal

## Why

The Map inspector lists objectives from every started quest, even when they belong to another map. M13 change 7 gives the inspector its final tabs and puts the selected map's objectives beside its matched extracts. Offline tests advance M13's real-font layout and number-format criteria. The owner checks the frame against the mockups in play at the milestone close.

## What changes

- Replace the interim Map tabs with Raid, Plan, Markers and Pins. Keep Plan selectable and empty until M16.
- Keep matched extracts and their screenshot age at the top of Raid. Below them, show only the selected map's objectives from started quests, with their existing progress controls.
- Add group chips to Markers. Keep the existing searches, detail switches, bulk actions, and read-only summary for a selected marker that has no room for its bubble. Keep Show filters opening Markers and focusing Find markers.
- Keep pin management in Pins. Show the selected map's saved-pin count after its tab name when it has pins.
- Leave the command palette, update check, new quest spot styles, guidance and raid planning to their own changes.

## Capabilities

### New capabilities

None.

### Modified capabilities

- `workspace-shell`: The Map inspector's final tabs, empty Plan and session selection.
- `map-controls`: Raid contains matched extracts and this map's objective checklist.
- `marker-preferences`: Group chips use the same category settings as the detail switches.
- `quest-checklist`: Raid lists only objectives associated with the selected map, without changing progress rules.

## Impact

The Map inspector, checklist projection and offline tests change. `DESIGN.md` X13 records the approved group chips. The change adds no dependency, download, setting, storage format or live-game test.

## Decision making

DECISION_MAKING: important

- **Source:** `openspec/specwright.yaml`. The owner delegated ordering, state precedence and focus mechanics within the approved design. Present those choices together at the apply gate. Ask before changing scope, contradicting a decision or adding an unapproved visible element.

### S1: Build the four approved tabs

- **Choice:** Replace the interim tabs. Keep the matched extracts and move the checklist into Raid. Plan remains empty until M16.
- **Rejected:** Keep a separate Quests tab or add M16's plan and guide controls now.
- **Reversal cost:** Low.
- **Important:** Yes. Changes the Map inspector's destinations.
- **Chosen by:** User, M13 roadmap and DESIGN.md X11.

### S2: Put group chips in Markers

- **Choice:** Add one chip per applicable marker group above the existing detail filters. Use the existing group names and the approved help line.
- **Rejected:** Add group controls on the map or ship only the existing per-category switches.
- **Reversal cost:** Low.
- **Important:** Yes. Adds a way to show and hide categories.
- **Chosen by:** User, 2026-12-01 UI pass decision 4 and Orca reply `msg_0e86647ffc50`.

## Release Notes

The Map inspector now keeps this map's quest objectives with its matched extracts. Marker groups can be switched on or off together without covering the map with controls.

### Added

- Use a group chip in Markers to show or hide all its categories at once. The individual switches still work.

### Changed

- The Map inspector has Raid, Plan, Markers and Pins tabs. Raid lists only quest objectives for the map you are viewing. Plan stays empty until raid planning is added.
