# Review

## Metadata

- Round: 3
- Reviewer: cross-model Claude CLI
- Scope: R2-S1 to R2-S3, the first-write race row in the test map, and the four fixture screenshot tasks. Settled Round 1 and Round 2 findings were not reopened.
- Reviewed files:
  - **Change artifacts:** `proposal.md`, `design.md`, `tasks.md`, `review.md` (as history), and the `specs/manual-progress`, `specs/quest-tree`, `specs/local-progress` and `specs/item-icons` deltas.
  - **Code read in full:**
    - `lib/application/manual_progress_controller.dart`
    - `lib/application/progress_reader.dart`
    - `lib/ui/quests/quest_progress_view.dart`
  - **Read in part:**
    - the fence, append, Undo and Redo paths in `lib/application/task_log_progress_controller.dart`
    - the Progress and Lightkeeper requirements in `openspec/specs/quest-tree/spec.md`
    - the entry, fence and Lightkeeper requirements in `openspec/specs/manual-progress/spec.md`
  - **Tests, by search:** the names of the tests that the map marks green.
- Not verified:
  - No tests, analyzer or OpenSpec validation were run.
  - Live catalog counts and the branch-gate record are taken as stated. No external sources were used.
  - The six listed skill files were not opened. No finding relies on them.

## Prior-round summary

- **Round 1:** approved the change with nine required text changes outstanding. It had no Critical findings, four Moderate findings (M1–M4) and four suggestions (S1–S4).
- **Round 2:** confirmed that M1–M4 and all nine of their Required Changes were resolved, and that S1–S4 were applied. It added three non-blocking suggestions, R2-S1 to R2-S3. That result carries forward.
- **Owner decision (2026-12-14):** approved the independent Collector register, its downgrade cost and all three refinements. This is recorded at `proposal.md:38` and in D2 (`design.md:41`).

## Findings

### Critical (blocking)

None.

### Moderate

None.

### Disposition of Round 2 suggestions

- **R2-S1, first-write race between Collector and Lightkeeper: applied.**
  - D2 (`design.md:37`) allows only one Progress action to create the first wipe. The lock works in both directions and lasts until the attempt settles and any new wipe is read back.
  - The scenario "Only one Progress action can create the first wipe" (`specs/manual-progress/spec.md:22-25`) states the same rule and covers recovery after a failed action.
  - D4 (`design.md:55`) permits this one exception to Lightkeeper's control and leaves access meaning, persistence and compensation unchanged.
  - The rule fits the code:
    - Pending state is per register today (`lib/application/manual_progress_controller.dart:264`), so the cross-control lock is a necessary addition.
    - Once a wipe exists, `manualCurrent` stays false until that wipe's winners are read (`lib/application/progress_reader.dart:346-351`). This supports the required wait, including when the wipe was created but its first event failed.
- **R2-S2, blocked rows keep focus: applied.**
  - D4 (`design.md:54`) covers any Collector row or compensation action blocked by readback or the first-write lock. It ignores activation, is announced as unavailable and stays focusable.
  - "First mark creates the wipe" (`specs/manual-progress/spec.md:18-20`) says the other row "stays focusable but queues nothing".
  - A keyboard player therefore does not skip rows while the first wipe is being saved.
- **R2-S3, empty list is unavailable: applied.**
  - D3 (`design.md:45`) treats an empty required set as unavailable.
  - The requirement needs at least one objective that is not explicitly optional (`specs/quest-tree/spec.md:54`).
  - The inexact-list scenario includes "has no required items" (`specs/quest-tree/spec.md:61`).
  - A malformed catalog therefore cannot show "None marked yet" over an empty list.

### Test map and screenshot tasks

- **First-write race: mapped.** `tasks.md:17` gives the new scenario its own red row, and the test name covers either control going first. Task 1.2 requires explicit queue and readback barriers, so the test can hold the race window open.
- **Map coverage: complete.** All 40 delta scenarios have a row. Each test name marked green exists in the cited file. The new Collector test files do not exist yet, which agrees with their red state.
- **Screenshots: complete.** Tasks 4.2–4.5 capture the list closed and open at 960 px and 1,920 px, with a separate evidence file for each. The two widths use different Ember themes, so both themes are covered. Together the captures show set and unset levels, several lock reasons, wrapping names, and both recorded and Unknown hand-ins. Task 4.6 requires bundled fonts, inspection, and recapture after a visual fix.

### Suggestions (non-blocking)

- **R3-S1. Check the first-write lock in the widgets as well.**
  - The race row is an application test, but its scenario also says Progress does not offer the second write.
  - **Consequence:** if only the controller refuses the write, that test can pass while the Lightkeeper checkbox still looks enabled and ignores a click.
  - The existing widget row at `tasks.md:16` can also assert that Lightkeeper is unavailable during the lock and that the blocked sibling row keeps focus. No new row is needed.
- **R3-S2. Align one in-force sentence when specs are synced.**
  - `openspec/specs/quest-tree/spec.md:595` says the Lightkeeper controls "SHALL keep their existing behavior". This change does not modify that requirement.
  - **Consequence:** after archive, that general sentence sits beside the narrower first-write lock in `manual-progress`. The lock is explicit and has its own scenario, so the build instruction is clear, but a later reader could take the two as conflicting.
  - Adding "except while another Progress action is creating the first wipe" would settle it. This needs a MODIFIED delta that carries the full requirement.

## Verdict

All three approved refinements are in the plan. The design, specs and tasks agree on them, and they fit the cited code. The race scenario and all four screenshots have concrete tasks. The two new suggestions are optional and do not block the build.

VERDICT: APPROVE

CHANGES_APPLIED: n/a

## Required Changes

None.

## Rebuttals

None. The owner accepted every Round 2 suggestion, and no finding was disputed.