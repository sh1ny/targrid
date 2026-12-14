# Review

## Metadata

- **Round:** 4
- **Reviewer:** independent Claude design review (read-only)
- **Tier:** FULL
- **Scope:** the owner-approved shared objective ID amendment to D3 (pre-ship finding F2), its scenarios and its test map row. I checked F1 only for its mapped regression, and did not reopen unrelated findings from rounds 1–3.
- **Change artifacts read:** `proposal.md`, `design.md`, `tasks.md`, `review.md`, and the `quest-tree`, `manual-progress` and `local-progress` deltas.
- **Evidence read:**
  - **Read in full:** `collector_catalog.dart`, `quest_checklist.dart`, `quest_collector_progress.dart` and `quest_collector_progress_test.dart`.
  - **Read in part:** `lib/domain/catalog.dart`, the shared-ID derivation in `targrid_progress`, the Collector fixture, the in-force `quest-tree` and `task-catalog` specs, and the `DESIGN.md` hand-in text.
- **Not verified:** I ran no tests, analyzer or OpenSpec validation. The green states and recorded gate results are taken as stated.

## Prior-round summary

- **Rounds 1–2:** the required changes were resolved and the owner-approved refinements were applied.
- **Round 3:** APPROVE, with no Required Changes and two optional suggestions. Both are now addressed:
  - **R3-S1, first-write lock in the widgets:** the first-mark widget test now asserts that Lightkeeper is disabled during the lock and enabled after readback. It also asserts that the blocked sibling row queues nothing and keeps focus (`quest_collector_progress_test.dart:354-369`).
  - **R3-S2, Lightkeeper wording:** the delta now modifies "Progress cards show known quest counts". Manual access is independent of the requirement flags and follows the first-write guard (`specs/quest-tree/spec.md:139`). The requirement's three in-force scenarios are kept, and all three are mapped.

## Findings

### Critical (blocking)

None.

### Moderate

None.

### Amendment check

- **Owner decision: captured.** D3 (`design.md:47`) keeps the exact row and its manual checkbox, shows the hand-in as Unknown even when a record exists, and counts the manual mark. It also records the owner's confirmation.
- **Requirement: consistent with D3.** `specs/quest-tree/spec.md:24` uses Unknown for a missing record or a shared ID, and still counts a manual mark. It limits "recorded incomplete" to attributable records.
- **Adjacent scenarios: no overlap or conflict.**
  - The recorded-complete and recorded-incomplete scenarios now require an ID that belongs only to Collector (`spec.md:33,39`).
  - The shared-ID scenario (`spec.md:42-46`) covers both the uncounted record and the later manual find.
- **Previous decisions: preserved.**
  - D2's item-keyed mark does not depend on objective identity, so a shared ID does not affect marking, Undo or Redo.
  - The exact-list rule still holds. A shared ID makes the hand-in unknown, but does not make the item list inexact.
  - The complete-hand-in lock does not apply to an ambiguous record, so the checkbox stays editable.
  - C1–C4 are unaffected.
- **Existing attribution rule: matched.** `lib/domain/catalog.dart:217-219` says a shared ID cannot establish completion for any one task. The in-force `task-catalog` requirement flags shared IDs for this purpose.
- **Implementation evidence: matches the text.** `readCollectorHandIn` returns null for a shared objective (`collector_catalog.dart:66-71`). The count, opening order, row text and checkbox lock all use that result. The shared flag is derived when the catalog is constructed. The amendment adds no ledger register, write or migration.
- **Test map: complete.** `tasks.md:26` maps the new scenario to an existing test with the exact name. The test:
  - builds a real second owner of the ID and confirms that the completion record was saved;
  - checks Unknown, "None marked yet" and an unchecked box before the manual mark;
  - checks Unknown, "1 of 2" and a checked box after it.
- **F1: mapped.** `tasks.md:31` names the disclosure test, which checks the button's collapsed and expanded states. This agrees with D4's single named expansion button.

### Suggestions (non-blocking)

- **R4-S1. Qualify one summary sentence.** `design.md:169` says "A recorded complete objective counts without writing a mark." Read alone, it omits the new exception. "An attributable recorded complete objective" would match D3 and the spec, which already settle the behavior.
- **R4-S2. Align the D3 attribution.** `design.md:51` and the summary table credit D3 to the agent, while `design.md:47` says the owner confirmed the shared-ID rule. Adding "shared-ID rule confirmed by user" to the Chosen by line would make the record easier to audit.

## Verdict

The amendment states the owner's choice clearly. D3, the requirement, the three hand-in scenarios, the test map and the cited code agree. It does not weaken any earlier decision or add ledger behavior. Both suggestions are optional wording changes.

VERDICT: APPROVE

CHANGES_APPLIED: n/a

## Required Changes

None.

## Rebuttals

None.