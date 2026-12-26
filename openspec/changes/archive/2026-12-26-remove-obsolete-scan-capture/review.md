# Review

## Metadata

- **Round:** 2 (fixes only)
- **Prior round:** Round 1 returned APPROVE_WITH_CHANGES with one Critical finding, two Moderate findings and four required edits.
- **Reviewer:** cross-model CLI (Claude Opus 5.6, medium)
- **Reviewed:**
  - **Plan:** the prior review.md, `test-map.md` section V, and `tasks.md` tasks 2.2, 4.1 and 4.2.
  - **Touched code and docs:**
    - `lib/data/vision/vision_service.dart:765-799`
    - `test/data/vision/vision_service_test.dart:1300-1348`
    - `openspec/architecture.md:97`
    - `README.md:80-84`
    - matcher references in `lib`, and worker counter and collection helper references in `test/data/vision`
  - **Not done:** the rest of the plan was not reviewed again. No tests or builds were run.

**What would an experienced operator set up here?** For these fixes, they would keep the warm-start teardown test, switch it to an owned image, and correct the two stale descriptions in the same change. The edits do this with existing test controls and add no machinery.

**What can we delete?** Nothing in the four fixes. The converted test drops only its frame and finalizer assertions. The other three edits are one task reminder and two documentation corrections, and each is needed.

## Findings

### Critical (blocking)

None open.

### Moderate

None open.

### Suggestions

None. This round checks fixes only.

## Verdict

VERDICT: APPROVE_WITH_CHANGES

## Required Changes

All four edits from round 1 are applied as written.

1. **`test-map.md`, section V, test 1327: applied.** The drop instruction is gone. The test is now converted to an owned image and renamed "a service dropped during warm start stops the worker when it becomes ready". The text matches the code: `vision_service.dart:785-787` is the ready branch for a dropped service, and the retained test at 1312 covers the reply branch at 788-789. The existing worker control already provides the held opener and the open, native close and engine disposal counters.
2. **`tasks.md`, task 2.2: applied.** It now says to keep both dropped-service proofs, during warm start and while a job runs. This agrees with section V.
3. **`tasks.md`, task 4.1: applied.** Line 97 is in the architecture list, with the instruction to name `matchScreenshotRecognitionOffUi`. That line currently names the adapter being deleted, and `lib/application/screenshot_scanner.dart:203` confirms the replacement is the scanner's default matcher.
4. **`tasks.md`, task 4.2: applied.** Line 82 is in the README list, with the instruction to describe the offline test as checking Targrid's own sources. That line currently refers to capture code.

CHANGES_APPLIED: yes

## Rebuttals

None. The author fixed all four items and rebutted none.

- **Critical 1, warm-start teardown proof:** fixed by edits 1 and 2.
- **Moderate 1, architecture index:** fixed by edit 3.
- **Moderate 2, README safety statement:** fixed by edit 4.