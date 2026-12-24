# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | Held input → recognition → report → latency reader. `lib/application/scan_input.dart:239-279,425-463` |
| T2 State | Yes | Waiting, decoding, consuming and invalidated entries. `lib/application/scan_input.dart:228-261` |
| T3 Concurrency | Yes | The reader awaits a worker and a matcher while the folder can change. `lib/application/scan_input.dart:169-187,448-483` |
| T4 Boundaries | Yes | Timing JSONL. `tool/qualification/scan_latency_report.dart:135-171` |
| T5 Volume | Yes | Encoded queue and percentile samples. `lib/application/scan_input.dart:132-155`, `tool/qualification/scan_latency_report.dart:183-205` |
| T6 Risk | Yes | Releasing a hold early exposes an active read to cleanup. `lib/application/screenshot_intake.dart:203-237` |

TIER: FULL

## Context

### Requirements first

Read `proposal.md` for the rollout. This part must retain receipt identity and timing across a wait, report one image with its actual evidence or refusal, prepare the approved messages and measure file save to answer. Prove it with made-up inputs. Keep mouse and scan key as the only live Scanner path. No new live listener, UI, preference, file writer or app startup. No player decision from an offline result.

**Who we defend against:** nobody hostile. Cover bursts, incomplete writes or missing files, rebinding during a read, unavailable readers, map and trader pictures with no item and Targrid's own cleanup. Work starts at an admitted arrival. A file the watcher never supplies is not a decode failure.

**Not building:** the switch or its ADR, an app subscription, admission limits, input removal, new recognition, matching or partially covered title rules, recording cleanup, settings migration, trader standing, workspace redesign, first run, better exit-list reading, native removal, packaging or replay changes. No private comparison or in-play test here. The owner checks scans in play in part 2 and judges that exit criterion at M15 close. Nothing in this plan permits an agent to start, drive or inspect a game or run the app alongside it.

**Review scope:** block only a concrete breach of the brief or specs, harm from the cases above in the shipped installation, or a regression on main. Name which and give steps. List other notes once, do not fix or repeat them. Ask first what an experienced operator would use and what we can delete. A simpler standard solution meeting every requirement wins. Stop for the owner if a fix requires a new table, job, lock, retry scheme, process, cache or flag. Offer cutting the cause or accepting the risk. Independent model family, two design rounds and at most three code rounds. From round two check only fixes and their effects. Return remaining blockers together to the owner at the cap.

### Existing boundaries

- Intake emits the ordered event after the raw listeners and binding check (`lib/application/screenshot_intake.dart:271-283`). The adapter retains before queueing, invalidates on rebind and checks again after awaits (`lib/application/scan_input.dart:174-222,228-260,273-301`). Today's frame has an ID and saved time, not the admission epoch (`lib/application/scan_input.dart:29-42`). The scan epoch has two counters (`lib/application/scan_epoch.dart:6-24`), distinct from the adapter's folder generation.
- `processScreenshotFrame` already requests one full image and distinguishes job, match, decode and worker results (`lib/application/scan_input.dart:420-505`). The returned match carries index provenance (`lib/domain/title_matching.dart:154-158`). A correction needs an eligible reason, evidence and a match (`lib/application/scan_correction.dart:98-131`). The decision feed checks epoch, mode and item, then calls `markDecided` synchronously (`lib/application/scan_decision_feed.dart:66-132`).
- Capture imports and concrete vision service references have one allowed app file (`test/data/capture/capture_source_audit_test.dart:103-117`, `test/data/vision/vision_worker_audit_test.dart:6-28`). Do not expand either allowance. Today's vision port takes both frame tickets and owned images (`lib/application/scan_coordinator.dart:1124-1158`). The adapter translates start errors and forwards submissions (`lib/application/scan_coordinator.dart:1301-1324`).
- The latency reader accepts integer 2 and 3, then requires a trigger (`tool/qualification/scan_latency_report.dart:133-159`). The accumulator splits proxies and recording-off measurements (`tool/qualification/scan_latency_report.dart:227-259`). Reuse its window, statistics and output paths.

## Decisions

### D1: Capture receipt in the ordered callback

- **Choice:** Stamp the held arrival once before enqueue. Keep the two epoch concepts separate. Use the same receipt on both frame variants and at fixture admission.
- **Rejected:** Reading the clock or epoch in the consumer assigns queue time to folder delay and can move old work into a new session.
- **Reversal cost:** Low, in memory only.
- **Important:** yes, binds part 2's decision fence and measurement origin.
- **Chosen by:** user, approved part 1.

Use a small immutable `ScanReceipt` in `scan_input.dart`: arrival ID, `modifiedAtUtc`, `receivedAtUtc`, monotonic elapsed microseconds and `ScanEpoch`. Move the duplicated frame identity into it. Update direct frame constructions and both input adapters. Use injected reads of UTC, elapsed microseconds and epoch, with a single running `Stopwatch` for all elapsed reads of one run, not a stopwatch per stage. Pass the same clock to admission, processing and completion. A test fixture supplies explicit readings, including zero; part 2 supplies the app epoch. Do not retain an index per queued file. Read one mode and index pair at processing time, record the actual provenance and always retain the original epoch for the feed.

Keep `_QueuedArrival`'s binding generation, shared bytes and hold. Put the receipt there, not in a side map. No side effects in `consume` other than the read. Return a report value, publish only in the adapter's current `onResult`; stale `onError` is suppressed too. A consumer exception goes through the existing error callback and finally release. Do not write a line in a worker callback. The fixture driver in `test/qualification/support/scan_input.dart:62-111` stamps before reading its entry, preserves explicit save time and honours close. Part 2 reuses these fixtures for its private comparisons.

### D2: Separate image reading and result values from native activation

- **Choice:** Share just the image-facing contract and result values. Leave concrete services, capture types, activation, pass timelines, log v3 and live `ScanReport` in the old coordinator.
- **Rejected:** Faking a trigger and fallback pass for screenshots would keep the old coordinator reachable after the switch. A second recognition implementation could disagree with qualification.
- **Reversal cost:** Low, internal Dart imports and tests.
- **Important:** yes, the owner chose the shared boundary to let part 2 disconnect the coordinator.
- **Chosen by:** user.

No existing setting or library can supply Targrid's epoch, inspection reasons, decision callback or JSON format. Reuse Dart records for related values, the existing matcher, one reader and the CLI. No new package, event stream, coordinator or worker. Keep the changes below small:

1. Move `ScanEnd`, reasons, failure values, `ScanWorkerState` and the service-free vision answer conversion to `lib/application/scan_result.dart` (from `lib/application/scan_coordinator.dart:204-318`, `lib/application/scan_coordinator.dart:346-398`, `lib/application/scan_coordinator.dart:647-768` and `lib/application/scan_coordinator.dart:1082-1105`). Keep failure mapping that needs concrete service types in the coordinator. Extract `ScanImageReader` in the result library, limited to `submitImage`, `state` and `unavailableReason`. The existing `ScanVisionPort` implements it and keeps lifecycle and `submitFrame`. Move imports at every use, no proxy exports. The new library can use evidence, image and job values, never a service, job factory, coordinator or capture import. Part 2's reader and feed consume these types; part 3 trims legacy-only reasons and fields. Leave the v3 pass data and supersession logic alone.
2. In `scan_input.dart` keep `processScreenshotFrame` as the sole recognition function and narrow its vision parameter. Reuse `scanFailureFromInspectionTemplates`, the port start result and `scanFailureFromVision` (`lib/application/scan_coordinator.dart:343-418,1306-1310`). The caller owns opening and closing. The headless driver supplies either the ready image reader or a typed startup failure to the report conversion. Use `ScreenshotScanWorkerFailed` for the latter, not fake empty recognition. Decode failure takes precedence for corrupt bytes. Do not attempt startup per file. A lost reader or a returned failure is not a negative; preserve specific codes and continue admitting later frames. Test template, start and worker failures with the existing fakes and typed results. Part 2 owns actual app startup and shutdown.
3. Accept a missing index in the screenshot processing path. Keep decode and job failures ahead of matching. On recognised empty evidence with no index return `noMarker`; with evidence but no index return `catalogUnavailable` without a match. Represent the latter by a `ScreenshotScanCatalogUnavailable` raw result if needed to keep the exhaustive conversion honest. Part 2 needs that refusal before data is ready. Both qualification switches (`test/qualification/support/inspection_corpus.dart:786-840,976-994`) must count missing data and matcher errors as failed reads, never correct negatives. Do not change the ranking function. `TitleMatchIndex` exposes mode and revision (`lib/domain/title_matching.dart:582-586`); snapshot those from the index used, not a later refresh. Keep wrong-mode rejection intact.
4. Add `ScreenshotReport` and a single conversion in `lib/application/screenshot_report.dart` for part 2's feed, evidence panel and diagnostics. Take receipt and stage stamps with the outcome. Keep `ScanEnd`, job refusal and best score if present, provenance when used and the ranked outcome with its original winning evidence. Retain neither the frame nor the raw worker answer. Use `ScanAccepted` for an ID, `ScanRejected` with `fromOutcome` for ranked refusals and `ScanFailed` for reader failures. Keep `matcherFailed` a distinct failed-read reason for qualification. For scale or peak overflow keep the precise `InspectionRejection` alongside a candidate-free rejection (the existing no-marker family, no invented text). Do not collapse `multipleWindows` or `incompleteName` into that family. Add their own `ScanRejectReason` values and add `ScanFailureCode.imageDecodeFailed`. Replace the duplicate input-only decode enum and update `test/data/vision/scan_image_test.dart:222-224` and qualification callers. Never surface decoder detail as label text.
5. In `lib/ui/labels.dart` add exhaustive labels for the three new codes and a pure `screenshotExplanation` returning the section 6 triple for the four specified non-item cases. Use the exact strings in the delta. Preserve the active path's `noMarker` wording (`lib/ui/labels.dart:80-91`). No widget calls the helper yet. No candidate payload, offer, Map prompt or offer-clearing action for these four. Part 2 uses this helper in Scan evidence and changes the active wording then. Keep true ties eligible, not automatically selected. No candidate guessing from a previous report.

### D3: One timer and a separate v4 population

- **Choice:** Use the approved file-write origin, stages and 300 ms p95. Extend the latency reader with v4, separate from historical data. Keep v4 emission in memory for now.
- **Rejected:** Reusing v3 fallback timestamps would report trigger latency and mix unrelated measurements. A second command would duplicate the statistics and window handling.
- **Reversal cost:** Low before part 2 writes live lines.
- **Important:** yes, binds the switch's timing contract.
- **Chosen by:** user. Field spelling and implementation follow the delegated routine choices within that contract.

Use `ScreenshotTiming` in `screenshot_report.dart` for part 2's four diagnostic rows and timing line. Compute the receipt delay in microseconds once from UTC receipt minus file modification. For each later reached stage add elapsed microseconds since receipt, then divide by 1000 without rounding for the report. Never subtract wall clocks again. A future save suppresses every value. On a delivered vision reply stamp before inspecting or matching it. On a submitted job that returns a failure stamp the response too. No Vision for a skipped call. Stamp Matching on completion of a matcher attempt, including a returned matcher error. Mark absent stages by omission. Keep typed reader failures separate from a thrown programming error.

The caller finalises once inside the current-result callback. Pass in the publication tick and, only for an applied acceptance, the actual decision tick. A fixture supplies those ticks, simulating `markDecided`, not a real decision. For an unapplied acceptance omit Total, never substitute publication. Use completion UTC for the log window only. Encode a new allowlisted map from the four numeric values, end, future flag, UTC and version. Do not serialise the report itself. No live v4 append in this part.

In `tool/qualification/scan_latency_report.dart` branch on v4 after the common version and UTC checks, before requiring a trigger. Use one screenshot parsed-line value for this tool only, retaining the validated end, UTC, future flag and optional Total. Require the exact v4 fields and stage combinations in the delta, no additional stage names, no coercion of strings or version doubles. Validate the order of present stages, including zero. Preserve existing malformed, unsupported and UTC counters. Apply the same window and count included v4 rows separately. Add a `screenshots` section to both outputs with end counts, future saves, timed acceptances missing decisions, and the total figure. Count a future acceptance only as future, not also missing a decision. Reuse the reader's `_stats` and minimum sample rule, not its v3 presence check (`tool/qualification/scan_latency_report.dart:459-503`). Only add the section for inputs containing v4 in the window; keep all-legacy output intact. Report N zero and indeterminate if v4 exists but none is timed. Reuse CLI arguments and output protection. Part 2 feeds this reader with real v4 lines. No benchmark or elapsed-time assertion in CI.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Rollout | Offline first | Combined switch or two inputs | Low | Yes | User |
| S2 | Scope | Approved outcomes and timing | New recognition or trigger timing | Low | Yes | User |
| D1 | Receipt | Stamp on admission | Stamp at dequeue | Low | Yes | User |
| D2 | Boundary | Share image and result values | Fake passes or second recogniser | Low | Yes | User |
| D3 | Timing | Save origin, isolated v4 | Mix into v3 or add a CLI | Low | Yes | User |

## Assumptions

- **A1:** The private sample sizes below illustrate possible bursts, not a distribution of player behaviour. No play session was observed. Depends on it: none. Part 2 must revisit live memory use before wiring.

## Carried constraints

- **C1:** Receipt precedes queueing and must survive a change of scan epoch. Kind: invariant. Destination: spec: specs/screenshot-scan-input/spec.md → Requirement: Receipt precedes queueing
- **C2:** No live screenshot subscription in this preparation. Kind: deliberate gap. Destination: spec: specs/screenshot-scan-input/spec.md → Requirement: One offline report per current screenshot
- **C3:** Do not use a catalog tie for multiple windows or an incomplete name. Kind: rejected alternative. Destination: spec: specs/screenshot-scan-input/spec.md → Requirement: Distinct screenshot explanations
- **C4:** Never mix a trigger or publication proxy into screenshot decisions. Kind: invariant. Destination: spec: specs/screenshot-scan-input/spec.md → Requirement: Save-to-answer timing
- **C5:** Keep screenshot verdicts independent. Kind: invariant. Destination: spec: specs/scan-latency-report/spec.md → Requirement: Separate screenshot latency figure

## Diagrams (FULL)

T1. Only the offline caller connects the new path.

```mermaid
flowchart LR
  Fixture --> Reader
  HeldInput --> Reader
  Reader --> Recognition --> Report
  Report --> Explanation
  Report --> Timing --> CLI
  MouseOrKey --> LiveCoordinator --> LiveFeed
```

T2. One held arrival.

```mermaid
stateDiagram-v2
  [*] --> Queued
  Queued --> Released: stale
  Queued --> Decoding: head
  Decoding --> Reading: current
  Decoding --> Released: stale
  Reading --> Published: current result
  Reading --> Released: stale or thrown error
  Published --> Released
  Released --> [*]
```

T3. Rebind during a read.

```mermaid
sequenceDiagram
  Intake->>Adapter: A, retain and stamp
  Adapter->>Reader: await A
  Intake->>Adapter: B, retain and stamp
  Intake->>Adapter: replace binding
  Adapter->>Intake: release B
  Reader-->>Adapter: A completes
  Adapter->>Intake: suppress result, release A
```

T4. Timing boundary.

```mermaid
flowchart LR
  SaveUTC --> Delay
  ReceiptUTC --> Delay
  Delay --> StageValues
  ElapsedSinceReceipt --> StageValues
  StageValues --> V4 --> Screenshots
  V3 --> Triggers
  V2 --> Proxies
```

## State & Ownership (FULL)

| State | Owner (sole writer) | Lifetime | Invalidation / rebuild | Authoritative copy |
|---|---|---|---|---|
| Receipt, FIFO and folder generation | Input adapter | Subscription | Rebind abandons waiting, close drains active | Held entry, then immutable receipt |
| Reader and index | Offline caller | Fixture run or current read | Start once, close in finally, sample index per read | Supplied reader and index |
| Recognition and stamps | Single processing call | One frame | No reuse across deliveries | Returned result and timing values |
| Answer tick and v4 value | Current callback | One completion | No callback on stale work | Finalised timing |
| Totals and counts | Latency accumulator | One invocation | New run starts empty | Per-window sample list and counters |

## Failure & Visibility (FULL)

| Component | Fails / dies mid-operation → | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| Intake | No arrival for missing file, or rebind | Existing watcher owns subsequent events | No new reread | Existing folder status or test observer |
| Decode | Bad bytes | One typed failure, continue | No | Offline caller |
| Vision | Failed start, loss or deadline | Keep reason, close owned resource, no auto-respawn | No | Offline caller and qualification |
| Matcher | Missing index or failed match | Distinguish from a negative, next read independent | No | Offline caller and qualification |
| Consumer | Throws | Current error callback, release in finally | No replay | Caller unless binding was replaced |
| Timing | Future save or no decision | Count without a sample | No | Report reader |
| CLI | Bad line or unreadable file | Count bad line, stop on file error | Rerun with valid inputs | Operator |

## Resource Bounds (FULL)

| Queue / buffer / cache / transfer | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Offline waiting payload | Finite fixture run, no adapter cap | Retain once per admitted file, no extra copy or silent drop | None | 9 / 99 waiting estimates below |
| Decode and vision | One head, 8192 per side and 24 Mi pixels (`lib/data/vision/vision_image.dart:8-11`) | Reject oversized image, no decoded backlog | Existing vision deadline 1500 ms and close drain 2 s (`lib/data/vision/vision_service.dart:166-167`), no new timer | Still one head, up to 96 MiB packed BGRX plus transient copies |
| Evidence and index | One current index reference, one report per callback, crop limit 256 KiB per entry (`lib/data/vision/inspection_evidence.dart:14-16`) | No screenshot history here | None | Stream reports through driver, no retained frame list |
| JSONL and percentiles | Existing line limit (`tool/qualification/scan_latency_report.dart:21-24,131-136`), finite operator input | Skip oversized lines, retain one number per timed answer for exact nearest rank | None | 10 / 100 samples for 10 / 100 timed lines, no retained input text |

**Waiting bytes for part 2.** Metadata only, 118 private PNG/JPEG files, 465,968,018 bytes total, nearest-rank median 4,238,534, p95 6,950,944, max 8,161,033. Nine and 99 copies of the observed maximum waiting behind one active head imply 70.05 and 770.51 MiB. Not RSS or a measured burst. At the file limit the corresponding projections are 576 and 6,336 MiB (`openspec/changes/archive/2026-12-23-prepare-screenshot-scan-switch/evidence/pending-bytes.md:14-24`). Keep offline admission lossless. Do not treat this as approval for unbounded live memory. Part 2 should first look for backpressure before admission that preserves every arrival and other readers. Stop for the owner before dropping, skipping or coalescing any.

## Flow & State Gaps (FULL)

Keep equal timestamps and equal bytes distinct. Process in admission order, not file time. Part 2 orders displayed recency by saved time, breaking equal times by arrival ID. A late older file still gets read. Do not reuse the feed's arrival high-water mark to rank file dates. Rebind and close suppress both late errors and successes. A mode or session change preserves the original stamp, not the right to select. An interrupted offline run has no persistence or restart replay. Synthetic runs do not establish the real p95.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why | Evidence that would change the call |
|---|---|---|---|
| Existing retain, FIFO and stale checks | Reuse | Cleanup or rebind during a read | Intake contract changes |
| Immutable receipt and one monotonic origin | Yes | Delayed work otherwise acquires a new age or epoch | Intake starts supplying both |
| Narrow image port, report and pure explanation | Yes | The trigger graph must be removable without copying recognition | Shared values no longer depend on activation |
| Allowlisted timing line and v4 reader branch | Yes | Trigger-only parser rejects screenshot data | Existing schema gains a file origin |
| Queue cap, retry, cache, persistent history, new worker | No | No new live backlog, no approved loss or replay | Part 2's measured live needs and owner decision |
| New UI or switching flag | No | Would change a player's path prematurely | Part 2 replaces the whole path, never a flag |

## Risks / Trade-offs

- **Update and rollback.** No setting, recording or log migration. Existing Live scan and key still apply. Recording was removed in 3a, do not restart it or delete old files. Revert part 1 alone before part 2, otherwise unwind in reverse order. No irreversible write. Part 2 will ignore saved `liveScan` and `scanHotkey` and must explain that rolling back after a settings save may require reselecting them.
- **Size gate.** Against `9f527f0`, 9 tasks / 3 groups, 0 new / 2 changed capabilities. 89 KB hand-written including moved declarations and both sides of edits, 135 KB tests and fixtures, 0 generated, 137 KB plans, roadmap, review, archive and synced specs. 361 KB total, about 108k pre-ship tokens at 3.5 bytes/token plus 4.5k overhead. At +40% about 505 KB / 152k, at +65% about 596 KB / 179k. Anchors: 16.5 KB input, 50.5 KB input tests, 16.7 KB reader, 16.5 KB reader and CLI tests, about 69 KB of 3a non-delta planning. These are allowances, not targets. Reforecast after every group, counting deletions and archive once. **Stop before 541,500 bytes projected** (50% growth), or sooner at a projected 1 MB, 250k tokens, over 40 tasks, 8 groups or 3 new capabilities. Return the split to the owner. Never trim tests or split a review to fit.

### Removal and handoff, not work for this PR

The binding look and words are Mastermind `designs/targrid-m15-scan-ui/mockup.html` and `decisions.md`, sections 1–8 at `d6b168e830d8c8ff6e809bf0b642186f257d1c2f`. This part prepares only the section 6 values quoted in the spec. The later planner must carry the complete layout, states and text into the switch plan.

Part 1 removes only the duplicate decode code and moved declarations/imports. No dependency, native target, setting, test suite, spec or public instruction retires now. Recount each later part on merged main. Separate merge approvals and no release through part 4.

- **Part 2:** Start with the two per-case comparisons on unchanged main, repeat on the switch before merge. Follow `openspec/changes/archive/2026-12-23-fix-missed-screenshot-items/test-map.md` for private Q1 and Q2. Compare identities and exact refusals against frozen local data, not just 21/23 singles plus four pairs and seven negatives, or 32/35 labelled items plus 15 negatives. Block on a lost correct result, wrong ID, failed reader, missing evidence or unexplained refusal change. Never commit private inputs or output. Recheck 3a's cleanup, rebind, pending bytes and clock evidence.
- Switch `AppServices`, `ScanDecisionFeed`, correction and presentation together. Move the concrete image service binding out of the legacy coordinator at that point. Update the two existing source audits to prove no route from app entry points through imports, exports or factories to the legacy coordinator, hook or window capture. Retain a fake saved-on startup test with one screenshot, one decision and no native startup. Remove `startFromSettings`, legacy injections and defaults, persisted `liveScan` and `scanHotkey` handling, rebind and shortcut reservations, controls and obsolete startup and preference assertions. Hotkey and lifecycle tests account for about 60.5 KB. Apply the binding Mastermind decisions and mockup at the revision in the roadmap, sections 1–8, not standing. Verify planned versus built headlessly. No player-visible change or side-by-side is due in part 1.
- **Part 3:** Remove the disconnected remainder of `scan_coordinator.dart`, targeted waits and trigger-era fields, `lib/data/capture/input_trigger_source.dart`, residual key types and fakes. Measured candidates: 66.6 KB coordinator ranges, 99.8 KB of flow, wait, isolate and report tests, 18.8 KB of trigger source and tests. Preserve active equivalents and the historical CLI. No production code may depend on the dormant path even for a type.
- **Part 4:** About 278.8 KB of other capture and replay files before callers and plans. Remove `lib/data/capture/`, ticket and registry paths, `windows/capture/`, CMake targets and bundle entries, obsolete qualification and targeted replay. Audit sources and built bundle offline for hooks and capture. Keep owned-image vision and the independent clock.

## ADRs

- **In force, constraining this change:** ADR-0010 through 0014, 0016, 0017, 0019, 0020 and 0040 for capture isolation, recognition, worker, selection and live timing. ADR-0049 as amended by 0072 for cleanup. Keep the unreleased 3a departures for recording and clock only (`openspec/changes/archive/2026-12-23-prepare-screenshot-scan-switch/design.md:220-221`). No change to a shipped log writer.
- **To record during apply:** none. Part 2's single ADR replaces 0010, 0014, 0015, 0016 and 0019, amends 0012 and 0013 and reconciles 0011 and 0020 when v4 goes live. Part 4 removes the unused binaries, not the clock.
