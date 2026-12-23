# Review

## Metadata

- **Round:** 2 (final)
- **Prior round:** Round 1, APPROVE_WITH_CHANGES: no Critical findings, eight Moderate findings (M1 to M8) and eight Required Changes, then outstanding.
- **Reviewer:** Claude CLI (`claude-opus-5-6`). The coordinator states that the author is an OpenAI model, so the reviewer is from an independent model family.
- **Owner decision:** The coordinator reports explicit approval of changes 2 and 3, with a live hotkey isolation test and the future mapping and wording in the roadmap.
- **Reviewed:**
  - Change files: proposal, both delta specs, design, test map and the round 1 review.
  - Planning: roadmap M15, `AGENTS.md` and the four named Dart skills.
  - Main spec: `inspection-recognition`.
  - Source: `inspection_recognition.dart:1-260`, `inspection_evidence.dart`, `recognition_matcher.dart`, `vision_service.dart:105-139`, `pubspec.yaml:23` and ADR-0016.
- **Scope:** Required Changes 1 to 8 and the effects of their edits. Round 1 suggestions were not reopened.
- **Not verified:**
  - No analyzer, tests or git commands were run. This is a design review, and the implementation does not exist yet.
  - Commit `0835c3b` and the private samples were not opened. They remain Assumptions A1 and A2.

## Findings

### Critical (blocking)

None.

### Moderate

None open. Results of the round 1 fixes:

| Change | Finding | Result | Evidence |
|---|---|---|---|
| 1 | M1 | Verified | The new `specs/inspection-recognition/spec.md:5-18` limits the rule to frames "without the screenshot policy". It keeps the other rule text and all three scenarios. `proposal.md:22,26` lists the modified capability and the new estimate, and `roadmap.md:61` shows `1 / 1`. |
| 2 | M2, M3 | Verified | `design.md:58` puts both refusals in `InspectionRejection`. The offline caller reports them without the matcher, and the live enums and labels stay unchanged. The D3 summary row matches (`design.md:79`). |
| 3 | M2 | Verified | `test-map.md:16` moves the multiple-window and incomplete-name cases to `inspection_job_test.dart`. `test-map.md:17` keeps ties and unreadable text in `recognition_matcher_test.dart`. |
| 4 | M4 | Verified | `design.md:26` has each adapter decode the head after dequeuing it, through one function. `ScanFrame` carries an image or `imageDecodeFailed`, always with its ID, time and hold. The ownership row says "Adapter then service" (`design.md:135`). |
| 5 | M5 | Verified | The "Inspection among containers" scenario is at `specs/screenshot-scan-input/spec.md:41-43`. `test-map.md:15` puts a valid window beside four marked container grids. |
| 6 | M6 | Verified | `test-map.md:18` covers vision failure, worker exit with queued reads, and invalid scale. It expects typed failures or exact refusals, no ID and one release per hold. |
| 7 | M7 | Verified | C5 and C6 are at `design.md:93-94`. The C5 obligation is also in its destination, roadmap change 5 (`roadmap.md:49`). |
| 8 | M8 | Verified | The three citations are at `design.md:44,49,151` and support their claims. The close-button observation, the 23/4/7 split and the four ties are now unverified observations in A2 (`design.md:85`). |

**Effects of the edits:**

- **Live isolation:** `test-map.md:14` checks that neither hotkey pass sets the screenshot policy and that no offline outcome escapes. `test-map.md:16` repeats the refusal cases with the live policy and expects the original per-peak evidence.
- **Existing code:** No Dart code found by the search switches exhaustively over `InspectionRejection`, so the two new values need no live label or mapping in this change.
- **Future mapping:** `roadmap.md:49-53` gives each outcome its own live value, forbids `ambiguous`, offers no candidate and records the approved wording. It assigns this to change 5, consistent with `design.md:58`.
- **Peak limit:** C6 and "Stop at two supported headers" (`design.md:152`) agree, because C6 applies only until ambiguity is established.
- **Dart rules:** The planned tests use hand-written fakes, completers and injected clocks, with no sleeps. C6 is assigned to a doc comment on the public request type. Analysis remains an implementation step.

No blocking failure of requested behavior, in-scope harm or regression from main was found in the fixes.

### Suggestions

No new suggestions. The round 1 suggestions stand as recorded and do not block.

### What can we delete?

Nothing further is required. The largest candidate from round 1, the new live enum values, is already gone from this change. The hotkey test stays because the coordinator approved it. Rebind and close handling stays as part of the owner's D1 decision.

**Unrequested work:** none found in the fixes.

## Verdict

VERDICT: APPROVE_WITH_CHANGES

## Required Changes

All eight round 1 changes were applied and rechecked. None are outstanding, and this round adds none.

1. Limit the full-client requirement and update the capability estimates: applied.
2. Define the D3 refusal path without changing live enums or labels: applied.
3. Move the structural refusal tests to the job layer: applied.
4. Settle decode ownership and the `ScanFrame` failure value in D1: applied.
5. Add the scenario and test for an inspection among containers: applied.
6. Add tests for worker failures, invalid scale and hold release: applied.
7. Carry the pending-bytes and peak-check constraints as C5 and C6: applied.
8. Cite the existing behavior and move private observations to Assumptions: applied.

CHANGES_APPLIED: yes

## Rebuttals

No rebuttals were submitted. M1 to M8 are fixed, as cited in the table above.