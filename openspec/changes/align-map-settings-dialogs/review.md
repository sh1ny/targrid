# Review

## Metadata

- **Round:** 3
- **Prior round:** APPROVE_WITH_CHANGES, with nine Required Changes outstanding
- **Reviewer:** Claude
- **Reviewed:**
  - **Change:** `design.md` and the `settings-page`, `map-controls` and `release-awareness` deltas, all under `openspec/changes/align-map-settings-dialogs/`
  - **Source:** `lib/application/map_session_controller.dart:80-369`, and the section labels in `CHANGELOG.md` (by search)
  - **Template:** `openspec/schemas/specwright/templates/review.md`
- **Scope:** I rechecked only the nine Required Changes. I did not read the five work skills, `proposal.md`, or the `map-help` and `workspace-shell` deltas, and ran no tests or analysis.

## Findings

### Critical (blocking)

None.

### Moderate

None outstanding. Line numbers for the deltas refer to each `spec.md`.

| # | Required change | Status | Evidence |
|---|---|---|---|
| 1 | D2 binding state and ownership row | Applied | `design.md:34` has the revision, pending or complete state, and path published before any listing. It also has the revised "When resolution completes without a path" wording. The ownership row is at `design.md:135`. |
| 2 | D2 log binding order | Applied | `design.md:34` separates path resolution and publication from earlier binds and scans, and admits only the latest revision. The cited range still shows the chain this replaces. |
| 3 | Pending and stalled-folder scenarios | Applied | `settings-page`, lines 52-58 |
| 4 | D4 draft ordering | Applied | `design.md:50` |
| 5 | Change after typing a draft | Applied | `settings-page`, lines 60-62 |
| 6 | Add pin without drawable artwork | Applied | `map-controls`, lines 117-119, and D5 at `design.md:58` |
| 7 | Link rendering rule | Applied | `release-awareness`, lines 25-27 |
| 8 | Constraint C5 | Applied | `design.md:86` |
| 9 | `Removed:` citation | Applied | `design.md:42` cites `CHANGELOG.md:98`, which is a `Removed:` label |

Two edits differ slightly from the requested text, and both keep its meaning:

- **Item 1:** D2 says "no dot for that folder". This is more precise, because the other folder can still earn the Game files dot.
- **Item 3:** the pending scenario says the row "does not add an attention dot", which follows the same per-folder rule.

### Suggestions

No new suggestions. Both optional suggestions from round 2 were also adopted in `release-awareness`:

- A failed launch now shows its message next to the attempted action (line 23).
- The fixed releases address is stated (line 27).

## Verdict

All nine Required Changes are in the artifacts.

VERDICT: APPROVE_WITH_CHANGES

## Required Changes

None outstanding. Items 1-9 from round 2 are applied and rechecked.

CHANGES_APPLIED: yes

## Rebuttals

None.