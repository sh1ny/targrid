# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | No | Only README prose changes. |
| T2 State | No | No storage changes. |
| T3 Concurrency | No | No background work changes. |
| T4 Boundaries | No | No API or format changes. |
| T5 Volume | No | Static text. |
| T6 Risk | No | No operations on user data. |

TIER: LIGHT

## Context

The overview names three areas (README.md:13), but the diagram shows two (README.md:114). Ctrl K opens the palette and I toggles the inspector when available (lib/ui/shell.dart:598-615). Map declares four tab labels (lib/ui/map_inspector.dart:25-36), but Plan has no content (lib/ui/map_inspector.dart:165). Marker chips cover only applicable groups (lib/ui/marker_preferences.dart:72-77). Dismissing an item card hides that inspection, not future inspections of the same item (lib/ui/map_answer_visibility.dart:17-34).

## Decisions

### D1: Update the existing sections

- **Choice:** Keep the headings and correct the overview, first steps, controls and developer reference in place.
- **Rejected:** A separate guide would leave outdated instructions in the README.
- **Reversal cost:** low
- **Important:** no, this changes no app behavior.
- **Chosen by:** agent

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Screenshot | Remove preview | Rename caption | low | no | agent |
| D1 | Location | Existing sections | Separate guide | low | no | agent |

## Assumptions

None

## Carried constraints

None
