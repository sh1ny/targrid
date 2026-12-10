# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | The shell currently switches between a top search input and a compact search dialog (`lib/ui/shell.dart:361-385`). The two X22 floats, result model and Shortcuts section will use the existing frame and Settings. |
| T2 State | Yes | The palette tracks its query, active result and expanded groups. The preferences row gains saved bindings beside the existing scan key (`lib/domain/settings.dart:264-265,321-325`). |
| T3 Concurrency | Yes | Catalog and map inventory can finish loading after the palette opens. Rebinding the scan key already awaits native registration, a Settings write and possible rollback (`lib/application/scan_coordinator.dart:1771-1830`). |
| T4 Boundaries | Yes | The existing settings JSON gains six optional keys in a single object. The in-app and scan rebinds share conflict checks through the save path. |
| T5 Volume | Yes | Search matches grow with the accepted catalogs. Result storage and widget work have limits independent of match count. |
| T6 Risk | No | The change introduces no permission, external request or input mechanism. It preserves the native scan registration path and adds conflict refusal before that path. |

TIER: FULL

## Context

- Manual branch gate, approved by the owner for sh1ny/specwright#258: planning and code are in the same checkout. Pinned `sw` 0.39.1 reported interface 3. `sw vcs state` reported clean `feat/add-command-palette`. `HEAD`, `main` and refreshed `origin/main` were all `402cbe8adafe6797ef958d5664fb77f7b8b705fb`: zero ahead and zero behind. Neither main ref had an archive of this name.
- Approved design: DESIGN.md X11, X12, X16, X18, X22 and owner answer A3. The foundation's D9 describes the two floats and D13 hands off the five principal spec deltas (`openspec/changes/archive/2026-12-08-design-ui-pass-foundation/design.md:115-121,147-149`). Changes 5 to 7 supply the existing frame, failure states and Map inspector. This change uses their current code paths.
- `TopItemSearch` writes the query into Selection, uses its catalog results, calls `selectManual` on a pick and hides results on catalog identity change (`lib/ui/top_item_search.dart:45-53,78-104`). Selection resolves the working item from the catalog, resets FIR on a manual pick, projects the verdict and records the pick (`lib/application/selection_controller.dart:86-92,165-187,468-481`). The Map card derives its quote from the decision (`lib/ui/map_answer_card.dart:171-215`).
- Items have a search index (`lib/domain/catalog.dart:475-476,492-525`). `QuestTreeController` can reveal an existing quest in its trader view and already exposes the corrected source and area state (`lib/application/quest_tree_controller.dart:182-195,305-325`). Its local search calls the progress controller's capped name search (`lib/application/quest_tree_controller.dart:350-361`; `lib/application/manual_progress_controller.dart:631-643`). `QuestsScreen.openQuest` opens Tree; it can also restore graph focus and reveal a drawn quest (`lib/ui/quests/quests_screen.dart:174-199`). `MapController` publishes the pack list and independent load phase (`lib/application/map_controller.dart:96-106,208-235`).
- The icon cache's `acquire` path makes a lease, checks the file, records that it was shown and can start a request. `_viewFor` already maps a stored row with the matching link to its file (`lib/application/item_icon_cache.dart:164-188,226-232`).
- The shell observes view focus and guards its own keyboard dispatch. It restores an eligible opener, else the overlay default or main area; some named destinations have special paths (`lib/ui/shell.dart:173-177,286-345,388-447`). The canvas and floor rail currently handle Map keys separately. Map help has its own rendered list and the Map toolbar already defines when Fit, Centre, Pin and Browse can run (`lib/ui/map_workspace.dart:392-430,568-615,672-707,823-874`).
- `SettingsController.save` runs an edit on the last committed preferences at the front of the queue, writes, then publishes (`lib/application/settings_controller.dart:167-224`). Hand-picking a map saves its ID and turns off log following (`lib/application/settings_controller.dart:304-310`). Scan rebinds check native acceptance before saving and roll back on failure. Live scan shows the saved key and its refusal independently of pending changes (`lib/application/scan_coordinator.dart:1750-1830`; `lib/ui/settings/live_scan_settings.dart:75-102`).

## Decisions

### D1. Replace both old search entry points with one modal

- **Choice:** Keep the existing top-bar measurement and compacting order. Render Search as a button in the X11 field treatment or the existing compact icon treatment. Both call the same modal action. Reuse the X22 dimensions, token roles, fixed headers and footer. Place the palette at the top offset and make only its result area scroll. Use the existing widget and dialog conventions for a non-animated, blocking layer with a closed focus loop and scoped key handling. Use Geist for controls, rows and tabular digits, and Literata only for the Shortcuts heading. While the palette is open, Tab from the last group goes to All shortcuts; Shift Tab from the first group goes to that same button, and Shift Tab there goes to the last runnable group in the input. Deactivate the lower frame for both pointer and traversal while either new float is open. Do not retain the old popup, item search input or its Selection query state if it has no other caller.
- **Rejected:** Retain the old top-bar input and mirror its query into a second dialog. That would leave two sources of query, focus and explicit selection.
- **Reversal cost:** Low.
- **Important:** Yes, affects the visible layout, traversal and what Escape closes.
- **Chosen by:** User for X22 and the single opener; agent for reverse traversal.

### D2. Rank a bounded query over the existing data owners

- **Choice:** Search a trimmed, case-insensitive query in each fixed group. Rank an exact displayed name before a prefix, a displayed-name substring, then a short-name, ID or native alias match where one already exists. Break ties by case-folded display name then stable ID. A match from an alias need not highlight letters that are absent from the label. Empty Commands keep rail order for rail destinations, followed by Inspector, then the active area's commands in control order. Use the corrected quest view that Tree can open, not upstream task rows, and its own trader name and the matched prepared map label when the task names one. Do not print an ID as a fallback display label. Use every prepared map regardless of whether its picture is installed. Search retained usable current-mode data ahead of a source status line. Without usable data, loading is a nonselectable line and an explicit source failure is a selectable recovery row; unconfigured mode or an empty accepted source is not an error. A late source update preserves the query and active row when its identity is still visible. Entity identities include group and effective mode where applicable. A query edit collapses every group. Count all matches for Show all but retain only the best rows needed for the current collapsed or expanded page. Project verdicts and file views only for built item rows.
- **Rejected:** Reuse `SelectionController.results` or build a parallel durable index. The former changes selection-owned query state and only finds items. The latter copies accepted catalogs and adds update races without evidence that a bounded scan is too slow.
- **Reversal cost:** Low.
- **Important:** Yes, defines ranking, source precedence, selection stability and the visible bounds.
- **Chosen by:** Agent within the owner's delegation.

### D3. List existing commands and admit their destinations once

- **Choice:** Include Map, Scanner, Quests, Settings and Inspector when its action is enabled, plus Stats and Import without key caps. Label each keyless row with its area instead. Include Ctrl F when Quests search is available and the active Map's actionable keyboard controls: Fit, Jump to player, zoom in/out, Browse markers, add pin, and enabled floor actions. Do not list directional motion, dismissal keys, Delete or other control-local keys as commands; they remain in their current keyboard scopes and in the shortcuts sheet. Do not list Search inside itself or All shortcuts as a result. Future areas and Live scan stay out. Reuse the same eligibility and callbacks as existing controls. Hand-pick maps through `setMap` so follow-logs behavior is unchanged; do not navigate on a failed map write. A completed save must not pull the player away if they navigated or opened a new layer while it was waiting. Confirm one row once: validate the current row and source scope at admission, close the palette, then use the resolved ID and existing action. An old callback cannot execute a different row at that index. A stale pointer callback may be ignored without closing the new palette.
- **Rejected:** List every keystroke as a command or add a new callback path for each surface. Control-specific keys would be misleading outside their contexts, and a second action could lose admission rules or write twice.
- **Reversal cost:** Low.
- **Important:** Yes, defines what the Commands group can do.
- **Chosen by:** User for the command list and keyless rows (Orca `msg_45e94391eb17`); agent for order and admission.

### D4. Preview the manual verdict without starting an inspection

- **Choice:** Share the evaluator inputs for live manual projection, including current-mode progress, catalog freshness and FIR reset to Unknown. Preview reads the live item and current evaluation time without touching selection, review or history. After a successful manual admission, use the normal inspection and one history write. Keep Map only when its work area is actually visible; Settings over Map counts as Settings and opens Scanner for an item. Reuse the compact verdict widget and extract the Map card's price amount/source rule so both use the same rouble formatter and the palette omits source, age and reason lines. Add a read-only cache lookup for a matching stored icon and fall back if it is missing, replaced, evicted or fails to decode. A palette row makes no lease or client request; selecting it can trigger the answer view's normal lease.
- **Rejected:** Use the current selection's verdict, evaluate a separate recommendation formula, or acquire a normal icon lease for every result. The first inherits an unrelated FIR edit, the second can diverge from the answer, and the third can fetch or revalidate icons while searching.
- **Reversal cost:** Low.
- **Important:** Yes, determines the verdict and price the player sees before opening the item.
- **Chosen by:** User for X18/X22 and the item destination; agent for Settings visibility and sharing the evaluator and icon lookup.

### D5. Restore only eligible focus and dispatch only in the focused view

- **Choice:** Ctrl K opens the palette from all mounted frame controls, including editable fields and the overlay inspector. Menus and separate dialogs, including mode, Stats, Import and the pin editor, keep their keyboard input. Neither Ctrl K nor `?` opens a float over them. This is a deliberate exception to X22's earlier "from anywhere in Targrid's window"; record it in X22 during apply. The overlay inspector is part of the frame and can stay open behind either X22 float.

  The palette and sheet consume their own keys; a held Escape cannot close the next layer. The sheet inherits the original opener when it replaces the palette. On close, prefer a named destination, otherwise the eligible opener, active overlay inspector tab, then working area's region. Closing in Settings returns to the eligible Settings control or its current visible region. A failed-source row requests Item and map data by name, including when already in Settings. A Quest row switches to Tree, selects and reveals its stable ID. Close an overlay that would cover this new named target before focusing the graph. Use the same rule for an admitted Map row that names the canvas. A same-Map item pick does not name a new focus destination and leaves the overlay and focus intact.

  Use the shell's view-focus state for frame and Map shortcut admission. Do not register a native hotkey or listen across applications. Handle actual `?` input, including a layout that sends Shift+Slash, without enabling shifted variants of ordinary keys.
- **Rejected:** Restore the last `FocusNode` unconditionally, let the navigator restore focus after the shell has selected a destination, or scope bindings to an OS hook. These options can focus a covered target, steal destination focus or handle a key outside Targrid.
- **Reversal cost:** Medium.
- **Important:** Yes, determines which actions win while a dialog, overlay, editor or another window has focus.
- **Chosen by:** User for X16, local keys and existing-dialog priority (Orca `msg_3c285b137378`); agent for destination focus.

### D6. Bind only the six named map actions through the Settings writer

- **Choice:** Put six X12 settings rows after Maps and before Diagnostics. Use the same Geist dropdown convention as Scan key, with a bounded list of unmodified letters, digits, F1–F24, Home, Page Up and Page Down. Keep conflicting candidates selectable so refusal can name the action that holds the key. Use one app-key table for names, default keys, labels, reserved T and 6, and overlapping fixed keys. Keep key aliases and `LogicalKeyboardKey` mapping in the UI adapter; store stable textual tokens in the existing settings JSON. Keep Home as floor-list navigation when the rail owns it; it cannot be reassigned to a rail action merely because Fit moves off Home. Retain the remaining focused-control and Map bindings. Live scan stays separate and Off remains allowed. Deserialize each known field independently and use the existing default for an invalid value. Resolve collisions without altering the scan binding; a default owner wins when falling back, otherwise keep the first valid binding in action order and restore the losing default, repeating only if that default conflicts. A valid saved swap or reuse of a vacated key round-trips. Legacy import preserves app-only shortcut settings rather than taking them from the imported file.

  Admit each edit at the front of the existing writer queue. A scan request checks committed shortcuts before making a native call. Its existing native-first operation, preference commit and rollback run as one writer turn for key changes, with the coordinator retaining native ownership and the same stop-generation checks. Do not enqueue a nested settings write or await a scan save from inside that turn. A competing app edit waits and validates against the committed scan key and any still-published native registration left by a failed rollback. Pass the latter as a read from the coordinator, not a second stored binding. The first committed claim wins. The edited dropdown alone shows its pending choice; keyboard dispatch, shortcuts sheet and Map help read the committed choice. A refusal or failed write shows at that row and does not erase another edit.

  On the canvas, unassigned Page Up and Page Down remain consumed to prevent the route from scrolling. A current assignment takes precedence. Unassigned Home does not fit the map; Home keeps its navigation behavior in the floor list.
- **Rejected:** Validate only at dropdown time or register only after saving. The first permits two claims while a write is pending, and the second can save a key the OS refused. A second settings store or queue would break ADR-0064.
- **Reversal cost:** Medium.
- **Important:** Yes, introduces a stored format and names the conflict rule on both controls.
- **Chosen by:** User for section placement and dropdown (Orca `msg_45e94391eb17`); agent for key set, conflict and restore mechanics.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Scope | X22 in the mounted frame | Another search entry point | Medium | Yes | User |
| S2 | Scope limit | Working app actions, legacy scan separate | Global app keys or future screens | Low | Yes | User |
| D1 | Surface and traversal | One modal, two focus stops | Two query fields | Low | Yes | User and agent |
| D2 | Results | Stable ranking and bounded previews from current owners | Another catalog or Select query | Low | Yes | Agent |
| D3 | Commands | Existing available actions and checked row IDs | Every key as a result | Low | Yes | User and agent |
| D4 | Item preview | Manual evaluator, shared price, cache-only icons | Inherit FIR or fetch icons | Low | Yes | User and agent |
| D5 | Focus | Named destinations, local dispatch and existing menus or dialogs keep their keys | Unconditional opener, a new float over an existing dialog or a native listener | Medium | Yes | User and agent |
| D6 | Bindings | Six rows, same writer, reject conflicts at admission | UI-only validation or save first | Medium | Yes | User and agent |

## Assumptions

- **A1:** X22's rows, fixed footer and sheet columns fit the test sizes with the shipped fonts and longest fixture labels. They have not been rendered in Flutter; the layout tests settle this. Depends on D1.

## Carried constraints

- **C1:** Item confirmation uses a manual inspection once and leaves a visible Map open. Kind: invariant. Destination: spec: `specs/workspace-shell/spec.md` → Requirement: Confirming a palette result uses the existing destination.
- **C2:** Palette lookup never requests data or an icon. Kind: invariant. Destination: spec: `specs/workspace-shell/spec.md` → Requirement: The command palette searches current data and available actions.
- **C3:** Both new floats stay in Targrid's own window. Named destinations and lower-layer focus remain subject to the frame's visibility rule. Kind: invariant. Destination: `DESIGN.md` → X22, Local floats and focus.
- **C4:** T and 6 are reserved without acting. The scan binding stays on its existing path; live dispatch uses only a saved key. Kind: deliberate gap. Destination: spec: `specs/settings-page/spec.md` → Requirement: Shortcuts saves six map bindings without key conflicts.
- **C5:** Rebinding does not replace focused controls' own keys, including Escape and rail Home navigation. Kind: invariant. Destination: spec: `specs/map-controls/spec.md` → Requirement: Map shortcuts step floors and reach the rail.
- **C6:** Palette item verdicts reset FIR. Kind: invariant. Destination: spec: `specs/verdict-presentation/spec.md` → Requirement: One plate per verdict.
- **C7:** Compact palette rows leave off the reason. Kind: invariant. Destination: spec: `specs/verdict-presentation/spec.md` → Requirement: One-line verdict reason.
- **C8:** Menus and separate dialogs keep their keyboard priority over new X22 shortcuts. Kind: invariant. Destination: spec: `specs/workspace-shell/spec.md` → Requirement: The command palette searches current data and available actions.

## Diagrams (FULL)

T1, mounted frame and action paths:

```mermaid
flowchart LR
  Search[Search and Ctrl K] --> Shell
  Shell --> Palette
  Palette --> Results[Read-only result model]
  Palette --> Sheet[Shortcuts sheet]
  Shell --> Destinations[Mounted areas and dialogs]
  Palette -->|confirmed identity| Shell
```

T2, one X22 layer at a time:

```mermaid
stateDiagram-v2
  Frame --> Palette: Search or Ctrl K
  Frame --> Shortcuts: ?
  Palette --> Palette: query or Show all
  Palette --> Shortcuts: All shortcuts keeps opener
  Palette --> Frame: Escape or admitted action
  Shortcuts --> Frame: Escape
```

T3, key contention within the existing queue:

```mermaid
sequenceDiagram
  participant S as Scan coordinator
  participant W as Settings writer
  participant N as Native trigger
  participant U as Shortcut dropdown
  S->>W: Admit scan rebind
  W->>S: Check latest keys and run rebind
  S->>N: Request native change
  U->>W: Queue app edit
  S->>W: Commit scan key if accepted
  W-->>S: Write result
  Note over S,W: Finish existing rollback on failure before next key edit
  W-->>U: Apply edit or report the action holding the key
```

T4, ownership through the stored format:

```mermaid
flowchart LR
  Section[Shortcuts section] --> Writer[Settings controller]
  Scan[Scan coordinator] --> Writer
  Writer -->|same preferences row| Store[Settings JSON]
  Writer -->|committed binding| Dispatch[Map key dispatcher]
  Writer -->|committed binding| Help[Shortcuts sheet and Map help]
```

## State & ownership (FULL)

| State | Owner | Lifetime and invalidation | Authoritative copy |
|---|---|---|---|
| Top modal and original opener | Shell owns one open route and its return target | Open to close or transfer to the sheet. No query survives the close. | Shell and route focus scope |
| Query, active identity, expanded groups and scroll | Palette session owns them | An input edit resets expansion. Current source updates and active row changes update the existing results. | Palette result model and scroll controller |
| Search inputs | Catalog, Quest Tree's corrected source, Map inventory and existing action owners | Accepted current mode or active workspace; the palette borrows them while open. | Existing owner publications |
| Preview decision, compact quote and icon | Pure projections; item icon cache owns cached files | Build from current usable facts; dropped with the laid-out result. | Selection evaluator inputs, quote projection and icon cache |
| Saved app and scan bindings | Settings controller | Persisted preference; only a committed writer turn replaces it. | Preferences row and published Settings |
| Applied native scan key | Scan coordinator and existing native source | Existing `ready` activation, rebind, rollback and stop lifetime. | Coordinator's registration state, not the sidebar choice |
| Pending option and row error | Each Settings control for its own edit | Ends on its completion unless a newer edit is already pending. | Per-control edit result |

## Failure & visibility (FULL)

| Component | Failure | Recovery and retry | Who finds out |
|---|---|---|---|
| Item, quest or map source | New data is not ready or failed. | Keep matches from usable current data. Otherwise show a loading line or a selectable failure row. Do not issue another refresh or download. | Player in that result group |
| Result command | An older callback no longer matches the current mode, workspace, row or action eligibility. | Ignore it; the current query and rows remain. | Player sees the current rows, not an outdated destination |
| Map pick | Settings save fails; or navigation changed while it was waiting. | Keep the current area on failure and use the existing Settings failure text in a shell notice so it is visible away from Map. If it commits late, keep the newer navigation and use the committed map on the next visit. | Player via current area and save message |
| Icon read | Stored file is missing, mismatched or cannot decode. | Show the generic icon without fetching or mutating the cache. | Player sees the generic icon |
| Focus target | Opener is removed, hidden, disabled or below a scrim. | Move to the next eligible X16 target. | Player sees focus on an available control |
| Rebind | Validation, registration or storage fails. | Keep committed app settings; retain the scan coordinator's native rollback, release and refusal behavior. A later edit can try again. | Player at the edited row |

## Resource bounds (FULL)

| Work | Bound | At the bound | Timeout and growth |
|---|---|---|---|
| Source scan and ordering | One pass over each changing current source for a nonempty query; retain at most 8 ranked matches per collapsed group and 200 per expanded group | Count further matches without retaining them. Exact hit count drives Show all and the refine hint. | No network or worker deadline. At 10x and 100x the comparisons grow with catalog length, not result storage. Avoid rescanning on pointer hover, row navigation or viewport paint. |
| Widget and icon work | One lazily built scrolling result list, at most four group headers and one footer; project only the built item rows | Scroll the result viewport, do not build a widget for each catalog item. | Cached files are already bounded by their owner; no lease, write, request or retained list of decoded images is added by the palette. |
| Focus and route state | One active result identity, at most four expansion flags, two palette focus targets and one original opener | Replace obsolete state; do not stack the two new floats. | Fixed regardless of search or reopen count. |
| Saved keys and edits | Six key fields, fixed dropdown options and the existing serial Settings queue | Validate against the committed state at admission. Existing busy guards continue to pause Map writes, including pin edits and map picks, while a scan rebind and any rollback hold the turn. | No second queue, retry or registration source. Native calls keep their existing deadlines; a failed write can require restoring and then releasing a key. |

## Flow & state gaps (FULL)

- When the picker is in Settings, Ctrl K may take focus from an editor. Keep the existing commit-on-blur behavior; do not write text again when the palette closes. Escape closes only its current layer. It does not clear a marker, close Settings or dismiss an answer until a fresh press reaches that layer.
- Source completion, a background scan or a catalog expiry can occur while typing. The preview always uses the manual FIR reset and current accepted facts. Confirmation does not carry an old verdict into the answer or use a saved item from another mode.
- A query can return only loading groups, only recovery rows, or no rows at all. The footer remains focusable. Recovery rows take the same keyboard route as ordinary results. Expanded rows that cease to be listed cannot remain active.
- While a save is in flight, Help and both app dispatch scopes continue to use committed keys. After a rejected native rebind, neither UI nor dispatch treats the attempted key as saved. A second claim can run only after the first reaches a write or rollback outcome.
- Verify both Ember rooms at 960 × 720, 1,081 × 720 and 1,920 × 1,080 with the bundled fonts, and keep the existing compact checks. Very narrow issues such as 320 px are not shipping blockers. No agent runs a live-game check. If a widget fixture needs verified artwork, fill the cache with `mise run maps:check` after the gaming check, or run the matching check in CI.

## Mechanism ledger (FULL)

| Mechanism | Build? | Reason |
|---|---|---|
| Bounded search model and stable result IDs | Yes | Reordering input while focused otherwise activates the wrong row; tests exercise the model without mounting the app. |
| Cache-only icon lookup and shared compact quote | Yes | Existing acquire can request or revalidate an icon; duplicating quote selection can disagree with the Map card. |
| One settings and scan admission point | Yes | An async native request can race an app-key save if each validates only at its own control. |
| Separate catalogue, icon prefetch, isolate or debounce timer | No | The current data sources already own caches and bounds. Measure the bounded query before adding another copy or worker. |
| New global listener or platform API | No | Flutter view-focus state and the scoped route already have the required information. |

## Risks / Trade-offs

- A single post-frame restore can run after a new layer opens. Fence it on current layer and destination state; test close, reopen and overlay transitions rather than checking focus node creation.
- A stable row ID is not a saved source version. Re-read the current source at confirmation and test an item and quest changing mode while selected.
- A modifier or layout alias can reach a fixed key from another branch. Prove actual handled key events for `?`, Ctrl K and ordinary app keys; use an unfocused view event rather than switching to a real game window.
- The legacy scan path changes its save admission but not its native behavior. Use held writes and a fake native port to prove ordering, failure and rollback without a running game.

## ADRs

- In force: ADR-0066 for frame and focus, ADR-0064 for the serial writer, ADR-0019 for legacy registration, ADR-0022 for icon ownership, ADR-0037 for Ember and ADR-0057 for corrected quest identity.
- No new ADR. The six preference values and conflict rule are specified in Settings; the existing architectural owners are unchanged.
