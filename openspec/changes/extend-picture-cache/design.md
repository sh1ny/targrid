# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | Normalization feeds the catalog; `AppServices` creates and opens the cache, which owns database and HTTP calls (`lib/data/catalog_normalizer.dart:470-477`, `lib/application/app_services.dart:386-405`, `lib/application/item_icon_cache.dart:137-142,356-364`). |
| T2 State | Yes | Picture kind becomes part of the durable cache identity; one in-memory deadline gates new requests. |
| T3 Concurrency | Yes | The cache runs a FIFO of async downloads and settles successes on its write queue (`lib/application/item_icon_cache.dart:337-353,390-402`). |
| T4 Boundaries | Yes | Optional catalog fields, a versioned database migration, and requests to the existing external host. |
| T5 Volume | Yes | Each cache row has the ID as its primary key; the disk rule counts recorded file bytes, not IDs (`lib/data/database.dart:81-94`, `lib/application/item_icon_cache.dart:568-575`). |
| T6 Risk | Yes | Remote URL admission and a migration in the shared player database. |

TIER: FULL

## Context

- Branch gate: the owner approved reusing the clean Orca branch instead of switching to `main` and creating it again (sh1ny/specwright#258). The repo-local planning root is this worktree. Pinned `sw` 0.39.1 reported interface 3; `vcs state` reported `feat/extend-picture-cache` clean. After `vcs fetch-main` as KintsugiBot, HEAD and `origin/main` were both `a1d739ff05e137b9aea97dc6230ad573ae06b3b4`, with zero commits on either side. Neither main ref had an archive for this change.
- The existing refresh already passes both datasets to the progress parser (`lib/data/catalog_normalizer.dart:470-477`). The parser does not copy `taskImageLink` or trader `imageLink` (`packages/targrid_progress/lib/src/parse_progress_catalog.dart:154-190,229-246`). The proposal's link counts refer to the top-level task and trader rows in `assets/maps/versions/6023bcbc2752bbe6581df7f37ef7602eb555bda29373c7ce138dd08be332c7f5/evidence/quests/tasks.json:1` and `assets/maps/versions/6023bcbc2752bbe6581df7f37ef7602eb555bda29373c7ce138dd08be332c7f5/evidence/quests/traders.json:1`, not nested reward item artwork.
- Item URLs are checked during normalization and restore (`lib/data/catalog_normalizer.dart:129`, `lib/domain/catalog.dart:120,130-152`). The HTTP client distinguishes transport, timeout and response failures, but does not yet distinguish failure before and after headers (`lib/data/item_icon_client.dart:52-59,123-152`). The cache applies the same per-link wait to all failed GETs (`lib/application/item_icon_cache.dart:389-394,467-483`).
- Targrid already stores icons in `item-icons` and uses hashes of the item ID and bytes for the filename (`lib/data/local_paths.dart:24-26`, `lib/application/item_icon_cache.dart:606-610`). At open it checks that each row names an unprefixed item file, then removes unrecorded files (`lib/application/item_icon_cache.dart:63,143-160`). The item table dates to schema 3; the current database is schema 13 (`lib/data/database.dart:338-344,360-361`).
- The cache frees an item GET's slot on response before queuing the successful body for storage (`lib/application/item_icon_cache.dart:372-374,398-402`).
- Quest corrections copy current official facts through the task's stored form; provisional tasks start with an explicit set of fields (`lib/data/quest_corrections.dart:308-330`).

## Decisions

### D1: Keep the links in the existing progress catalog

- **Choice:** Add optional `portraitLink` to `CatalogTraderLevels` and `pictureLink` to `CatalogTask`. Retain the source fields with a single pure Dart allowlist shared by item and progress normalization, restore and request admission. Carry the quest picture through the shared-objective copy and the existing corrected quest view. No correction can supply a picture.
- **Rejected:** A separate image index, or deriving URLs from IDs. Either would invent a second source of picture links. Keeping only raw source text would require parsing it on offline reads.
- **Reversal cost:** Low. Optional fields require no catalog version change.
- **Important:** Yes, binds the two later Quests changes to the applied mode's catalog.
- **Chosen by:** Agent.

### D2: Extend the existing cache and keep its item files

- **Choice:** One `PictureCache` behind `AppServices`. Its current item callers keep the same acquire and no-download read behavior. Add typed acquire methods for a catalog trader and a catalog task so the later views need neither an HTTP client nor a raw-URL entry point. Within the cache use `(kind, record ID)` for requests, leases and rows, and require the exact link for a file hit. Schema 14 transactionally copies old rows as item records into the typed table, then drops the old table. It leaves files and the `item-icons` path alone. Give newly supported kinds distinct filename prefixes and validate each stored filename against its own kind before the sweep; existing item names stay byte-for-byte identical.
- **Rejected:** A second cache per kind would repeat leases, storage and request limits. Encoding new keys into the old raw item-ID space fails when an existing raw ID equals an encoded key.
- **Reversal cost:** Medium. Reversing the table change needs another migration; all picture bytes remain replaceable.
- **Important:** Yes, fixes the shared interface and durable cache identity.
- **Chosen by:** Agent.

### D3: Gate only new GETs on a pre-header connection failure

- **Choice:** Keep the 60-second pause defined in the delta in memory in the cache. Distinguish before-header transport/timeout from other failures in the client. Before releasing the first failed request's slot, set the pause and discard queued operations that have not sent a GET. Keep their live leases and any ready files. Mark a skipped entry as needing another acquisition so a release or completion cannot start its GET after the deadline. Let sent requests finish. A later acquisition after the pause can retry a skipped picture; a real failure still sets the existing per-link wait. An item frees its FIFO slot on response as before. Only non-item responses carrying bytes keep the slot until the serialized storage operation finishes.
- **Rejected:** Persisting the shared deadline or retrying all live leases on a timer adds activity and state when nothing new is shown. Treating every status or truncated body as offline would block working links on a reachable host.
- **Reversal cost:** Low. The window is an in-memory policy.
- **Important:** Yes, changes when an item icon can first download.
- **Chosen by:** Agent.

### D4: New pictures share only the item cache's unused space

- **Choice:** Use the existing disk and response limits for all kinds. Plan eviction against recorded bytes before admitting new storage. A non-item write can evict only unheld non-item pictures, least recently shown first. When an item needs space, reclaim non-item bytes first, held last, and otherwise run the same item eviction as before. If a non-item body cannot fit, retain all old files and record the usual 24-hour wait for that link before settling it. This prevents a live lease from starting a replacement GET immediately. It never sets the shared pause. After writing the new file, choose victims from the current holds and hide non-item victims' file fields in the in-memory index in the same synchronous step, before awaiting the transaction. A later acquisition sees no cached file and follows the normal request rules. If the body no longer fits, delete the new file and apply the 24-hour wait. If the transaction fails, restore the hidden files in the index. Update the new row and the victim rows together; remove unreferenced files after commit. A non-item victim with an active per-link wait keeps its row and wait with the file fields cleared; other victim rows are deleted.
- **Rejected:** An undifferentiated LRU would let opening Quests evict installed item icons. Separate full quotas would increase the disk cap or reduce the current item allocation.
- **Reversal cost:** Low. The cache owns eviction; present and future callers release holds the same way.
- **Important:** Yes, preserves existing icons and sets the amount of storage available to later views.
- **Chosen by:** Agent.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | What ships in M14 change 2 | Shared cache, existing host, no new display | Extra host or UI work | Medium | Yes | User |
| S2 | Existing item icons | Preserve files and behavior except the offline wait | Reset or change item icons | High | Yes | User |
| D1 | Link source | Optional fields on existing applied-mode records | Separate index or guessed URLs | Low | Yes | Agent |
| D2 | Cache identity and upgrade | One typed cache; copy metadata, retain files | Per-kind caches or encoded raw item IDs | Medium | Yes | Agent |
| D3 | Shared pause | First pre-header failure pauses new requests; no timer | Broader, persistent or timed retry | Low | Yes | Agent |
| D4 | Disk budget | One cap; protect held pictures from non-item writes and protect item icons first | Common LRU or separate quotas | Low | Yes | Agent |

## Assumptions

None. The frozen inputs prove the wire fields and hosts; they do not prove the byte sizes of the live artwork. An oversized asset uses the normal missing-picture result.

## Carried constraints

- **C1:** Future views request pictures from the applied mode's catalog records, not guessed URLs, additional endpoints or correction files. Kind, record ID and link govern the returned file. Kind: invariant. Destination: ADR 0069.
- **C2:** Adding picture consumers cannot displace item icons by writing portraits or quest pictures. The legacy folder and item filenames must stay usable. Kind: invariant. Destination: ADR 0069.
- **C3:** Skipping a GET during the shared pause sets no per-link wait and schedules no retry. Kind: invariant. Destination: spec: specs/item-icons/spec.md → Requirement: Pictures share a connection backoff.
- **C4:** This change adds no visibility binding for trader or quest pictures. Update the picture credits and rights notice when the first new kinds are displayed. Kind: deliberate gap. Destination: ADR 0069.
- **C5:** Do not give the new picture kinds independent request or disk budgets. Kind: rejected alternative. Destination: ADR 0069.
- **C6:** A non-item response with a body keeps its request slot until its storage operation finishes; an item response frees its slot immediately. Do not unify the two rules: the first bounds buffered bodies and the second preserves item download timing. Kind: invariant. Destination: ADR 0069.

## Diagrams (FULL)

T1: request and storage owners.

```mermaid
flowchart LR
Catalog[Applied catalog records] --> Shown[Shown item or future quest consumer]
Shown -->|Lease| Cache[Picture cache]
Cache --> Fetch[Bounded picture client]
Fetch --> Host[assets.tarkov.dev]
Cache --> Metadata[Drift rows]
Cache --> Files[Profile files]
```

T2: one connection gate per open cache.

```mermaid
stateDiagram-v2
[*] --> Eligible
Eligible --> Paused: Pre-header connection failure
Paused --> Paused: Another outstanding result before deadline
Paused --> Eligible: Next admission at or after deadline
```

T3: a failure does not consume any queued picture's wait.

```mermaid
sequenceDiagram
participant View
participant Cache
participant Client
View->>Cache: Acquire A and B
Cache->>Client: Send A; B waits for a slot
Client-->>Cache: A fails before HTTP headers
Cache->>Cache: Set deadline; detach B's unsent operation
Cache-->>View: Keep B's matching file or missing-picture result
View->>Cache: Acquire B again after deadline
Cache->>Client: Send B if eligible
```

T4: installed cache migration.

```mermaid
flowchart LR
Old[Schema 13 item icon row] -->|Copy with item kind| New[Schema 14 picture row]
Old --> File[Existing hashed item file]
New --> File
```

## State & Ownership (FULL)

| State | Owner (sole writer) | Lifetime | Invalidation / rebuild | Authoritative copy |
|---|---|---|---|---|
| Optional links | Catalog normalizer; catalog store publishes it | Per mode, per snapshot | Fresh valid refresh replaces projection; restore repeats allowlist | Validated snapshot |
| Picture rows and named files | Picture cache; database migration only writes during schema upgrade | Profile | Changed link, missing or unreadable file, budget eviction, or replacement | Row admits the exact link and names the file |
| Active leases and their operation | Picture cache | Until last release and any sent operation unwinds | Release or superseding link fences stale results | Cache's in-memory entry |
| Shared deadline | Picture cache | App run | Admission reads clock; no wakeup scheduled | Cache's in-memory timestamp |
| Transport cancellation and deadline signal | Picture client | One GET | Dispose on result; cache holds concurrency slot until settled transport | Request's result and abort signal |

## Failure & Visibility (FULL)

| Module | Fails or dies mid-operation | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| Catalog normalization or restore | Bad optional picture URL | Drop only that field; preserve other facts | Next ordinary refresh | Missing picture; no new warning |
| Request | Before-header connection error or timeout | Shared deadline plus per-link wait for that request only | Later eligible show; no timer | Existing fallback or cached file |
| Request | Bad status/body, redirect, or timeout after headers | Existing per-link wait; leave good file | After wait or link change | Existing fallback or cached file |
| Cache file or row | Write, commit or cleanup fails | Keep last committed matching file. Sweep unrecorded files next open; share no connection wait | Same per-link failure handling as an icon local save error | Existing fallback or cached file; startup cache-open failure is logged |
| Storage admission | Non-item body cannot fit without an ineligible eviction | Keep old files and record the link's 24-hour wait, without the shared pause | Later show after the wait or after a link change | Missing picture or previous matching file |
| Database upgrade | Interrupted before commit | Transaction rolls back metadata; touches no artwork files | Next open | Existing database failure handling |

## Resource Bounds (FULL)

| Queue / buffer / cache / transfer | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Sent work and body buffers | Four GETs; cap in `All pictures use the same download limits` | Queue admitted requests; reject oversized content before retaining excess bytes | One 15-second deadline including headers and body | Same cap and one FIFO, not one per kind |
| Live entries and FIFO | One operation per requested kind and ID; bounded by live holds plus currently settling work | Last release drops unsent work. The pause detaches unsent work. No bulk consumer or prefetch | No queue timer | Work scales with shown records rather than total catalog size; later list views must lease only shown rows |
| Settling bodies | At most four buffered non-item responses awaiting admission or write; each keeps its FIFO slot | With all slots reserved, start no GET until a slot frees | Network deadline ends at response; no retry on storage stall | A slow disk cannot accumulate new kinds' result buffers. Existing item results still free their slot on response; their write backlog can grow only with distinct shown items |
| Stored pictures | One shared 64 MiB recorded-file budget; at most one temporary file being written | Evict per D4; the cleanup sweep removes strays after a crash or file-delete error | None | Same cap; fresh portraits and quest pictures may not fit |
| Catalog and cache metadata | Add two optional fields; one row per stored or failed picture identity, never one per show or attempt | Existing endpoint byte caps apply. Cache failure-only rows have the existing item cache lifecycle | Catalog settings unchanged | Metadata can grow with distinct catalog IDs shown over successive catalogs. Do not copy the history or create rows for skipped GETs |

## Flow & State Gaps (FULL)

- A failure sets the shared deadline before any queue pump can start another GET. Cancellation wins if no consumer is left. Later overlapping failures can set their own per-link waits but do not extend an active shared deadline. A success that started earlier does not clear it. A release after the pause does not resume a skipped request.
- An outstanding request can only publish a file to leases for that same identity and link. A cache miss or changed link gets no old file. A missing file admitted for revalidation is checked again after a 304. A consumer releasing during a notification must not keep an unsent operation alive.
- Write, flush and rename before committing the new row. Replacements and budget victims are deleted after the row change commits. An interrupted write or deletion leaves at most unreferenced bytes; no lease can use them, and startup sweeps them before accepting leases.
- Upgrade from versions before schema 3 creates the new table with no legacy copy. Upgrades from 3–13 copy rows once, keep all timestamps and validators, and do not rerun the source-rank conversion for schema 13. A migrated icon's link and path still decide whether the existing file is available.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why | Evidence that would change the call |
|---|---|---|---|
| Shared URL admission and typed cache identity | Yes | Runtime downloads from untrusted catalog data and mixed IDs cross the network and storage interfaces | A different approved asset source would need its own decision |
| Transactional table upgrade | Yes | Existing icons must work on the first offline open after upgrade | None within this change |
| Deadline and unsent queue drop | Yes | Handling each connection failure per link alone sends another request for every uncached picture shown | None within this change |
| Atomic row change for write and victims | Yes | If eviction and insertion commit separately, a row write followed by an eviction failure can exceed the budget | A different storage engine with the same atomicity |
| Per-link wait when a body cannot fit | Yes | If settling merely discards the body, the still-held picture immediately asks again (`lib/application/item_icon_cache.dart:275-282,496-500`) | None within this change |
| Background retry, prefetch, synthesized URLs | No | Each can send a request without a new show or accepted source link | Requires a new scope and privacy decision |
| Asset probes, size tiers and picture-specific clients | No | Same client can apply the current cap without another request | Review only if actual display work establishes a coverage problem |

## Risks / Trade-offs

- If item icons use the full budget, a new quest picture may not be retained. That is preferable to evicting installed item icons or increasing disk use.
- Asset hosting may fail independently of catalog downloads. The cache does not pause catalog, map artwork or release checks.
- Header-stage timeouts count as connection failures; a timeout while reading a body does not. Fake HTTP and a fake clock cover the difference without a live call.

## ADRs

- **In force, constraining this change:** ADR-0003 for the shared SQLite store and downgrade refusal; ADR-0022 for item cache rules; ADR-0057 and ADR-0068 for the corrected, applied-mode quest catalog; ADR-0061 for catalog endpoint and snapshot compatibility.
- **To record during apply:** ADR-0069, amending ADR-0022 only for the added kinds, shared connection pause, storage identity, request-slot retention, and combined budget with its eviction order. Keep the existing ADR unchanged and index the amendment.
