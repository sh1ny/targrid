# Review

## Metadata

- **Round:** 2 (final; re-check of the round 1 Required Changes only)
- **Prior round:** Round 1, APPROVE_WITH_CHANGES: no Critical findings and three Moderate. These were M1 (failed listing at bind), M2 (false "not ready" status during a move) and M3 (metadata-only changes to baseline files).
- **Author:** OpenAI, as stated in the review request
- **Reviewer:** Claude Opus 5.6 (`claude-opus-5-6`), Claude Agent SDK, read-only. This is a different model family from the author, so rule 8 is met.
- **Reviewed:**
  - **Change:** design.md, specs/screenshot-intake/spec.md, specs/screenshot-cleanup/spec.md, and the round 1 review.md
  - **Source, only to check the effects of the fixes:** `lib/data/screenshot_directory_watcher.dart`, `lib/application/map_session_controller.dart:274-296` and `:519-561`
  - **Not checked:** anything outside M1, M2 and M3. No tests were run, because this is a document re-check.

## Findings

### Critical (blocking)

None.

### Moderate

No new or open findings. All three from round 1 are fixed.

**M1. Failed listing at bind: fixed.**

- **Applied:** the D2 sentence (`design.md:38`), the D3 wording (`design.md:50`) and the new scenario (`specs/screenshot-intake/spec.md:13-15`) match the required text.
- **Effects:**
  - Existing files become a silent baseline on the first successful listing, so the archive is no longer delivered.
  - Events that arrive before that listing cause no false arrivals, because D2 ignores dirty-only repeats of an unchanged baseline stamp.
  - The missing-folder case keeps its empty baseline.
- **Accepted cost:** a screenshot saved before that first successful listing joins the baseline. This follows from the required text, and Read Latest can still read it.

**M2. False "not ready" status: fixed.**

- **Applied:** the D4 sentence (`design.md:64`) and the added THEN clause (`specs/screenshot-cleanup/spec.md:19`) match the required text.
- **Effects:**
  - The refusal no longer goes through the path that records an issue (`lib/data/screenshot_directory_watcher.dart:557-560`), so scans have no false issue to republish.
  - The caller still gets a reason, because Map turns the returned value into its own outcome (`lib/application/map_session_controller.dart:550-551`). Map's stored input status changes only through the separate status stream (`:289-293`).

**M3. Metadata-only changes to baseline files: fixed.**

- **Applied:** the exception (`specs/screenshot-intake/spec.md:11`) matches the required text.
- **Effects:**
  - The spec now agrees with D2, which treats a changed stamp after baseline as a candidate.
  - "Replacement and return" still holds, because it concerns a path that was already emitted.

### Suggestions

**What can we delete within the fixes?** Nothing needs to go. The only overlap is "and Map receives its maximum key then" in D2, which D3 also says. It is harmless, and I recommend leaving it because another design edit would void this verdict.

The fixes add no table, job, lock, retry scheme, process, cache or flag. Round 1 suggestions are not repeated here.

## Verdict

VERDICT: APPROVE_WITH_CHANGES

## Required Changes

No new changes. The round 1 items were re-checked:

1. **M1:** applied in design.md D2 and D3, and in specs/screenshot-intake/spec.md.
2. **M2:** applied in design.md D4 and specs/screenshot-cleanup/spec.md.
3. **M3:** applied in specs/screenshot-intake/spec.md.

CHANGES_APPLIED: yes

## Rebuttals

None. The author applied all three changes and rebutted none.

- **M1:** fixed (`design.md:38`, `design.md:50`, `specs/screenshot-intake/spec.md:13-15`)
- **M2:** fixed (`design.md:64`, `specs/screenshot-cleanup/spec.md:19`)
- **M3:** fixed (`specs/screenshot-intake/spec.md:11`)