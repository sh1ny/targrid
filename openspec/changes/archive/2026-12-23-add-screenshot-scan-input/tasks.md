# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| screenshot-scan-input → Ordered held input | Equal saves and late completion | test/application/scan_input_test.dart | keeps equal bytes and late arrivals distinct | green |
| screenshot-scan-input → Ordered held input | Failure and rebind | test/application/scan_input_test.dart | drains active and abandons queued on rebind | green |
| screenshot-scan-input → Shared owned image path | Matching sources | test/application/scan_input_test.dart | folder and intake produce the same request | green |
| screenshot-scan-input → Shared owned image path | Matching sources | test/application/scan_coordinator_hotkey_test.dart | hotkey survives image submission | green |
| screenshot-scan-input → Shared owned image path | Invalid image | test/data/vision/scan_image_test.dart | preserves corners and refuses bad frames | green |
| screenshot-scan-input → Single inspect window | Intact header away from center | test/data/vision/inspection_job_test.dart | searches beyond the center band | green |
| screenshot-scan-input → Single inspect window | Inspection among containers | test/data/vision/inspection_job_test.dart | searches beyond the center band | green |
| screenshot-scan-input → Single inspect window | Competing headers | test/data/vision/inspection_job_test.dart | refuses competing or incomplete headers | green |
| screenshot-scan-input → Single inspect window | Incomplete title or match tie | test/data/vision/inspection_job_test.dart | refuses competing or incomplete headers | green |
| screenshot-scan-input → Single inspect window | Incomplete title or match tie | test/application/recognition_matcher_test.dart | intact ties remain ambiguous | green |
| screenshot-scan-input → Single inspect window | No inspection | test/data/vision/inspection_job_test.dart | searches beyond the center band | green |
| screenshot-scan-input → Single inspect window | Insufficient evidence | test/application/scan_input_test.dart | preserves job refusals and worker failures | green |
| screenshot-scan-input → Independent offline comparison | Correct gains mask a regression | test/qualification/inspection_corpus_support_test.dart | gains cannot offset new errors | green |
| screenshot-scan-input → Independent offline comparison | Missing evidence | test/qualification/inspection_corpus_test.dart | full screenshots preserve labeled outcomes | unverified |
| inspection-recognition → Full-client recognition finds every inspection | Two inspection windows | test/data/vision/inspection_job_test.dart | two separated peaks give two evidence entries in score order | green |
| inspection-recognition → Full-client recognition finds every inspection | Overlapping peaks | test/data/vision/inspection_job_test.dart | overlapping peaks are suppressed and at most 8 inspections are read | green |
| inspection-recognition → Full-client recognition finds every inspection | No inspection on screen | test/data/vision/inspection_job_test.dart | no peak at .82 gives empty evidence with best score | green |

Use `test-map.md` for the layer, inputs, extra cases and expected initial failure. Its A numbers identify test batches, not design assumptions. For each batch write the new tests first, verify the expected failure, implement and rerun. Mark only demonstrated passing rows green. Never count skipped local checks as passes. Use the Dart skills in AGENTS.md. No live verification.

## 1. Deliver owned full frames without switching inputs

- [x] 1.1 Verify A1: wait for `refactor-screenshot-intake` to merge. Read its implementation and tests for the synchronous retain window, arrival order, scan end, no replay and rebind behavior against D1. Stop on drift.
- [x] 1.2 Cover batches A1 and A2. Implement `ScanInput`, `ScanFrame`, the intake adapter and scoped release in `lib/application/scan_input.dart`. Check early cleanup, independent readers and abandoned work. Carry C1 into Ordered held input and C5 into the M15 change 5 roadmap entry. Do not bind a live Scanner.
- [x] 1.3 Cover A3 and the fixture part of A4. Implement one off-isolate decoder and `FixtureScanInput` with the same delivery contract. Write C4 on the fixture adapter. Use generated PNG and JPEG pictures only in the repository.
- [x] 1.4 Cover A5. Add owned submission to `ScanVisionPort`, its service implementation and fake ports. Preserve the native path. Test fake hotkey fallback and recording and verify live requests never set screenshot policy. Carry C2 into Shared owned image path.

## 2. Distinguish inspect headers before matching

- [x] 2.1 Verify A2: inspect the local copies at both resolutions, check the shape counts and distinguish an inspect strip from a container grid, including a partially hidden pair. Prepare D4's private shape manifest without using provisional names as labels. Stop on contradictory evidence.
- [x] 2.2 Cover A4 and A6. Submit one full-frame screenshot request per decoded delivery. Compare both adapters with the same generated input. Document C6 on `InspectionRequest` and keep live requests on the existing policy.
- [x] 2.3 Cover A7. Implement D3's scaled structural checks and typed job refusals before OCR selection. Carry C3 into Single inspect window. Rerun the three unchanged full-client scenarios and the hotkey isolation test with screenshot policy implemented.
- [x] 2.4 Cover A8. Forward job refusals and typed failures before matching. Verify failure drain, invalid scale, overflow, blurred titles, intact ties and independent FIR evidence. No live enum, label, matcher threshold or OCR changes.

## 3. Compare local outcomes independently

- [x] 3.1 Cover A9 in `test/qualification/support/inspection_corpus.dart`. Compare per case against independent labels and a frozen baseline. Refuse missing evidence, dimension mismatch and unsafe output paths. Preserve existing replay.
- [x] 3.2 Cover A10 with generated cases first, then run both tagged checks from `test/qualification/inspection_corpus_test.dart` on isolated local inputs per D4. Verify all shape classes and compare confirmed cases separately. Report missing prerequisites, failures and ties without private data. Do not commit any private artifact.
- [x] 3.3 Complete A11. Run `mise run analyze`, `mise run test` and the scoped offline qualification checks with the pinned tools. Check release notes and strict change validation. Confirm no live source was enabled and clean up private temporary copies. Leave missed-item fixes for change 4.
