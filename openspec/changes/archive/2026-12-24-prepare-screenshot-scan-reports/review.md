# Review

## Metadata

- **Round:** 1
- **Prior round:** none
- **Reviewer:** fresh-context Claude session, claude-opus-5-6. I can't confirm from here that a different model family wrote the plan, which the owner rule requires.
- **Reviewed:**
  - **Change artifacts:** `proposal.md`, `design.md`, both spec deltas, the supplied test matrix, `decisions.md` sections 1–8 as pasted, and `openspec/roadmap.md` (M15).
  - **Specs and ADRs:** the current `screenshot-scan-input` and `scan-latency-report` specs, ADR-0013 and ADR-0020. The other in-force ADRs were not opened. I relied on the design's summary of them.
  - **Application source:** `scan_input.dart`, `scan_coordinator.dart`, `screenshot_intake.dart`, `scan_correction.dart`, `scan_decision_feed.dart`, `scan_epoch.dart`, `labels.dart`, `inspection_evidence.dart`. Cited parts only of `title_matching.dart`, `vision_image.dart`, `vision_service.dart` and `vision_job.dart`.
  - **Tools and tests:** `scan_latency_report.dart`, `scan_input_test.dart`, both source audits, qualification `support/scan_input.dart`, and the cited part of `support/inspection_corpus.dart`.
  - **Archived 3a evidence:** `design.md` (from line 195) and `pending-bytes.md`.
  - **Not done:** nothing was run. I had no `git ls-files`, so I relied on the supplied tracked list.

**What would an experienced operator set up?** The same thing: one ordered queue, values stamped on admission, one monotonic clock, and a new version branch in the existing report tool. No setting or library supplies the epoch, the refusal meanings or the timing origin. I found no simpler standard solution that covers the requirements.

**What can we delete?**
- `ScreenshotScanWorkerFailed.answer` and the `recognition` fields on the raw outcomes. `ScreenshotReport` must not retain the raw answer, and I found no reads of these fields in the input and corpus tests I searched. Keep the job refusal's best score, which the spec needs.
- The part 3 and part 4 inventories under "Removal and handoff". They largely repeat the roadmap and will be recounted anyway.

**Scope not asked for:** none in the behaviour. The shared result library is preparation for part 2, but the owner chose that boundary. The part 3 and 4 inventories are planning text only.

## Findings

### Critical (blocking)

None.

### Moderate

None of these blocks. Each concerns the planning record or part 2. No part 1 requirement, protected case or behaviour on main breaks.

1. **The precision of the file's saved time is an unstated assumption.**
   - D3 measures from the file modification time against a 300 ms target. Neither a citation nor `## Assumptions` says how precise that time is on Windows.
   - My recollection, not checked here, is that Dart's Windows file times may be cut to whole seconds. If so, a file saved at 12:00:00.900 reads as 12:00:00.000, and all four stages gain 900 ms.
   - Fixtures with explicit times can't reveal this. Part 1 stays correct because it writes no live v4 lines.
   - Part 2 should check the precision before trusting a live p95.

2. **Two citations do not show their claims.** Both claims are true, so no decision changes.
   - "Calls `markDecided` synchronously" cites `lib/application/scan_decision_feed.dart:66-132`. The call is at line 140.
   - "Existing line limit" cites `tool/qualification/scan_latency_report.dart:21-24,131-136`. The limit is at lines 27-28 and is enforced at line 141.

3. **Two constraints for part 2 are missing from `## Carried constraints`.**
   - **Keep every arrival:** the offline queue is deliberately uncapped, and no arrival may be dropped, skipped or coalesced without the owner. The roadmap already says this, but the list has no entry pointing there.
   - **Order displayed recency by saved time, then arrival ID:** the design says not to reuse the feed's arrival high-water mark. The feed uses exactly that rule today (`lib/application/scan_decision_feed.dart:64,88`). If part 2 copies it, an older file that arrives late replaces the newest screenshot. The roadmap paragraph for part 2 does not state this rule directly.

### Suggestions

1. **State what `screenshotExplanation` returns for `scaleOutOfRange` and `markerPeaksOverflow`.** D2 step 4 puts both in the no-marker family. A helper keyed only on `ScanRejectReason` would show "No item in the latest screenshot", even with an item window open. The report keeps the exact reason, so the helper can return nothing for these two until wording is approved.
2. **Name the matcher failure in test R3 as a returned `matcherFailed` outcome.** The enum says the async adapter sets it (`lib/domain/title_matching.dart:1333-1335`). D3 sends thrown programming errors to `onError` instead, so a throwing fake would test the other path.
3. **Extend the template-mapping citation to line 421.** `scanFailureFromInspectionTemplates` ends there, not at 418.
4. **Confirm the `test/data/vision/scan_image_test.dart:222-224` citation.** The file is not on the supplied tracked list, so I did not open it. A search result did show the old decode enum at line 224.

**Checks that held:**
- **Ownership:** the receipt has one writer. It is stamped in the ordered callback after the raw-listener rebind check, and it stays separate from the folder generation.
- **Failure and ordering:** the existing generation checks suppress late results and errors. Holds release once in `finally`.
- **Bounds:** only one image is decoded at a time. The uncapped queue has no live producer in this part.
- **Timing rules:** the v4 stage rules accept each valid path, including a refusal with no Matching stage and an acceptance with no Total. They reject the malformed shapes listed in the spec.
- **Legacy figures:** v4 branches before the trigger check, so v2 and v3 populations stay separate.
- **Fidelity:** the four sets of explanation text match section 6. No visible change is due, so no side-by-side is needed.
- **Test map:** every delta scenario has an automated row. None is assigned to a user task.
- **Size:** the reported figures are under every plan limit.

## Verdict

VERDICT: APPROVE

## Required Changes

None. Carry the Moderate notes into `tasks.md` or the part 2 plan. Editing the reviewed proposal, specs or design would void this verdict.

CHANGES_APPLIED: n/a

## Rebuttals

None.