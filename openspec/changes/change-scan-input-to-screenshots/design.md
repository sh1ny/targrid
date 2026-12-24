# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | Intake, vision, selection and UI. See Context. |
| T2 State | Yes | Remove saved values; change latest-result and reader state. |
| T3 Concurrency | Yes | Folder replacement, cleanup, worker, disk and disposal. |
| T4 Boundaries | Yes | Preferences, owned pixels and timing JSONL. |
| T5 Volume | Yes | A burst has no count limit. |
| T6 Risk | Yes | Cleanup can move pictures. Avoid global input and disclosure of picture contents. |

TIER: FULL

## Context

See proposal.md and openspec/roadmap.md:51-69. Start at 9a576e75a24695d0f69b3029f8913a8bcb44d724 with 3a and part 1 merged. This plan changes no code.

### Requirements before solution

1. Turn each new, stable screenshot into one full-picture check under a read hold. Leave Map's raid-panel and explicit reads intact. Bound waiting image bytes without loss. Preserve exact outcomes in both private sets (test-map.md Q1/Q2).
2. Apply only the newest eligible answer, once, to ordinary selection, history, FIR and correction. Show what happened on failures. Use one save clock and one strict, private timing line per current completion.
3. Switch all app paths together, including startup with old settings. No mouse, key, capture or second input. Keep historical reads, recordings on disk and the unused DLL.
4. Match the approved screens and verify them headlessly. No release through part 4. In-play confirmation belongs to the owner.

**Who we defend against:** nobody hostile. Handle bursts, writing or vanished files, folder changes mid-scan, failed readers, map and trader pictures with no item and Targrid's own cleanup. No new filesystem trust or cross-process guarantee.

**Not building:** deletion of the disconnected coordinator, waits, triggers and remaining key types (part 3); native targets, DLL, packaging, ticket and targeted replay deletion or final bundle audit (part 4); trader standing or UI §§9–10, Scanner redesign, first run, better exit-list reading, half-covered titles with intact checked edges (known limit accepted by the owner), new recognition or matching rules, migration, recording cleanup, switches or a second reader.

**Review scope.** First ask “What would an experienced operator set up here?” and “What can we delete?” Name anything outside the brief. A simpler standard solution meeting every requirement blocks. Otherwise block only (a) a broken brief/spec requirement, (b) actual harm from the listed cases on today's install or (c) a regression from main. Name the category and concrete steps. List all else once as non-blocking, do not implement or raise it again. No new table, job, lock, retry scheme, process, cache or flag to settle a review finding. Stop and ask the owner, including cutting the cause or accepting the risk. Independent model family, at most two design and three code rounds; from round two inspect only fixes and their effects. Send unresolved blockers at the cap as one question, no extra round. Keep the size gate below. No owner approval by default.

### Evidence on main

- lib/data/screenshot_directory_watcher.dart:522-558 serializes scans. Lines 589-638 select files, enter the gate, read, deduplicate per path and emit synchronously before scan end. Lines 188-203 reset the tail on rebind. lib/application/screenshot_intake.dart:206-235 counts readers by name against the moving sentinel; lines 264-289 deliver raw then ordered events. lib/application/map_session_controller.dart:280-297 keeps one novel eligible candidate until scan end. No Map capture conversion is needed there.
- lib/application/scan_input.dart:187-204 supplies independent defaults including epoch zero. Lines 286-310 retain and stamp each delivery, lines 323-369 drain the queue, lines 584-591 accept a separate optional clock and a preselected index. Lines 627-636 request the whole image. lib/application/screenshot_report.dart:205-233 finalises immutable timing; lines 275-285 discard the readable entry on missing index. tool/qualification/scan_latency_report.dart:161-176 checks stage keys but not all outer keys. lib/data/scan_timing_log.dart:161-193 can add droppedLines.
- lib/main.dart:9-18 dispatches the UI or self-check. lib/application/app_services.dart:219-244 installs the old factories and feed; lines 407-420 activate after Map initialization; lines 538-560 await other close work before scanner disposal. lib/application/scan_coordinator.dart:1254-1276 defaults to real ports and lines 1916-1945 start the trigger and read the saved key. lib/data/vision/vision_service.dart:8-15,159-166 imports a native registry default via lib/data/capture/capture_service.dart:11-17 even though lib/data/vision/vision_worker.dart:209-216 only adopts a ticket when present.
- lib/application/scan_decision_feed.dart:63-108 has separate ID marks and clears an earlier offer before the acceptance fences. Lines 109-145 check mode, revision presence and item membership, then test synchronous application. lib/application/selection_controller.dart:209-255 projects before awaiting history. lib/application/scan_correction.dart:109-136 requires a matching rejection, text and candidates. lib/application/session_scan_state.dart:24-40 keeps an ID mark after clear.
- lib/domain/settings.dart:270-274,342-344,388-415 and lib/application/settings_controller.dart:241-275 persist or reserve the old key. lib/domain/map_shortcuts.dart:118-142 also checks it at load. lib/ui/scan_evidence_panel.dart:189-196 still teaches the key or switch. The recording change already landed (openspec/changes/archive/2026-12-23-prepare-screenshot-scan-switch/design.md:220-221); part 1 hands off activation and the remaining cuts in openspec/changes/archive/2026-12-24-prepare-screenshot-scan-reports/design.md:210-223.

### Standard options checked

Use the existing watcher, image decoder, verified worker, off-isolate title index, screenshot matcher, decision engine, hold counts, settings queue, theme and latency CLI. No external service, OCR replacement, new parser or scheduler. The missing pieces are where to await this particular reader, how to stamp its epoch, and when its existing report may change a selection. No directory-watch option knows any of those app facts.

- Use Dart SDK Futures, Stopwatch, DateTime, records, jsonDecode and typed callbacks as shipped with pinned Windows Flutter. The [pause contract](https://api.dart.dev/dart-async/StreamSubscription/pause.html) buffers broadcast events; asyncMap downstream cannot bound encoded bytes, and cancelling loses events. Await the existing consumer future upstream. These SDK facilities are maintained by Dart, bundled, BSD-licensed with notices, no new transitive dependencies. The observable precision risk was checked below. No change to SDK, notices or deployment.
- Checked the [pool](https://pub.dev/packages/pool) and [clock](https://pub.dev/packages/clock) APIs, package sources and pubspecs (pubspec.lock:36-43,140-147,522-529). Both are tools.dart.dev packages released 2026-08-28, pure Dart ^3.4.0, compatible with the pinned Windows SDK. Pub advisory endpoints returned no entries for either at planning. Both permit closed commercial use with licence and attribution obligations. No vendoring or licence change. Pool 1.5.3 (BSD-3-Clause, async and stack_trace) bounds concurrent work, not bytes already admitted; upstream it duplicates the one outstanding future and doesn't own binding cancellation ([open FIFO](https://github.com/dart-lang/tools/issues/2076), [cancellation](https://github.com/dart-lang/tools/issues/1559)). Clock 1.1.3 (Apache-2.0, no runtime dependencies) supplies testable wall time, not the app epoch or a single required shared origin ([mixed clocks](https://github.com/dart-lang/tools/issues/2975)). Use explicit injection rather than ambient overrides. The existing synthetic driver already controls all three readings (test/application/support/screenshot_report_driver.dart:86-108).
- Planning probe, not a timing benchmark: on this Windows worktree host, `mise exec -- dart` from Flutter 3.50.3 reported Dart 3.14.3 stable windows_x64. Set a temporary file twice with File.setLastModified, then File.stat().modified.toUtc(): 2026-12-01T10:15:30.123Z and .789Z both returned exactly as set, delta 0 µs each. This proves subsecond precision here, not on all volumes or a 300 ms result. Use injected stamps in tests; no speed assertion.

## Decisions

### D1: Wait at the producer

- **Choice:** Let the existing watch scan wait for the active Scanner drain before reading its next eligible candidate. Reserve eligible names in the current listing against cleanup. Leave files on disk.
- **Rejected:** An eager Queue holds every payload. A paused subscription moves that queue. A last-only slot, skip limit or cancellation loses arrivals. Spooling copies private data.
- **Reversal cost:** medium, confined to intake scheduling.
- **Important:** yes, affects burst delay. The owner requires every arrival; this is the implementation choice.
- **Chosen by:** agent

In the existing sorted listing, synchronously apply the current eligibility checks before the first read. Keep references to eligible entries and their original indices, not new byte arrays. Take the existing name read gate once per candidate, before any await. Never take a name already moving. Preserve dirty changes that arrive during waits for the next reconciliation: remove only the dirty indication consumed at reservation and restore it on failed read. Preserve newest-file status by original index. No new queue of scans. Wait only when there is a next read, not before emitting the previous arrival or scan end. Preserve the baseline, retry-on-next-observation, poll and explicit Read Latest semantics; the latter shares serialization but does not publish to Scanner.

Pass one capacity callback through ScreenshotIntake’s existing read-gate attachment. At application composition, before binding, attach the adapter’s current drain future getter. Offline direct deliveries remain usable for the existing queue tests. For every candidate, including the first after rebind, await a non-null drain and recheck generation/closed before stable read and after every await. Check the current drain again if it changed. The sync arrival handler retains the file and starts the drain before the next iteration. Use finally for each reservation and for the untouched suffix on exit; invalidate the unused suffix synchronously on bind/close so it cannot pile up behind one blocked reader. Remove a candidate from that suffix before starting its stable read. Keep that read's own reservation through completion and retained holds through consumer settlement, even after rebind. No double release or clearing other readers' counts. A skipped moving file remains subject to ordinary reconciliation. No guarantee for external deletion or overwrites between observations.

Only the application attaches pacing. One-way wait: the drain never awaits a watch scan, explicit read, Map, cleanup, history or log flush. A new binding baselines independently; only its first automatic payload waits for the old active consumer. Preserve the synchronous revision check between raw and ordered callbacks. The phase covers admitted queued/active work and the paced batch while candidates wait for the reader, without replay on status rebuild. Use adapter and watcher busy changes, not a second file subscription. Do not light the phase just because the folder was listed.

### D2: One run context and one saved-time order

- **Choice:** Require one context at intake construction: the app UTC reader, one running monotonic stopwatch reader and the existing epoch reader. Carry it on the application-side frame, stamp immutable receipt values during delivery, and use that frame’s context through answer publication. Compare the pair (modifiedAtUtc, arrivalId) once for every current report.
- **Rejected:** Separate optional callbacks silently mix origins. ID alone lets a late older file win. A separate watermark for acceptance lets a stale success overwrite a newer miss.
- **Reversal cost:** medium, affects shared tests and reporting.
- **Important:** yes, saves and outcomes define what players see and the benchmark.
- **Chosen by:** user

Remove the standalone elapsed argument of processScreenshotFrame and all production zero/fresh-clock defaults. Require the context for fixture frames too. Only send the existing owned image and request to vision, never the callbacks. Reuse the app clock for selection age, UTC completion and receipt; measure stages on return to the application, not by subtracting native QPC ticks. Preserve the independent worker clock. No wall-clock reads at dequeue. Use the existing save-delay formula and stage omission rules in screenshot-scan-input. A future save suppresses all values, not the answer. Preserve its actual timestamp for ordering too: an erroneous future file can hold the lead until a later save or restart.

Make ScanDecisionFeed consume a ScreenshotReport synchronously instead of listening to a coordinator. Compare against the newest published evidence, retained for the run across rebind and epoch changes; consume the new pair before any notification. No separate replay path. A late report goes only to diagnostics history and logging. On a winning acceptance clear an older offer even when fenced. Check the receipt epoch against the current mode-transition and session pair, actual matched mode, revision presence and current catalog membership. Do not reject solely because a refresh retained the item under a newer revision. Use selectScan with the original FIR; a matching synchronous selection.scan is the success signal. Retain the session advance/clear and return rules. For a winning miss only consider the existing eligible correction, with the same epoch and matched mode fences. Never infer a new offer from a generic failure. Preserve dismissal, edit, manual and history semantics. The feed returns whether a decision took effect; it does not wait for history. Keep IDs for identity, not saved-time comparisons.

At current-result delivery, run that synchronous step, stamp decision only on success and publication for each current outcome, finalise once, then publish the coherent state and append timing.toLogMap with completion UTC. Use that same timing in Diagnostics. No provisional or duplicate lines. Keep newest evidence and the last accepted evidence separately from the eligible session return target; fenced acceptance is evidence, not advice. Recent rows are completion summaries (ID, name/reason, end, optional Total), not retained reports. Never resurrect an old decision on refresh. In the latency reader reject v4 unless exactly the five declared fields are present as well as the existing type and stage checks. Don't put overflow metadata into v4; count drops in the writer, keep legacy handling for older lines.

### D3: Wire the existing reader once

- **Choice:** One app-scoped ScreenshotScanner owns the adapter, image service lifetime, index and evidence. AppServices creates it, passes the feed and log, and attaches before the first binding. Use the existing worker on demand and existing matching gates.
- **Rejected:** Converting the trigger coordinator in place keeps a route to capture. Eager startup loads vision even for an empty folder. A second worker duplicates native state.
- **Reversal cost:** medium. No new storage or service protocol.
- **Important:** yes, binds parts 3 and 4 to the owned-image path.
- **Chosen by:** agent

Build it offline first. Use a single application file lib/application/screenshot_scanner.dart for this lifetime and the concrete owned-image port. Extract the loader, template/start failure conversions and image part of the service adapter from lib/application/scan_coordinator.dart:236-259,890-895,966-1021. Reuse rather than duplicate: the isolated path may depend on the image path, never the reverse. Keep ticket submission on the old side. No package or second service. Move the registry factory typedef beside FrameRegistry in lib/data/capture/capture_frame.dart, not the native default. Remove the vision service's import of capture_service.dart and its native default. Allow an absent registry factory for owned images only; ticket users inject it explicitly. In submitFrame reject a missing factory as invalid input before transfer and release an unreleased caller frame exactly once (existing released-frame check: lib/data/vision/vision_service.dart:278-286). Narrow the nullable factory only on proven ticket paths, including worker adoption and caller-side release. Preserve the existing ticket tests and ownership until part 4. In group 2 the still-live old factory must inject the existing real registry explicitly; group 3 deletes that factory. This removes even the indirect activation edge, not just its call site.

On the first decoded image load verified templates off the UI isolate and start the existing typed service once. Keep the start result, including specific failures. Await start before submit; reuse the warm worker. Decode failure never starts it. Propagate runtime/template, worker loss, timeout, invalid input and job failures through existing typed results. Use the service's own unavailable state after exit; do not loop, respawn or turn failures into a negative. Close any acquired service even if startup loses a race. Check closed after template load and startup, before submission and before publication. A close during startup must initiate service close where available, not wait on a start that needs closure to settle. Let an in-flight reply settle or be closed by the existing worker contract; don't wait for the watch tail inside the consumer. Use the existing current-binding delivery check (lib/application/scan_input.dart:250-270,329-361). Discard late results and errors silently. Turn unexpected current decode, start and match failures into their existing typed failures at those boundaries, never catch publication errors as a second result.

Replace the preselected index and mode arguments with a required resolver of the current pair at matching entry, after the vision answer. Fixture callers return fixed pairs. Reuse the one-snapshot build future pattern in lib/application/scan_coordinator.dart:2402-2423. Capture snapshot and mode together before awaiting the off-isolate build. Never relabel a match if a new snapshot replaces that entry. Record the actual used index's mode and revision. Keep job refusal and empty evidence distinct from a missing index. For a single readable entry with no index keep its bounded evidence through conversion and finalisation for Diagnostics, not an accepted ID or fabricated candidate. No index is needed to name a specific job refusal. Do not change the matcher, title or FIR rules.

AppServices installs the feed, context, adapter and watcher pacing together, before mapSession.initialize, once even on repeated initialize. The constructor can attach synchronous subscriptions; no scan before the first watched arrival. At dispose mark closed, detach the feed and stop admission synchronously before the first await. Invalidate unread reservations and settle the adapter and service, then drain the log, Map and intake before closing dependencies. Preserve independent finally cleanup. UI listens to screenshot state and intake status, never starts a reader. No navigation or Settings rebuild renews the subscription.

### D4: One visible cutover

- **Choice:** Remove activation, preference handling and controls together. Follow the binding design in the deltas. Keep recording files intact.
- **Rejected:** A hidden switch still controls the player’s input. A second status action duplicates Screenshots. A preferences migration cannot restore key ownership safely.
- **Reversal cost:** high, lost preferences cannot be reconstructed after a write.
- **Important:** yes, changes the upgrade and all scan surfaces.
- **Chosen by:** user

The binding reference for changed regions is Mastermind `designs/targrid-m15-scan-ui/mockup.html` and `decisions.md` §§1–8 at `d6b168e830d8c8ff6e809bf0b642186f257d1c2f`. Use existing theme roles in both rooms. The earlier change numbers in that file are not roadmap numbers. Apply §§1–8 only. Use the exact state tables in scanner-evidence and workspace-shell, together with the other UI deltas. Prefer jobRejection to its generic wrapper. Keep the explicit multipleWindows, incompleteName and imageDecodeFailed types. No new notice or candidate for those, noMarker, scaleOutOfRange or markerPeaksOverflow. Keep the old offer on a newer non-offer, without calling it the last scan. Use the usual 13 px regular body for next steps and earlier-item line. In Diagnostics, keep raw codes, never print raw paths or decoder internals in the open view. Subscribe to log failure status only where shown.

Four adjudicated differences from the drawing; decisions.md governs changed regions. List them on the comparisons, not as silent drift:

1. Keep the 352 px dock above 1080; at or below 1080 keep the initially closed overlay up to 86% of the column, not the drawing’s 210 px dock at 560. Inspector placement is not redesigned.
2. Keep the history icon and existing empty help (`No items yet.` and `Pick or scan an item to add it here.`). Only the pinned note goes.
3. Keep actual Logs status words (including `Logs watching folder`), not the sample `Logs · read just now`. §4 does not change Logs.
4. Shorten indices [1,3,4] sequentially as needed, then only [0] becomes a dot. Spacer before 2. The sketch shows three abbreviations at once, not a new fit algorithm.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Input | Atomic screenshot cutover | Dual mode | high | yes | user |
| D1 | Burst | Wait before read | Buffer, spool or discard | medium | yes | agent |
| D2 | Authority | One context, saved time then ID | Separate clocks or arrival order | medium | yes | user |
| D3 | Lifetime | One lazy reader | Convert trigger coordinator or start eagerly | medium | yes | agent |
| D4 | Upgrade | Remove controls and ignore keys | Hidden opt-in or migration | high | yes | user |

## Assumptions

- **A1:** Both private corpora, labels, catalog revisions and verified Release vision payload are available to the builder. Not checked because no private data or builds belong in planning. Depends on it: 1.1 and 4.1. Verify before editing. Missing evidence blocks activation.

## Carried constraints

- **C1:** No app route into retired input, even during staged deletion. Kind: invariant. Destination: ADR 0073.
- **C2:** Do not buffer or replace waiting arrivals. Kind: rejected alternative. Destination: spec: specs/screenshot-intake/spec.md → Requirement: Wait before reading another picture
- **C3:** Saved-time order across every outcome, not report ID alone. Kind: invariant. Destination: spec: specs/scan-decisions/spec.md → Requirement: Newest saved screenshot controls publication
- **C4:** Receipt, matching and publication share a time origin; QPC stays private to native work. Kind: invariant. Destination: ADR 0073.
- **C5:** Keep historical latency generations separate, no additional v4 fields. Kind: invariant. Destination: spec: specs/scan-latency-report/spec.md → Requirement: Screenshot timing lines
- **C6:** Occlusion with intact header edges can still mislead the reader. Kind: deliberate gap. Destination: spec: specs/screenshot-scan-input/spec.md → Requirement: Single inspect window
- **C7:** No disk spool, recording, target retry or automatic worker replacement. Kind: rejected alternative. Destination: ADR 0073.
- **C8:** Capture artifacts stay unused until removal, not as a fallback. Kind: deliberate gap. Destination: ADR 0073.

## Diagrams (FULL)

T1. Application dependencies

```mermaid
flowchart LR
  Watcher --> Intake
  Intake --> Map
  Intake --> Scanner
  Scanner --> Vision
  Scanner --> Matcher
  Scanner --> Feed --> Selection
  Scanner --> Timing
  Scanner --> Evidence
```

T2. Reader lifetime

```mermaid
stateDiagram-v2
  [*] --> Cold
  Cold --> Cold: decode failed
  Cold --> Starting: first image
  Starting --> Ready: verified
  Starting --> Failed: unavailable
  Ready --> Ready: answer or deadline
  Ready --> Failed: worker lost
  Failed --> Failed: report failure
  Cold --> Closed: dispose
  Starting --> Closed: dispose
  Ready --> Closed: dispose
  Failed --> Closed: dispose
```

T3. The next payload waits, not the UI

```mermaid
sequenceDiagram
  participant W as Watcher
  participant S as Scanner
  participant C as Cleanup
  W->>W: Reserve eligible names A and B
  W->>S: Stable A, retain and stamp
  W->>W: Release watcher share of A
  C->>W: Try A and B
  W-->>C: Both held
  S->>S: Decode, read, match, apply if current
  S-->>W: Release A and finish drain
  W->>W: Check generation
  W->>S: Stable B if still current
  W->>W: Release B share and end batch for Map
```

T4. Data boundaries

```mermaid
flowchart LR
  File -->|stable encoded bytes| Decode
  Decode -->|owned pixels| Worker
  Worker -->|bounded evidence| Report
  Report -->|session only| Diagnostics
  Report -->|allowlisted timing| JSONL
  JSONL -->|separate generations| CLI
```

## State & Ownership (FULL)

| State | Owner (sole writer) | Lifetime | Invalidation / rebuild | Authoritative copy |
|---|---|---|---|---|
| Eligible suffix and generation | Watcher | One listing | Read, abandon, rebind, close | Existing sorted entries and reservation cursor |
| Read counts and move exclusion | Intake | Until each reader releases | Last release, not rebind | Existing basename map |
| ID, stamped frame, active drain | IntakeScanInput | Adapter run | Invalidate binding; release in finally | Receipt and generation |
| Templates, service, one index build | ScreenshotScanner | App | Close, or snapshot replacement for index | Service state and captured snapshot |
| Winner and recent summaries | ScreenshotScanner | Run | Newer pair, bounded completion list | Final reports; claim pair before feed callbacks |
| Decisions, offers and return target | SelectionController; feed alone advances SessionScanState | Selection/session | Existing manual, dismissal and epoch rules | Current selection and separate session record |
| Preferences | Settings writer | Profile | Normal edits | Committed JSON without old keys |
| Timing output and errors | ScanTimingLog | Run and two log files | Rotation, successful write, close | Local sink and status |

## Failure & Visibility (FULL)

| Component | Fails / dies mid-operation → | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| Folder/file | Missing, moving, not stable, oversized, gone | Existing watch/poll and file status, continue siblings | Next reconciliation, no phantom result | Screenshots and Game files for folder problems |
| Decoder | Unusable arrival | Failed report, no worker | New picture | Scan evidence |
| Templates or worker | Startup fails or worker exits | Preserve specific reason, subsequent usable pictures report unavailable until restart | No automatic restart | Evidence and Diagnostics |
| Job | Timeout or job failure | Keep service overrun contract; settle once, ignore late reply | Next arrival, never another pass | Evidence and Diagnostics |
| Catalog or matcher | Missing index or failed match | Retain evidence; distinguish unavailable, mismatch and matcher failure | Rebuild on snapshot change | Evidence, item data status |
| User changes context | Stale acceptance or correction | Retire authority, keep newest evidence, no replay | New picture | Existing earlier-mode/session notice |
| History | Write fails | Keep decision, report failure | No scan replay | Existing item feedback |
| Timing | Spill, write fails or partial last line | Count drops, keep scanning, next append can recover; malformed lines count only | No duplicate line retry | Diagnostics on write failure, CLI counts |
| Shutdown | Result races close | Invalidate synchronously, close service and await finally releases | No restart replay | No late UI or log |

## Resource Bounds (FULL)

| Queue / buffer / cache / transfer | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Watch listing, dirty paths, hashes and reservation names | O(folder entries), no payload in suffix | Existing coalesced rescan of folder observations, not arrivals | Existing stable checks and 1 s poll (lib/data/screenshot_directory_watcher.dart:103-112,429-484) | 10/100 files cost names and linear wait, not 9/99 waiting images |
| Automatic Scanner | One active encoded input, zero waiting payloads; 64 MiB existing file limit at watcher:106 | Leave next on disk | No new discard timeout | Same payload count; latency grows with backlog. Explicit reads and Map's candidate are separate, not a process memory cap |
| Image and worker | 8192 side, 24 × 1024² pixels, up to 96 MiB packed four-channel image plus decoder, transfer and native scratch (lib/data/vision/vision_image.dart:8-11); one native call, existing single pending service slot | No new request until prior caller settles, even if worker remains in overrun | Existing 1500 ms request, 2 s close drain (lib/data/vision/vision_service.dart:165-167); no added loader timeout | Same slots, no burst copies or parallel native work |
| Index, evidence and recents | One current snapshot build; at most newest and earlier accepted report; crop limit 256 KiB per entry (lib/data/vision/inspection_evidence.dart:16); ten pixel-free summaries | Replace on change, evict oldest summary | No new timeout | Constant retention except catalog size and in-flight work |
| Timing | See scan-pipeline bounded log requirement | No backpressure from disk | Existing 1 s close timeout (lib/data/scan_timing_log.dart:89) | Cap holds, lose lines not screenshots |

## Flow & State Gaps (FULL)

- Receipt means delivery, not listing. A file still on disk during a mode change gets the epoch at delivery. An admitted file keeps its old epoch. A raw listener can invalidate a binding before ordered delivery; never create a receipt retroactively.
- A slow batch delays Map scan-end and queued Read Latest; don't split the batch to improve apparent latency. An external disappearance before stable delivery is a file problem, not a Scanner failure. Do not keep waiting names after invalidation. An already moving basename belongs to cleanup. No change to cleanup eligibility, recovery or the cross-instance rule.
- A failed decode, unavailable reader or late save cannot change an eligible earlier decision. An accepted but unapplied result has no Total. A refusal or failure ends at publication even when only in recent history. No replay on restart; baseline again. History and log durability are independent, not a transaction.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why (harm nobody catches / expensive later) | Evidence that would change the call |
|---|---|---|---|
| Producer wait and early name holds | Yes, reuse drain and read gate | Prevent burst memory growth and cleanup moving a listed candidate during the wait | Independent bounded source with equivalent holds |
| Required time context and exact schema | Yes | Missing optional clock corrupts the benchmark; extra fields escape the privacy contract | Changed timing protocol |
| One recency comparison and synchronous feed | Yes | Newer failed save otherwise loses to late success | Different owner definition of newest |
| One lifetime owner and image-only import boundary | Yes | Old defaults and transitive native factory keep activation reachable | Part 4 deletes registry code |
| Existing index entry, worker limits, holds, epoch and log rotation | Reuse | Preserve replacement, ownership, latency and shutdown behaviour | Evidence of regression |
| New queue manager, paused stream, parallel decode, spool, database, retries, feature switch | No | None needed; risk loss, duplication or capture | New measured need and owner decision |

## Retirement inventory and proof

Paths below are the cut list, not a second implementation. Test IDs refer to test-map.md. Before archive, repeat the reachability and caller checks against the final tree, including package and relative imports, exports, parts, factory defaults, settings JSON and test helpers. Inspect every residual hit; no compatibility alias or skip. No automated test reads these documents.

| Area | Remove or change in this part | Keep and proof |
|---|---|---|
| lib/application/ | app_services.dart: remove coordinator import, constructor injections for capture, platform, waiter, settle and fallback, their defaults and startFromSettings. Replace vision injection with owned-only binding. scan_input.dart, screenshot_intake.dart, screenshot_report.dart, new screenshot_scanner.dart: D1–D3. scan_decision_feed.dart and scan_correction.dart: drop AcceptedScanSource, pass reports, separate marks and markDecided callback. scan_result.dart: keep shared outcomes, retire live use of capture/trigger codes, superseded and pass-only fields. | Keep session_scan_state.dart identity dedup after the saved-time fence, selection_controller.dart, map_session_controller.dart and their epoch/FIR contracts. I1–I3, R1, A1–A3, D1–D3. |
| lib/application/scan_coordinator.dart | Cut settings dependency, live preference intent/saves, rebind state/errors/rollback, initial key registration, switch/setters, real openDefaultScanCapture, openDefaultScanPlatform, openDefaultScanVision, native platform/trigger wrappers and constructor defaults. Remove source interface if unused. Carry the image adapter out, not its capture or trigger ports. Require explicit fake ports, loader and test activation/stop for the remaining isolated flow tests using the existing activation body. No application import even for a type. | Dormant pass timeline, trigger-only payloads and residual codes needed to compile isolated tests, waits, fake port adapters and input_trigger_source.dart until part 3. No new test mode in AppServices. A1–A3, isolated flow/wait/isolate/report tests. |
| lib/data/ and tool/ | screenshot_directory_watcher.dart: pace. capture/{capture_frame,capture_service}.dart and vision/{vision_service,vision_worker}.dart: sever default registry edge as D3. scan_timing_log.dart and tool/qualification/scan_latency_report.dart: strict v4 and spill. | Data-only capture_frame, capture_failure and capture_snapshot types are permitted transitively until part 4. No capture_native, capture_service, input_trigger_source, capture_policy or hook factory reachable. Keep v2/v3 CLI and old file rotation. A2, A3, L1–L2. |
| Preferences | lib/domain/settings.dart remove liveScan and scanHotkey fields, defaults, copy, read/write and decode-only helpers. Keep any residual key enum only with dormant consumers. lib/domain/map_shortcuts.dart remove scanKey from conflict/fromJson and reserved-key check. lib/application/settings_controller.dart remove scanHolds, rebindScanKey and scan-specific writer paths. Correct obsolete local-input descriptions in lib/domain/import_preview.dart and lib/data/database.dart. | No database schema, forced rewrite or change to normal serialization of unrelated settings. Keep historical import fixture and lib/ui/import_dialog.dart wording. K1–K3. |
| lib/ui/ | Delete live_scan_text.dart and settings/live_scan_settings.dart. Cut SettingsSection.liveScan, icon, block, link, key picker, scanHolds and key warnings in settings/{settings_section,settings_page}.dart. Cut shell.dart switch failure strip (status-live-scan-error), shell_status_bar.dart live-scan item, _LiveScanCopy, _liveScanCopy, _liveWords, live-scan-state-dot and live shortening. Drop LiveScanNote and pinned container in scanner_inspector.dart. Remove retired imports or notes in scanner_screen.dart only if still present. | scanner_sections.dart layout stays. scan_evidence_panel.dart, labels.dart and correction_offer_block.dart: apply tables, remove window/trigger/pass and unreachable supersession labels, preserve reader labels. Keep scan-phase, use scan-log-status, scan-timing-received and pass-free vision/matching/total keys. U1–U8, D3. No second recording removal. |
| test/application/ | Delete scan_coordinator_hotkey_test.dart and scan_coordinator_lifecycle_test.dart after moving current equivalents. Drop obsolete trigger-only startup/decision assertions in app_services_scan_test.dart. Replace support/fake_accepted_scan_source.dart with direct report delivery; adapt support/fake_scan_ports.dart for isolated tests only. Update scan_coordinator_flow, scan_coordinator_wait, scan_pipeline_isolate, scan_report, scan_service_ports (_test.dart) for explicit ports, keeping relevant offline checks. | Update scan_input, screenshot_report, scan_correction, scan_decision_feed, scan_decision_precedence and add screenshot_scanner tests. Reuse support/screenshot_report_driver.dart. No duplicate test driver. Keep session, selection and Map tests. |
| Other tests | Delete test/ui/live_scan_settings_test.dart. Migrate test/support/{m1_harness,map_widget_harness,test_zone_holds}.dart, test/ui/support/scan_ui_support.dart. Use an ordinary queued settings save in place of rebind in the test-zone hold; preserve shell_quest_list_test.dart:723-732 ordering. Review/update test/ui/ stems command_palette, ember_surfaces, labels, latest_scan_card, map_floor_rail, map_help, scan_diagnostics, scan_evidence_panel, scanner_workspace, settings_page_flows, settings_page_shell, settings_page, settings_row, shell_status_bar, shell, shortcut_settings, shortcuts_sheet, scan_correction_card, scanner_screen, fir_controls and shell_quest_list where they drive retired inputs or assert old text. | Test map gives surviving assertions. Migrate test/{data/{legacy_import,scan_timing_log,vision/scan_image},domain/settings}_test.dart; test/qualification/{support/{scan_input,inspection_corpus},inspection_corpus_test,inspection_corpus_support_test,scan_latency_cli_test,scan_latency_report_test}.dart. Keep trigger_source_test.dart isolated. Strengthen test/data/{capture/capture_source_audit,vision/vision_worker_audit}_test.dart and retain ticket and template tests. |
| Dependencies, native and packaging | No pubspec, lockfile, generated code, native target, release entry or pinned runtime deletion. Remove the Dart dependency edges above, not the binaries. | windows/CMakeLists.txt:104-114 keeps add_subdirectory, install and hash sidecar. windows/capture/CMakeLists.txt:9-32 retains blackgrid_capture, blackgrid_capture_selftest and blackgrid_capture_unittest. Keep DLL, sha256, release checks, capture tasks and targeted_region_replay_test.dart until part 4. No execution of capture. A2 verifies absence from the running graph, not the package. |
| Specs and docs | Sync all 19 proposal capabilities, including purpose changes. Retire only the listed requirements; scan-triggers and inspection-capture describe the dormant test boundaries until parts 3 and 4, not permission to wire them. Update README.md:23,71-83,191-195,262-263, PRODUCT.md:24-53, DESIGN.md:584-586,644-683,714,876,896-897,972, openspec/architecture.md and the ADR below. Remove stale startup, privacy, settings JSON, key reservation, trigger latency and status instructions. | Keep historical commands and limitations clearly dated, not a claim that the DLL is gone. Check links, privacy wording and Settings destinations manually. Preserve the exact one-time recording line from openspec/changes/archive/2026-12-23-prepare-screenshot-scan-switch/proposal.md:51-57; do not duplicate it. |

## Size gate

Ten tasks in four groups, zero new and 19 changed capabilities. Estimate on 9a576e7 in decimal KB, counting additions and deletions. The initial pre-draft estimate (18 likely spec cuts plus intake) was 143 code + 275 tests + 0 generated + 270 planning = 688 KB, about 201,072 tokens; at +65%, 1,135.2 KB and about 331,768 tokens scaling the entire estimate. Roadmap working allowance was 555 KB / 164k. The old hotkey/lifecycle tests alone cost 60.6 KB, other measured test blocks include 10.8 KB live settings, 30 KB evidence/diagnostics, 20.4 KB helpers and 16.6 KB services. Selected coordinator cuts cost 18.1 KB before integration. Part 1 came in at 275 vs 361 KB; earlier builds grew 18% and 65%.

Refined before review: 95.9 KB of old requirement bodies, about 87 KB of deltas, 43.5 KB of scenario rows, 45.2 KB design and 19.5 KB test instructions. Budget 87 deltas + 178 sync (old and new) + 140 proposal/design/review/tasks/map, archive metadata, ADR and docs. Count the plan once at its archived destination in the net main diff, not again as a move. Include evidence and review fixes, no private artifacts. Forecast review as bytes/3.5 + 4500 framing tokens, rounded up.

| Forecast | Code KB | Tests KB | Generated KB | Planning incl. sync KB | Total KB | Review tokens |
|---|---:|---:|---:|---:|---:|---:|
| Current | 143 | 275 | 0 | 405 | 823 | 239,643 |
| +65% | 235.95 | 453.75 | 0 | 668.25 | 1357.95 | 392,486 |

Reforecast before and after each group, and before the atomic switch, using the full projected base-to-archive patch including deletions, untracked work and work left. Stop before 859,250 bytes (250k tokens, only 36,250 bytes left above the refined forecast) or an earlier actual prompt limit, 1 MB, 50% growth (1,032 KB even from the first estimate), more than 40 tasks, eight groups or three new capabilities. Do not rely on a larger tool ceiling. If projected over, stop for the owner; prefer splitting after group 2 into offline hardening with the existing input, then the atomic app switch with only screenshots. Recount each with separate plans. No split, waiver or partial cutover on the builder's authority.

## Risks / Trade-offs

- **Upgrade:** even if Live scan was off, the watched folder now supplies item scans. Existing files are baseline only. No configured/discovered folder means no scans. Ignore old switch and key silently, never bind or reserve the key. It is an ordinary Map choice. Recording was session-only; ignore any stray old flag. No recording message. Leave scan-frames untouched. No release before the later removals.
- **Rollback:** stop Targrid. Revert the switch group and its dependent documentation together or restore the complete previous build, never mix DLLs and executables. No schema downgrade. Untouched old preferences can reactivate capture in an old build; check them before reuse. A subsequent settings write drops those values permanently. Restore a pre-update settings backup or reselect the old switch/key explicitly if returning, checking Map conflicts. Old tools may not understand v4; retain the logs. No hidden fallback.
- **Latency:** pay cold startup once and include backlog, even on a miss. Report any measured p95, including failure or insufficient data. Never make a slower machine fail correctness tests. The precision probe does not qualify the app. A slow or unresponsive disk may delay the batch; no automatic deletion or weaker hold.
- **Design fidelity:** test-map.md V describes the side-by-sides. Any additional difference needs a fix or explicit owner decision. No code-only visual sign-off.

### Owner only, in play at M15 close

1. With the game and Targrid running under your control, check the Screenshots folder. Open one unobstructed inspect window off centre and take a game screenshot. Check the name, FIR, answer and history once. A click alone must not change the answer.
2. Take two pictures quickly, then one map-only picture and one with two inspect windows. Check the newest explanation, earlier item label, unchanged advice and Map panel. Check a covered title only when its missing edge is apparent.
3. Check Diagnostics against a new picture. Collect at least 20 timed answers and report the screenshot p95 against 300 ms using the local report. Share counts and times only. Record unverified until the owner reports it, never an agent-run game check.

## ADRs

- **In force, constraining this change:** see openspec/architecture.md:235-245,265 and docs/adr/0072-in-process-screenshot-read-holds.md. Keep ADR-0017 selection/history and 0018 correction except for the source and ID-mark mechanisms superseded below, 0040 FIR evidence and 0048/0049 as amended by 0072 for cleanup. The 3a and part 1 handoffs above defer the permanent recording and clock decision here.
- **To record during apply:** one MADR-short docs/adr/0073-screenshot-only-scanning.md, update architecture index, graph, ownership, runtime, privacy and budgets in the same commit. Supersede 0010 (input/capture), 0014 (waits), 0015 (recording, already withdrawn), 0016 (target band) and 0019 (global key). Amend 0012 and 0013 for owned full images, one serial subscriber, hold lifetime and saved-time order. Partly supersede 0017 (only the `AcceptedScanSource` listener and consumed-report mark) and 0018 (only `AcceptedScanSource.latest` and the separate offered mark), replacing them with synchronous report delivery and one saved-time order. Keep their epoch, mode and catalog fences, selection ownership, manual history, and the rule that a correction never advances the accepted scan. Mark both rows in the architecture index accordingly. Reconcile 0011: retain warm worker, deadlines, ownership and raw QPC ticks from the independent Windows clock, not the capture DLL. Reconcile 0020: v2/v3 remain historical, new lines are v4, save-to-answer rather than trigger-to-pass. Preserve FIR gates, not the retired targeted geometry. No accepted ADR edits. Document the temporary inert Dart and native remnants and which later part removes each.
