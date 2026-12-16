# Proposal

## Why

Targrid's new frame is in place, but the views still mix tall stock controls with compact Ember controls. M14 change 12 makes the frame and common controls consistent before the Quests, Map and Settings layout changes.

## What Changes

- Use Targrid's line icons in the frame and the controls changed here, tighten the rail, and update the search label, wordmark and Inspector pressed state.
- Run the Quests and Map panes edge to edge. Leave the Scanner workspace alone until M15.
- Share compact segments, filter chips, pill pickers and icon buttons across the controls being replaced in Quests, the Map inspector and Settings. Preserve each control's keyboard actions, focus and spoken labels.
- Give inline banners their tone icon and compact actions. Loading rows can show an image placeholder and remain still.
- Leave quest content layouts, Map actions and controls outside the named replacements, Settings section layouts and dialogs to changes 13 and 14. Do not change map marker glyphs.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `interface-theme`: compact controls, common glyphs, type spacing, banners and loading rows.
- `workspace-shell`: rail, search, wordmark, Inspector state and workspace edges.

## Impact

Frame, Quest List and Tree controls, quest state actions, Map inspector tabs and trader filters, Settings selections, and shared inline states. Update DESIGN.md with the shared control and icon values, edge-to-edge panes, wordmark, Search labels, rail focus, Tree toolbar and compact badge sizes. Shared Ember token values do not change. No changes to stored data, action rules or network behavior.

## Release Notes

The frame and common controls take up less space. Quests and Map use the full workspace, and tabs, filters and Settings pickers follow the same compact style.

### Changed

- Added Targrid's line icons to the frame and updated the search label and Inspector button states.
- Made banners easier to scan and added picture placeholders where loading rows will show images.
