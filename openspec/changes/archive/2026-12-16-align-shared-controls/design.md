# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | Extract the Map tab control and share chips, pickers and compact buttons. |
| T2 State | No | Selection, focus and persisted settings stay with their existing owners. |
| T3 Concurrency | No | No new async work; controls still call the existing handlers. |
| T4 Boundaries | Yes | Quests, Map and Settings will use the same presentation interfaces. |
| T5 Volume | No | Option sources and rendered collections keep their current bounds or lazy behavior. |
| T6 Risk | No | No storage, network, game interaction or privilege changes. |

TIER: FULL

## Context

See `proposal.md`. The dispatched worktree was clean on `feat/align-shared-controls` at `cbd61c98a899caca925d2ddaaa1906fc41160dce`, even with `origin/main` (0 ahead, 0 behind). Change 11 was archived there. The owner approved this manual branch gate in place of recreating the branch. Planning and code share the checkout; pinned Specwright 0.39.1 reported interface 3.

- The Map inspector draws a scrollable pill track, selected shadow and focus-aware tabs (`lib/ui/map_inspector.dart:211-262`); Quests uses stock segments (`lib/ui/quests/quests_screen.dart:155-157,696-698`). Quest editing allows an empty selection and gates writes on editability (`lib/ui/quests/quest_inspector.dart:521-548`).
- List filters are separate stock chips and a popup (`lib/ui/quests/quest_list_view.dart:445-485`). The Map trader chip is also stock (`lib/ui/marker_preferences.dart:562`). Settings pickers use stock dropdowns (`lib/ui/settings/alerts_settings.dart:149`, `lib/ui/settings/live_scan_settings.dart:80`, `lib/ui/settings/shortcuts_settings.dart:55`, `lib/ui/settings/your_progress_panel.dart:323,362,398`); theme and mode use stock segments (`lib/ui/settings/general_settings.dart:51,77`).
- The shell puts a 14 px inset around its mounted stack, separate from the inspector (`lib/ui/shell.dart:741-754`); rail buttons have both specified inner padding and an all-around wrapper (`lib/ui/shell_rail.dart:147-148,198-199`). The app assembles text roles in `lib/ui/ember/ember_theme.dart:43-54`.
- The Tree evidence test renders the widget root with bundled fonts, writes an opt-in PNG and disposes each image (`test/ui/quests/quest_tree_views_evidence_test.dart:25-71`).

## Decisions

### D1: One control per interaction

- **Choice:** Extract the Map inspector track into a controlled generic segment widget. Its options carry stable values, label content and optional focus nodes. Keep empty selection for quest editing and keep the compact view menu fallback. Share one 24 px chip for toggle or popup-trigger use, one 28 px pill select using the existing Ember popup style and items, and one 28 px compact icon button. Preserve native focus, actions, menu traversal and Escape restoration; pass any existing focus node through. Keep Clear and Undo or Redo adjacent in a wrapping action group. Keep List status and secondary filters on one line when they fit. Use the existing zoom rail as the hit surface; give each button its full row and an independent 28 px-high target, with no overlapping hit boxes or extra layout spacing.
- **Badge fit (owner decision):** `TraderBadge` gains a compact size: 18 px in the 24 px Map chips and the compact List trader filter, which is a 24 px popup-trigger chip, and 20 px in the 28 px Tree picker. Scale initials to fit. Rows, nodes, menus and the inspector keep 28 px. Portrait loading and fallback rules do not change.
- **Rejected:** Re-theme stock dropdowns, chips and segments independently; this keeps the duplicate geometry and selection treatment that caused the differences.
- **Reversal cost:** medium.
- **Important:** yes, shared presentation contract; the owner delegated internal mechanics and reviews them at the build gate.
- **Chosen by:** agent.

### D2: Frame owns workspace edges and text defaults

- **Choice:** Leave the mounted stack and inspector layering intact; reserve the dock width at the shared boundary and apply the 14 px inset inside the Scanner branch only. Remove the Quests and Map outer frame, not their inner surfaces. The Tree toolbar runs full width with 12 px vertical and 16 px horizontal padding and a bottom hairline; its reward and notice lines use the same 16 px side padding. The graph meets the edges below. Preserve X16: 64 px rail, 56 px items, 7 px top and 5 px bottom inner padding and 2 px gap. Remove the vertical wrapper padding. Paint the 2 px focus outline at its 2 px offset above neighboring items without adding row height or clipping it at the rail or scrolling group edges. Measure the tracked wordmark, shared segments and full and short Search labels from their actual styles, padding and gaps, and use those widths in the existing compaction order; retain icon-only fallback. Apply zero letter spacing to the UI roles that pick up Material defaults, not to deliberate Literata tracking; the wordmark alone uses 0.16 em tracking. Do not edit the generated shared Ember kit copy by hand.
- **Rejected:** Rebuild each area's shell, or shrink X16 rail items to match the mockup pitch. The first displaces shared focus and session state; the second conflicts with X16.
- **Reversal cost:** low.
- **Important:** yes, changes visible geometry; the owner approved the edge-to-edge split and X16 precedent.
- **Chosen by:** user.

### D3: Use Targrid glyphs, not an icon font

- **Choice:** Keep one typed icon catalog and renderer under `lib/ui/ember/`, preserving the 24-unit paths in `icons.svg` in this change, their 1.6-unit stroke and round caps and joins. Use the existing vector tooling if encoding the SVG geometry; do not add a package, change the marker pipeline, or introduce a font toolchain. Import uses Folder because it opens a local file. Use Info, Warning and Error for the respective tones; connection failures use Wi-Fi off. Banner icons take the tone's ink and are decorative. Keep geometry-only status dots as dots.
- **Rejected:** A separate icon font, an outside icon set, or substituting Download for Import. These add a pipeline or change what the glyph means.
- **Reversal cost:** low.
- **Important:** yes, visible icon set and approved missing glyph decisions.
- **Chosen by:** user. Renderer ownership is an implementation choice delegated to the agent.

| Surface | Control → symbol |
|---|---|
| Rail | Map → `map`; Scanner → `scanner`; Market → `market`; Quests → `quests`; Hideout → `hideout`; Loadout → `loadout`; Stats → `stats`; Import → `folder`; New → `news`; Settings → `settings` |
| Top bar | Search → `search`; clock → `clock`; mode selection check → `check`; Inspector → `panel`; Quests views List/Tree/Progress → `list`/`tree`/`star`; collapsed view menu → `down` |
| List filters | Kappa only → `star`; Any map or chosen map → `map`; By map → `sort`; compact trader choice → `down`, after the trader portrait when a trader is chosen |
| Tree and Settings pickers | Disclose options → `down`; selected option → `check` where a selection mark is used |
| Tree zoom | Zoom in → `plus`; Zoom out → `minus`; Fit → `fit` |
| Remaining changed controls | List status, Tree scope, manual quest states, Map tab and trader choices, theme and mode choices use text (and, where present, counts or trader portraits), without a decorative glyph |
| Banners | Neutral → `info`; warning → `warning`; error → `error`; connection failure → `wifioff` |

### D4: Shared states change appearance, not recovery

- **Choice:** Keep banner title, detail, action and tone supplied by callers. Let the banner apply its own outlined action geometry and add an optional connection glyph override. Keep skeletons static. Each caller passes its final row height and whether its rows contain pictures. The shared Quests placeholder takes both from its view instead of using a fixed 30 px; List passes its existing row height with a picture block. Change 13 will update the List skeleton and row together. Fixture captures use the real widgets and bundled fonts without launching the desktop application or reading a profile.
- **Rejected:** Copy banner and skeleton markup into each view or infer recovery behavior from the banner tone; neither preserves one source of presentation truth.
- **Reversal cost:** low.
- **Important:** no; styling mechanics only, with existing recovery and admission rules unchanged.
- **Chosen by:** agent.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| D1 | Controls | Extract and share controlled widgets | Re-theme each stock control | medium | yes | agent |
| D2 | Frame | Preserve shell and X16; inset Scanner only | Rebuild shell or match mockup rail pitch | low | yes | user |
| D3 | Icons | Approved Targrid geometry and tone mapping | Icon font, outside glyphs or Download for Import | low | yes | user |
| D4 | States | Keep caller-owned content and recovery | Copy state styles into views | low | no | agent |

## Assumptions

None.

## Carried constraints

- **C1:** Scanner keeps its current inset until M15. Kind: deliberate gap. Destination: spec: specs/workspace-shell/spec.md → Requirement: Quests and Map use the workspace edges.
- **C2:** UI glyph changes do not replace map marker glyphs. Kind: invariant. Destination: spec: specs/interface-theme/spec.md → Requirement: Frame and compact controls use Targrid line icons.
- **C3:** Refresh with usable rows does not show a skeleton or add a retry. Kind: invariant. Destination: spec: specs/interface-theme/spec.md → Requirement: Loading rows do not animate.

## Diagrams (FULL)

```mermaid
flowchart LR
  Shell --> Frame
  Frame --> Glyphs
  Frame --> Segments
  Quests --> Controls
  MapInspector --> Controls
  Settings --> Controls
  Controls --> Glyphs
  States --> Glyphs
```

```mermaid
flowchart LR
  Controller -->|value and availability| View
  View -->|selected value, labels, callback| EmberControl
  EmberControl -->|keyboard or pointer action| View
  View -->|existing action| Controller
```

## State & Ownership (FULL)

| State | Owner | Lifetime | Invalidation / rebuild | Authoritative copy |
|---|---|---|---|---|
| Inspector open, Map tab and workspace | Existing shell/session and Map tab owner | Session | Existing toggles and area transitions | Existing shell and tab state |
| Quest views, status, filters, scope and editability | Existing Quests callers and controllers | Existing view/profile lifetime | Existing selection and edit events | Passed values and existing controller state |
| Setting choice | Settings controller and existing service where applicable | Existing durable scope | Existing save or rebind result | Current settings; popup never writes directly |
| Menu open and focus | Existing popup route and host focus nodes | Until commit, dismissal or host disposal | Route dismissal restores focus when opener remains eligible | Widget focus tree and popup route |

## Failure & Visibility (FULL)

| Component | Fails / dies mid-operation → | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| Picker or segmented control | Escape or screen change dismisses without writing | Reopen from the existing caller; restore eligible focus | Yes | Player sees unchanged selection |
| Disabled action | No callback or write | Existing owner re-enables it when eligible | Yes once enabled | Player sees disabled semantics and existing explanations |
| Banner/loading | Data fails or usable data refreshes | Existing caller chooses error or kept rows | Unchanged | Player sees existing message/action instead of a new retry loop |

## Resource Bounds (FULL)

| Queue / buffer / cache / transfer | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Segment and chip layout | Caller options; groups here have fixed small option counts | Wrap the List's control groups, preserve scroll/menu fallbacks | None | Large option sets belong in menus, not segments |
| Picker option list | Existing choice lists, no additional retained copy | Popup scrolls within viewport | None | Existing choice cardinality and menu behavior unchanged |
| Icons and placeholders | Finite checked-in glyphs; caller row count | No runtime asset collection growth | None | Paint only mounted rows; capture one image at a time and dispose it |

## Flow & State Gaps (FULL)

Changing views or resizing does not reinitialize the workspace. Closing a menu without choosing changes nothing; an explicit Any map or default voice choice must not be conflated with dismissal. Existing settings queues and key rebind behavior remain authoritative during saves and after restart. Skeletons are for first load only; refresh failure does not invalidate usable rows.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why | Evidence that would change the call |
|---|---|---|---|
| Shared compact widgets | Yes | Geometry, selection and focus must agree across independent callers | None within scope |
| Shared icon catalog | Yes | One approved geometry per action and one treatment across rooms | None within scope |
| New controller, selection cache or retry | No | Rendering does not need another owner or I/O path | A later behavioral change with a separate spec |
| Permanent screenshot goldens | No | Fixture captures are review evidence; numeric and interaction tests are the durable checks | A separate owner request for maintained image baselines |

## Risks / Trade-offs

- Compact targets or menu cutover can lose keyboard behavior. Prove pointer hits, activation, dismissal, disabled actions and focus return before changing callers, then run caller tests.
- The project theme change can affect surfaces outside the migration. Keep the change to unintended tracking, preserve explicit type roles and inspect the frame and touched screens with bundled fonts.
- A 30 px track and a 24 px option are default-scale dimensions, not clipping constraints at enlarged text. Keep the existing fallbacks and use size assertions at default scale.
- Compare fixture renders and matching design renders at 960px dark and 1920px light for every touched surface, plus 1920px dark for frame, List and Settings. Keep the pictures and a classified difference list outside the checkout; repeat after visual fixes.

## ADRs

- **In force:** ADR-0023, ADR-0037 and ADR-0066. Existing setting writes and scan-key rebinding remain governed by ADR-0064 and ADR-0019.
- **To record during apply:** none. This is a presentation implementation under the existing frame and theme decisions.
