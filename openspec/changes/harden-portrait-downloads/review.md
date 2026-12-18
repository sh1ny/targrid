# Review

## Metadata

- **Round:** 1
- **Prior round:** none
- **User decision:** "Yes, override and build" (the owner, answering "Override the design review so the portrait fix can be built now?" on the coordinator's item "Targrid: release after the M14 close", event e12703, 2026-12-18). The release fix budget allows one design round; this override replaces a second one, and the two pre-ship rounds review the code.
- **Reviewer:** cross-model CLI (omp, openai-codex/gpt-6.3-astra)
- **Reviewed:** `openspec/changes/harden-portrait-downloads/{proposal.md,design.md,specs/item-icons/spec.md}`, `openspec/specs/item-icons/spec.md`, `openspec/architecture.md`, ADRs 0022 and 0069, `lib/data/picture_client.dart`, `lib/application/picture_cache.dart`, `lib/domain/picture_kind.dart`, `lib/ui/{trader_badge,item_icon,command_palette}.dart`, `test/data/item_icon_client_test.dart`, `test/application/item_icon_cache_test.dart` (relevant sections).

## Findings

### Critical (blocking)

**C1 — D3 assumes every stored file passes through `_checkFile` before publication. Eviction rollback bypasses it.**

`lib/application/picture_cache.dart:630-675` temporarily hides non-item eviction victims, then restores their previous records and calls `_publish` if the database write fails. `_publish` constructs views directly from the restored records (`:287-300`).

A concrete sequence:

1. The cache opens with an oversized legacy portrait that has not been checked this session.
2. Another picture's write selects that portrait for eviction and temporarily hides its record.
3. A consumer acquires the portrait during the database write. `_checkFile` sees no recorded file.
4. The database write fails. Rollback restores the unchecked record and publishes it to the waiting consumer.

The portrait reaches `Image.file` without passing the proposed budget check. This contradicts D3 and the stored-picture requirement. The mechanism ledger's justification for omitting an engine-side guard depends on this coverage being complete.

**Required design correction:** enforce admission before every transition to `ReadyPicture`, including rollback publication. Keep the existing read-only semantics of `peek` and avoid repeated reads of admitted files. Add a deterministic cache regression test covering acquisition during a failed eviction commit.

**C2 — D1 does not establish that the dimensions it accepts bound the dimensions presented to the decoder.**

The design names the fields to read but does not define rejection rules for contradictory headers. In particular:

- An extended WebP can contain a small VP8X canvas and a conflicting VP8 or VP8L image header.
- Animated WebP carries frame rectangles and embedded image dimensions in addition to its canvas and ANMF count.
- An APNG can declare a small `acTL` frame count while carrying inconsistent frame-control records.
- An unreadable or zero frame count must not turn a nonempty image's pixel calculation into zero.

The existing `IconFormat.isComplete` (`lib/data/picture_client.dart:34-41`) establishes only a size or end-marker condition. It does not resolve any of these inconsistencies.

The risk section assumes that the decoder allocates according to the reader's chosen header. That is precisely the property the security fix needs to establish. Rejecting headers the reader *cannot read* does not cover readable but contradictory headers.

**Required design correction:** define which dimensions and frame records are authoritative for each supported format, reject conflicting or invalid representations, and require bounded chunk traversal with positive dimensions and frame counts. Make the multiplication safe by validating individual limits first. Add adversarial fixtures for conflicting dimensions, inconsistent frame counts, truncated chunks and invalid lengths. This does not require implementing a general-purpose decoder.

### Moderate

**M1 — The null-ETag inference is false, and the delta omits a valid cached-file case.**

The Context says a null ETag means there was no matching cached file. `lib/data/picture_client.dart:204` accepts a successful response without an ETag, and `lib/application/picture_cache.dart:620-628` stores that nullable value. `_drive` consequently sends an unconditional revalidation for a matching file with no ETag (`:321-329`).

The proposed guard is still appropriate: null means no validator was sent. It does **not** mean there is no usable file.

This distinction affects both blockers. An unconditional revalidation receiving a 304, or a revalidation receiving an oversized replacement, must retain the good cached file while recording the wait. The main specification already requires this.

Correct the inference and add scenarios covering a matching ETag-less file and a rejected replacement, including reuse after restart. Do not describe every failure as leaving initials.

**M2 — Several citations do not establish the behavior the design attributes to them.**

The incorrect references are concentrated in `lib/application/picture_cache.dart`:

| Claim | Design citation | Supporting lines |
|---|---|---|
| Missing-file decision and ETag selection | `285-293` | `321-329` |
| Failure-wait predicate | `248-252` | `270-274` |
| Matching file becomes ready | `256-262` | `287-293` |
| `IconNotModified` enters settlement | `452-454` | `458-460` |
| Settlement calls `_validated` | `521-522` | `556-557` |
| Settlement drives the item again | `526-530` | `561-566` |
| Failure wait is recorded | `498-513` | `528-543` |
| Stale-link guard | `518` | `552` |
| Filename incorporates the byte hash | `770-775` | `758-762` |

The UI citations for `item_icon.dart:127-132` and `command_palette.dart:570-573` stop before their respective `errorBuilder` implementations at lines 135 and 575.

These are not merely formatting defects: the current references obscure which branch sets the wait, which branch releases the operation, and which state determines admission. Correct them before implementation.

**M3 — The stored-file read has no demonstrated 256 KiB bound.**

The Resource Bounds table applies the HTTP body cap to disk reads. `_load` (`lib/application/picture_cache.dart:160-187`) validates filename syntax, not the current file length or contents. `_readable` (`:350-368`) reads one byte.

Reading an entire recorded file before checking its length introduces a new unbounded synchronous allocation on the UI isolate. A stale record pointing to a larger file defeats the stated bound.

Specify a bounded read that rejects a file exceeding the applicable kind's encoded-byte limit without materializing the whole file. Exercise both lease acquisition and `peek` with an oversized stored file.

**M4 — The delta's unconditional GET expectations conflict with existing request gates.**

The stored-file scenario requires one GET when an oversized cached file is encountered. The vanished-file scenario requires exactly two GETs. Neither specifies that the request remains eligible.

`_withoutFile` preserves the failure wait (`lib/application/picture_cache.dart:75-80`), and `_drive` respects both that wait and the shared connection pause (`:321-329`). ADR 0069 and the main specification require those protections.

An oversized legacy file with an active wait must disappear without triggering a request. A connection pause beginning during conditional revalidation must also prevent the immediate replacement GET.

Qualify the exact-count scenarios with a continuing hold, unchanged link, no active wait and no shared pause. Add a failure scenario demonstrating that refusing a stored file does not clear an existing wait. Preserve the palette's no-download contract.

**M5 — The design has no test map for its new security invariants.**

The proposal identifies two test files, but neither artifact maps the new scenarios to executable checks. Existing coverage includes conditional 304 handling and vanished files (`test/application/item_icon_cache_test.dart:1320-1448`), but those are not substitutes for the new failure paths.

The test map should distinguish:

- **Client:** all supported header variants, exact limits, independently exceeded limits, malformed and contradictory headers, and conditional versus unconditional 304.
- **Cache:** an injected client returning `IconNotModified` without an ETag, a second 304 after file loss, retained good files on rejected revalidation, persisted waits and exact request counts.
- **Stored-file admission:** lease, read-only `peek`, and eviction rollback.

Use the existing fake client and controlled completion signals. No live catalog, game or manual user task is needed.

**M6 — Carried constraints omit decisions that protect the two fixes.**

C1 and C2 each have one destination, but they do not carry the following consequential decisions:

- Reject ambiguous headers rather than relying on eventual decoder failure.
- Preserve a good matching file when a replacement fails admission.
- Permit one eligible unconditional recovery GET after a conditional 304 loses its file, rather than imposing a wait immediately.
- Keep the cache-side guard even when the production client already rejects unsolicited 304s.

The last decision is otherwise particularly easy to remove as apparently redundant validation. Give each constraint one durable destination, either the appropriate specification requirement or the relevant implementation's documentation.

**M7 — The passed-name set is not bounded by the recorded-file budget. Follow-up.**

The State & Ownership table says entries are never removed. The Resource Bounds table nevertheless bounds them by the current 64 MiB recorded-file cache.

Repeated replacement or eviction generates new names while old names remain in the set. The disk budget limits concurrent recorded bytes, not cumulative distinct filenames over a session. The claimed few-thousand-entry bound does not follow.

Correct the resource accounting. Removing entries when their records are retired would make the stated ownership model accurate. This is not independently a release blocker.

**M8 — Several supporting claims lack evidence or overstate what the cited code establishes. Follow-up.**

D2's catalog measurements, the 30–300 logical-pixel display range, D3's release-tag assertion, and the 1–50 KB sample range have neither reproducible citations nor explicit assumptions covering their provenance. The 192 MiB comparison is supported by `openspec/architecture.md:185` but is not cited.

More importantly, generating a content-derived filename (`picture_cache.dart:758-762`) does not demonstrate that a recorded path's contents cannot subsequently change. The design should state the cache's sole-writer trust boundary rather than claim physical immutability.

These distinctions matter when revisiting the budget or deciding whether session-level admission memoization remains valid.

### Suggestions

**S1 — Distinguish the pixel budget from a peak-memory guarantee. Follow-up.**

The 16 MiB calculation describes four bytes per admitted source pixel. It does not account for decoder scratch buffers, intermediate scaling, concurrent decodes or GPU copies. Describe it as a source-pixel budget, not an upper bound on process memory. Narrow the proposal's release-note claim accordingly.

**S2 — Keep the shared implementation and existing failure mechanism.**

The shared-client approach, normal per-link wait and explicit cache-side 304 guard are appropriate. Neither a separate portrait cache nor a new backoff mechanism is justified. Preserve ADR 0069's distinct request-slot lifetimes when implementing the guard.

## Verdict

Round 1 verdict from the reviewer: REVISE. Recorded below as the owner's override after the author applied the fixes listed under Rebuttals; no second design run checked them.

VERDICT: USER_OVERRIDE

The two blockers remain correctly scoped, but the proposed stored-file admission path has a concrete bypass, and the header reader lacks a sufficiently precise contract for contradictory image metadata. Both can be addressed within the existing shared-client and cache design.

## Required Changes

Resolve C1 and C2 before implementation. Incorporate M1–M6 into the same revision. M7, M8 and S1 are follow-ups, not release gates.

CHANGES_APPLIED: n/a

Open findings at the override: none left unaddressed by the author, but no reviewer has re-checked the fixes below. The pre-ship review covers them in code.

## Rebuttals

- **C1:** fixed. D3 moves admission into `_viewFor`, which lease publishing, `peek` and the eviction rollback all use; the spec adds "A refused file restored after a failed eviction is not shown", and the Test Map adds a rollback test.
- **C2:** fixed. D1 now states the authoritative record per format and the rejection rules (first chunk, duplicate or late `acTL`, `fcTL` outside the canvas or beyond the declared count, VP8X canvas versus bitstream size, ANMF rectangles and embedded sizes, JPEG SOF kinds and order, bounded traversal); D2 checks each limit before the product. Spec scenario "Contradictory or unreadable headers are failures" added. Carried constraint C2 added.
- **M1:** fixed. Context now says a null op etag means only that no validator was sent; D4 keeps a recorded file shown on failure; spec scenarios for an ETag-less revalidation and a rejected replacement (with restart) added.
- **M2:** fixed. Every citation re-read and corrected against the code.
- **M3:** fixed. D3 checks the file length against the kind's `maxBytes` before reading at most that many bytes; Resource Bounds updated; spec covers an oversized stored file on the palette.
- **M4:** fixed. Request-count scenarios now require a held picture, unchanged link, no wait and no pause; scenarios added for a refused file during a wait, the palette's no-download path, and a pause before the plain GET.
- **M5:** fixed. Design has a Test Map; tasks.md maps every scenario.
- **M6:** fixed. Carried constraints C2 to C6 added, one destination each.
- **M7:** fixed. Admission entries leave when the cache deletes the file; the bound is the files in the folder this session.
- **M8:** fixed. A2 records the sample and how it was taken; A3 the tag check; the 192 MiB figure cites `openspec/architecture.md:185`; Context states the sole-writer trust boundary instead of immutability.
- **S1:** fixed. D2 calls it a source-pixel budget, not a memory bound.
- **S2:** kept as suggested.