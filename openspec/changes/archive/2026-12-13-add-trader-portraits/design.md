# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | Shared badge used by the consumers in the proposal. |
| T2 State | No | The badge holds a lease, not a second cache or state machine. |
| T3 Concurrency | Yes | A cache lease changes asynchronously; a row can be hidden or rebound meanwhile (`lib/ui/item_icon.dart:55-106`). |
| T4 Boundaries | Yes | Shared UI interface and existing catalog-to-cache boundary (`lib/application/picture_cache.dart:216-223`). |
| T5 Volume | Yes | Catalog-backed views can contain more traders than fit in the viewport (`lib/ui/quests/quests_screen.dart:849-866`). |
| T6 Risk | No | No changed permissions, host, user data or migration. |

TIER: FULL

## Context

See `proposal.md`. The manual branch gate reused the owner-approved dispatched branch: the pinned `sw` reported version 0.39.1/interface 3 and a clean `feat/add-trader-portraits` at `2b2e5317fbb1709c3a7119e07ef5df02fa6560a2`. `origin/main...HEAD` was `0 0`; planning is repo-local. The picture-cache prerequisite is archived on that base.

- Catalog parsing retains the accepted portrait link (`packages/targrid_progress/lib/src/parse_progress_catalog.dart:239`); the cache's trader acquire method uses the trader ID and that link (`lib/application/picture_cache.dart:216-223`).
- The item icon releases leases on inherited visibility, identity changes and disposal, and defers notifications during build (`lib/ui/item_icon.dart:55-106`). The shell retains areas under `Visibility` (`lib/ui/shell.dart:789`), but Progress hides the Tree with `Offstage` (`lib/ui/quests/quests_screen.dart:449-452`).
- Tree nodes and the menu already read recorded quest state (`lib/ui/quests/quests_screen.dart:749`, `lib/ui/quests/quest_node_menu.dart:171-176`). The checklist selects Started tasks (`lib/application/quest_checklist.dart:137-144,174`). Palette quest rows get a trader or fallback label and map label, not a status (`lib/application/command_palette_sources.dart:44-57`).
- A fixed 188 px node reserves space for the existing state glyph and name (`lib/ui/quests/quests_screen.dart:256-268`, `lib/ui/quests/quest_canvas.dart:261-274`). Replacing the 14 px glyph (`lib/ui/quests/quest_visuals.dart:35-41`) with a 28 px badge would reduce the name width; adding it alongside the glyph takes even more.

## Decisions

### D1: One badge, one picture authority

- **Choice:** One `TraderBadge` owns display and initials; reuse the lease/listener lifecycle from `ItemIcon` where the semantics match. Initials take the first grapheme of each of the first two whitespace-separated words, ignoring extra whitespace. A single word gives one initial; the trader name distinguishes collisions. Resolve Tree chips, inspector and menu against the current catalog by trader ID. Progress passes its catalog trader directly. Carry the checklist task's trader ID alongside its existing name; do not resolve checklist identity by name. Map Markers has a label only: use a portrait only for a unique current catalog match and rebuild those bindings on catalog or mode changes. Give palette quest results a separate nullable trader name for their initials-only badge, so the existing fallback subtitle cannot invent a trader. No cache or lease is passed to the palette badge.
- **Rejected:** A trader-specific downloader or URL construction would bypass the one catalog and picture-cache policy.
- **Reversal cost:** Low.
- **Important:** No; internal mechanics under the approved scope and existing ADR.
- **Chosen by:** agent.

### D2: State and locations

- **Choice:** Add X24 to `DESIGN.md`: 28 px raised circle, strong hairline, medium 11 px Literata initials in secondary ink, distinct from the kit tile. The corner ring is 12 px with a 2 px canvas-colored gap in either room. Available is a dashed success outline, Active half-filled ink, Done a solid success dot, Locked a tertiary-ink outline on press fill, Failed a solid error-ink dot. Document those matching words for the later views. This change uses the current labels Started, Finished and Failed with the Active, Done and Failed shapes respectively; Unknown has no ring. Active/Done wording and Available/Locked usage belong to change 5. The tree keeps its labels and glyphs; neither nodes nor the legend change. The inspector's State row keeps its glyph and word; the ring on the trader line is additional. The menu header keeps its existing state text. The roadmap says “everywhere”; node badges and rings move to change 7 because a 28 px node badge would reduce name width. Existing save and failure messages stay separate from the recorded state label.
- **Rejected:** A solid Available dot would look like Done. A tertiary dashed Available ring would drop the approved success color. Trader-level status would misstate progress.
- **Reversal cost:** Low.
- **Important:** Yes; changes what the player sees.
- **Chosen by:** agent (Ormy recommended deferring tree nodes; the owner approved the deferral when approving the build on 2026-12-13). The owner chose the X24 ring treatments and existing state labels.

| Surface | Badge placement | Ring |
|---|---|---|
| Quests Tree toolbar | Named trader chips in the wrap; All/unknown controls stay text | None |
| Tree canvas | No badge; keep the existing glyphs, node size, two-line names and external-trader text | No new ring until change 7 |
| Quests inspector | Selected quest's trader line; navigation action stays text | Recorded state only |
| Tree node menu | Quest header, not the Open in trader action or Mark options | Recorded state only |
| Quests Progress | Trader loyalty row heading; no table restyle | None |
| Map Markers tab | Named Quest trader filter chips; All stays text | None |
| Map Raid tab | Quest checklist trader line | Active shape; add a visible “Started” label to the trader line, which has no state word today (`lib/ui/map_quests_section.dart:206-214`) |
| Command palette | Leading badge on quest results with a named trader; existing subtitle stays | None; catalog-only result. Initials only |

Inspector path, prerequisite, unlock and reward references remain text; the badge belongs to the selected quest only. Sales labels, manual progress Settings labels, non-quest palette results and references in prose stay as text.

### D3: Visible work only

- **Choice:** Provide an explicit inherited visibility gate for the retained Tree behind Progress; preserve its mounted state. Honor that gate, shell visibility and scroll viewport intersection before acquiring; a mounted child is not necessarily shown. Use one admission update per frame for a shown scroll surface, not one scroll listener per badge or any canvas-wide check. Schedule a check on scroll offset, viewport or content extent, gate changes, mounting or rebinding; a layout change without scrolling or a badge rebuild must still admit or release badges. Reconcile at the end of the frame when geometry is involved and release on hide, removal or identity change. Leave cache queue and retry rules alone.
- **Rejected:** Eager acquisition from every catalog row or every mounted tree node would request portraits not shown to the player.
- **Reversal cost:** Low.
- **Important:** No; implements the existing on-show constraint.
- **Chosen by:** agent.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Scope | Existing quest surfaces, palette without requests | New quest projection or palette downloads | Low | Yes | User |
| D1 | Ownership | Shared badge on existing cache | Second downloader | Low | No | Agent |
| D2 | Presentation | X24 ring and written quest state; defer tree nodes | Indistinguishable rings or trader status | Low | Yes | Agent for the deferral, approved by owner; owner for rings and labels |
| D3 | Acquisition | Visible badges lease | Acquire when mounted regardless of clips | Low | No | Agent |

## Assumptions

- **A1:** The shipped catalog's portrait links return usable images under the current cap. Not verified against the host; the temporary-profile app run measures it. A refusal keeps initials and does not change the cap.

## Carried constraints

- **C1:** Catalog-only portrait authority and no palette requests. Kind: invariant. Destination: spec: specs/trader-badges/spec.md → Requirement: Portraits follow picture-cache policy.
- **C2:** No inferred availability, trader state or new tree ring; the tree glyph never represents availability. Kind: deliberate gap. Destination: spec: specs/trader-badges/spec.md → Requirement: A badge ring describes a known quest state.
- **C3:** Mounted does not mean shown. Kind: invariant. Destination: spec: specs/trader-badges/spec.md → Requirement: Portraits follow picture-cache policy.
- **C4:** Tree node badges and rings are deferred to `redesign-quest-tree`, and Active/Done wording and Available/Locked usage to `add-quest-list-view`. Kind: deliberate gap. Destination: spec: specs/trader-badges/spec.md → Requirement: A badge ring describes a known quest state.

During apply, update `openspec/roadmap.md` to replace “everywhere” in M14 change 3 with the shipped placement and explicitly point to change 7 for tree nodes. Add the X24 wording and ring handoff to change 5 and the node badge and ring to change 7. The proposal phase only writes change artifacts; the roadmap edit is part of the implementation tasks, not the review input.

## Diagrams (FULL)

```mermaid
flowchart LR
  Surfaces --> Badge
  ModeCatalog --> Surfaces
  RecordedState --> Surfaces
  Badge --> Lease
  Lease --> PictureCache
```

```mermaid
sequenceDiagram
  participant UI as Visible badge
  participant Cache as Picture cache
  UI->>Cache: Acquire trader and link
  Note over UI: Initials until this lease has a decoded file
  alt Still showing the same trader
    Cache-->>UI: Ready file for this lease
  else Hidden or rebound
    UI->>Cache: Release the old lease
    Note over UI: Ignore old notifications
  end
```

```mermaid
flowchart LR
  CatalogImageLink --> Admission[Catalog validation]
  Admission --> CurrentTrader
  CurrentTrader --> ExistingPictureCache
  ExistingPictureCache --> AssetHost[assets.tarkov.dev]
```

## State & Ownership (FULL)

| State | Owner | Lifetime | Invalidation / rebuild | Authoritative copy |
|---|---|---|---|---|
| Trader ID/name/link | Mode catalog | Current catalog | Mode/catalog update | Current catalog trader |
| Recorded quest state | Existing progress views | Current scope | Existing publish/refresh | Existing progress reader |
| Visibility and lease | Badge or shared lease binding | Current shown identity | Hide, clip, mode or link change, disposal | Current layout and held lease |
| Requests, stored files and backoff | PictureCache | ADR-0069 | Existing cache rules | Existing cache |

## Failure & Visibility (FULL)

| Component | Failure | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| Catalog lookup | Missing or ambiguous | Initials for a known label; omit a nonexistent trader | Next catalog publish | Player sees initials or no badge |
| Cache and decoding | Refused, missing or invalid file | Initials without changing layout | Existing on-show policy only | Player sees initials; temporary run reports refusal evidence |
| Surface | Hidden or disposed during download | Release lease; cache handles cancellation | On next show under cache policy | No extra UI message |

## Resource Bounds (FULL)

| Resource | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Picture work and disk | Existing ADR-0069 limits: four request slots, 256 KiB body, 64 MiB recorded cache | Existing queue, rejection and eviction rules | Existing 15-second deadline | No new network concurrency; duplicate leases share the same request |
| Visibility reconciliation | Once per frame per visible scrolling surface; no tree canvas pass | Retained hidden surfaces release their leases | Next frame | Work scales with mounted trader rows of the shown surface, not the number of quest graph nodes |
| Badge subscriptions and decoding | One lease per visible portrait-enabled badge, decode at its device-pixel display width | Hidden badges release; palette never subscribes | Existing picture policy | More rows do not subscribe until shown |

## Flow & State Gaps (FULL)

Mode, trader ID or link changes discard the old image immediately; a late completion must not populate a replacement badge. Concurrent views of one link share the cache request. A restart can serve the matching stored file through the same lease. Pending and failed quest saves keep their existing messages and do not manufacture a newly recorded state.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why | Evidence that would change the call |
|---|---|---|---|
| Visibility admission and identity-bound lease | Yes | Eager tree and scroll children can be mounted without being shown | None under the on-show policy |
| New retries, host, endpoint or size limits | No | Existing cache owns delivery and limits | Owner decision after the one real-portrait check |
| Availability or trader status projection | No | Recorded progress is not unlock eligibility; change 5 owns eligibility | M14 change 5 contract |

## Risks / Trade-offs

- The badge uses horizontal space. Check 960, docked threshold and full-width layouts with bundled fonts; leave out the later tree and Progress restyles.
- Run a one-shot check of the actual app using an isolated temporary data root, after the gaming check. Open the normal trader surfaces, measure stored portrait bytes, and observe refusal outcomes through the existing picture request path. Do not probe asset URLs separately, change headers, retry refusals or use the real profile. Close the app. If the cap refuses real files, ask before changing it.

## ADRs

- **In force:** ADR-0022 as amended by ADR-0069; ADR-0066 for the app frame. Update the picture-cache consumer in `openspec/architecture.md` and the existing item artwork entry in `THIRD_PARTY_NOTICES.md` when portraits first ship (ADR-0069). Update X13, X15 and X22 references in `DESIGN.md` alongside X24 without changing the general saved-state token or kit monogram.
- **To record during apply:** None.
