# Review

## Metadata

- **Round:** 5
- **Prior round:** Round 4 APPROVE, with no Required Changes and two wording suggestions, both now addressed
- **Reviewer:** independent Claude design review (read-only)
- **Tier:** FULL
- **Scope:** the owner-approved Collector read-recovery amendment to D4, its scenario and its test map row
- **Reviewed:** `design.md`, `tasks.md`, `review.md`, the `quest-tree` delta, `quest_collector_progress.dart` and `quest_collector_progress_test.dart` in full; relevant parts of the `manual-progress` delta, `DESIGN.md` X15, `manual_progress_controller.dart`, `progress_reader.dart`, `task_log_progress_controller.dart`, `quest_progress_view.dart` and the widget test harness
- **Not verified:** I ran no tests, analyzer or OpenSpec validation. Green states and recorded gate results are taken as stated.

## Prior-round summary

- **Rounds 1–2:** required changes were resolved and owner-approved refinements applied.
- **Round 3:** APPROVE. Both optional suggestions were addressed by Round 4.
- **Round 4:** APPROVE for the shared-ID amendment.
  - **R4-S1 addressed:** Flow & State Gaps now says "A recorded completion that belongs to Collector" (`design.md:170`).
  - **R4-S2 addressed:** D3 and the summary table credit the shared-ID rule to the owner (`design.md:51,71`).

## Findings

### Critical (blocking)

None.

### Moderate

None.

### Amendment check

- **Owner decision: captured.** D4 (`design.md:57`) requires current progress to open the list, keeps the blocked line focusable with a reason, and preserves an open list without edits. The requirement, scenario and `DESIGN.md` X15 agree (`spec.md:72,90-96`).
- **Toggle guard: matches.**
  - `_toggle` returns before building an order when winners are unavailable, but still lets an open list close (`quest_collector_progress.dart:102-110`).
  - The closed line keeps its focus node. It is announced as disabled, with the read failure or loading reason as its hint (`:154-174`).
- **Recovery: no restart needed.** A failed read stays non-current through the retry, and a successful read clears it (`progress_reader.dart:303-316,346-351`). The next opening sorts from the recovered marks.
- **C3: preserved.** Read failure and recovery never change `_order`. Only closing and reopening re-sorts the rows.
- **Scope replacement: preserved.** A failed read does not change the mode, epoch or wipe ID, so the list stays open. A changed mode, wipe or item list still closes it, even while progress is unreadable (`quest_collector_progress.dart:66-78`). Creating the first wipe still leaves it open.
- **Shared-ID decision: unaffected.** Opening order uses `_found`, which relies on `readCollectorHandIn`. An ambiguous record therefore cannot move a row into the marked group, while a manual mark can.
- **Test map: complete.** `tasks.md:34` names an existing test with the exact name. The test covers:
  - **Closed list:** Unknown, the announced reason, retained focus, and blocked tap and Space, including during a held retry.
  - **Recovery:** "1 of 2", then opening by keyboard with the saved mark sorted last.
  - **Open list:** unchanged order through failure and recovery, a disabled checkbox and no Undo while unreadable, and the mark restored afterward.

### Suggestions (non-blocking)

- **R5-S1. Do not let an unreadable mark look unmarked.** While an open list is unreadable, a saved mark is drawn and announced as an unchecked box (`quest_collector_progress.dart:271-273,312,317`). The headline says Unknown, but the row's only text concerns the hand-in. Consider a "Found: Unknown" row note, similar to Lightkeeper's "Access status unknown." This would also fit the rule that a read failure is not an empty ledger (`design.md:169`).
- **R5-S2. State what happens to row focus on a failed read.** Once a read has failed, a row's checkbox has no callback and its Undo is removed, so a focused control likely loses focus. The text promises retained focus only for the closed line and for temporary readback or first-write blocks, so this is not a contradiction. One sentence in D4 would settle it.
- **R5-S3. Align the D4 attribution.** D4 and its summary row still say "agent" (`design.md:61,72`), although the owner confirmed the read-recovery rule. Add "read-recovery rule confirmed by user", as was done for D3.

## Verdict

The amendment states the owner's choice clearly. D4, the requirement, the scenario, the test map and the cited code agree. It preserves C3, scope replacement and the shared-ID decision, and adds no stored state or write path. The suggestions are optional.

VERDICT: APPROVE

## Required Changes

None.

CHANGES_APPLIED: n/a

## Rebuttals

None.