# Review

## Metadata

- **Round:** 2 (final)
- **Prior round:** Round 1, APPROVE_WITH_CHANGES. M1 and M2 were open, with three required edits.
- **Reviewer:** cross-model, Claude Opus 5.6 (`claude-opus-5-6`), reviewing an OpenAI-authored plan. The requested reviewer model was Opus 5.6.
- **Reviewed:**
  - **Fixes:** `review.md`, `specs/item-title-matching/spec.md` and `test-map.md`. Only the required edits and the text they affect were assessed.
  - **Affected text:** `design.md:75-89` (D3 and D4) and the "Baseline acceptance gates" and near-tie requirement text in `openspec/specs/item-title-matching/spec.md:110-126`.
  - **Source:** `test/qualification/inspection_corpus_test.dart:255-538`.
  - **Not done:** no general reread, no tests run and no private evidence checked.

## Findings

**M1: fixed.** `specs/item-title-matching/spec.md:6` now applies "these and the baseline gates" to the complete base portion as the title. It also says the full title's tie and confirming pick do not decide that result.
- The shorter wording is equivalent to the required text.
- V2 and sample 312 now have one specified result: the base is accepted if it passes the gates alone. This agrees with the added-name requirement at line 38, D3 at `design.md:77`, and T4.
- The exception covers only titles that meet the added-name rule. The confirmation and quantity gates still apply to other near-ties, and the corroborated digit remains the only alternative to quantity agreement.

**M2, Q1: fixed.** `test-map.md:33` requires a throwaway collector before editing, with an accepted ID or exact refusal reason for each case. It then requires a frozen file, the same collector after the fix, and comparison case by case and against the provisional labels.
- This closes the gap in the tracked shape test, which still prints totals only (`inspection_corpus_test.dart:522-533`).
- The outcome is already available for each case at lines 461-466, so the collector needs no new product code.
- Without both files, Q1 is unverified. This matches D4.

**M2, Q2: fixed.** `test-map.md:35` records exact reasons in a separate scratch file, freezes both files and keeps the collector until the after run. `test-map.md:36` runs it again into a new file and never overwrites `baseline.json`.
- The required results for 0007, 0012, 0013, 0051, wrong IDs and all 15 negatives are now checked from visible output, not inferred from `comparison.passed`.
- The separate file leaves the baseline's `item-id-or-reject` format unchanged.
- The unmodified comparison still runs before and after, so the regression check remains.

**What can we delete in the fixes?** Nothing. The M1 sentences resolve the contradiction. The Q1 and Q2 files hold evidence that the tracked tests do not show. The collectors are temporary, stay outside tracked files and add no lasting machinery.

### Critical (blocking)

None.

### Moderate

None open. M1 and both parts of M2 are closed.

### Suggestions

None new. Round 1 suggestions remain non-blocking and are not reopened.

## Verdict

VERDICT: APPROVE_WITH_CHANGES

## Required Changes

All three were applied and re-checked. No further edits are required.

1. **M1:** applied at `specs/item-title-matching/spec.md:6`, in equivalent compact wording.
2. **M2, Q1:** applied at `test-map.md:33`, immediately before the check of the original 19 accepted IDs.
3. **M2, Q2:** both edits applied, at `test-map.md:35` and `test-map.md:36`.

CHANGES_APPLIED: yes

## Rebuttals

None. All required changes were fixed as cited above.