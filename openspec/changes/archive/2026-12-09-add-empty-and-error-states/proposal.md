# Proposal

## Why

When a view has nothing to show, Targrid should say what happened and what the player can do. A map that draws no markers does not say whether the floor is empty or the player's settings hid them. M13 change 6 brings the current views into the approved frame's empty, loading and error patterns. The owner checks the frame in play at the milestone close; this change adds offline layout and interaction tests.

## What changes

- Use the X23 empty, static loading and inline error patterns in the current Map, Scanner, Quests and related Settings, Stats and Import views. Preserve their controls, retained data and recovery paths.
- Explain missing markers in the Map's existing top-band stack. `Show filters` opens the Markers tab. A search with no matches keeps dimmed markers clickable and shows different wording from filters that hide them.
- Use the catalog's own failure text in the item data banner. Keep the saved snapshot in use when one exists. Retry only through the existing Refresh action.
- Keep the screenshot status words, watcher behavior and Settings destination from change 5. Keep Scanner's answer first and its recovery controls in place.
- Leave the Map inspector redesign, command palette, update check and Scanner redesign to their own changes.

## Capabilities

### New capabilities

None.

### Modified capabilities

- `interface-theme`: X23 empty, loading and inline banner presentation.
- `player-facing-text`: state copy names the reason, any retained data and the next step. Technical causes stay in Diagnostics.
- `map-controls`: the no-marker note, its position in the top band and its `Show filters` action; map picture and screenshot read recovery copy.
- `workspace-shell`: preserve Scanner recovery states and the screenshot status next step when the watcher falls back to polling.
- `scanner-workspace` and `scanner-evidence`: next steps for missing items, empty history and no scan; no raw failure details in Scan evidence.
- `quest-tree`: empty and loading views, graph and progress errors, and the next steps already available in Quests.
- `settings-page`: the item data banner and recovery copy for map data.
- `catalog-authority`: make the saved item data read failure understandable without changing the automatic or manual refresh rules.
- `local-stats` and `legacy-import`: actionable feedback within the existing dialogs.

## Impact

Flutter state views and their offline tests change. Small read-only state additions expose catalog and screenshot failure causes and local read readiness to those views. Targrid keeps its existing data owners. The change corrects X23's marker-search wording in `DESIGN.md` and adds the moved X18 no-marker layout test. Very narrow edge widths such as 320 px are not shipping blockers. No new dependency, host, timer, saved setting or storage format.

## Decision making

DECISION_MAKING: important

- **Source:** `openspec/specwright.yaml`. The owner delegated ordering, message precedence and retry details within the approved design. Present those choices together at the apply gate. Ask before changing scope, contradicting an owner decision or adding an unapproved visible control.

### S1: Build X23 in the current frame

- **Choice:** Apply the existing design to the current views and carry forward change 5's shell and Scanner behavior. Use the already approved Markers tab; do not redesign the inspector.
- **Rejected:** Move controls or introduce new destinations. Changes 7 to 9 and M15 own those changes.
- **Reversal cost:** Low.
- **Important:** Yes. Defines which views and actions change.
- **Chosen by:** User.

## Release Notes

Targrid explains why a view is empty or can't load and tells you what to do next. On Map, the note says whether this floor has no markers, a group is off, or a filter is in the way.

### Added

- Map tells you when no marker matches your search or when quest filters hide them all. Show filters opens the Markers tab without clearing your search.

### Changed

- Item data errors say what went wrong and whether Targrid kept using the last item data. Refresh lets you try again.
- Empty views on Map, Scanner and Quests give a next step. Loading lists use still placeholders in place of moving ones.
