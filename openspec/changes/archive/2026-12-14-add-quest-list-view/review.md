# Review

## Metadata

- **Round:** 1 (re-check of Required Changes M1–M8 only; not a new full review)
- **Prior round:** Round 1, APPROVE_WITH_CHANGES with no Critical findings, eight Moderate findings (M1–M8) and eight Required Changes outstanding
- **Reviewer:** Claude (Opus 5.5), read-only; did not author the artifacts and changed no files
- **Reviewed:**
  - **Artifacts:** the prior `review.md`, revised `proposal.md` and `design.md`, all four delta specs, the Specwright schema and the review template.
  - **Project documents:** live `quest-tree` spec, the M14 section of `openspec/roadmap.md`, and ADR-0069.
  - **Source:** the corrected M7 ranges, plus the map controller, map normalizer, pack loader and body-limit ranges behind M1, M2 and M7. I also ran searches over the quest catalog and fixtures cited by the new D3 coverage note.
  - **Limits:**
    - I had no shell, so I could not run `git ls-files`. The supplied status lists only this change's folder as untracked, and no root `.gitignore` rule appears to match the cited source files.
    - I did not re-check citations outside M1–M8 and the new D3 note.
    - I did not open the six project skill files, because no code is under review.
    - I ran no tests.

## Findings

### Critical (blocking)

None.

### Moderate

All eight are resolved.

| # | Status | Evidence |
|---|---|---|
| M1 | Fixed | D4 keys the lookup by `PreparedMapPack.version`, and a same-version artwork replacement neither discards nor reloads it (`design.md:58`). State & Ownership, Resource Bounds and Flow & State Gaps agree (`design.md:159,179,186`). The source republishes the pack with the same version (`lib/application/map_controller.dart:395-400`). |
| M2 | Fixed | The card has separate lines for checking and unavailable, for both maps and progress, plus a no-suggestion line for usable inputs only (`design.md:53,168-169,187`). A failed lookup is not retried at the same version; a new pack version or app session can read again. "Card names the unavailable input" covers it (`specs/quest-planning/spec.md:27-30`). |
| M3 | Fixed | "Area states explain missing data" and "Unreadable progress keeps the graph" are full MODIFIED blocks scoped to Tree, with every live scenario kept (`specs/quest-tree/spec.md:162-200`). The navigation requirement keeps its header and adds "Tree destinations work from List" (`:202-223`). |
| M4 | Fixed | D2 and the ADRs section define Locked as a display group that leaves M11 and both ADR rules unchanged, with unchecked reasons visible (`design.md:39,210`). C6 carries this to one destination (`design.md:105`), whose text already states it (`specs/quest-list/spec.md:11`). |
| M5 | Fixed | The List layout requirement and its scenario include 1,081 × 720 with the inspector docked, and pane width decides between sidebar and picker (`specs/quest-list/spec.md:68-72`). |
| M6 | Fixed for this gate | The inspector-only choice is in S2, D6 and the summary table (`proposal.md:40`, `design.md:75,86,92`). D6 names the departure from the roadmap and defers the roadmap edit until the owner approves. The spec says List rows do not fetch quest pictures (`specs/quest-list/spec.md:80`). The owner's answer is still outstanding. |
| M7 | Fixed | All eight ranges are corrected, and I re-read each one; they support their claims. The body ceiling now cites `lib/data/live_map_refresh.dart:10-14`, which sets 16 MiB per response (`design.md:179`). |
| M8 | Fixed | C7 and C8 each have one destination (`design.md:106-107`). C7 uses a doc comment instead of the suggested spec. That is valid for a fact about evaluator input, and the spec states the rule too (`specs/quest-list/spec.md:11`). |

**Owner approval:** no artifact records plan approval that has not happened.
- D1, D2, D3, D6 and S2 all describe approval or confirmation as still to come.
- Choices by Ormy or the coordinator are recorded as agent choices.
- The only completed owner approval in the design's Context is for reusing the checkout (`design.md:18`).

**New D3 coverage note** (`design.md:49`):
- The 117 regular and 110 PvE counts match my tally once fail conditions are excluded.
- I found no objective without an optional flag in the shipped catalog or the raw excerpts.
- I could not confirm the exact 1,416 total by search. The decision depends on no flags being missing, not on that number.

### Suggestions

None of these blocks the gate. The first two can be handled in `tasks.md` or during apply. Editing the proposal, specs or design now would void this verdict.

- **R-a. Required objectives in the empty-card test.** "Missing evidence and empty suggestions" says "an objective not recorded complete" without "required" (`specs/quest-planning/spec.md:15`). The requirement and the "Only required objectives count" scenario settle the meaning. The mapped test should include a quest whose only objective on a map is optional.
- **R-b. C8 wording at its destination.** The planning requirement excludes unknown and ambiguous IDs but does not say that display text is never matched. The C8 task should add that when it writes the constraint.
- **R-c. Owner question.** Besides D2's grouping, failed-state behavior and the map limitations, include the roadmap change from row pictures to inspector-only pictures. Name Night Factory and Ground Zero 21+ as the map variants that are not folded into their base maps (`design.md:58`).

**Round 1 suggestions:**
- S-a, S-b, S-c, S-d, S-e and S-g are addressed in the revised design.
- S-f remains cosmetic: the "Chosen by" cells still add names to `agent`.

## Verdict

VERDICT: APPROVE_WITH_CHANGES

## Required Changes

All eight round 1 changes are applied and re-checked. No new change is required.

1. **M1:** Applied. The lookup is keyed by pack version in D4, State & Ownership and Resource Bounds.
2. **M2:** Applied. Card states, retry behavior and the planning scenario are defined.
3. **M3:** Applied. The three `quest-tree` blocks are modified in full.
4. **M4:** Applied. Locked is a display group in D2, the ADRs section and C6.
5. **M5:** Applied. The docked 1,081 × 720 layout is specified.
6. **M6:** Applied as a recorded proposal. The owner's answer belongs to the separate build approval.
7. **M7:** Applied. The eight ranges and the body limit are cited correctly.
8. **M8:** Applied. C7 and C8 each have exactly one destination.

This verdict clears the design review gate for writing `tasks.md` and its test map. It is not owner approval. Implementation and the roadmap edit still wait for the owner's separate answer.

CHANGES_APPLIED: yes

## Rebuttals

None. The author applied all eight changes and disputed none.