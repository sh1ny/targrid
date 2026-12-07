# Map artwork ownership design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | The plan, candidate verifier, loader, store, pack tool and Map binding use the new interfaces. |
| T2 State | Yes | The change consolidates saved-check, available and unavailable states with independent install progress (`lib/application/runtime_map_artwork_controller.dart:57-69`). |
| T3 Concurrency | Yes | Map already fences asynchronous scene requests and can supersede an artwork handoff (`lib/application/map_controller.dart:254-281,798-835`). |
| T4 Boundaries | Yes | The app and pack tool will share a pure Dart interface. The manifest and receipt formats stay unchanged. |
| T5 Volume | No | The plan caps source and artwork closure paths; this change adds no growing work list (`lib/maps/runtime_artwork_plan.dart:351-359`). |
| T6 Risk | Yes | The store refuses unexpected paths and bytes that do not match a verified receipt (`lib/maps/runtime_artwork_store.dart:593-615`). |

TIER: FULL

## Context

The plan derives paths from floor art and raster dependencies. The candidate check compares the exact output keys and authorizes canonical substitution per source digest (`lib/maps/runtime_artwork_plan.dart:238-338`, `lib/maps/runtime_artwork_prepare.dart:113-135`). The store checks every file against the receipt and separately re-derives raster representation; it uses the release check to distinguish current from earlier (`lib/maps/runtime_artwork_store.dart:599-643,660-692`). The loader checks drawable paths against the manifest without opening artwork (`lib/maps/prepared_map_loader.dart:110-135`), while the pack tool repeats vector and raster path rules and checks derived bytes (`tool/maps/pack.dart:1703-1767,1862-1918`). Pillow supplies an independent pixel proof (`tool/maps/runtime_png_pins.dart:127-135`).

Map infers availability from two data flags. The artwork controller watches Map's generation counter and compares object identity to decide which leases to close (`lib/application/map_controller.dart:163-169`, `lib/application/runtime_map_artwork_controller.dart:236-251`). Settings assembles one row from four queries (`lib/ui/settings/map_artwork_settings.dart:55-89`). AppServices passes a callback over a field it assigns later (`lib/application/app_services.dart:93-113`). Marker refresh consumes pack metadata independently; AppServices rebinds marker geometry on artwork publications (`lib/application/app_services.dart:419-433`).

If a later verification finds no usable generation, the artwork controller can report unavailable while Map keeps the previously bound record and scene. The controller writes the failed resolution to availability but retains a lease for the record still in the pack (`lib/application/runtime_map_artwork_controller.dart:179-206,236-249`). The store can return no generation after rejecting the saved files (`lib/maps/runtime_artwork_store.dart:157-178`).

## Decisions

### D1. Derive and verify file identities once

- Choice: Create `lib/maps/artwork_output_closure.dart`, with no Flutter, disk or network dependencies. Derive entries from prepared map records, including which raster source generated each output and which entries a scene can draw. Keep the witness name in this module and import it in preparation. Apply original hashes and canonical substitutions through the same module. Validate canonical substitutions only on raster output and require each substitution to be used in the scope that supplied it. Do not select canonical bytes solely because the original digest has a canonical pin.
- Rejected: Share only a hash comparator. Each caller would still need to decide which tile, witness and vector paths to compare.
- Reversal cost: medium.
- Important: yes, implements the shared app/tool contract chosen in S1.
- Chosen by: user, through S1. The entry types and file name are local implementation choices.

The runtime release plan passes the released output table and PNG pins to the closure. It uses the closure's source identities for pin binding and keeps URL, carrier, full-grid and global-limit checks. A per-grid walk may still check coordinates and calibration where needed; it must not decide output names or substitutions. The candidate verifier compares scene/codec and exact path/hash contents against the plan closure with the admitted encodings applied.

The receipt uses its own recorded scene and digests for verification. Check both the file tree and the receipt's artwork closure, then compare against the release to classify it as current or earlier. When comparing against an earlier receipt, use that receipt's raster source data and recorded vector hashes, not the current release's pins. Keep the receipt seal, version, path, byte and read-time digest checks. No change to how a valid receipt is written.

The loader uses the manifest as its path authority and checks the drawable projection of the closure. That projection reads the paths named by drawable rows. It does not need source identities, a complete raster grid, or intermediate files; bundled fixture packs can contain one tile and no source table (`test/support/map_widget_harness.dart:275-279`). The runtime plan, receipt and pack validator use the full closure and keep their input and shape checks. The pack tool imports the closure for both compiled and uncompiled candidates. An uncompiled candidate still requires both SVG intermediates but has no `.vec` payload. Retain the tool's frozen-input, alpha-bounds and vector recompilation checks. Shared witnesses are deduplicated by original hash. Non-artwork outputs such as metadata and source evidence remain the tool's responsibility. The downloaded manifest writer uses original raster hashes, even when the working candidate was built using admitted canonical bytes. Leave the Pillow proof unchanged.

### D2. Report scene publication to the artwork owner

- Choice: Keep `RuntimeMapArtworkController` as the owner of the artwork it resolves and the status it publishes. Construct it before wiring production readers; it takes a map-binding function at startup rather than holding a MapController or watching its notifications. Map keeps its scene demand and its floor and view state. The binding reports acceptance synchronously with a scene or record publication, before consumers see the publication. Its future settles after the handoff so the owner can release the retired lease. Reject a superseded offer without replacing the bound status.
- Rejected: Transfer scene, floor and view ownership into the artwork module. That would move selection and demand fencing, which are outside the approved refactor. Also reject polling `MapController.artworkGeneration` or inspecting the pack to infer the handoff result.
- Reversal cost: medium.
- Important: yes, implements the availability and ownership contract chosen in S2.
- Chosen by: user, through S2. The handoff signature and wiring are local implementation choices.

Expose `statusFor(mapId)` as one snapshot of usable availability, pending saved check, saved verification failure and independent install progress. The bound availability answers `MapController.unavailable` and the Map and Settings display queries. It preserves the current treatment of an unloaded inventory and an unsupported selection. When `_requestScene` handles a pending replacement, it checks that offer's admission, not the bound status. With a viewport, a first install must load the offered scene before it can bind. Without a pending offer, scene load uses the bound source. A downloaded pack without a bound generation supplies no drawable art. Keep a bundled reader for bundled/offline fixture packs, with its eligibility policy outside MapController. Remove `PreparedMap.localArtwork` and the controller's checks of `downloadedArtwork` for drawing.

The artwork module owns the `local-map-art/<map>/<generation>/` syntax, routing and key lookup. The store uses the module's path helper to construct generation-local scene paths. The loader and renderer do not parse the namespace. The asset reader gets the configured bundle reader for non-local paths; unknown, malformed or retired local paths never fall back to it. Keep the store's per-read lease through the digest check. No reader resolves a local key until the artwork owner admits its generation.

Leave `artworkGeneration` only as the marker geometry publication signal for AppServices, not a lease signal. Status or artwork failure does not invalidate metadata, start a marker request or become a marker refresh error. Preserve the existing startup, prompt, Retry and shutdown behavior. Use the binding seam to test status and lease ordering without a database or native scene decode; retain widget checks for visible copy and controls.

### D3. Keep the drawn map when a saved check fails

- Choice: If resolution rejects saved artwork and finds no replacement for a bound map, keep the bound scene, status and lease. Report the verification failure separately in that map's status. Settings says "Previous map still available" and "Saved artwork did not pass verification." Each new local file read still checks the hash and refuses changed bytes. A later successful bind clears the kept-previous-map state. The saved-verification failure still follows each resolution's rejection result as it does today. A resolution that rejects one generation and binds another verified generation keeps that generation's usual label (for example "Earlier download available") with "Saved artwork did not pass verification." Show "Previous map still available" for a saved-check failure only while the kept scene has no verified replacement.
- Rejected: Mark the map unavailable in both views and clear its scene on verification failure. That would remove the map while the player is still using the already decoded scene.
- Reversal cost: low.
- Important: yes, changes the Settings label in this failure case.
- Chosen by: user, following Claude design review round 1.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Pack validation | Shared closure; independent Pillow check | Two path/hash implementations | Medium | Yes | User |
| S2 | Drawable status | Artwork owns it | Map infers it | Medium | Yes | User |
| S3 | Scope | Keep download and player behavior | Change the download or UI flow | Low | Yes | User |
| D1 | Closure interface | One derivation and representation check | Share only hash comparison | Medium | Yes | User |
| D2 | Artwork handoff | Explicit acceptance at publication | Move scene ownership or infer acceptance | Medium | Yes | User |
| D3 | Failed check of a bound map | Keep the scene and report failed saved verification | Clear the bound scene and mark it unavailable | Low | Yes | User |

## Assumptions

None.

## Carried constraints

- C1. Use canonical hashes only for admitted PNG representations. Kind: invariant. Destination: spec: specs/runtime-map-artwork/spec.md → Requirement: Artwork checks agree on the file inventory.
- C2. Keep the Pillow pixel proof independent. Kind: invariant. Destination: spec: specs/runtime-map-artwork/spec.md → Requirement: Artwork checks agree on the file inventory.
- C3. Keep Map and Settings on the same status, and keep marker refresh independent. Kind: invariant. Destination: spec: specs/runtime-map-artwork/spec.md → Requirement: Map and Settings agree on usable artwork.
- C4. Use only a verified generation's keyed byte source for its scene. Local keys never fall back to the bundle. Kind: invariant. Destination: doc comment: lib/application/runtime_map_artwork_controller.dart RuntimeMapArtworkController.readAsset.
- C5. Keep the original file hashes in the downloaded manifest even when a tool run materializes canonical bytes. Kind: invariant. Destination: doc comment: tool/maps/pack.dart writeDownloadedCandidate.
- C6. Assess a compatible earlier generation against its receipt before testing whether it also matches the current release. Kind: invariant. Destination: spec: specs/runtime-map-artwork/spec.md → Requirement: Artwork checks agree on the file inventory.
- C7. Keep the prior owner lease until the winning handoff completes. A rejected or superseded offer must not change the bound status. Kind: invariant. Destination: doc comment: lib/application/runtime_map_artwork_controller.dart RuntimeMapArtworkController.
- C8. The artwork revision signals marker geometry rebinds. It does not drive leases or availability. Kind: rejected alternative. Destination: doc comment: lib/application/map_controller.dart MapController.artworkGeneration.
- C9. An uncompiled candidate must carry both SVG intermediates, but no `.vec` payload. Kind: invariant. Destination: doc comment: lib/maps/artwork_output_closure.dart ArtworkOutputClosure.
- C10. When no replacement verifies, keep the already bound scene and report saved verification failure without authorizing changed bytes. Kind: invariant. Destination: spec: specs/runtime-map-artwork/spec.md → Requirement: Map and Settings agree on usable artwork.

## Diagrams (FULL)

### Modules and data

```mermaid
flowchart LR
  Record[Prepared map record] --> Closure[Pure artwork output closure]
  Pins[Hash authority and admitted representations] --> Closure
  Closure --> Plan[Runtime plan and candidate check]
  Closure --> Receipt[Installed receipt check]
  Closure --> Loader[Metadata loader]
  Closure --> Tool[Pack validator]
  Pillow[Independent Pillow proof] --> PngPins[Canonical PNG pins]
  PngPins --> Pins
```

### Availability

```mermaid
stateDiagram-v2
  [*] --> Unavailable
  Unavailable --> Checking: open saved maps
  Checking --> Unavailable: no verified source
  Checking --> Earlier: bind compatible earlier scene
  Checking --> Current: bind current scene
  Unavailable --> Current: bind committed download
  Earlier --> Current: bind replacement
  Earlier --> Earlier: replacement fails
  Earlier --> Earlier: saved check fails without replacement
  Current --> Current: saved check fails without replacement
  Unavailable --> Unavailable: download fails
```

### Handoff

```mermaid
sequenceDiagram
  participant S as Store
  participant A as Artwork owner
  participant M as Map binding
  S-->>A: Verified generation with lease
  A->>M: Offer generation and publication callback
  Note over A,M: Scene load uses admission of the offer, not bound status
  M->>A: Read pending generation bytes
  alt winning scene or offscreen record binds
    M->>A: Publish bound status before map listeners
    M-->>A: Handoff completes
    A->>S: Release old owner lease
  else failed or retired demand
    M-->>A: Offer rejected
    A->>S: Release unused lease
  end
```

## State & Ownership (FULL)

| State | Owner (sole writer) | Lifetime | Invalidation / rebuild | Authoritative copy |
|---|---|---|---|---|
| Release map pins and expected output closure | Release plan reads immutable controls | Active plan | Load a different release | Release manifest, source index and admitted PNG pins |
| Sealed receipt and published directory | Store writer | Until unleased and pruned | Publish atomically; verify on each resolution | Receipt and verified file bytes |
| Bound and offered generation handles | Artwork owner | Open profile, through handoff and read | Dispose rejected offer; retire previous source after acceptance | Owner's generation registry plus store reader leases |
| Per-map status and operation progress | Artwork owner | Open profile | Resolve one map, receive installer progress, reset transient progress on retry | One status per map |
| Viewport, selection, floor and scene demand | MapController | Open map session | Replace or dispose only current demand | MapController's current scene and geometry |
| Marker snapshot and mode | Live map data owner | Existing mode snapshot lifetime | Existing marker rebind/refresh rules | Marker data, not artwork status |

## Failure & Visibility (FULL)

| Component | Failure | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| Closure consumers | Missing, unexpected or mismatched output | Keep the prior verified map or pack; report the failing path or record | Yes, after fixing the input | Settings, Map metadata error, or CLI |
| Store | Invalid or interrupted generation | Resolve a verified current or earlier generation; never select staging | Yes, by retry or reopening | Settings if verification fails |
| Artwork owner | Binding rejects candidate or install stops | Keep the previous bound status. Retire only the rejected candidate and report the existing error | Yes, explicit retry | Map and Maps in Settings |
| Saved generation check | No replacement verifies and the bound generation's files failed verification | Keep the already bound scene and separately report the saved verification failure; refuse new reads of changed files | Yes, explicit retry | Maps in Settings; Map reports normal load errors if new scene demand cannot read bytes |
| Map binding | Stale asynchronous scene completes | Dispose stale decoded resources; only the winning demand can commit | Yes, subsequent demand is already fenced | No error for ordinary supersession |

## Resource Bounds (FULL)

| Queue / buffer / cache / transfer | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Release/source and output inventories | Existing 16,384 path cap and one supported-map inventory (`lib/maps/runtime_artwork_plan.dart:23,351-359`) | Reject oversized plan | None added | Still refuse oversized inventories |
| Install and files | Existing four in-flight requests, 8 MiB per body and 128 MiB per run; one preparation at a time; existing store tree and file limits (`openspec/architecture.md:174-176`, `lib/maps/runtime_artwork_store.dart:504-515,599-611`) | Stop or refuse before publication | Existing install deadline (`lib/maps/runtime_artwork_install.dart:83-86`) | No limit grows with input |
| Status and lease registry | One status and one bound lease per supported map, one offered generation while startup or install advances sequentially (`lib/application/runtime_map_artwork_controller.dart:74-84`, `lib/maps/runtime_artwork_install.dart:98-109,113-162`) | Replace or retire; share a repeated install | No new timeout | No queue of candidates or histories |
| Native resources | Existing 192 MiB accounted cache (`lib/maps/native_map_scene.dart:14-38`) | Evict unleased resources or refuse allocation | None added | Asset namespace still isolates old and new keys |

## Flow & State Gaps (FULL)

- A selected map keeps its bound source while a replacement is loaded. On viewport demand changes, only the winner publishes. If the player selects another map, the completed offscreen record can bind for later drawing without reusing the old viewport. Without a viewport, bind the record for later scene demand.
- Start-up verification and explicit install share one open operation. Install waits for startup before resolving new candidates. Do not notify Ready for a candidate that failed to bind.
- A failed saved check does not revoke a bound scene. This applies when no verified source can replace it. A later request for changed bytes still fails the store's digest check. If there is no bound scene, verification failure leaves the map unavailable.
- Shutdown invalidates Map demand before artwork closes. The artwork owner drains the pending install and outstanding retirements before closing the remaining generation leases. A file read already underway holds its own lease. A disposed controller publishes nothing.
- Restart sees only committed directories. Earlier compatible art stays usable while a different map is installing or an updated map fails. Marker refresh can finish first and keeps its active data when artwork binds.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why | Evidence that would change the call |
|---|---|---|---|
| Pure closure and hash application | Yes | Separate implementations can authorize different files for one release | None within this contract |
| Explicit scene acceptance and leased keys | Yes | A late scene completion could otherwise authorize the wrong generation or retire its files | None under asynchronous scene demand |
| Cache or receipt migration | No | The valid files, formats, limits and compatibility contract are unchanged | An owner-approved format upgrade |
| Parallel installs, retries or new watcher | No | Existing serial install and explicit retry meet the contract | A separate change to install behavior |

## Risks / Trade-offs

- Earlier receipts cannot be compared to only the current release. Check them against their own declared scene and verified bytes, then classify them against the release.
- Legacy fixture packs and uncompiled tool candidates exercise distinct projections. Preserve their existing validation roles and run the loader and tool tests as well as downloaded-pack reproduction.
- A publication callback can wake consumers before a handoff finishes. Update the bound status before Map notifies listeners; release the prior owner only after the winning handoff completes.

## ADRs

- In force: ADR-0033, ADR-0062 and ADR-0063. This design applies their reproduction, lease and local-only artwork rules.
- To record during apply: an ADR extending ADR-0062 and ADR-0063 to record the shared closure and artwork owner. Update the architecture's module and ownership rows with it. Formats and the publication lifecycle stay unchanged.
