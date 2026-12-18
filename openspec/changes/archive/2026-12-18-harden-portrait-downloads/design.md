# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components (new component, or 3+ with directed relationships) | no | Two existing components change: `PictureClient` and `PictureCache`. The header reader is a pure function in the client's library. |
| T2 State (persistent state, caches, 3+ state machine) | yes | The picture cache's rows and files; a stored file can now be refused, and a 304 can now record a failure. |
| T3 Concurrency (background work, workers/isolates, async, retries) | yes | The request queue and the per-item op lifecycle decide when a GET is sent again. Finding 2 is a retry without backoff. |
| T4 Boundaries (data format, migration, shared interface, IPC, external) | yes | Untrusted image headers from an external server (PNG, WebP, JPEG). |
| T5 Volume (grows without a fixed bound) | yes | Finding 2 is a request loop with no bound; the fix must bound it. |
| T6 Risk (security, money, data loss, unrecoverable user data) | yes | Both findings are security findings (memory exhaustion, request flood). |

TIER: FULL

## Context

Proposal.md gives both findings. What the approach depends on:

- The client caps a body at `maxBytes` by declared and streamed length, then checks only the format signature and end marker before returning `IconFetched` (`lib/data/picture_client.dart:187-204`). `IconFormat.sniff` reads the signature (`lib/data/picture_client.dart:21-27`) and `IconFormat.isComplete` the RIFF size or end marker (`lib/data/picture_client.dart:34-41`). Nothing reads the width, height or frame count.
- The client returns `IconNotModified` for every 304, before any other status check (`lib/data/picture_client.dart:178`). It sends `If-None-Match` only when the caller passes an etag (`lib/data/picture_client.dart:145`), and returns the response's `ETag`, which may be absent (`lib/data/picture_client.dart:204`).
- The cache passes the row's etag when a matching file is recorded and null when it is missing (`lib/application/picture_cache.dart:321-329`). The stored etag can itself be null (`lib/application/picture_cache.dart:619-628`). So a null op etag means only that no validator was sent; a matching file may still be recorded.
- On `IconNotModified` the cache settles (`lib/application/picture_cache.dart:458-460`) through `_validated` (`:556-557`). `_validated` returns without recording anything when no matching file is recorded (`:576-579`). `_settle`'s `finally` then drives the item again (`:561-566`), and `_drive` finds it missing and not waiting (`:270-274`, `:321-329`) and starts the same GET at once. Only `_recordFailure` sets a wait (`:528-543`), which the failure branch calls (`:449-454`).
- `_drive` sends nothing while the item waits or the shared pause is active; during a pause it marks the item as needing a new show (`lib/application/picture_cache.dart:321-328`). `_withoutFile` keeps a row's failure wait (`lib/application/picture_cache.dart:75-80`).
- `_viewFor` turns a row into `ReadyPicture` whenever a file name is recorded for the link (`lib/application/picture_cache.dart:287-293`), and `_publish` sends that view to every lease (`:295-300`). Three paths reach it: a lease acquire after `_checkFile` (`:240`), which resets a row whose file cannot be read (`:342-349`, `:355-367`); `peek`, which only checks that the file exists (`:193-209`); and the eviction rollback, which restores a hidden row and publishes it without `_checkFile` (`:663-674`).
- `_load` checks stored names against the name pattern, not file length or content (`lib/application/picture_cache.dart:160-187`). `_readable` reads one byte (`:355-367`).
- Every picture surface decodes with `Image.file` and a `cacheWidth`, and shows the initials or the generic icon from its `errorBuilder` (`lib/ui/trader_badge.dart:158-170`, `:215-222`, `lib/ui/item_icon.dart:127-135`, `lib/ui/command_palette.dart:570-575`).
- Stored file names hash the picture bytes (`lib/application/picture_cache.dart:758-762`). The cache is the only writer of its folder; it does not defend against another local process rewriting a file.
- Every kind's body cap is 256 KiB (`lib/domain/picture_kind.dart:4-15`).

## Decisions

### D1: Check the decode budget in the client, from a strict header reader

- **Choice:** After the existing signature and completeness checks, `PictureClient` runs a pure Dart header reader. It returns `IconFailed(IconFailureKind.overBudget)` when the picture is over budget (D2), and `IconFailed(IconFailureKind.notImage)` when the header cannot be read or its records disagree. Both go through the cache's existing failure branch. The reader walks every chunk or segment with a bounds check on each length, and rejects:
  - **PNG:** a first chunk other than a 13-byte `IHDR`; a second `IHDR` or `acTL`; an `acTL` after the first `IDAT`; an `acTL` with 0 frames; any `fcTL` whose rectangle lies outside the `IHDR` canvas; more `fcTL` chunks than `acTL` declares, or any `fcTL` without `acTL`. Authoritative: `IHDR` size; frames = `acTL` count, else 1.
  - **WebP:** a first chunk other than `VP8 `, `VP8L` or `VP8X`. Simple file: the `VP8 ` key-frame size or `VP8L` size. Extended file: the `VP8X` canvas is authoritative; without the animation flag the file has exactly one `VP8 `/`VP8L` chunk whose size equals the canvas, and no `ANMF`; with it, at least one `ANMF`, each frame rectangle inside the canvas and each frame's embedded `VP8 `/`VP8L` size equal to its rectangle. Frames = `ANMF` count.
  - **JPEG:** segments walked from the start until `SOS`; the first `SOF0`, `SOF1` or `SOF2` gives the size; any other `SOFn`, a second `SOF`, a zero height or width, or no `SOF` before `SOS` is rejected. Frames = 1.
- **Rejected:** Asking the engine for the size through `ui.ImageDescriptor` in a guarded `ImageProvider` at each surface, because that check runs only after the file is cached, gives no failure wait (the file stays cached and fails at every show), and puts four UI call sites and engine decoding into the release fix.
- **Reversal cost:** low. One function; no stored format changes.
- **Important:** yes; changes what users see (a bad picture shows initials). The coordinator allowed that effect without a further go-ahead.
- **Chosen by:** agent

### D2: The budget numbers

- **Choice:** Each side 1 to 2048 pixels, 1 to 64 frames, and width × height × frames at most 4,194,304. Each limit is checked on its own before the product, so the product is at most 2^28 and cannot overflow. This is a source-pixel budget (16 MiB at 4 bytes a pixel), not a bound on process memory: decoder scratch space and scaling come on top. The spec states the numbers (`Requirement: Pictures over the decode budget are failures`); the code holds them as named constants next to the reader.
- **Rejected:** 4096 per side and 16,777,216 pixels, because one such frame decodes to 64 MiB, a third of the map's 192 MiB native resource budget (`openspec/architecture.md:185`).
- **Reversal cost:** low; one constant each.
- **Important:** no. A2 records the sample of real catalog sizes it rests on.
- **Chosen by:** agent

### D3: Admit a stored file before any surface can show it

- **Choice:** `_viewFor` returns `ReadyPicture` only for a file the cache has admitted. Admission opens the file, refuses it when its length is over the kind's `maxBytes`, reads at most that many bytes, and runs the D1 reader. The result is kept per file name in a map while the name is recorded; the entry is dropped when the cache deletes the file. Every path that shows a file goes through `_viewFor`: lease publishing, `peek` and the eviction rollback. `_checkFile` also resets the row of a refused file, as it does for an unreadable one, so a held picture downloads again under the normal rules (wait, pause, link). `peek` never resets or requests; it only returns `MissingPicture`.
- **Rejected:** Checking every recorded file in `open()`, because it reads up to the whole 64 MiB cache at each start-up for files that may never be shown this session. Also rejected: checking only in `_checkFile`, because the eviction rollback publishes a restored row without it (`lib/application/picture_cache.dart:663-674`).
- **Reversal cost:** low.
- **Important:** no. It covers item icons cached by releases before this fix (A3).
- **Chosen by:** agent

### D4: A 304 is a failure unless the request sent a validator

- **Choice:** The client returns `IconFailed(IconFailureKind.status)` for a 304 to a GET that sent no `If-None-Match`. The cache also treats `IconNotModified` for an op whose etag is null as a failure, through the existing failure branch, so a client that returns it anyway still cannot start the loop. A recorded file stays shown: `_recordFailure` keeps the file. A 304 to a conditional GET keeps today's handling in `_validated`: when the file is still recorded it refreshes the validation time, and when the file has gone it resets the row and `_drive` sends one plain GET if the item is still held, the link unchanged, and neither a wait nor the shared pause blocks it. A 304 to that plain GET is a failure, so at most two GETs follow one show.
- **Rejected:** Treating a 304 whose file vanished locally as a failure too, because that changes what players see for a good picture (24 hours of initials after a local file loss), and the loop is already bounded without it.
- **Reversal cost:** low.
- **Important:** no. Behavior for honest servers is unchanged; only a 304 to an unconditional GET changes, which no honest server sends.
- **Chosen by:** agent

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Scope | Both blockers, in the shared picture code | Portrait-only fix in the badge | low | yes | user |
| S2 | Failure kind | Bad picture and stray 304 use the normal 24-hour wait | A separate wait | low | yes | user |
| D1 | Where and how the budget is checked | Client, strict header reader in Dart | Engine check at each surface | low | yes | agent |
| D2 | Budget numbers | 2048 per side, 64 frames, 4,194,304 pixels | 4096 per side, 16,777,216 pixels | low | no | agent |
| D3 | Stored files | Admitted in `_viewFor`, bounded read, once per recorded name | Check all at start-up; check only in `_checkFile` | low | no | agent |
| D4 | 304 rule | Failure unless a validator was sent; vanished file keeps one eligible plain GET | Vanished file also a failure | low | no | agent |

## Assumptions

- **A1:** Flutter decodes PNG and WebP at full source size before applying `cacheWidth`, so a huge claimed size costs memory even at a small display size. Not checked because it is engine behavior that varies by codec; the budget does not depend on it, since it bounds source pixels either way. Depends on it: none.
- **A2:** Real catalog pictures are small. On 2026-12-18 twelve files linked from `test/fixtures` were downloaded and their WebP headers read: eight `assets.tarkov.dev/<id>.webp` pictures measured 128 × 128 (one 128 × 127) or 314 × 177, and four `-icon.webp` item icons measured 64 × 64, all single-frame and 998 to 47,276 bytes. Not checked against the whole catalog, because that means downloading every picture. Depends on it: D2. A real picture over budget would show initials and lead to an issue.
- **A3:** Trader portraits and quest pictures have not been released: `git tag --contains` on the `add-trader-portraits` archive commit printed nothing on 2026-12-18. Not re-checked at apply time. Depends on it: none; D3 applies to every kind anyway.

## Carried constraints

- **C1:** A picture's decode budget is checked from its header before it is stored, and before a stored file is first shown on any surface. A new picture kind or surface inherits it through `PictureClient` and `PictureCache._viewFor`. Kind: invariant. Destination: spec: specs/item-icons/spec.md → Requirement: Pictures over the decode budget are failures
- **C2:** The header reader rejects contradictory or unreadable headers instead of leaving them to the decoder, because the budget holds only if the size it reads is the size the decoder allocates. Kind: invariant. Destination: doc comment: lib/data/picture_client.dart PictureHeader
- **C3:** A null op etag means no validator was sent, not that no file is recorded. The cache-side 304 guard stays even though the production client already refuses an unsolicited 304: it is what keeps any client from starting the loop. Kind: invariant. Destination: doc comment: lib/application/picture_cache.dart PictureCache._onResult
- **C4:** A failed replacement, over budget or a stray 304, keeps the good matching file shown and cached and records the wait. Kind: invariant. Destination: spec: specs/item-icons/spec.md → Requirement: A 304 is accepted only for a conditional request
- **C5:** After a conditional 304 finds its file gone, one eligible plain GET follows instead of an immediate wait. Kind: rejected alternative. Destination: doc comment: lib/application/picture_cache.dart PictureCache._validated
- **C6:** Every view of a stored file goes through `_viewFor`, which admits the file first; admission results are trusted only while the cache is the sole writer of its folder. Kind: invariant. Destination: doc comment: lib/application/picture_cache.dart PictureCache._viewFor

## Diagrams (FULL)

Budget check (T2, T4):

```mermaid
flowchart LR
  S[Server 200 body] --> C{PictureClient: signature, end, strict header}
  C -- over budget --> F1[IconFailed overBudget]
  C -- unreadable or contradictory --> F2[IconFailed notImage]
  C -- within budget --> OK[IconFetched]
  F1 & F2 --> W[Cache records 24 h wait; cached file, if any, stays]
  OK --> St[Cache stores file]
  D[(Stored file)] --> V{_viewFor: admitted? bounded read, once per name}
  V -- yes --> Show[ReadyPicture, Image.file decode]
  V -- no --> M[MissingPicture]
  M -- lease via _checkFile --> R[Row reset; drive applies wait, pause, link] --> C
```

304 handling (T3):

```mermaid
sequenceDiagram
  participant Cache
  participant Client
  participant Server
  Cache->>Client: fetch(link, etag: null)
  Client->>Server: GET (no If-None-Match)
  Server-->>Client: 304
  Client-->>Cache: IconFailed(status)
  Cache->>Cache: record 24 h wait, keep any file, no new GET
  Note over Cache: Conditional case
  Cache->>Client: fetch(link, etag: "e1")
  Client->>Server: GET If-None-Match "e1"
  Server-->>Client: 304
  Client-->>Cache: IconNotModified
  alt file still recorded
    Cache->>Cache: validatedAt = now
  else file vanished, item held, no wait, no pause
    Cache->>Client: fetch(link, etag: null)
    Note over Cache: a 304 here is a failure
  end
```

## State & Ownership (FULL)

| State | Owner (sole writer) | Lifetime | Invalidation / rebuild | Authoritative copy |
|---|---|---|---|---|
| Picture rows (`_rows`, `PictureRecords`) | `PictureCache` | Durable | Unchanged rules; a refused file resets the row as an unreadable file does, keeping any wait | SQLite row, memory first |
| Admission results by file name | `PictureCache` | One session | Entry dropped when the cache deletes that file; rebuilt lazily after restart | Memory |
| Failure wait | `PictureCache._recordFailure` | 24 hours, durable | Unchanged | SQLite row |

## Failure & Visibility (FULL)

| Component | Fails / dies mid-operation → | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| Header reader | Malformed, truncated or contradictory header | Client reports `notImage`; normal wait | Yes, after the wait | User sees initials or the generic icon, as for any failed picture |
| Admission read | Open or read throws, or the file is too long | Treated as refused: `MissingPicture`; a lease resets the row | Yes | Same as today's unreadable file |
| 304 rule | Server answers 304 to an unconditional GET | Normal wait; any cached file stays | Yes, after the wait | User sees the cached picture, or initials when none |

## Resource Bounds (FULL)

| Queue / buffer / cache / transfer | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Decoded picture | Rule in D2 | Rejected before storing or showing | n/a | Constant per picture |
| Admission read | The kind's `maxBytes` (256 KiB), checked from the file length before reading | Refused without reading | n/a | One read per shown file name while it is recorded |
| Admission map | Files in the cache folder this session: recorded files plus reset ones awaiting the start-up sweep | Entries leave with their files | n/a | One short string and a flag per file shown |
| GETs per show after a 304 | At most two (conditional, then plain) | The second 304 records the wait | 15 s each, unchanged | Constant |

## Flow & State Gaps (FULL)

- A file is evicted or vanishes after admission: `_readable` still runs on every `_checkFile` and resets the row as today; the map entry leaves when the cache deletes the file.
- Eviction rollback restores a row whose file was never admitted: `_publish` goes through `_viewFor`, which admits or refuses it before any lease sees it.
- A 304 to a conditional GET arrives after the item's link changed: `_settle` already returns early (`lib/application/picture_cache.dart:552`).
- The shared pause starts while a conditional GET is in flight and its 304 finds the file gone: `_drive` marks the item as needing a new show and sends nothing (`lib/application/picture_cache.dart:325-328`).
- Restart: admission is rebuilt lazily; the failure wait survives as today.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why (harm nobody catches / expensive later) | Evidence that would change the call |
|---|---|---|---|
| Strict header reader in the client | Yes | Finding 1: a tiny file can freeze the app | n/a |
| Admission in `_viewFor` | Yes | Item icons cached before this fix, and the eviction rollback, reach the decoder otherwise | n/a |
| Cache-side 304 guard for a null etag | Yes | Finding 2: the cache loops whenever any client returns `IconNotModified` without a validator | n/a |
| Engine-side guard at each surface (`ImageDescriptor`) | No | Admission covers every view the cache gives out | A surface that decodes a picture not served by `PictureCache` |
| Treat a vanished-file 304 as a failure | No | The loop is bounded at two GETs without it | A server shown to loop on conditional requests |

## Test Map

All checks are unit tests with the existing fakes and completers; none needs the app, the game or a person.

| Scenario | Test |
|---|---|
| Real-sized picture, picture at the limit, huge dimensions, too many frames, contradictory or unreadable headers | `test/data/item_icon_client_test.dart`: small synthetic PNG, WebP (simple, extended, animated) and JPEG bodies, each limit exceeded on its own, and each rejection rule in D1 |
| 304 without a validator (client) | `test/data/item_icon_client_test.dart`: 304 with and without `If-None-Match` |
| 304 to a first download; 304 to an ETag-less revalidation; 304 after the file vanished; pause during the vanished-file case | `test/application/item_icon_cache_test.dart`: fake client returns `IconNotModified`; exact call counts and stored waits |
| Rejected replacement keeps the good file, across restart | `test/application/item_icon_cache_test.dart`: fake client returns `IconFailed(overBudget)` on revalidation, then reopen the cache |
| Stored file over budget: lease, active wait, `peek`, oversized file, eviction rollback | `test/application/item_icon_cache_test.dart`: seeded files with synthetic headers; rollback via the existing failing-upsert database |

## Risks / Trade-offs

- [A real catalog picture parses differently from the sample and is refused] → It shows initials and an issue follows; the budget leaves a large margin above every sampled size.
- [The Dart reader disagrees with the engine's decoder about a header] → The reader rejects every header it cannot read or whose records disagree, and takes the size from the record the decoder allocates for.
- [Reading a stored file on the UI thread in `_viewFor`] → At most 256 KiB, once per file name while it is recorded; sampled files are 1 to 47 KB.

## ADRs

- **In force, constraining this change:** 0022 (item icon cache limits and the 24-hour wait), 0069 (one cache for all picture kinds; request-slot lifetimes unchanged).
- **To record during apply:** none. The budget is a spec requirement under the existing cache design; the architecture file's picture cache bounds row gains the decode budget.
