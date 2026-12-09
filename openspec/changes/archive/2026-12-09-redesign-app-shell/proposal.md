# Proposal

## Why

The top bar has room for only three areas, and an answer strip takes space even when the player is using Quests. M13 change 5 builds the frame approved in DESIGN.md and ADR-0066 so later areas have a place and the item answer stays on Map and Scanner. Offline tests cover the frame, focus and answer placement; the owner checks the frame against the mockups in play at the M13 close, when the other changes in the milestone are also present.

## What Changes

- Put Map, Scanner, Quests, Stats, Import and Settings on the labelled rail. Keep Market, Hideout, Loadout and New visible but inactive. Add the approved window-local navigation keys.
- Move Tree and Progress into the top bar. Keep item search, put the existing raid timers into one chip, move game mode from the status bar and label the inspector toggle. Dock the inspector above 1,080 px; use a scrim and restore focus at narrower widths. Put the existing Map inspector sections into interim tabs. If a selected onscreen marker has no room for a bubble, Markers shows its read-only summary above the existing controls.
- Give the status bar screenshot, log, live scan, item data, map data and progress items. Report when screenshots are checked by polling without hiding folder and file errors. Each item opens its Settings section or toggles live scan.
- Put the Scanner answer first in its own main column, with the existing Found in raid and recovery controls. On Map, show a dismissible item card and a separate notice when a scan needs review. Neither Map action changes the inspection when it opens Scanner. Keep both out of other areas.
- Keep the map picker, floor controls, marker bubble and map actions usable beside the answer. Preserve grouped numbers and Geist in controls.

## Decision Making

DECISION_MAKING: important

Source: setting

### S1: One frame with answers on Map and Scanner

- Choice: Build the approved frame and the Map and Scanner answers.
- Rejected: Keep the three-area switch or show the answer above every area.
- Reversal cost: medium.
- Important: yes, changes navigation and what players see.
- Chosen by: user (M13 change 5 and the approved frame).

### S2: Interim Map inspector tabs

- Choice: Tab the existing This raid, Markers, Pins and Quests sections. Add only the read-only marker summary required when an onscreen selected marker has no room for a bubble. Change 7 owns the replacement tabs and other content changes.
- Rejected: Defer all tabs, or move and rewrite Map inspector contents now.
- Reversal cost: low.
- Important: yes, changes navigation and sets the boundary for change 7.
- Chosen by: user (confirmed in Orca).

### S3: Keep search and timer behavior for this change

- Choice: Keep today's item search, Scanner recovery states and raid timer calculations. Later changes own the palette, state copy, update check and raid clock popover.
- A confirmed item pick stays on Map when Map is the opening area. Quests picks, including those from Settings opened from Quests, open Scanner so the player sees the answer.
- Rejected: Build later milestone changes together with the frame.
- Reversal cost: medium.
- Important: yes, sets the scope of the visible change.
- Chosen by: user (M13 changes 5–9 and the dispatch).

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `workspace-shell`: frame, rail, keys, top bar, inspector, status items and answer placement.
- `map-controls`, `map-marker-popups`: measure card, map controls and marker bubble together.
- `scan-correction`, `latest-accepted-scan`, `scan-decisions`: show the current inspection and scan review in their new places.
- `item-icons`, `verdict-presentation`: picture, plate, price and freshness on both answer presentations.
- `scanner-workspace`, `scanner-evidence`: keep the answer first, followed by existing detail sections.
- `settings-page`, `settings-diagnostics`, `local-stats`, `raid-timers`: move entry points and keep existing settings and data rules.
- `quest-tree`, `player-facing-text`: move the Quests views to the top bar and carry current time and wording rules to the new answer presentations.

## Impact

Changes the Flutter shell, Map and Scanner presentation, Quests view selection and screenshot status reporting. No stored setting, database schema, network host or game input changes. The prerequisite changes are archived: `refactor-settings-write-path`, `refactor-map-artwork-ownership`, `design-ui-pass-foundation` and `fix-number-and-text-styles`.

## Branch gate

The owner approved reusing the clean Orca branch `feat/redesign-app-shell` for this change because of [specwright#258](https://github.com/sh1ny/specwright/issues/258). The repo-local planning root and pinned Specwright 0.39.1 interface 3 passed. Before scaffolding, HEAD, `main` and `origin/main` pointed to `025c73c02aea738d5cb6bccb5d154c59cac92920`, with zero commits on either side and no archived `redesign-app-shell`.

## Release Notes

The new rail keeps Map, Scanner and Quests in reach alongside Stats, Import and Settings. The top bar holds the current area's views, item search, the raid timers, game mode and the Inspector button.

### Changed

- Scanner shows the current answer first. Map shows a dismissible answer card when an item is selected and a separate notice when a scan needs review. Open in Scanner keeps the current item and Found in raid setting.
- The status bar shows whether Targrid can read screenshots and game logs, along with live scan and data status. Select a status to open its settings, or select live scan to turn it on or off.
