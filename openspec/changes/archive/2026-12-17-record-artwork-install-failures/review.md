# Review: rename retry addition (S3/D5/C5)

## Metadata

- **Change:** `record-artwork-install-failures`
- **Round:** 3, recheck of the nine required M7 to M10 changes only
- **Compared with:** the Required Changes in the existing `review.md`, and the current `design.md`, `proposal.md`, `tasks.md` and `specs/prepared-map-packs/spec.md`
- **Carried forward:** M1 to M6 stay accepted. The round 3 scope checks that passed still stand and were not reopened.
- **Limits:** I read the planning files only. I did not recheck the implementation or run any tests, edited nothing, and had no app or game interaction.

## Required change recheck

| # | Finding | Location | Result | Evidence |
|---|---|---|---|---|
| 1 | M7 | `design.md:62` | Applied | A requested stop or expired deadline stays in effect for the writer run. It is checked before each wait and, after the path checks, immediately before each reattempt. Stopping completes a wait at once, and a move in progress may finish. |
| 2 | M7, M8 | `spec.md:70` | Applied, condensed | Retry is limited to a Windows publication rename refused with code 5 or 32. All maps in a writer run share at most 2,500 ms of growing waits. No attempt follows a stop request, expired deadline, existing destination, or missing or non-directory stage. |
| 3 | M7 | `spec.md:88-90` | Applied | "A stop arrives outside the wait" covers cancellation and the deadline, both during a move and during the checks before a retry. |
| 4 | M8 | `spec.md:92-94` | Applied | "Several maps meet temporary refusals" limits a later map to the remaining waits. |
| 5 | M7, M8 | `tasks.md:25-26` | Applied | Both red rows are present with the required test names and file. The linked scenario requires both cancellation and deadline coverage. |
| 6 | M9 | `design.md:62` | Applied | "Tests inject the timer, rename and Windows check." |
| 7 | M9 | `tasks.md:23`, `:34` | Applied, condensed | The test is renamed to include the non-Windows platform. Task 1.5 injects the platform and timer, and extends timer injection to existing code 5 or 32 rename tests. |
| 8 | M10 | `spec.md:5` | Applied | "Recording a failure SHALL not change installation, fallback or existing install messages." |
| 9 | M10 | `proposal.md:31` | Applied | The capability description now includes the brief rename retry and limits the no-change claim to fallback behavior. |

The condensed wording in changes 2 and 7 keeps the required meaning. For change 2, the new scenarios spell out when a stop can arrive.

## Finding resolutions

### Critical

None.

### Moderate

- **M7, cancellation only defined during the wait: resolved.** The design, requirement, scenario and test map now cover a stop during a move, a wait or the checks before a retry. The run deadline is included.
- **M8, shared budget missing from the spec and tests: resolved.** The 2,500 ms limit per writer run is in the requirement, with its own scenario and mapped test.
- **M9, test plan not deterministic or complete: resolved in the plan.** The Windows check can be injected, the non-Windows case is mapped, and existing refusal tests must not use production waits.
- **M10, existing text contradicted the retry: resolved.** The spec and proposal no longer say installation behavior is unchanged.

### Suggestions (non-blocking)

S10 to S15 remain non-blocking and do not affect this verdict.

- **S10 to S13:** Carried forward for implementation. I did not check them against code.
- **S14:** Adopted. Task 1.5 sets ten pre-fix samples and an equally sized post-fix sample.
- **S15:** Partly adopted. C5 now says "publication rename". The Store and writer row of the failure table (`design.md:147`) still lists only an explicit retry.

## Verdict

All nine required changes are present, and M7 to M10 are resolved in the planning artifacts. No specific gap remains. The owner's S3 decision and the earlier accepted findings are unchanged.

VERDICT: APPROVE_WITH_CHANGES

CHANGES_APPLIED: yes