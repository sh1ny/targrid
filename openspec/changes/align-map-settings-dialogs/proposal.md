# Proposal

## Why

Map controls take up more of the map than intended, Settings does not show which game folders it uses, and What's New prints raw formatting. M14 change 14 finishes these surfaces in the shared frame. Fixture comparisons complement M14's layout checks; this change adds no live-game check.

## What Changes

- Keep zoom in, zoom out, fit and center on player at the bottom right. Keep Pin in Pins, put Browse markers in Markers and put Map help last in the map menu. Keep the shortcuts.
- Show the next-raid quest count for each map, compact Raid rows and mute the map credit without losing contrast.
- Show the folders in use and their newest file ages. Align Settings rows, the sidebar, data table and fields.
- Show the installed version and formatted notes in What's New. Keep Close and add All release notes. The palette uses plain input with an amber caret and key caps in the footer. Quest rows start with the trader initials, put the trader's name 8 px after the quest name, and end with the known map at the right.
- Leave the Quest List, Tree, Progress, quest inspector, trader badge, Scanner, first run and raid guidance to their own changes.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `map-controls`: Map action locations, quest counts and Raid presentation.
- `map-help`: Map help moves to the picker.
- `settings-page`: Folder checks, data freshness and section navigation.
- `release-awareness`: Installed notes formatting and explicit release-note links.
- `workspace-shell`: Palette input, quest results and keyboard hints.

## Impact

Map, Settings, What's New and palette widgets, their fixture tests, and DESIGN.md. No settings schema or new automatic network requests.

## Decision Making

DECISION_MAKING: important
- **Source:** setting

### S1: Reuse the approved Map and dialog decisions

- **Choice:** Four map controls, next-raid counts without bars, an unboxed palette input and a standard What's New dialog.
- **Rejected:** Keep all map actions on the artwork or copy the mockup's progress bars and dialog buttons.
- **Reversal cost:** Low.
- **Important:** Yes; changes visible controls and their locations.
- **Chosen by:** user.

### S2: Reuse the dispatched branch

- **Choice:** The owner approved the manual gate for `feat/align-map-settings-dialogs`. Specwright reported a clean Git worktree; HEAD and `origin/main` were both `9cb49628867bc11c81a6ccc0a863d70116d2071b`, with no commits on either side of the comparison. Change 12 was archived on that base and this change name was unused.
- **Rejected:** Switch branches in the dispatched worktree to recreate the same branch.
- **Reversal cost:** Low before implementation.
- **Important:** No; no behavior or shared branch changes.
- **Chosen by:** user.

## Release Notes

The Map, Settings, command palette and What's New now match the rest of the Targrid frame.

### Added

- See which game folders Targrid uses and how old their newest files are.
- See how many quests have work on each map before you switch maps.

### Changed

- Map controls take less space, with Browse markers in Markers and Map help in the map picker.

### Fixed

- What's New shows formatted release notes and names the installed version.
