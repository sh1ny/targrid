# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | Intake and fixture adapters feed a common reader and matcher. |
| T2 State | Yes | A delivery can be queued, active or finished. |
| T3 Concurrency | Yes | Decode, vision and matching cross isolates. |
| T4 Boundaries | Yes | Encoded files become owned images. |
| T5 Volume | Yes | Each pending arrival retains encoded bytes. |
| T6 Risk | Yes | Early release allows cleanup during a read. |

TIER: FULL

## Context

Scope is proposal S1, offline only. Defend against no hostile actor. The real risks are bursts, ordinary inventory names, different scales, unreadable or obscured titles and competing windows. Prefer no item to a wrong answer. Do not start a live subscriber, alter settings, redesign screens, introduce first run, repair OCR or name ties, switch off capture, change Map, read trader standing or change latency targets. Never interact with the game.

The live port accepts capture frames (`lib/application/scan_coordinator.dart:1131-1141`). The service also validates owned images and copies them on admission (`lib/data/vision/vision_service.dart:218-224,274-280`). Its pending slot can supersede a request (`lib/data/vision/vision_service.dart:326-334`). The worker already searches a whole input and suppresses peaks (`lib/data/vision/inspection_recognition.dart:102-150`). The close probe narrows the title crop (`lib/data/vision/inspection_recognition.dart:238-253`). The matcher ranks multiple candidates into a single outcome (`lib/domain/title_matching.dart:935-945`). Keeping only that outcome loses the distinction between two windows and a name tie.

## Decisions

### D1: Scope each delivery to one reader

- **Choice:** Define `ScanInput` and `ScanFrame` in `lib/application/scan_input.dart`. After dequeuing the head, each adapter calls the same decode function. The scoped asynchronous consumer receives a `ScanFrame` carrying either an owned `VisionImage` or `imageDecodeFailed`, always with a monotonically assigned arrival ID, file modification time in UTC and a retained read hold. The adapter alone releases the hold. Use the reviewed intake contract below after change 2 merges.
- **Rejected:** Watching again or using Map's newest candidate loses arrivals.
- **Reversal cost:** medium
- **Important:** yes, binds the switch.
- **Chosen by:** user

Subscribe before binding. During each synchronous arrival callback on the application isolate, retain once and enqueue the shared read-only bytes, ID, source time and hold. Only call `retain()` during delivery. Preserve successful scan order, then ascending `(modifiedAt, path)` within a scan. Do not reopen, sort or deduplicate by path or digest. Do not wait for scan end or flush at that signal. A file that stabilizes later arrives later. No replay. Keep the queue in the adapter, not intake. Consume one at a time through the final result. Release exactly once in `finally` on every path including failed enqueue, cancellation and abandonment. On rebind or close, detach, invalidate publication immediately, discard queued work through the same release path and drain the active consumer before release. Never reset shared reader counts. Guard publication after awaits. Do not let errors stall the next entry.

The fixture adapter in `test/qualification/support/scan_input.dart` reads manifest entries sequentially in a private folder with explicit timestamps and scoped test holds. Pass decoded frames or decode failures to the same consumer. Freeze mode and catalog for the run. Only the offline caller receives results.

### D2: Keep native frames off the screenshot port

- **Choice:** Expose owned-image submission through `ScanVisionPort` alongside the existing live submission. Delegate to `VisionService.submit` in `_VisionServicePort`. Update fake implementations. Keep live `submitFrame`, its handoff and recording order unchanged until retirement. The offline runner owns its service and does not compete for a live worker slot.
- **Rejected:** Copying live pixels into another buffer would change live resource use and frame lifetime. A second recognition worker implementation duplicates the existing job.
- **Reversal cost:** low
- **Important:** no, the live method retires with its callers.
- **Chosen by:** agent

Decode PNG and JPEG off the UI isolate using the existing image dependency (`pubspec.yaml:23`). Check dimensions before allocating output against `visionMaxSide` and `visionMaxPixels` (`lib/data/vision/vision_image.dart:5-13`). Produce tightly packed four-channel BGRX at native resolution. Validate the descriptor and surrender the image on submission. Use one full-client request with the decoded dimensions. No center band, targeted pass or fallback. Do not place fixture data in the player's report history or recording pipeline.

### D3: Count inspect headers before ranking names

- **Choice:** Add a screenshot-only request policy to `InspectionRequest` in `lib/data/vision/inspection_evidence.dart`. Keep the live default. Evaluate structural evidence in `InspectionRecognitionJob` before selecting any title. Keep existing OCR and matcher gates.
- **Rejected:** A marker alone can belong to a container (`docs/adr/0016-centred-targeted-region.md:16`). See A2 for close controls. Choosing the highest score gives a plausible wrong answer for two windows.
- **Reversal cost:** low
- **Important:** yes, defines refusal distinctions needed at cutover.
- **Chosen by:** agent

Use the existing physical scale (`lib/data/vision/inspection_geometry.dart:29-39`) and suppressed marker candidates. In screenshot mode check geometry for all distinct peaks before limiting title OCR. Do not truncate to the best eight and silently hide another header. Refuse native overflow. Inspect adjacent pixels only, not a full-image copy per candidate. Reuse the title probe but keep its position and whether the crop hit a frame edge. A plausible inspect header starts at a magnifier on a horizontal title strip with a dark preview area below it and the secondary category or weight row. A grid directly beneath the strip or a sort control beside the close button indicates container contents, not inspection. A lone icon in menu text is not a header. Measure scaled offsets and color tolerances on local positives and negatives before fixing generated fixture geometry. Never key a decision to a filename or item name.

Count spatially distinct inspect starts, not matching IDs. Count a second marker with a surviving inspect strip and preview fragment even if the foreground window interrupts its title or hides its close control. Do not pair a background marker with the foreground close button. Check continuity along the strip for a second start, a crossing border or a missing end. Two supported starts take precedence over a damaged title. With one inspect start, require an uninterrupted title band with an in-frame end at its own close control and no clipped glyphs. A visible break, clipped name or covered title refuses `incompleteName`. Do not infer completely hidden windows. Unreadable but intact text stays a recognition refusal. No inspect structure means no window. Only one intact window reaches `matchRecognitionOffUi` with `targeted: null`, the full-client evidence and current fixture mode (`lib/application/recognition_matcher.dart:61-93`). Keep FIR and title from the same peak.

Add `multipleWindows` and `incompleteName` to `InspectionRejection`. Only screenshot requests can produce them. The job returns them as `InspectionRejected`. The offline caller reports every `InspectionRejected` reason directly and does not pass it to the matcher, so overflow and invalid scale stay distinct from no window. `imageDecodeFailed` is a result of the scan input, not a `ScanFailureCode`. Do not change `ScanRejectReason`, `ScanFailureCode` or their labels. Preserve typed worker failures. Never reuse a previous result. The switch owns live mapping and player text.

### D4: Keep real images local

- **Choice:** Generate all committed pictures. Compare labeled cases privately through the same image path. Keep provisional observations separate from confirmed labels.
- **Rejected:** Committing crops still discloses private pixels. Copying recognizer outputs into expected labels makes the comparison circular.
- **Reversal cost:** high for disclosure
- **Important:** yes, privacy is irreversible.
- **Chosen by:** user

Use the local corpus procedure in `docs/qualification/m2/CORPUS.md:5-9,75-89`. Keep `BLACKGRID_RELEASE_BUNDLE` and `BLACKGRID_CORPUS_DIR` prerequisites (`test/qualification/inspection_corpus_test.dart:36-62`). Work on isolated copies, never the owner's live folder. Use neutral case IDs, `corpus.json`, `catalog.json` and frozen `baseline.json`. Keep the existing comparison separate. Verify exact dimensions, case coverage and disjoint output paths before any writes. Compare confirmed cases individually. Fail on any lost correct case, new false acceptance or failed job even if totals improve. Do not silently drop labeled cases or treat multiple windows as single-item positives. Report any conflicting labels for owner confirmation before changing them.

For the local check use the samples described in A2 in `targrid-scan-samples` beside the workspace projects. Use the local inventory and report manually to prepare an independent shape manifest, never as files read by tests. Include both resolutions. Check all singles reach title matching, pairs refuse multiple windows including the partly obscured pair, and non-inspections including containers, traders and flea listings return no window. Record ties separately. Names are provisional. Do not assert the scout's guesses, tune the matcher or claim owner-confirmed coverage. Keep images, paths, OCR, crops and reports local and out of commits, uploads and review prompts. Delete temporary copies after use. Missing prerequisites mean unverified. Only the owner tests in play.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Scope | Offline first | One cutover | medium | yes | user |
| D1 | Delivery | Held ordered frames | Map reduction | medium | yes | user |
| D2 | Port | Owned image alongside native | Copy live frames | low | no | agent |
| D3 | Recognition | Count headers and forward offline refusals before matching | Rank windows or change live labels | low | yes | agent |
| D4 | Evidence | Generated fixtures, local comparison | Commit crops | high | yes | user |

## Assumptions

- **A1:** The reviewed intake design at commit `0835c3b`, D2 and D4, will ship with synchronous retention and no replay. Not checked against merged code because change 2 is pending. Reconcile before D1 implementation.
- **A2:** Local inspection suggests container grids can have both a magnifier and close button. The provisional local inventory counts 23 single windows, four pairs and seven negatives, with four reported name ties. These are unverified observations because private samples cannot be supplied for review. Check counts and cues locally before implementing D3. If they fail, stop and report the case class rather than weakening refusal gates.

## Carried constraints

- **C1:** Protect pending work through final release. Kind: invariant. Destination: spec: specs/screenshot-scan-input/spec.md → Requirement: Ordered held input
- **C2:** Do not activate the new source yet. Kind: deliberate gap. Destination: spec: specs/screenshot-scan-input/spec.md → Requirement: Shared owned image path
- **C3:** Never choose among windows by score. Kind: rejected alternative. Destination: spec: specs/screenshot-scan-input/spec.md → Requirement: Single inspect window
- **C4:** Never publish private fixtures. Kind: invariant. Destination: doc comment: test/qualification/support/scan_input.dart FixtureScanInput
- **C5:** Measure or bound pending bytes before enabling the live queue. Kind: deliberate gap. Destination: `openspec/roadmap.md` M15 change 5
- **C6:** Check every distinct screenshot peak until ambiguity is established, not just the first eight. Kind: invariant. Destination: doc comment: lib/data/vision/inspection_evidence.dart InspectionRequest

## Diagrams (FULL)

```mermaid
flowchart LR
  Intake --> Reader
  Fixtures --> Reader
  Reader --> Vision --> Matcher
```

```mermaid
stateDiagram-v2
  [*] --> Queued
  Queued --> Active
  Queued --> Released: abandon
  Active --> Released: finish or fail
```

```mermaid
sequenceDiagram
  Intake->>Adapter: arrival
  Adapter->>Intake: retain during callback
  Adapter->>Worker: decode and submit head
  Worker-->>Adapter: result
  Adapter->>Intake: release in finally
```

```mermaid
flowchart LR
  Encoded --> BGRX --> Header
  Header --> Refusal
  Header --> Title --> Outcome
```

## State & Ownership (FULL)

| State | Owner | Lifetime | Invalidation | Authority |
|---|---|---|---|---|
| Binding, queue and IDs | Adapter | Subscription | Close or rebind | Local delivery order |
| Reader counts | Intake | Until each release | Last release | Intake record |
| Decoded pixels | Adapter then service | One request | Completion or failure | Owned image |
| Header evidence | Job | One frame | Next request starts empty | Frame pixels |

## Failure & Visibility (FULL)

| Component | Failure | Recovery | Retry safe? | Observer |
|---|---|---|---|---|
| Decode | Invalid file | Release and continue | No automatic retry | Offline caller |
| Vision or matcher | Error or worker exit | Return typed failure, drain remaining holds with failure if unavailable | No replay | Offline caller |
| Process | Interrupted | New baseline at restart | No | Local operator reruns comparison |

## Resource Bounds (FULL)

| Resource | Bound | At limit | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Pending bytes | One shared encoded input per arrival, no count cap | No dropping or second copy | None | Linear growth, measure before live switch. Offline fixtures feed one at a time. |
| Decoded image | One head, existing vision dimensions | Decode failure | Existing worker deadline after submission (`lib/data/vision/vision_service.dart:123`) | More serial work, not parallel decodes |
| Peaks | Native cap of 4096 (`lib/data/vision/inspection_recognition.dart:23-27`) | Refuse overflow | Same worker deadline | Stop at two supported headers |

## Flow & State Gaps (FULL)

No recovery across restart or protection from external writers. Late stability does not rewind the queue. Closing prevents later publication, not completion of native work. No live queue is enabled in A.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why | Reconsider when |
|---|---|---|---|
| Serial consumption | Yes | Avoid worker supersession | Intake offers awaited delivery |
| Separate watcher, persistent spool or replay | No | Duplicates intake or retains private data | Owner changes delivery policy |
| Header check | Yes | Catalog ranking cannot detect multiple windows | Recognition returns structural refusals itself |

## Risks / Trade-offs

A scan needs an unobstructed item window. A partly covered title may be misread. A damaged header may lose a valid result. Prefer refusal and report the case. No new timing thresholds in tests. Use generated fixtures, injected clocks, explicit acknowledgements and one generous outer hang guard. No test reads prose.

## ADRs

- **In force, constraining this change:** 0006, 0010 through 0016, 0019, 0049. Preserve native frame ownership and all live trigger behavior.
- **To record during apply:** none. The switch owns the replacement ADR.

## Review scope

Block only a concrete failure of requested behavior, harm from an in-scope actor in today's installation, or a regression from main. Name the category and steps. List other notes once, without fixes or repeat findings. Answer "what can we delete?" and identify unrequested work. No new table, job, lock, retry scheme, process, cache or flag to settle a finding. Stop and ask about cutting the cause or accepting risk. Prefer existing library settings. Independent model family only. At most two design rounds and three code rounds. After round one check only fixes and their effects. Escalate unresolved blockers together at the cap.
