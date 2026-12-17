# Review: M6 required-change recheck

**Round:** 2, recheck of its three required changes only. This is not a new full review. I compared D4, the added scenario and the test map row with `review.md`. I edited no files, ran no tests and had no app or game interaction.

## Recheck result

| # | Required change | Result | Evidence |
|---|---|---|---|
| 1 | D4 Choice says which failure to keep | Confirmed, wording matches | `design.md:52`: it keeps the failure that stopped the run, or the last map failure if the run completed. A lock-release failure is kept only when it is the sole failure, and every record is still logged. |
| 2 | Scenario "One install records several failures" | Confirmed, wording matches | `spec.md:64-66`, under the Map inputs requirement (`spec.md:44`) |
| 3 | Test map row for that scenario | Confirmed, wording matches | `tasks.md:20`; "same" correctly refers to the Map inputs requirement from `tasks.md:16` |

The three edits agree with each other and with the existing "Closing the writer fails after another failure" scenario (`spec.md:24-26`). Both failures are logged, and Map inputs shows the publication failure. No gap remains in M6.

## Findings

### Critical

None.

### Moderate: all resolved

| Finding | Resolution | Current location |
|---|---|---|
| **M1.** Some stopped installs never produced the logged result | Round 1, changes 1 and 2 | `design.md:28`, `:136`; `spec.md:24-26` |
| **M2.** A deferred prune failure was blamed on the wrong map | Round 1, change 3 | `design.md:36`, `:77`; `spec.md:28-30` |
| **M3.** Cancellation, deadline and limit stops had no defined record | Round 1, changes 4 to 6 and the owner's extension | `design.md:62`, `:150`; `spec.md:5`, `:32-42` |
| **M4.** Carried constraints were weak or missing | Round 1, change 7 | `design.md:76-77` |
| **M5.** Some claims lacked supporting citations | Round 1, changes 8 and 9 | `design.md:144`, `:148` |
| **M6.** A lock-release failure could replace the useful failure in the only visible line | Round 2, changes 1 to 3, confirmed here | `design.md:52`; `spec.md:64-66`; `tasks.md:20` |

M1 to M5 are carried forward as accepted and were not reopened. The other round 2 scope checks also stand. The two marked "Pass, apart from M6" (session-only single record and test mapping) are now full passes.

### Suggestions: carried forward, non-blocking

- **S5:** Cover every step label with an exhaustive switch, and test that each has plain words.
- **S6:** Keep real-font style and layout assertions in their own test file.
- **S7:** Plan the widget fixture, because `MapWidgetHarness` cannot supply an artwork store.
- **S8:** Check for path leaks in the failure line only, and keep user names out of the screenshots.
- **S9:** Record the `_failedHandoff` case, or note that it stays visible only under Maps.
- **Round 1:** Preparation masking and S1 to S3 are addressed. S4 (decision labels) is partly addressed and optional.

## Verdict

All three required changes are applied, and M6 is resolved.

VERDICT: APPROVE_WITH_CHANGES

CHANGES_APPLIED: yes

## Rebuttals

None.