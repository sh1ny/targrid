# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| item-title-matching → Near-ties need confirmation, and the closest ties also need quantity agreement | Confirmed near-tie | test/domain/title_matching_test.dart | margin .04 with confirmation is accepted | green |
| item-title-matching → Near-ties need confirmation, and the closest ties also need quantity agreement | Close tie with quantity agreement | test/domain/title_matching_test.dart | margin .01 with confirmation and quantity 20 is accepted | green |
| item-title-matching → Near-ties need confirmation, and the closest ties also need quantity agreement | Close tie without quantity | test/domain/title_matching_test.dart | margin .01 without quantity rejects ambiguous | green |
| item-title-matching → Near-ties need confirmation, and the closest ties also need quantity agreement | A screenshot supplies the missing evidence | test/domain/title_matching_test.dart | printed one resolves only the exact code | green |
| item-title-matching → Corroborated model digit | Model followed by a longer model in the catalog | test/domain/title_matching_test.dart | printed one resolves only the exact code | green |
| item-title-matching → Corroborated model digit | Unproven digit | test/domain/title_matching_test.dart | text cannot replace missing digit evidence | green |
| item-title-matching → Added name after a repeated model | Repeated model corroborates a slip | test/domain/title_matching_test.dart | repeated model leaves a clear base | green |
| item-title-matching → Added name after a repeated model | Unsupported suffix | test/domain/title_matching_test.dart | keeps variants and refuses unsupported tails | green |
| item-title-matching → Added name after a repeated model | Ordinary variant | test/domain/title_matching_test.dart | keeps variants and refuses unsupported tails | green |
| screenshot-scan-input → Single inspect window | Intact header away from center | test/data/vision/inspection_job_test.dart | searches beyond the center band | green |
| screenshot-scan-input → Single inspect window | Inspection among containers | test/data/vision/inspection_job_test.dart | searches beyond the center band | green |
| screenshot-scan-input → Single inspect window | Competing headers | test/data/vision/inspection_job_test.dart | refuses competing or incomplete headers | green |
| screenshot-scan-input → Single inspect window | Incomplete title or match tie | test/data/vision/inspection_job_test.dart | refuses competing or incomplete headers | green |
| screenshot-scan-input → Single inspect window | Incomplete title or match tie | test/application/recognition_matcher_test.dart | intact ties remain ambiguous | green |
| screenshot-scan-input → Single inspect window | Incomplete title or match tie | test/domain/title_matching_test.dart | shared names never identify a variant | green |
| screenshot-scan-input → Single inspect window | No inspection | test/data/vision/inspection_job_test.dart | searches beyond the center band | green |
| screenshot-scan-input → Single inspect window | Insufficient evidence | test/application/scan_input_test.dart | preserves job refusals and worker failures | green |
| screenshot-scan-input → Single inspect window | Same evidence on different paths | test/application/scan_input_test.dart | only screenshot matching recovers supported titles | green |
| screenshot-scan-input → Independent offline comparison | Correct gains mask a regression | test/qualification/inspection_corpus_support_test.dart | gains cannot offset new errors | green |
| screenshot-scan-input → Independent offline comparison | Missing evidence | test/qualification/inspection_corpus_support_test.dart | gains cannot offset new errors | green |
| screenshot-scan-input → Independent offline comparison | Provisional identity check | test/qualification/inspection_corpus_support_test.dart | provisional IDs cannot trade places | green |
| screenshot-scan-input → Independent offline comparison | Provisional identity check | test/qualification/inspection_corpus_support_test.dart | matcher failure is not a negative | green |

Use `test-map.md` for inputs, initial failures, guard cases and Q1/Q2. Red means a new test is owed. Show the positive failures before implementation. Do not force a guard that already passes to fail. Rerun carried tests. Mark new rows green only after the test passes. Follow AGENTS.md and the Dart skills, inline without subagents. Do not start the app or the game.

## 1. Recover supported screenshot titles without new wrong IDs

- [x] 1.1 Verify A1 and A2 before editing. Follow Q1 and Q2 on the unchanged recognition code. Reproduce the four refusals, both resolutions, controls and October cases. Compare the stages and counterfactuals in the design. Freeze the two sets of per-case results and the full-frame baseline privately. Check all 50 confirmed labels and 34 provisional cases. Stop on contradictory evidence. Report unavailable inputs as unverified, never as passed.
- [x] 1.2 Write T1 through T3 and the V1 half of T6 first. Implement D1 and D2 in `lib/domain/title_matching.dart`, `lib/application/recognition_matcher.dart` and `lib/application/scan_input.dart`. Carry C1 into Single inspect window and C2 into Corroborated model digit. Verify both printed codes, shared-name refusals, original gates, mode and live isolation. Rerun the worker and application guards in the map.
- [x] 1.3 Write T4, T5 and the V2 half of T6 first. Implement D3 in the same pure matcher. Carry C3 into Added name after a repeated model. Verify the base ID and its scores in both ID orders, full original evidence, preserved variants, unsupported suffixes and all T1 through T6 cases.
- [x] 1.4 Write T7 and T8 first. Implement D4 in `test/qualification/support/inspection_corpus.dart` and `test/qualification/inspection_corpus_test.dart`. Verify the support tests, repeat Q1 and Q2 per A1 and A2 against the frozen files and check every outcome. Carry C4 into Independent offline comparison. Do not clear the change 5 gate on skips. Remove scratch copies and collectors. Run `mise run analyze`, `mise run test`, proposal release-note validation and strict change validation when permitted. Report results separately from owner-only play checks.
