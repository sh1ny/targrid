# Review

## Metadata

- **Round:** 2
- **Prior round:** 1 (APPROVE_WITH_CHANGES, Required Changes 1-6)
- **Reviewer:** recheck of round 1's Required Changes only (Claude, Opus 5.5)
- **Reviewed:**
  - **Change artifacts:** `review.md` (round 1 findings and author rebuttals), `proposal.md`, `design.md` and both delta specs.
  - **Canonical specs:** the modified requirements in `map-controls` and `marker-preferences`, and marker selection in `map-marker-popups`.
  - **Other docs:** `openspec/roadmap.md`, M14 change 6.
  - **Source:** the cited parts of `app_services.dart`, `map_controller.dart`, `map_workspace.dart` and `map_screen.dart`.
  - **Tests:** the red fixture in `map_answer_card_test.dart`.
- **Not run:** no tests, analyzer, `git` or OpenSpec validation. The red fixture result is the author's report.

## Findings

### Critical (blocking)

None.

### Moderate

None open.

| Round 1 item | Disposition | Evidence |
|---|---|---|
| 1. Pin supply (M1) | Satisfied | D1 sends committed pins and filters together through the Map settings sync and runs it after first initialization. This covers the branch at `lib/application/app_services.dart:410-419`, which does not call the sync today. The first diagram and proposal Impact agree. The coordinator approved this wiring, and D1 records that. |
| 2. Undrawn marker and Escape (M2) | Rebuttal accepted, out of scope | See below. |
| 3. Pending state on remount (M3) | Satisfied | The delta limits pending choices to while Markers stays open, says reopening shows committed values without canceling edits, and adds the reopen scenario. C3 and the failure table agree. |
| 4. Failed hide or removal (M4) | Satisfied | The scenario is in the `map-controls` delta and covers both the held write and its failure. |
| 5. Carried constraints (M5) | Satisfied | C2 requires clearing before listeners are notified. C3 fixes target values at activation, and the `marker-preferences` delta says the same. |
| 6. Citations (M6) | Satisfied | The eligibility ranges, browser checks and Map save notice now point to the right code. D1 limits clearing to publications with changed content and keeps the selection on unchanged ones. |

**M2 disposition: rebuttal accepted. The finding is withdrawn as a requirement of this change.**

- **The behaviour exists but predates this change.** Escape checks `selectedMarkerProjection` without checking the canvas (`lib/ui/map_workspace.dart:377-380`), while the bubble does check it (`lib/ui/map_workspace.dart:1144-1146`).
- **It is a different defect.** The reproduced bug is a pin that stays selected after it is hidden. In M2 the marker is still eligible and selected, but there is no picture to draw it on.
- **The approved scope does not cover it.** M14 change 6 names a stale pin selection swallowing Escape (`openspec/roadmap.md:36`). It does not ask for new marker Escape behaviour.
- **The round 1 fix would have needed another spec change.** `map-marker-popups` says Escape on the canvas SHALL clear marker selection, with no exception for missing artwork. Round 1 missed that conflict.
- **The design is now explicit.** D2 keeps the existing marker Escape behaviour. Neither delta promises otherwise.
- **Pins remain in scope.** D1 requires a loaded canvas for a valid pin, and D2 lets only a valid pin selection consume Escape. The "A cleared pin does not consume Escape" scenario covers the proven case.

The two-press case with unavailable artwork therefore remains after this change. Fixing it needs a separate owner decision.

### Suggestions

None open. S1 is adopted: D1 says an ineligible target leaves the current selection unchanged.

The delta keeps "Click while saving" and "Write is pending or fails" as scenario titles although their outcomes changed. OpenSpec strict requires the titles to stay, and the new wording is deliberate, so this is not a finding.

## Verdict

Five of the six Required Changes are satisfied. The remaining one, M2, is closed by an accepted rebuttal. The edits introduce no new blocking issue.

D1, D2 and D3 are agent-chosen and marked important. Under `DECISION_MAKING: important`, they still belong in the single build go-ahead question.

VERDICT: APPROVE_WITH_CHANGES

## Required Changes

None outstanding.

1. **Pin supply (M1):** applied.
2. **Undrawn marker and Escape (M2):** not applied. Rebuttal accepted as out of scope.
3. **Markers reopening during a save (M3):** applied.
4. **Failed hide or removal (M4):** applied.
5. **Carried constraints (M5):** applied.
6. **Citations (M6):** applied.

CHANGES_APPLIED: yes

## Rebuttals

- **M2, author:** This is a separate, pre-existing marker issue, not the reproduced stale-pin bug. The owner allows only the Map behaviour named in M14 change 6, so marker Escape behaviour is preserved when artwork is unavailable.
- **M2, reviewer (round 2):** Accepted. The finding is accurate but outside the approved scope, and the proposed scenario would have contradicted `map-marker-popups`.
- **M1 and M3-M6:** The author fixed these instead of rebutting them. Round 2 confirmed the fixes.