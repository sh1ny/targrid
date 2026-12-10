# Proposal

## Why

The top bar can find only items today. M13 change 8 gives items, quests, maps and commands one keyboard entry point and gives players a place to read and change their map shortcuts. It advances the M13 search and window-focus exit criterion. The owner checks the frame in a raid and on a second monitor at the milestone close; this change adds no live-game test.

## What Changes

- Replace top-bar item search with the X22 command palette. Ctrl K also opens it from a text field. Item rows show the price and verdict they would get on a manual pick. Confirming an item makes it current, keeping Map when it is visible and opening Scanner otherwise.
- Open the shortcuts sheet with `?` or the palette's All shortcuts button. Keep the shortcuts in Targrid's own window and preserve the frame's focus and Escape order.
- Add Shortcuts after Maps and before Diagnostics. Save bindings for Jump to player, Fit map and the four floor-rail actions through the existing Settings writer. Map help and the shortcuts sheet show saved bindings. Conflicts name the action that already uses the key.
- Keep the legacy scan key in Live scan on its existing registration path. Do not add a system-wide shortcut. Do not build What's New, the update check, the raid clock popover or future areas.

## Capabilities

### New Capabilities

None. The palette and shortcuts join the existing frame and Settings contracts.

### Modified Capabilities

- `workspace-shell`: The top-bar search button and Ctrl K open a modal palette with four result groups, keyboard navigation and destination focus. `?` opens the shortcuts sheet.
- `settings-page`: Add the Shortcuts section, preserve committed bindings during saves and refuse conflicts in both the app and Live scan controls. Confirming a palette item from Settings opens Scanner.
- `map-controls`: Use the saved bindings for centring, fitting and floor-rail actions within their existing focus scopes.
- `map-help`: Show the saved map bindings instead of printing defaults.
- `verdict-presentation`: Item rows use the compact verdict plate, price beside it and no reason line.
- `player-facing-text`: Update the search hint, retain exact item ID lookup and give palette-wide no-match feedback in the approved X22 wording.
- `interface-theme`: Apply the existing Geist and Literata rules to the new palette and shortcut controls.

## Impact

The shell, mounted Map and Quests entry points, Settings and the existing item, quest, map and icon projections change. The existing preferences row gains optional binding values. There is no database schema, native input, network source or dependency change. Opening or typing in the palette does not fetch items, quests, maps or icons.

## Decision Making

DECISION_MAKING: important

Source: setting. The owner delegated ordering, ranking, conflict and focus details to the design and asked to see them at the build gate.

### S1. Implement X22 in the existing frame

- **Choice:** Replace the top search with the palette and add the shortcuts sheet and Settings section. Keep the owner's item destination rule.
- **Rejected:** Retain a separate item search or make a separate navigation screen. Either would give the same task two entry points and diverge from X22.
- **Reversal cost:** Medium.
- **Important:** Yes. Changes how the player searches and what confirming a result opens.
- **Chosen by:** User.

### S2. Limit the change to current actions and ordinary app keys

- **Choice:** Reuse the working destinations, keep the legacy scan key separate and reserve the future keys without activating them.
- **Rejected:** Register new global hotkeys or ship the future destinations and clock action now. Neither is in M13 change 8.
- **Reversal cost:** Low.
- **Important:** Yes. Defines which actions and key scopes ship.
- **Chosen by:** User.

## Release Notes

Press Ctrl K to find items, quests, maps and commands. Item results show a price and verdict before you open them. Press `?` for the shortcuts list or open Shortcuts in Settings to change the map keys.

### Added

- Command palette with item, quest, map and command search. Picking an item on Map keeps you there; picking one anywhere else opens Scanner.
- Shortcuts sheet and six rebindable map keys in Settings. Map help shows the keys you saved. These shortcuts work only while Targrid has focus.
