# Review

## Metadata
- **Round:** 3
- **Prior round:** APPROVE_WITH_CHANGES. I rechecked its seven Required Changes, and all seven are met.
- **Reviewer:** cross-model CLI (Claude)
- **Reviewed:**
  - **Change, read in full:** `proposal.md`, `design.md`, the round 2 `review.md`, and the deltas for `quest-list`, `quest-tree`, `quest-planning`, `workspace-shell`, `continuous-integration` and `release-publishing`.
  - **Code, at the cited or related lines:**
    - `lib/application/quest_checklist.dart`
    - `lib/ui/shell.dart` and `lib/ui/shell_palette.dart`
    - `lib/ui/ember/ember_icon.dart`
    - `lib/ui/quests/`: `quest_list_view.dart`, `quest_inspector.dart`, `quest_canvas.dart`, `quest_tree_layout.dart` and `quest_collector_progress.dart`
    - `tool/markers/compile.dart`
  - **Searched only:** `quest_progress_view.dart` (class positions), `pubspec.yaml`, `DESIGN.md`, and the main specs for `quest-list`, `quest-tree`, `quest-planning` and `workspace-shell`.
  - **Not reread this round:** ADR-0037, ADR-0066, and the main `continuous-integration` and `release-publishing` specs. Round 2 covered them, and none of the seven changes depends on them.

This was a read-only review; I ran no tests or tools. Compiler byte equality (A1), painted contrast and the 26 px gutter are still unverified. The design treats them as evidence to gather during apply.

**Required Changes from round 2**

| # | Status | Evidence |
|---|---|---|
| 1 | Met | `design.md:85` cites `lib/application/quest_checklist.dart:24-48`. That code returns the same nulls for an absent record and an unreadable snapshot, as the design says. |
| 2 | Met | `specs/quest-tree/spec.md:63` limits the overlay-closing rule to Find from Progress. It keeps Find unavailable under a visible overlay. |
| 3 | Met | `specs/quest-tree/spec.md:75-77` has the visible-overlay scenario. It matches today's guards at `shell.dart:565-568` and `shell_palette.dart:15-16,33-35`. |
| 4 | Met | `design.md:85` says "From Progress, Ctrl F and the palette Find command close only an overlay that would cover Tree". |
| 5 | Met | `specs/quest-list/spec.md:48-51` limits the progress half to statuses other than Locked and adds the Locked recovery outcome. It matches `quest_list_view.dart:334-350`. |
| 6 | Met | `design.md:83` makes the 38 px and 58 px rows default-scale values that grow with text scaling. |
| 7 | Met | `specs/quest-list/spec.md:20-22` has the 150% trader sidebar and suggestion scenario at 1,920 px. |

**Citations:** the one bad path from round 2 is fixed. Every code anchor in `design.md` now points to code that supports its claim. For `quest_progress_view.dart`, I confirmed only that the cited ranges line up with the named classes.

## Findings

### Critical (blocking)
None.

### Moderate
None. The seven edits add no contradiction with each other, the design or the code I checked.

### Suggestions
These are optional round 2 suggestions that the current text still leaves open. None blocks approval.

- **S1. Make the glyph catalog readable by the check.** `EmberGlyph` is still in a file that imports Flutter (`ember_icon.dart:1-7`). A plain `dart run` check modeled on the marker compiler cannot import it, so it could not make the catalog comparison the CI delta requires. Move the enum to a pure Dart file, or run the check under `flutter test`.
- **S2. Correct the recovery bound.** `design.md:154` still promises one pass over the selected status. Round 2 found that the session keeps only filtered rows, so recovery needs one linear pass over the mode's catalog. The design still holds at 10x and 100x.
- **S3. Test focus restoration and goal-card height.** No scenario covers the focus outline after a menu closes or the inspector returns focus (D3). None covers matched card heights with the Collector list open (D5). A regression in either could pass every listed scenario.

Round 2's suggestions S2 (unconditional gate step) and S3 (compiler-upgrade instructions) concern files changed during apply. They still stand as advice; I did not recheck them.

## Verdict
VERDICT: APPROVE_WITH_CHANGES

The round 2 verdict stands. Every required edit is in place, and this round adds none.

## Required Changes
No new changes. The seven from round 2 are verified as applied:

1. Corrected the `quest_checklist.dart` citation in `design.md`.
2. Limited the Find rule to arrival from Progress in `specs/quest-tree/spec.md`.
3. Added the visible-overlay scenario in `specs/quest-tree/spec.md`.
4. Aligned the D4 Find wording in `design.md`.
5. Corrected the Locked data-state scenario in `specs/quest-list/spec.md`.
6. Added text scaling for trader and suggestion rows to D2 in `design.md`.
7. Added the larger-text sidebar scenario in `specs/quest-list/spec.md`.

CHANGES_APPLIED: yes

## Rebuttals
None. The revision accepted all seven Required Changes.

## Kappa indicator amendment review

The owner selected the visible word “Kappa” alongside the inspector star, with the single accessible name “Needed for Kappa”. List rows still show only the star. Claude Opus approved the amendment without required changes and confirmed the existing tag behavior is unchanged, including unavailable Lightkeeper requirements. The amendment also makes placement explicit and adds a scenario for the indicator.