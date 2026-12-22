# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | yes | Intake serves Map and cleanup |
| T2 State | yes | Binding, observed files and active names |
| T3 Concurrency | yes | Watch, poll, manual read and recycle overlap |
| T4 Boundaries | yes | Files and asynchronous recycle calls |
| T5 Volume | yes | Folder size has no cap |
| T6 Risk | yes | Cleanup moves player files |

TIER: FULL

## Context

Scope: M15 change 2, as in proposal S1. One folder owner checks completeness, delivers each arrival once in order and protects reads from cleanup. Map keeps newest-only behavior. No player workflow changes.

Who we defend against: nobody hostile. Handle unfinished writes, bursts, disappearing files, repeated or lost notifications and Targrid's own cleanup racing a read.

Not building: screenshot item scanning, a scan input interface, OCR changes, trader standing, removal of hooks, hotkeys or window capture, UI or settings changes, locks against other programs, staging or persistent holds.

Today bind stamps baseline files and advances a watermark (`lib/data/screenshot_directory_watcher.dart:166-171`). Stable reads check size, stamps and length and update shared stamps (`lib/data/screenshot_directory_watcher.dart:347-395`). Watch scans collapse content to one result (`lib/data/screenshot_directory_watcher.dart:484-508`); explicit reads also mark content seen (`lib/data/screenshot_directory_watcher.dart:548-556`). Map gates watched evidence by context (`lib/application/map_session_controller.dart:274-288`). Cleanup gets its folder from Map and lists separately (`lib/application/app_services.dart:142-148`), claims before dispatch and can time out before the original reply (`lib/application/screenshot_cleanup_controller.dart:212-266`).

## Decisions

### D1: One intake per app

- **Choice:** AppServices creates one ScreenshotIntake around the existing watcher and lister. Move screenshot setting resolution, discovery, binding revision, change tracking and cleanup path resolution from Map into intake. Keep settings dependencies in application, IO in data. Map subscribes before initial bind and forwards binding/status for its callers. Cleanup asks intake for a fresh absolute folder and its direct metadata, not the last watch path. Preserve the setting change guard (`lib/application/map_session_controller.dart:232-264`) and lister's per-entry skip (`lib/data/screenshot_folder_lister.dart:33-56`). Retain the pure picker and runner. Close once after detaching consumers; cancel timer/watch and await outstanding reads and binds. Update fixtures and the write audit for every moved source (`test/data/screenshot_write_audit_test.dart:6-7`).
- **Rejected:** A second watcher for each reader would re-read the folder and race cleanup.
- **Reversal cost:** medium
- **Important:** yes, shared ownership specified in S1.
- **Chosen by:** user

### D2: Deliver successful observations, not notifications

- **Choice:** Keep serialized scans, coalesced wakeups and periodic polling. Bind silently stamps direct image files without reading the archive. An initially missing folder has an empty baseline. If the bind listing fails for any other reason, the first successful listing becomes the silent baseline and Map receives its maximum key then. Reconcile a sorted listing on every scan. Use the existing size/modified/changed stamp as a fast path; a dirty hint also triggers checking. Ignore dirty-only repeats of an unchanged baseline stamp. Only a successful watch read commits a new stamp and content ID. Compare digest to the last delivered value at that path, not across paths. Remove absent paths on successful listings only. A changed stamp after baseline is a candidate: no baseline bytes are available for comparison. An unobservable rewrite with identical stamps and no event cannot be distinguished. A rename to another path is a new arrival; Map still suppresses duplicate content.
- **Rejected:** Global content identity loses two separate saves of identical pixels. Waiting for the oldest unfinished file blocks every later one.
- **Reversal cost:** medium
- **Important:** yes, defines the ordered feed requested for change 3.
- **Chosen by:** agent

Completeness means the stable-file check, not successful image decoding: nonempty, at most 64 MiB, unchanged regular-file stamp over the existing stability interval and through the read, byte count matches. No new decoder. Leave failed candidates eligible on the next reconciliation, including a dirty same-stamp read that failed. Do not retry inside a scan. A disappearing entry does not invalidate its neighbors. Preserve status precedence, polling fallback, sticky newest-file errors and last successful read time. Explicit Read Latest uses the same checks but never advances watch stamps or consumes dirty hints. Recheck generation after awaits and synchronous callbacks. Rebind invalidates prior delivery immediately.

**Contract for change 3.** Subscribe before binding. Intake calls active listeners synchronously on the application isolate with one arrival at a time (SavedScreenshot path, modified time, content ID and shared read-only bytes, plus `retain()`), then signals scan end. No replay. Order is successful scan order, ascending `(modifiedAt, path)` within a scan. A late stable file appears later, without rewinding. Only observable versions that survive to a stable read qualify. Acquire a hold synchronously during delivery if work will continue asynchronously; release in `finally` on every outcome, including abandoned work. No promise of async completion order, protection from external writers, or recovery after restart. No Scanner consumer or queue here.

### D3: Map reduces one pass

- **Choice:** Give Map the baseline maximum key when the baseline is established, then each arrival and scan end. Move binding-wide known digests and watermark there. Record every observed digest, including rejected older candidates. Keep only the last novel candidate at or above the watermark per scan. At scan end advance the watermark and run the existing context gate and active/latest-pending logic once. Explicit success records its digest and raises but never lowers the watermark even when manually reading older evidence. Reset selection on binding change, not raid change. Map works from bytes and needs no further file access.
- **Rejected:** Sending each arrival straight to Map starts recognition on the first frame of a burst.
- **Reversal cost:** low
- **Important:** no, preserves the existing policy.
- **Chosen by:** agent

### D4: Exclude reads and moves in both directions

- **Choice:** Intake owns one in-memory collection keyed by case-folded game basename on Windows (exact elsewhere). Use positive reader counts or a moving marker. Basenames conservatively cover junctions and rebinding without identity checks. An unrelated folder with an identical name can briefly conflict. No per-file operating system lock. Enter before the stability wait on both paths. Keep the read through synchronous delivery; `retain()` adds a separately releasable count during that callback only. Release each count once, including exceptions and stale completions. Never clear live entries on rebind.
- **Rejected:** An `isReading` check alone lets a read start after a batch is submitted. Waiting for readers would stall unrelated cleanup.
- **Reversal cost:** medium
- **Important:** yes, implements the owner's in-process hold boundary.
- **Chosen by:** agent

After the durable claim and normal dispatch gates, synchronously exclude held names from each slice of at most 64, count them as not moved, mark remaining names moving and invoke the port without yielding. Skip empty slices. Use submitted length for reply, error and timeout counts and original slice end for untouched names. No retries. Bind marker release to settlement of the original future (also release on synchronous throw), not a timeout wrapper, cancellation request or controller disposal. A never-drained call keeps at most one batch excluded until exit. A moving name yields not-ready for manual read and remains eligible for a later watch pass. This refusal is returned to the caller only: it neither records a newest-file issue nor changes the input status. Other names proceed. No changes to native calls, claim, cancellation or existing result vocabulary.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Scope | Intake only | Scanner now | medium | yes | user |
| D1 | Ownership | Shared intake | Separate watchers | medium | yes | user |
| D2 | Delivery | Stable paths in scan order | Global hash filter | medium | yes | agent |
| D3 | Map | Reduce at scan end | Process every frame | low | no | agent |
| D4 | Cleanup | Count readers and mark submitted names | One-way check | medium | yes | agent |

## Assumptions

None.

## Carried constraints

- **C1:** Read holds coordinate Targrid only. No staging, file lock or durable hold. Kind: invariant. Destination: ADR 0072
- **C2:** Manual reads never consume ordered arrivals. Kind: invariant. Destination: spec: specs/screenshot-intake/spec.md → Requirement: Ordered stable arrivals
- **C3:** Retain only during synchronous delivery and release once after use. Kind: invariant. Destination: doc comment: lib/application/screenshot_intake.dart ScreenshotArrival.retain
- **C4:** Newest-only selection belongs to Map. Kind: invariant. Destination: spec: specs/screenshot-intake/spec.md → Requirement: Map selects newest evidence
- **C5:** A cancellation request is not a drained move. Kind: invariant. Destination: spec: specs/screenshot-cleanup/spec.md → Requirement: Active reads exclude recycling

## Diagrams (FULL)

T1
```mermaid
flowchart LR
  Services --> Intake
  Intake --> Watcher
  Intake --> Lister
  Intake --> Map
  Cleanup --> Intake
  Cleanup --> RecyclePort
```

T2
```mermaid
stateDiagram-v2
  Free --> Reading: first read
  Reading --> Reading: retain or partial release
  Reading --> Free: last release
  Free --> Moving: submit
  Moving --> Free: original call settles
```

T3
```mermaid
sequenceDiagram
  Intake->>Reader: stable bytes under hold
  Reader->>Intake: retain
  Intake->>Intake: release delivery count
  Cleanup->>Intake: submit candidates
  Intake-->>Cleanup: omit retained name
  Reader->>Intake: release
```

T4
```mermaid
flowchart LR
  Folder -->|stamps and bytes| Intake
  Intake -->|metadata| Picker
  Picker -->|candidates| Cleanup
  Cleanup -->|unheld names| Runner
  Runner -->|per file veto| Bin
```

## State & Ownership (FULL)

| State | Owner (sole writer) | Lifetime | Invalidation / rebuild | Authoritative copy |
|---|---|---|---|---|
| Folder revision and resolution | Intake | binding | setting change | current resolution |
| Watch, timer, generation, pending scan, stamps, dirty paths, hashes and status | intake watcher | binding | rebind, reconcile present paths | watcher fields |
| Candidate, known hashes, watermark | Map | binding | scan end drops candidate, rebind resets all | Map fields |
| Reader counts and moving names | Intake | operation | release or settlement | shared collection |
| Queue and totals | Cleanup | process | drain or dispose | controller |
| Raid claim | database | durable | unchanged | original start key |

## Failure & Visibility (FULL)

| Component | Fails / dies mid-operation → | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| Watch or file IO | no unstable delivery | reconcile on poll | yes | existing status and diagnostics for folder/latest failures |
| Map | stale work discarded | next current evidence | no replay | Map keeps current state |
| Cleanup | claim fails or port stalls | existing failure, cancellation and unavailable paths | no | existing result line |
| Process | volatile holds lost | new baseline and durable claims | no raid replay | player sees files left in folder |

## Resource Bounds (FULL)

| Queue / buffer / cache / transfer | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Listing, stamps, path hashes, dirty hints | no count cap, folder plus hints between scans | reconcile and discard absent hints | none | linear metadata, sorting O(n log n), no baseline hashes |
| Map known hashes | distinct contents this binding, uncapped to suppress copies | clear on rebind | none | linear hashes, no image history |
| Watch work and bytes | one scan plus pending bit, one read per serialized operation, 64 MiB per file | skip oversize, emit individually | none | longer passes, no burst-sized byte list |
| Manual reads and binds | caller-driven, uncapped | fence obsolete requests | none | more futures, old IO may finish after rebind |
| Map images | one candidate, active and latest pending | replace pending | none added | constant slots |
| Holds | live readers plus 64 submitted names | remove on release | no expiry | proportional to actual overlap |
| Cleanup | four waiting raids, one active listing, one batch | skip excess | existing backstop and cancel wait | slower drain, same queue cap |

## Flow & State Gaps (FULL)

D2 defines late arrivals and snapshot limits. D4 covers both race orders, partial batches and late replies. Restart does not reconstruct readers or repeat claimed work.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why (harm nobody catches / expensive later) | Evidence that would change the call |
|---|---|---|---|
| Scan boundary | yes | Map otherwise starts intermediate work | Map accepts every arrival |
| Shared active names | yes | Cleanup and reads can overlap in either order | No file moves |
| Persistent queue or external lock | no | Neither replay nor hostile writers in scope | Different owner contract |

## Risks / Trade-offs

A paused writer can look stable. The check proves a consistent read, not format validity. A later observable write is checked again. Holding a name can leave a file behind, safer than moving it during use.

## ADRs

- **In force, constraining this change:** 0029, 0048, 0049.
- **To record during apply:** ADR 0072 (next free number if occupied), superseding only the coordination clause of 0049. Preserve accepted same-name replacement risk, junction behavior and no identity locking or staging. Index it and update ownership and bounds in openspec/architecture.md.

## Size and review rules

One PR: 9 tasks, 3 groups, one new and one changed capability. Estimate 32 KB handwritten source, 28 KB tests, 0 generated, 27 KB planning including ADR and index, 87 KB total, about 40,000 pre-ship prompt tokens. Stop and report at 1.5 times estimate or a size limit. Split into independently mergeable PRs for owner choice, never waive.

Review scope comes first. Block only a concrete violation of the brief/spec, harm by a named case in today's install, or regression from main. Name the category and steps. List other notes once, never fix or raise again here. Tests opening prose are a blocking rule violation. No new table, job, lock, retry scheme, process, cache or flag to close a finding. Prefer existing library settings. Stop and ask the coordinator if more machinery is needed, including options to cut the cause or accept risk. Different model families only. Design review gets two rounds, code review three. From round two check only fixes and their effects. At the cap send open blockers as one owner question, no extra round. Design review answers “what can we delete?” and names unasked work.
