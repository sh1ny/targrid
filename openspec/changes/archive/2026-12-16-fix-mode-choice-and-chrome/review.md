# Review

## Metadata

- Round: 3 (focused verification of the round-3 Required Changes M1, M2 and M3)
- Prior: round 2 (REVISE). This pass checks the edits required by the round-3 `review.md` (APPROVE_WITH_CHANGES).
- Reviewer: Claude CLI
- Files read: `proposal.md`, `design.md`, `review.md`, and the delta specs `game-log-input`, `settings-page`, `workspace-shell` and `raid-timers`
- Not read: source files, ADRs and guides, because the three edits only change the change documents. Nothing was run.

## Findings

### Critical

None.

### Moderate

None open. All three round-3 findings are closed.

| Finding | Status | Evidence |
|---|---|---|
| M1 Which game report is current | Applied | `design.md:31` makes the report with the greatest byte offset current, regardless of timestamp or event-batch order. An ended choice stays ended until another choice or import commits, and the active input's current report applies after replacement or rebind. The scenario is at `specs/game-log-input/spec.md:41-44`. |
| M2 Failed second pick loses append proof | Applied | `design.md:30` replaces the bookmark only when the later save succeeds. If it fails, the earlier bookmark stays, and reports read in the meantime are checked against it. The old sentence is gone. The scenario is at `specs/game-log-input/spec.md:46-49`. |
| M3 No section defined at the top | Applied | `design.md:55` says General is current when no title has reached the top edge. `specs/settings-page/spec.md:4` says "General if none", and the scenario is at `specs/settings-page/spec.md:14-16`. |

Some wording differs from the requested text, but the required behavior is the same:

- **M1:** D1 drops "Until then" before "The current report of the active input applies". The preceding sentence still limits this to a choice that has ended. The added clause about keeping the in-memory mode when there is no recognized report matches the retention contract.
- **M2:** The Resource Bounds row (`design.md:149`) is consistent with the edit. It allows one frontier per pending pick and drops replaced evidence with the pending edit.
- **M3:** The delta shortens the sentence without changing the rule.

### Suggestions

No new suggestions. The round-3 suggestions S1–S6 were optional, were not rechecked here and do not affect this result.

## Verdict

VERDICT: APPROVE_WITH_CHANGES

All three required edits are in the design and the matching delta specs, and each has its requested scenario.

## Required Changes

None outstanding. The round-3 required changes M1, M2 and M3 have been applied.

CHANGES_APPLIED: yes