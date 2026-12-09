Everything checks out, and I'm writing up the round 3 review now.

# Review

## Metadata

- **Round:** 3
- **Prior round:** 2, `APPROVE_WITH_CHANGES` with one moderate finding (N1) and one suggestion (S-f). `CHANGES_APPLIED: no`.
- **Reviewer:** Claude (Opus 5.5)
- **Reviewed (2026-12-09):**
  - **Change files:** `openspec/changes/redesign-map-inspector/` (`review.md` round 2, `design.md` D5 and Failure & Visibility, and the `quest-checklist` spec delta).
  - **Source:** `lib/application/map_controller.dart:90-182,184-261,302-330,366-420,466-492,790-826`.
  - **Not opened:** `proposal.md`, the other spec deltas (they are unchanged for this check), game or app processes, and paths outside the repository.

## Prior-round summary

Round 2 found that the M1, M2, M3 and M5 repairs were complete, and the loading and pack-failure parts of M4 were also correct. One gap was left, N1. D5's new unsupported-map branch had no predicate and no scenario. The only public signal, `MapController.unavailable`, would have hidden valid objectives when a map's artwork was missing. S-f asked for a named public getter for the inventory loading flag.

No rebuttals were filed.

## Disposition of prior findings

| # | Disposition | Evidence |
|---|---|---|
| N1 | **Resolved** | **Predicate:** D5 now says "Once the pack is loaded with no failure, `preparedMap == null` means the selected ID has no supported inventory" (`design.md:68`). It comes after the loading and pack-failure branches (`:66`). **Source check:** `_bindSelectedMap` sets `_preparedMap = _pack?.byId[_selectedMapId]` and returns early when it is null (`map_controller.dart:371-376`). `publishMarkers` fills `_activeMarkerInventories` only for `pack.maps` IDs (`:476-482`), so an unbundled ID has no published inventory and `activeMarkers` returns `const []` (`:115-118`). The extra "no published inventory" condition from round 2 therefore follows from `preparedMap == null` and does not need its own check. `selectPersistedMap` sets `_preparedMap = null` and rebinds synchronously, with no `notifyListeners` in between when a pack is loaded (`:249-260`). `_publishArtworkRecord` does not notify (`:302-330`). A supported ID therefore never shows a null `preparedMap` to listeners. During `initialize`, `_preparedMap = null` happens together with `_inventoryLoading = true` (`:204-206`), so the earlier loading branch covers it. After a failed reload, a stale `_pack` stays alongside `_packLoadFailure` (`:213-216`); the predicate's "no failure" condition and the branch order send this case to the failure state. **Exclusion:** D5 forbids `MapController.unavailable` because "it also covers a bound map whose artwork cannot draw", and cites `:177-182`, which matches the source. It also says "A bound inventory can supply its objectives before its artwork is available" (`design.md:68`). The Failure & Visibility row lists the four states in order and adds "Missing artwork does not change the result" (`:164`). **Scenarios:** "Unsupported map" requires a started task and a selected map with no inventory in the loaded pack. It asserts a choose-a-supported-map suggestion, no objective controls and no no-match result (`quest-checklist` delta `:36-38`). "Missing artwork" asserts that a bound inventory with unavailable artwork still lists its matching objectives (`:40-42`). Both match the round 2 repair. |
| S-f | **Addressed** | D5 now names `MapController.inventoryLoading` as a read of `_inventoryLoading`, not of picture `loading` (`design.md:66`; the private field is at `map_controller.dart:99`, and the picture `loading` reset is at `:811`). |

The N1 edits did not change the outcome of M1–M3 or M5. The edits only shifted line numbers in the tables. The M3 extract-row Failure row is now `design.md:165`, and the successful-reveal Mechanism Ledger row is now `:191`. Their content is unchanged. M4 is now fully resolved because N1 is closed.

## Findings

The unsupported-map predicate is precise and matches the controller's binding and publication paths. The two new scenarios separate the unsupported-map state from the missing-artwork state. The design remains sound.

### Critical (blocking)

None.

### Moderate

None.

### Suggestions

None.

## Verdict

**Approve with changes.** All required changes from rounds 1 and 2 are applied, and their citations match the source. The design can go on to the task map; as expected, no task file exists yet.

VERDICT: APPROVE_WITH_CHANGES

## Required Changes

None remaining.

CHANGES_APPLIED: yes

## Rebuttals

None filed against round 2.