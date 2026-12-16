# Fix mode choice and chrome

## Why

After trying the app on 2026-12-16, the owner reported that an old game log blocked a manual mode switch, the raid timer chip crowded its final value, and Settings did not show the current section. M14 change 11 fixes the controls around Quests without changing quest behavior or the milestone’s in-game exit checks.

## What Changes

- A manual mode choice applies from any mode control until the game writes another mode record. Replaying older logs does not undo the choice or change how recorded quests, raids and sales are filed.
- Give popup menus the shared Ember style. Open the mode menu below its chip and mark the active mode.
- Balance the raid timer chip’s padding and keep its labels and values aligned without breaking the top bar’s fit calculation.
- Highlight the current Settings section on navigation and scroll, and expose the selection to assistive technology.

Other differences from the design, including Settings sidebar icons, status dots and section names, are out of scope.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `game-log-input`: distinguish a later mode report from rereading historical records, without changing event attribution.
- `workspace-shell`: timer chip spacing and mode popup behavior.
- `raid-timers`: the cooldown follows the active app mode, without changing how starts are recorded.
- `settings-page`: mode choice and current-section indication.

## Impact

Mode selection and settings persistence, application log reading, top bar, shared popup menus and Settings navigation. Update the README and supersede the old precedence sentence in ADR-0031 without changing its timer rules.

## Decision Making

DECISION_MAKING: important
Source: setting

- S1 — Choice: a manual choice lasts until the next game mode report; rejected: detected mode always wins; reversal cost: settings and log-precedence contract; important: yes, player-visible; chosen by: user (2026-12-16).
- S2 — Choice: limit this change to the three reported problems; rejected: apply other visual changes; reversal cost: low; important: yes, player-visible; chosen by: user.

## Release Notes

The game mode you choose now stays selected until the game reports its mode again. The raid timer chip has even spacing, and Settings shows which section you’re on.

### Fixed

- Choose a game mode even if the last game log reported another mode. The menu opens below the mode chip and marks the active mode.
- Give the raid timer chip even spacing so the last value does not touch the edge.
- Highlight the current Settings section as you navigate or scroll.
