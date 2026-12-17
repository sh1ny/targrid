# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | Shell, Quests views, shared inspector and glyph pipeline each have a separate role. |
| T2 State | Yes | Tree tracks whether focus should be painted; no durable state changes. |
| T3 Concurrency | No | No new async data or write path. |
| T4 Boundaries | Yes | SVG sources feed the existing asset renderer through a checked compile boundary. |
| T5 Volume | Yes | Filtering and route geometry process catalog-sized collections. |
| T6 Risk | No | No new data access, migration or write capability in the app. |

TIER: FULL

## Context

See `proposal.md`. The owner approved the manual branch gate for the existing worktree. `feat/align-quest-views` was clean, 0 ahead and 0 behind freshly fetched `origin/main` at `9cb49628867bc11c81a6ccc0a863d70116d2071b`. Change 12 was archived there. Planning and code share the checkout; pinned Specwright 0.39.1 reported interface 3.

- `lib/ui/quests/quest_list_view.dart:261-304,328-375,688-700` separates roster, suggestions, slivers and the row's standard height. Keep the existing status membership and Map navigation.
- `lib/ui/quests/quest_inspector.dart:108-200,235-270,641-666` owns details, objectives and phase rendering. `lib/ui/quests/quest_progress_view.dart:373-453,625-735,827-872` owns goal cards, table and requirement cells.
- `lib/ui/quests/quest_canvas.dart:248-282` dims the whole tile and applies focus decoration. `lib/ui/quests/quest_tree_layout.dart:490-506` places the cubic handles half a gutter in from their endpoints.
- `lib/ui/shell.dart:163-168,236-238,290-295` holds the inspector's session state separately from quest selection. The existing Ember glyph renderer loads named compiled assets (`lib/ui/ember/ember_icon.dart:48-59`); the bundle includes their directory (`pubspec.yaml:55`). Marker tooling compares compiled bytes with a fresh encode (`tool/markers/compile.dart:51-95`).

## Decisions

### D1: One line-icon source and one byte comparison

- **Choice:** Extract the existing SVGs to an unbundled `tool/ui_icons` source directory and add one SVG per glyph used by this change. Use the pinned vector compiler with warnings as errors; write `assets/ui_icons/<name>.svg.vec` via a rebuild command and compare the exact source/output name sets and bytes via a read-only check. Wire a dedicated step into the existing gates workflow. Add glyph enum values, not another renderer. Commit this group first so later groups and the parallel change can add sources the same way.
- **Rejected:** Rebuild from archived planning prose or add another runtime icon format. Neither makes current sources discoverable or keeps CI authoritative.
- **Reversal cost:** low.
- **Important:** yes, future source and CI boundary; the owner requested the behavior and delegated its mechanics.
- **Chosen by:** user.

### D2: List geometry and recovery stay local

- **Choice:** Share the 44 px extent between real rows, loading rows and any exact reveal math. Use a 38 px trader row plus a 2 px gap, a 58 px suggestion row, a 3 px selected edge and a 48 × 4 px meter. Keep the 210 px sidebar where it fits, with the existing compact picker otherwise. Keep map, progress and action columns aligned within a pane; drop the map tag first as space narrows. Keep state and first lock reason in the secondary line, and full reasons in details. Derive recovery only when ready and empty, from the current status's existing rows, in the order the owner chose. Apply recovery through the existing filter update and focus-cancellation path.
- **Rejected:** Keep separate heights or rebuild all status plans for each recovery candidate. Both invite drift and the latter repeats the projection unnecessarily.
- **Reversal cost:** low.
- **Important:** yes, layout; the approved design and owner recovery rule specify the behavior.
- **Chosen by:** agent for mechanics; owner choices are recorded in S1–S3.

### D3: Separate Tree text contrast from dimming

- **Choice:** Paint the 22 px dotted grid under the graph, independently of selection. Preserve text contrast using Ember ink roles on the actual composited node background; if group opacity makes text illegible, dim the surface and edges separately rather than dropping the whole node's opacity. Keep pointer selection, logical focus and the keyboard focus outline distinct, without introducing a second selected node. Check the 26 px gap that matches the approved 222 px column pitch with 196 px nodes; test the cubic and arrow bounds before choosing it. Keep the existing empty-slot and crossing limits; a wider gutter or other visual deviation needs owner approval if the approved pitch fails.
- **Rejected:** Turn the whole card down to a fixed alpha without checking the final colors, or narrow nodes to obtain the pitch. Neither preserves the approved hierarchy and readability.
- **Reversal cost:** low.
- **Important:** yes, visible contrast and geometry; measured evidence required.
- **Chosen by:** agent for mechanics; the approved design supplies the visible target.

### D4: Keep one inspector state and one objective projection

- **Choice:** Gate effective inspector visibility by area and quest view at the shell's inspector boundary. Use the same gate for the toggle, shortcut, scrim and focus, while retaining the existing open intent and selection. Paint 30 px objective rows at default scale; group navigation under them in one action row, wrapping only when necessary. Use the projection's existing distinction between absent, measured and complete; count absent records once for the summary, and expose every mark to assistive technology. Keep the picture cache and edits unchanged.
- **Rejected:** Close the inspector on every Progress visit and reopen it heuristically, or add a new per-view selection or objective state. Both would lose the user's existing intent or create conflicting copies.
- **Reversal cost:** medium.
- **Important:** yes, changes visible behavior under a shared shell; the owner chose the behavior and delegated the mechanics.
- **Chosen by:** user.

### D5: Present Progress without adding progress facts

- **Choice:** Use Canvas behind 12 px Panel cards, 13 px card headings and 46 px loyalty rows. Size both goal cards to the taller card when side by side, without an unbounded intrinsic-height pass over Collector rows. Stack at the compact breakpoint. Move explanatory count copy into an accessible info action. Give displayed lock classes different line glyphs, and keep unavailable Lightkeeper copy and its manual control. Use the recorded level and known requirement only for the green check; keep standing dashed and unchecked. Put loyalty level at the start of its column, hiding only pips when required to fit.
- **Rejected:** Infer standing or mark goal access based on a finished-count bar, or recompute progress in the widgets. The view must distinguish completion count from access and use the existing records.
- **Reversal cost:** low.
- **Important:** yes, visible requirements; the owner excluded standing checks.
- **Chosen by:** agent for mechanics; the owner rule remains unchanged.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Scope | One Quests change | Split views | medium | yes | user |
| S2 | Semantics | Preserve known and unknown distinctions | Infer facts or add Opens soon | medium | yes | user |
| S3 | Recovery | Offer only an action that restores rows | Partial remedy or status switch | low | yes | user |
| D1 | Icons | Unbundled SVG and offline byte check | Archive input or new runtime format | low | yes | user |
| D2 | List | Shared extent and recovery from current membership | Separate geometry or repeated projection | low | yes | agent |
| D3 | Tree | Measure surface and text separately; check gutter before narrowing | Blanket alpha or smaller nodes | low | yes | agent |
| D4 | Inspector | Effective visibility gate; retain intent and projection | Reset or duplicate state | medium | yes | user |
| D5 | Progress | Present known level and leave standing unchecked | Infer facts in view | low | yes | agent |

### Review refinements

- D1: Split each symbol from the archived `2026-12-16-align-shared-controls/icons.svg` into a standalone SVG with the same viewport and presentation attributes. Prove enum-to-asset coverage independently of byte comparison. Run the new gate after fast tests and before the map check. In tagged release runs only, explicitly report and skip the new gate when both the task and tool directory are absent; partial tooling fails. Historical release admission otherwise stays the same.
- D2: The 44 px extent is the default-scale value; derive the larger extent from text scaling and share it with placeholders and reveal. The 38 px trader row and 58 px suggestion row are also default-scale values and grow with text scaling. Preserve the existing progress-read states outside Locked when current progress is loading or unreadable (`lib/ui/quests/quest_list_view.dart:334-350`). After a filter recovery removes its button, send focus to the List region.
- D3: Enter and a keyboard node movement show the focus outline. Pointer node selection suppresses it. Explicit navigation from search uses the modality of the action. Dismissing a menu or returning from the inspector restores the originating focus treatment if that node remains eligible; otherwise follow the existing area focus fallback. The selected ID and keyboard-focused ID remain independent.
- D4: All effective visibility, coverage and command admission reads use the same shell predicate, including Escape, palette, area focus fallback, delayed overlay focus, scrim and dock. Ordinary return restores the overlay and moves focus into it. From Progress, Ctrl F and the palette Find command close only an overlay that would cover Tree before focusing search, following `lib/ui/shell_palette.dart:140-144`; preserve the docked inspector. Count unrecorded objectives only when the current snapshot is readable: `lib/application/quest_checklist.dart:24-48` otherwise uses the same null representation. Scope the palette change to admission of the Inspector command and Find routing only.
- D5: Measure goal card heights from ordinary bounded-width layout and stretch the panel backgrounds to the greater height without asking the Collector `LayoutBuilder` for intrinsic dimensions (`lib/ui/quests/quest_collector_progress.dart:234-243`).

## Assumptions

- **A1:** The intended glyphs reproduce with the pinned compiler. Confirm byte equality from restored source before adding new glyphs; inspect changed renders if existing bytes differ. Depends on D1 and the icon tooling tasks.

## Carried constraints

- **C1:** Filter recovery never switches status or offers a dead-end action. Kind: invariant. Destination: spec: specs/quest-list/spec.md → Requirement: Empty-filter actions restore quests.
- **C2:** Progress suppresses Inspector without resetting it. Kind: invariant. Destination: spec: specs/workspace-shell/spec.md → Requirement: Quests Progress does not show an inspector.
- **C3:** Standing is unchecked even with a known threshold. Kind: deliberate gap. Destination: spec: specs/quest-planning/spec.md → Requirement: Progress distinguishes met level from unchecked standing.
- **C4:** Explicit Find must not focus a field covered by a restored inspector. Kind: invariant. Destination: spec: specs/quest-tree/spec.md → Requirement: Quest navigation from Progress returns to Tree.
- **C5:** UI icon checks do not regenerate or silently repair shipped files. Kind: invariant. Destination: spec: specs/continuous-integration/spec.md → Requirement: Bundled UI icons reproduce from source.

## Diagrams (FULL)

```mermaid
flowchart LR
  Projection --> List
  Projection --> Tree
  Projection --> Inspector
  Projection --> Progress
  QuestView --> Shell
  Shell -->|when supported| Inspector
```

```mermaid
flowchart LR
  SVG --> Compiler
  Compiler --> GeneratedBytes
  GeneratedBytes --> Rebuild
  GeneratedBytes --> Check
  BundledBytes --> Check
  BundledBytes --> EmberIcon
```

```mermaid
stateDiagram-v2
  [*] --> NoNodeOutline
  NoNodeOutline --> KeyboardOutline: keyboard focus or activation
  KeyboardOutline --> NoNodeOutline: pointer selects node or focus leaves
```

## State & Ownership (FULL)

| State | Owner | Lifetime | Invalidation / rebuild | Authoritative copy |
|---|---|---|---|---|
| Quest facts and edits | Existing progress and catalog owners | Existing mode and wipe scope | Existing rebind and save policy | Current quest projection |
| List status, grouping, filters and reveal | Existing Quests List navigation path | Existing view lifetime | Existing filter and reveal cancellation events | Current control values |
| Quest selection and Tree focus | Existing Quests and Flutter focus owners, respectively | Existing view/session scope | Existing eligibility and focus rules | Selection and focus remain separate |
| Inspector open intent | Shell | Shell session | Explicit toggle in a supported view | Existing open state; Progress does not write it |
| Tree node focus treatment | Tree widget | View lifetime | Keyboard or pointer event; restore with eligible focus | Local display state only; quest selection remains independent |
| Glyph geometry | Checked-in SVG source | Repository | Explicit rebuild | Source files, checked against bundled assets |

## Failure & Visibility (FULL)

| Component | Failure | Recovery | Retry safe? | Who sees it |
|---|---|---|---|---|
| List | Inputs loading, missing or no match | Existing data state or one proven recovery action | Yes with current data | Player |
| Inspector | Selection removed or progress unreadable | Existing fallback, no inferred values; release hidden picture | No new retry | Player |
| Tree | Routing budget exceeded | Existing grid fallback | Existing layout policy | Player |
| Progress | Count, level or standing unknown | Unknown copy, no invented bar or check | No new retry | Player |
| Icon tools | Encode error, stale, missing or extra output | Fail with the affected names; rebuild and recheck | Yes | Developer and CI |

## Resource Bounds (FULL)

| Work | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| List recovery | One pass over the mode's catalog only when ready and empty, with fixed filter checks on rows in the selected status | No extra retained result list | None | Linear in the catalog, not repeated builds of all statuses |
| Tree routing | Existing 2,000 gutter-crossing cap | Existing unlinked grid | None | Continue to use the cap; grid paint should scale with visible canvas |
| Glyph verification | Checked-in set, encode one at a time | Report mismatched names; check does not write | CI job guard | Work scales with source count; no runtime validation |

## Flow & State Gaps (FULL)

Switching views or resizing cannot convert an absent objective or level into zero. On return from Progress, the existing eligibility rules still decide whether the selected quest can be shown; don't reopen a stale quest. A palette or menu above the inspector keeps its normal priority. Keep List and Tree reveal cancellation, node actions and Undo unchanged. The icon check sends no network request and never repairs files as a side effect.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why | Evidence that would change the call |
|---|---|---|---|
| Effective inspector visibility | Yes | Reserving width alone would leave the scrim, shortcuts or focus wrong | None within the scope |
| Shared compact control changes | No | Reuse existing control interfaces; ask before changing one | A proven limitation in an already shared control |
| New persistent or cached quest state | No | Existing projection covers the views | A separate approved feature |
| Permanent screenshot goldens | No | Geometry and interaction tests are durable; images serve visual review | Separate approval for maintaining goldens |

## Risks / Trade-offs

- A compressed row can clip a focus outline or make a lock reason inaccessible. Test real fonts at 960 × 720, 1,081 × 720 docked and 1,920 × 1,080; preserve tooltip and details access beyond the compact line.
- Measure actual painted node text/background contrast in both rooms, and prove gutter containment including thick links and arrowheads. Do not equate unclipped bounds with visual readability.
- Audit fixture captures side by side with the approved design at 960 px dark, 1920 px light and 1920 px dark for the key screens. Keep comparisons and capture drivers outside the repository. Explain every visible difference and recapture after any visual fix.

## ADRs

- **In force:** ADR-0037 (theme roles), ADR-0066 (frame and focus). ADR-0023 governs map markers, not UI glyphs; reuse its compile-and-check precedent without changing its manifest or paths.
- **To record during apply:** none. No persistent format, app frame structure or cross-module write policy changes.
