# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | Intake, vision, reports and timing. See Context. |
| T2 State | Yes | Lazy reader and catalog index. |
| T3 Concurrency | Yes | Folder replacement, cleanup, worker, disk and disposal. |
| T4 Boundaries | Yes | Run context, owned pixels and timing JSONL. |
| T5 Volume | Yes | A burst has no count limit. |
| T6 Risk | Yes | Cleanup can move pictures. Avoid disclosure of picture contents. |

TIER: FULL

## Context

See proposal.md and the M15 change 5 sequence in openspec/roadmap.md. Source ranges in the original evidence, reader decisions and inventory refer to main at 9a576e75a24695d0f69b3029f8913a8bcb44d724, before either part. Use that revision for those ranges. The split preserves decision, test and constraint IDs across both plans. Parts 3a and 1 have merged. The code and tests here are the original groups 1 and 2 at 8ec0de6. The app still has only mouse and scan key input. All screenshot Scanner behavior below is offline, including timing and publication to test callers. Part 2b owns the application subscription and saved-time decisions.

### Requirements before solution

1. Turn each new, stable screenshot into one full-picture check under a read hold. Leave Map's raid-panel and explicit reads intact. Bound waiting image bytes without loss. Preserve exact outcomes in both private sets (test-map.md Q1/Q2). Use one save clock and one strict, private timing line per current completion with a log attached.

**Who we defend against:** nobody hostile. Handle bursts, writing or vanished files, folder changes mid-scan, failed readers, map and trader pictures with no item and Targrid's own cleanup. No new filesystem trust or cross-process guarantee.

**Not building:** deletion of the disconnected coordinator, waits, triggers and remaining key types (part 3); native targets, DLL, packaging, ticket and targeted replay deletion or final bundle audit (part 4); trader standing or UI §§9–10, Scanner redesign, first run, better exit-list reading, half-covered titles with intact checked edges (known limit accepted by the owner), new recognition or matching rules, migration, recording cleanup, switches or a second reader.

**Review scope.** First ask “What would an experienced operator set up here?” and “What can we delete?” Name anything outside the brief. A simpler standard solution meeting every requirement blocks. Otherwise block only (a) a broken brief/spec requirement, (b) actual harm from the listed cases on today's install or (c) a regression from main. Name the category and concrete steps. List all else once as non-blocking, do not implement or raise it again. No new table, job, lock, retry scheme, process, cache or flag to settle a review finding. Stop and ask the owner, including cutting the cause or accepting the risk. Independent model family, at most two design and three code rounds; from round two inspect only fixes and their effects. Send unresolved blockers at the cap as one question, no extra round. Keep the size gate below. No owner approval by default.

### Evidence on the original main

- lib/data/screenshot_directory_watcher.dart:522-558 serializes scans. Lines 589-638 select files, enter the gate, read, deduplicate per path and emit synchronously before scan end. Lines 188-203 reset the tail on rebind. lib/application/screenshot_intake.dart:206-235 counts readers by name against the moving sentinel; lines 264-289 deliver raw then ordered events. lib/application/map_session_controller.dart:280-297 keeps one novel eligible candidate until scan end. No Map capture conversion is needed there.
- lib/application/scan_input.dart:187-204 supplies independent defaults including epoch zero. Lines 286-310 retain and stamp each delivery, lines 323-369 drain the queue, lines 584-591 accept a separate optional clock and a preselected index. Lines 627-636 request the whole image. lib/application/screenshot_report.dart:205-233 finalises immutable timing; lines 275-285 discard the readable entry on missing index. tool/qualification/scan_latency_report.dart:161-176 checks stage keys but not all outer keys. lib/data/scan_timing_log.dart:161-193 can add droppedLines. lib/data/vision/vision_service.dart:8-15,159-166 imports a native registry default via lib/data/capture/capture_service.dart:11-17 even though lib/data/vision/vision_worker.dart:209-216 only adopts a ticket when present.

### Standard options checked

Use the existing watcher, image decoder, verified worker, off-isolate title index, screenshot matcher, hold counts and latency CLI. No external service, OCR replacement, new parser or scheduler. The missing pieces are where to await this particular reader and how to stamp its epoch. No directory-watch option knows any of those app facts.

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

Pass one capacity callback through ScreenshotIntake’s existing read-gate attachment. At offline reader startup, before binding, attach the adapter’s current drain future getter. Part 2b does this at application composition. Offline direct deliveries remain usable for the existing queue tests. For every candidate, including the first after rebind, await a non-null drain and recheck generation/closed before stable read and after every await. Check the current drain again if it changed. The sync arrival handler retains the file and starts the drain before the next iteration. Use finally for each reservation and for the untouched suffix on exit; invalidate the unused suffix synchronously on bind/close so it cannot pile up behind one blocked reader. Remove a candidate from that suffix before starting its stable read. Keep that read's own reservation through completion and retained holds through consumer settlement, even after rebind. No double release or clearing other readers' counts. A skipped moving file remains subject to ordinary reconciliation. No guarantee for external deletion or overwrites between observations.

Only the screenshot reader attaches pacing. The app does not start it here. One-way wait: the drain never awaits a watch scan, explicit read, Map, cleanup, history or log flush. A new binding baselines independently; only its first automatic payload waits for the old active consumer. Preserve the synchronous revision check between raw and ordered callbacks. The phase covers admitted queued/active work and the paced batch while candidates wait for the reader, without replay on status rebuild. Use adapter and watcher busy changes, not a second file subscription. Do not light the phase just because the folder was listed.

### D2: One run context for the reader

- **Choice:** Require one context at intake construction: the app UTC reader, one running monotonic stopwatch reader and the existing epoch reader. Carry it on the application-side frame, stamp immutable receipt values during delivery, and use that frame’s context through answer publication.
- **Rejected:** Separate optional callbacks silently mix origins.
- **Reversal cost:** medium, affects shared tests and reporting.
- **Important:** yes, saves and outcomes define what players see and the benchmark.
- **Chosen by:** user

Remove the standalone elapsed argument of processScreenshotFrame and all production zero/fresh-clock defaults. Require the context for fixture frames too. Only send the existing owned image and request to vision, never the callbacks. Use the same clock for UTC completion and receipt; measure stages on return to the application, not by subtracting native QPC ticks. Preserve the independent worker clock. No wall-clock reads at dequeue. Use the existing save-delay formula and stage omission rules in screenshot-scan-input. A future save suppresses all values, not the answer. Preserve its actual timestamp for ordering too: an erroneous future file can hold the lead until a later save or restart.

In the latency reader reject v4 unless exactly the five declared fields are present as well as the existing type and stage checks. Don't put overflow metadata into v4; count drops in the writer, keep legacy handling for older lines.

### D3: Prepare the reader offline

- **Choice:** One app-scoped ScreenshotScanner owns the adapter, image service lifetime, index and evidence. Offline callers start it before binding. Only part 2b connects AppServices. Use the existing worker on demand and existing matching gates.
- **Rejected:** Converting the trigger coordinator in place keeps a route to capture. Eager startup loads vision even for an empty folder. A second worker duplicates native state.
- **Reversal cost:** medium. No new storage or service protocol.
- **Important:** yes, binds parts 3 and 4 to the owned-image path.
- **Chosen by:** agent

Build it offline first. Use a single application file lib/application/screenshot_scanner.dart for this lifetime and the concrete owned-image port. Extract the loader, template/start failure conversions and image part of the service adapter from lib/application/scan_coordinator.dart:236-259,890-895,966-1021. Reuse rather than duplicate: the isolated path may depend on the image path, never the reverse. Keep ticket submission on the old side. No package or second service. Move the registry factory typedef beside FrameRegistry in lib/data/capture/capture_frame.dart, not the native default. Remove the vision service's import of capture_service.dart and its native default. Allow an absent registry factory for owned images only; ticket users inject it explicitly. In submitFrame reject a missing factory as invalid input before transfer and release an unreleased caller frame exactly once (existing released-frame check: lib/data/vision/vision_service.dart:278-286). Narrow the nullable factory only on proven ticket paths, including worker adoption and caller-side release. Preserve the existing ticket tests and ownership until part 4. The still-live old factory must inject the existing real registry explicitly. Part 2b deletes that factory and the remaining activation edge.

On the first decoded image load verified templates off the UI isolate and start the existing typed service once. Keep the start result, including specific failures. Await start before submit; reuse the warm worker. Decode failure never starts it. Propagate runtime/template, worker loss, timeout, invalid input and job failures through existing typed results. Use the service's own unavailable state after exit; do not loop, respawn or turn failures into a negative. Close any acquired service even if startup loses a race. Check closed after template load and startup, before submission and before publication. A close during startup must initiate service close where available, not wait on a start that needs closure to settle. Let an in-flight reply settle or be closed by the existing worker contract; don't wait for the watch tail inside the consumer. Use the existing current-binding delivery check (lib/application/scan_input.dart:250-270,329-361). Discard late results and errors silently. Turn unexpected current decode, start and match failures into their existing typed failures at those boundaries, never catch publication errors as a second result.

Replace the preselected index and mode arguments with a required resolver of the current pair at matching entry, after the vision answer. Fixture callers return fixed pairs. Reuse the one-snapshot build future pattern in lib/application/scan_coordinator.dart:2402-2423. Capture snapshot and mode together before awaiting the off-isolate build. Never relabel a match if a new snapshot replaces that entry. Record the actual used index's mode and revision. Keep job refusal and empty evidence distinct from a missing index. For a single readable entry with no index keep its bounded evidence through conversion and finalisation for Diagnostics, not an accepted ID or fabricated candidate. No index is needed to name a specific job refusal. Do not change the matcher, title or FIR rules.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Scope | Offline reader first | One oversized patch or dual inputs | medium | yes | user |
| D1 | Burst | Wait before read | Buffer, spool or discard | medium | yes | agent |
| D2 | Timing | One required context | Separate clocks | medium | yes | user |
| D3 | Lifetime | One lazy reader | Convert trigger coordinator or start eagerly | medium | yes | agent |

## Assumptions

- **A1:** Both private corpora, labels, catalog revisions and verified Release vision payload are available to the builder. Not checked because no private data or builds belong in planning. Depends on it: 1.1 and 3.2. Recheck the frozen inputs before any fixes. Missing evidence blocks merge.

## Carried constraints

- **C2:** Do not buffer or replace waiting arrivals. Kind: rejected alternative. Destination: spec: specs/screenshot-intake/spec.md → Requirement: Wait before reading another picture
- **C4:** Receipt, matching and publication share a time origin; QPC stays private to native work. Kind: invariant. Destination: ADR 0073.
- **C5:** Keep historical latency generations separate, no additional v4 fields. Kind: invariant. Destination: spec: specs/scan-latency-report/spec.md → Requirement: Screenshot timing lines
- **C7:** No disk spool, recording, target retry or automatic worker replacement. Kind: rejected alternative. Destination: ADR 0073.

## Diagrams (FULL)

T1. Offline attachment

```mermaid
flowchart LR
  Watcher --> Intake
  Intake --> Map
  Intake --> Scanner
  Scanner --> Vision
  Scanner --> Matcher
  Scanner --> Caller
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
  S->>S: Decode, read, match, report if current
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
  Report -->|test caller only| Evidence
  Report -->|allowlisted timing| JSONL
  JSONL -->|separate generations| CLI
```

## State & Ownership (FULL)

| State | Owner (sole writer) | Lifetime | Invalidation / rebuild | Authoritative copy |
|---|---|---|---|---|
| Eligible suffix and generation | Watcher | One listing | Read, abandon, rebind, close | Existing sorted entries and reservation cursor |
| Read counts and move exclusion | Intake | Until each reader releases | Last release, not rebind | Existing basename map |
| ID, stamped frame, active drain | IntakeScanInput | Adapter run | Invalidate binding; release in finally | Receipt and generation |
| Templates, service, one index build | ScreenshotScanner | Reader | Close, or snapshot replacement for index | Service state and captured snapshot |
| Timing output and errors | ScanTimingLog | Run and two log files | Rotation, successful write, close | Local sink and status |

## Failure & Visibility (FULL)

| Component | Fails / dies mid-operation → | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| Folder/file | Missing, moving, not stable, oversized, gone | Existing watch/poll and file status, continue siblings | Next reconciliation, no phantom result | Screenshots and Game files for folder problems |
| Decoder | Unusable arrival | Failed report, no worker | New picture | Caller |
| Templates or worker | Startup fails or worker exits | Preserve specific reason, subsequent usable pictures report unavailable until restart | No automatic restart | Caller |
| Job | Timeout or job failure | Keep service overrun contract; settle once, ignore late reply | Next arrival, never another pass | Caller |
| Catalog or matcher | Missing index or failed match | Retain evidence; distinguish unavailable, mismatch and matcher failure | Rebuild on snapshot change | Caller |
| Timing | Spill, write fails or partial last line | Count drops, keep scanning, next append can recover; malformed lines count only | No duplicate line retry | Log status on write failure, CLI counts |
| Shutdown | Result races close | Invalidate synchronously, close service and await finally releases | No restart replay | No late callback or log |

## Resource Bounds (FULL)

| Queue / buffer / cache / transfer | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Watch listing, dirty paths, hashes and reservation names | O(folder entries), no payload in suffix | Existing coalesced rescan of folder observations, not arrivals | Existing stable checks and 1 s poll (lib/data/screenshot_directory_watcher.dart:103-112,429-484) | 10/100 files cost names and linear wait, not 9/99 waiting images |
| Paced reader | One active encoded input, zero waiting payloads; 64 MiB existing file limit at watcher:106 | Leave next on disk | No new discard timeout | Same payload count; latency grows with backlog. Explicit reads and Map's candidate are separate, not a process memory cap |
| Image and worker | 8192 side, 24 × 1024² pixels, up to 96 MiB packed four-channel image plus decoder, transfer and native scratch (lib/data/vision/vision_image.dart:8-11); one native call, existing single pending service slot | No new request until prior caller settles, even if worker remains in overrun | Existing 1500 ms request, 2 s close drain (lib/data/vision/vision_service.dart:165-167); no added loader timeout | Same slots, no burst copies or parallel native work |
| Timing | See scan-pipeline bounded log requirement | No backpressure from disk | Existing 1 s close timeout (lib/data/scan_timing_log.dart:89) | Cap holds, lose lines not screenshots |

## Flow & State Gaps (FULL)

- Receipt means delivery, not listing. A file still on disk during a mode change gets the epoch at delivery. An admitted file keeps its old epoch. A raw listener can invalidate a binding before ordered delivery; never create a receipt retroactively.
- A slow batch delays Map scan-end and queued Read Latest; don't split the batch to improve apparent latency. An external disappearance before stable delivery is a file problem, not a Scanner failure. Do not keep waiting names after invalidation. An already moving basename belongs to cleanup. No change to cleanup eligibility, recovery or the cross-instance rule.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why (harm nobody catches / expensive later) | Evidence that would change the call |
|---|---|---|---|
| Producer wait and early name holds | Yes, reuse drain and read gate | Prevent burst memory growth and cleanup moving a listed candidate during the wait | Independent bounded source with equivalent holds |
| Required time context and exact schema | Yes | Missing optional clock corrupts the benchmark; extra fields escape the privacy contract | Changed timing protocol |
| One lifetime owner and image-only import boundary | Yes | Old defaults and transitive native factory keep activation reachable | Part 4 deletes registry code |
| Existing index entry, worker limits, holds, epoch and log rotation | Reuse | Preserve replacement, ownership, latency and shutdown behaviour | Evidence of regression |
| New queue manager, paused stream, parallel decode, spool, database, retries, feature switch | No | None needed; risk loss, duplication or capture | New measured need and owner decision |

## Reader inventory and proof

Use I1–I3, R1, A3 and L1–L2 in test-map.md. The reader changes scan_input.dart, screenshot_intake.dart, screenshot_report.dart, screenshot_scanner.dart and scan_result.dart. Keep the explicit live registry injection in scan_coordinator.dart. Keep the scan_input, screenshot_report and screenshot_scanner tests and their shared driver.

| Area | Remove or change in this part | Keep and proof |
|---|---|---|
| lib/data/ and tool/ | screenshot_directory_watcher.dart: pace. capture/{capture_frame,capture_service}.dart and vision/{vision_service,vision_worker}.dart: sever default registry edge as D3. scan_timing_log.dart and tool/qualification/scan_latency_report.dart: strict v4 and spill. | Data-only capture_frame, capture_failure and capture_snapshot types are permitted transitively until part 4. The app still reaches the trigger path. Part 2b owns A2 and removes that access. Keep v2/v3 CLI and old file rotation. A3, L1–L2. |

## Size gate

7 tracked tasks in 3 groups. No new capabilities, 4 changed. Estimate against 9a576e7. Count deleted lines, fixes, evidence, docs, planning files at their archived destination, archive metadata and synced specs. Count the plan once in the net diff. No private artifacts. Review tokens are bytes divided by 3.5 plus 4,500, rounded up.

| Production bytes | Test bytes | Generated bytes | Plans, docs and sync bytes | Total bytes | Review tokens |
|---:|---:|---:|---:|---:|---:|
| 65,000 | 115,000 | 0 | 120,000 | 300,000 | 90,215 |

The carried production patch is 54,588 bytes and tests are 97,771 bytes. Allow room for the review, fixes and branch archive. The first combined forecast was 688 KB, refined to 823 KB. The builder projected about 930 KB after group 2. That exceeded 859,250 bytes, so the owner split the work here.

Before and after each group and before committing, project the complete base-to-archive patch including untracked work and work left. Stop and ask the owner before 450,000 bytes (the earlier of 50% growth and 859,250 bytes), any smaller actual prompt limit, 250,000 review tokens, 1 MB, more than 40 tasks, eight groups or three new capabilities. Do not rely on a larger tool ceiling. No split, waiver or partial cutover on the builder's authority.

## Risks / Trade-offs

- **Reader wait:** a blocked loader can delay later files. There is no new loader timeout. The watcher retains names rather than payloads. Keep the existing worker deadlines and hold release rules.

- **Rollback:** revert this part before the switch. No preference or database change. The app still uses the previous scan input and timing format.

## ADRs

- **In force:** ADRs 0010–0020 continue to govern application scanning. Keep ADR 0072 for read holds, 0040 for FIR and 0048/0049 for cleanup.

- **Recorded with the reader:** docs/adr/0073-screenshot-only-scanning.md and the architecture index distinguish the offline contract (C4 and C7) from the accepted cutover. No live-input supersession yet. Part 2b applies the switch clauses and updates the index without editing the accepted ADR.
