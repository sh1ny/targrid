# Proposal

## Why

Prices like `₽38277` are harder to scan, and the map picker looks like a title even though it is a control. This is [M13 change 4](../../roadmap.md#now-m13---one-frame): it advances the exit criterion for grouped prices and counts and for sans-serif inputs, pickers and lists. The owner checks the new frame separately at milestone close.

## What Changes

- Use comma thousands separators for displayed prices and counts. Keep existing currency prefixes, decimal precision and unavailable labels.
- Use tabular Geist for numbers. Use Geist in inputs, pickers and lists; keep Literata for standalone titles, including subject headers and dialog or sheet headings.
- Bring the Targrid typography guidance in DESIGN.md and its design metadata into line with the M13 rule. Leave the shared Ember kit unchanged.
- Keep the current frame, layouts, empty states, inspector, item search, and update behavior. Changes 5–9 own those revisions.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `player-facing-text`: define one display convention for prices and counts.
- `interface-theme`: require tabular Geist for numbers and Geist for inputs, pickers and list rows.
- `workspace-shell`: update the current answer strip's price example without changing its layout.
- `scanner-workspace`: group the Prices breakdown and Why totals.
- `verdict-presentation`: group the price on the plate and amounts in the reason.

## Impact

Shared numeric display formatting, the Targrid typography theme, and current screens that display prices or counts. No change to saved values, input parsing, quote calculations, or bundled font files.

## Decision Making

DECISION_MAKING: important

Source: setting (`openspec/specwright.yaml`).

### S1: Controls are not titles

- Choice: Apply the roadmap's title-only rule to Targrid. Even the current-map picker trigger and title or description inputs use Geist. Standalone titles and dialog and sheet headings keep Literata.
- Rejected: Keep the old Fields and X13 serif exceptions; that would leave controls outside the rule.
- Reversal cost: low.
- Important: yes, changes visible controls and sets the rule for later areas.
- Chosen by: user (M13 change 4 and its confirmation in Orca).

### S2: Change display, not the frame

- Choice: Apply the formatting and font rules to current surfaces. Defer shell, empty-state, inspector, palette and update changes to their assigned M13 changes.
- Rejected: Add the new frame's data table, answer card or clock to prove these styles; those components have separate requirements and layout checks.
- Reversal cost: low.
- Important: yes, sets the scope of the visible change.
- Chosen by: user (M13 changes 4–9 and the dispatch).

## Branch gate

The owner approved reusing Orca's `feat/fix-number-and-text-styles` worktree instead of creating the default `bugfix/` branch (sh1ny/specwright#258). The code and planning roots are the same checkout. The pinned `sw` 0.39.1 reported interface 3 and a clean Git worktree. After the authenticated fetch, `HEAD`, `main` and `origin/main` all resolved to `7abb4e72bd24aced25f1fcb6661827b0e21cb2ad` (`origin/main...HEAD`: `0 0`); neither main ref contains an archive for this change.

## Release Notes

Prices and counts are easier to scan, and controls and titles use distinct fonts.

### Fixed

- Prices and counts use thousands separators and evenly spaced digits.
- The map picker, text fields and list rows use the interface font. Titles keep the serif.
