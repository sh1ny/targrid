# Review

## Metadata

- **Round:** 2
- **Prior round:** Round 1, APPROVE_WITH_CHANGES: no Critical findings, four Moderate findings, four Required Changes outstanding.
- **Reviewer:** independent Claude Opus 5.6, read-only file and search tools
- **Reviewed:** the round 1 `review.md`, `design.md` lines 38, 270, 300 and 301, and the `proposal.md` release notes (lines 59-69).

This round checked only whether the four Required Changes were applied as written. The rest of the plan was not reviewed again, and the round 1 scope and limits still apply. No tests, build, app, game or network calls were run. That no other text changed is the author's statement and was not checked.

## Findings

### Critical (blocking)

None open.

### Moderate

None open. All four round 1 findings are resolved; see Rebuttals.

### Suggestions

No new suggestions. These round 1 notes are kept for reference and remain non-blocking:

- **Reader startup:** it has no timeout. One sentence in the Failure table would make the accepted limit clear.
- **Clock steps:** a backwards step can hide newer screenshots until time catches up or the app restarts. The wording could name this case.
- **Size margin:** the forecast is 823 KB against a stop at 859.25 KB. Follow the existing reforecast points strictly.

### What can we delete?

Round 1 answer, preserved in brief:

- The freed-key release-note sentence, which is now deleted.
- No planned mechanism is surplus. The producer wait, early name holds, time context, recency comparison and lifetime owner each address a stated harm.
- The planned removal of `AcceptedScanSource`, the separate ID marks and the live-scan UI is right. The remaining dormant code already has later removal parts.

## Verdict

VERDICT: APPROVE_WITH_CHANGES

## Required Changes

All four are confirmed applied. None remain open.

1. **Applied:** `openspec/changes/change-scan-input-to-screenshots/design.md:300-301` limits what is kept from ADR-0017 and ADR-0018, and records their partial supersession.
2. **Applied:** `openspec/changes/change-scan-input-to-screenshots/proposal.md:69` no longer contains "You can use the freed key for a Map shortcut."
3. **Applied:** `openspec/changes/change-scan-input-to-screenshots/design.md:270` cites `DESIGN.md:584-586,644-683,714,876,896-897,972`.
4. **Applied:** `openspec/changes/change-scan-input-to-screenshots/design.md:38` cites `lib/application/scan_correction.dart:109-136`.

CHANGES_APPLIED: yes

## Rebuttals

No finding was disputed. Each disposition below was checked by the reviewer against the round 1 required text.

1. **Moderate 1, ADR plan partly contradicted: fixed, confirmed by reviewer.** `design.md:300` has the required replacement, "Keep ADR-0017 selection/history and 0018 correction except for the source and ID-mark mechanisms superseded below,". `design.md:301` has the full required passage, directly after the sentence amending 0012 and 0013.
2. **Moderate 2, release note breaks a UI decision: fixed, confirmed by reviewer.** `proposal.md:69` now reads "Live scan, mouse scanning and the scan key are gone. The old switch no longer controls scanning." The release notes (`proposal.md:59-69`) have no other text about using the freed key.
3. **Moderate 3, two live-scan references missing: fixed, confirmed by reviewer.** `design.md:270` now includes `DESIGN.md` lines 714 and 876 in the exact required list.
4. **Moderate 4, citation past end of file: fixed, confirmed by reviewer.** `design.md:38` now ends the range at line 136, as required.