# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | Scanner, service, worker and job, D1 |
| T2 State | Yes | Remove ticket ownership from admission through exit, D1 |
| T3 Concurrency | Yes | Worker messages and timers, D1 and D4 |
| T4 Boundaries | Yes | Remove an ABI and two packaged files, D3 |
| T5 Volume | No | No new queue or stored data. Reuse the inventory walk. |
| T6 Risk | Yes | Global input, process access and old installs, D3 and D5 |

TIER: FULL

## Context

See proposal.md for scope. ADR 0073, docs/adr/0073-screenshot-only-scanning.md:16-21, separates application cutover from physical deletion. The package still includes a callable hook and capture ABI, windows/capture/capture.h:105-164 and windows/CMakeLists.txt:104-113. Defend against breaking saved screenshot scans, dropping their only proof, leaving capture in sources or the bundle and publishing obsolete contracts. No change to recognition policy, screens, settings, saved data or user actions.

## Decisions

### D1: Remove the ticket path at both ends

- **Choice:** Keep the existing owned input, not a second transport. The service validates before admission and copies the input at submission, lib/data/vision/vision_service.dart:260-266,327-339. Delete the frame alternative in that file, lib/data/vision/vision_worker.dart:65-90,205-247 and lib/data/vision/vision_job.dart:111-134. Keep the image callback shape so jobs need not change. Make the wire image required. A waiting request can clear its reference on send. Keep cleanup for errors reading the clock, failed sends and failed result delivery. Preserve the weak references, generation fence, timeout and shutdown protocol. See test-map.md V.
- **Rejected:** A null registry, dead ticket type or always-refusing submit method would retain the dependency without a caller.
- **Reversal cost:** medium
- **Important:** no, private transport only.
- **Chosen by:** agent

### D2: Separate targeted replay from fixture recognition

- **Choice:** Remove both the recording replay and the older labeled runner that crops a targeted band and retries. The latter uses the old matcher even for full-client cases, test/qualification/inspection_corpus_test.dart:125-151,181-192. The two retained runs enter the screenshot processor at :309-313 and :448-452. Delete the wrapper that passes false and fold its private helper into the screenshot adapter with recovery still true, lib/application/recognition_matcher.dart:73-114,123-140. Keep the pure ranking API, fixture kinds, parser compatibility and historical timing reader. A fixture kind is not a request for pixels. See test-map.md R.
- **Rejected:** Reimplementing a cropper in the tests keeps the obsolete pipeline alive. Removing pure ranking or changing the frozen input format changes more than deletion requires.
- **Reversal cost:** medium
- **Important:** no, only retired developer tools lose a caller.
- **Chosen by:** agent

### D3: Extend two offline checks

- **Choice:** Reuse the source audit's lexical checks and reachable graph, test/data/capture/capture_source_audit_test.dart:28-102,291-325. Remove its data exceptions. Also inspect product source outside the graph. Use the existing inventory walk at tool/vision/check_bundle.dart:215-235. Dropping tool/vision/bundle_inventory.json:13-14 makes an old DLL unexpected. The walk currently ignores extra sidecars, so explicitly reject the retired sidecar basename at any depth, case-insensitively. Keep remaining bindings, pins and PE dependency checks. See test-map.md A and B for clean and contaminated cases. The standard file walk and existing tests suffice. No new dependency, binary scanner or workflow.
- **Rejected:** Testing only imports misses unused targets and runtime lookup. Testing only the package list misses a stale file copied into Release. A blanket ban on Windows messages breaks the app's own audio and recycle notifications, windows/runner/audio_channel.cpp:67 and windows/runner/recycle_channel.cpp:215.
- **Reversal cost:** low
- **Important:** yes, binds future packages to the absence of both files.
- **Chosen by:** user

### D4: Control the deadline in tests only

- **Choice:** The rig already supplies a fake counter, test/data/vision/inspection_job_test.dart:130-146. It does not control the independent Timer created before warm start, lib/data/vision/vision_service.dart:333-339. Use the existing test pattern from test/maps/support/runtime_artwork_fixture.dart:290-316. Scope a ZoneSpecification.createTimer override to synchronous submit, routing only the request deadline to a manual timer. Use the project's fake_async dependency, pubspec.yaml:37, for that timer alone. Do not put worker futures or ports in a fake microtask queue. Native completion cancels the timer normally. Leave close, unrelated timers, the outer hang guard and production time untouched. In deadline tests fire the timer explicitly after the held operation signals readiness. No dependency or production seam required.
- **Rejected:** Longer timeouts or retries still let machine speed change the recognition result. Freezing only QPC leaves the real timer armed.
- **Reversal cost:** low
- **Important:** no, test scheduling only.
- **Chosen by:** agent

### D5: Keep the installer policy

- **Choice:** No cleanup on update. Setup retains its AppId, per-user destination, recursive copy and read-only destination check, windows/installer/targrid.iss:32-42,61-63,73-100. The app opens a release page and cannot install updates, openspec/specs/release-awareness/spec.md:61-71. An in-place update from a version that installed the pair leaves two unused files. [Inno Setup's default is append](https://jrsoftware.org/inno-setup/documentation/topic_setup_uninstalllogmode.htm). With the [same AppId](https://jrsoftware.org/inno-setup/documentation/topic_setup_appid.htm), same install mode and folder and intact log, [uninstall reverses all installations, newest first](https://jrsoftware.org/inno-setup/documentation/topic_appendnotes.htm). This includes files installed only by the older version. Uninstall then reinstall for a clean directory, even after updating. A ZIP has no such log. Extract into a fresh folder and discard only the old program folder. Progress and settings live separately, docs/adr/0054-targrid-installs-and-stores-data-separately.md:14-16,24. Do not promise removal of manually copied files.
- **Rejected:** InstallDelete would change installation policy and risk deleting unrelated files. No changes to Setup or its tests.
- **Reversal cost:** low
- **Important:** yes, users need accurate upgrade instructions.
- **Chosen by:** user

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Scope | Delete inert path | Ship dormant hook | medium | yes | user |
| D1 | Input | Owned images | Dead tickets | medium | no | agent |
| D2 | Qualification | Keep screenshot runs | Recreate cropping | medium | no | agent |
| D3 | Audit | Extend existing checks | Graph or inventory alone | low | yes | user |
| D4 | Test time | Manual deadline | Larger budget | low | no | agent |
| D5 | Upgrades | Explain clean install | Automatic deletion | low | yes | user |

## Assumptions

None. Actual private comparison and built bundle results are acceptance checks, not presumed passes.

## Carried constraints

- **C1:** No global scan input, even outside the entry graph. Kind: invariant. Destination: spec: specs/scan-triggers/spec.md → Requirement: No global scan input
- **C2:** No window acquisition or capture loader. Kind: invariant. Destination: spec: specs/inspection-capture/spec.md → Requirement: No window acquisition
- **C3:** Neither retired file may ship, including a lone hash. Kind: invariant. Destination: spec: specs/release-bundle-integrity/spec.md → Requirement: Release inventory excludes capture files
- **C4:** Only owned image snapshots cross to vision. Kind: invariant. Destination: spec: specs/vision-worker/spec.md → Requirement: Requests take an owned image snapshot

## Diagrams (FULL)

T1. Product and package.

```mermaid
flowchart LR
  Intake --> Scanner --> VisionService --> Worker --> Job
  Release --> Inventory --> Packaging
```

T2. Request ownership after deletion.

```mermaid
stateDiagram-v2
  [*] --> Waiting: validated copy
  Waiting --> Sent: slot available
  Waiting --> [*]: discarded
  Sent --> [*]: reply or exit
```

T3. Publication and late replies.

```mermaid
sequenceDiagram
  Scanner->>Service: submit image
  Service->>Worker: snapshot and params
  alt current reply
    Worker-->>Service: result
    Service-->>Scanner: answer once
  else deadline first
    Service-->>Scanner: timeout
    Worker-->>Service: late reply discarded
  end
```

T4. Install boundary.

```mermaid
flowchart TD
  CheckedBundle --> ZIP
  CheckedBundle --> Setup
  Setup --> Fresh[No retired files]
  Setup --> Upgrade[Earlier files left unused]
  Upgrade --> Uninstall[Logged program files removed]
```

## State & Ownership (FULL)

| State | Owner (sole writer) | Lifetime | Invalidation / rebuild | Authoritative copy |
|---|---|---|---|---|
| Request slots and completion | Service | One request | Replace pending, invalidate, close or exit | Service generation and sequence |
| Copied image | Service then worker | Admission to discard or run | Clear reference on transfer or discard | Submitted snapshot |
| Templates and runtime | Worker | Warm worker | Close after drain | Worker memory |
| Installed program files | Setup | Until uninstall | Replace supplied files only | Setup log, not the user profile |

## Failure & Visibility (FULL)

| Component | Fails / dies mid-operation → | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| Admission | Bad descriptor or unsendable parameters | Typed invalid input, do not lose unrelated work | New valid request | Caller |
| Worker | Failure or exit | Job failure allows next job. Exit settles outstanding requests unavailable. | No automatic restart | Scanner |
| Build | Old file or target present | Reject, rebuild into clean output | Yes | Builder and CI |

## Resource Bounds (FULL)

| Queue / buffer / cache / transfer | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Worker | One active and one pending | Replace pending, never overlap | Existing 1.5 s deadline and 2 s drain, docs/adr/0073-screenshot-only-scanning.md:18 | Same slots, no second capture or worker |
| Audit | Current source and package tree | No extra pixel buffers | Offline gate | Linear in files and source bytes |

## Flow & State Gaps (FULL)

A superseded or invalidated request cannot publish later. A timeout does not free the native call for overlap. A crash before reply cannot strand a native frame because none is sent. Restart uses only new arrivals. A copied old DLL is inert, not a fallback. Build output is distinct from an installed directory.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why (harm nobody catches / expensive later) | Evidence that would change the call |
|---|---|---|---|
| Existing audit and inventory predicates | Extend | Detect dormant code and a stale hash before packaging | Equivalent platform check covering both |
| Test timer control | Test only | A slow warm start can mask a correct empty result | Existing deadline injection instead of Timer |
| Installer deletion or new loader | No | Neither needed for a clean new bundle | Separate installer decision |

## Risks / Trade-offs

Lexical checks are a regression guard, not a proof against intentionally hidden code. Pair them with inspection of target inputs, retained loaders and a clean, checked build. Keep raw historical logs separate from replay images. No recovery migration. A rollback must restore matching sources, tests and inventory together.

## ADRs

- **In force, constraining this change:** 0073 clause 6 already directs deletion. Preserve 0011 as amended, 0024 and 0026 hosted scope, 0025 and 0054 installer policy and 0040 FIR evidence.
- **To record during apply:** none. No edits to accepted ADRs.
