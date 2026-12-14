# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | List, the tree node menu and the inspector need the same status from `QuestTreeController`; the two existing details surfaces currently read independently (`lib/ui/quests/quest_node_menu.dart:178-182`, `lib/ui/quests/quest_inspector.dart:300-312`). |
| T2 State | Yes | Four List groups derive from the current wipe. The shell's session-local view choice gains a third value (`lib/ui/shell.dart:82`, `lib/ui/quests/quests_screen.dart:30-45`). |
| T3 Concurrency | Yes | The reader publishes across mode and wipe changes. Picture leases and a bounded read of bundled map identities can complete after the view changes (`lib/application/progress_reader.dart:189-245,277-355`, `lib/ui/trader_badge.dart:165-195,222-252`, `lib/maps/prepared_map_loader.dart:40-54`). |
| T4 Boundaries | Yes | One shared read interface over the effective corrected catalog and joined winners, plus a map ID join (`lib/application/manual_progress_controller.dart:144-174,200-205`, `lib/maps/live_map_normalizer.dart:153-165`). |
| T5 Volume | Yes | Quest and objective rows follow catalog size (`packages/targrid_progress/lib/src/progress_catalog_tasks.dart:185-189`, `packages/targrid_progress/lib/src/progress_catalog.dart:269-282`). |
| T6 Risk | No | The change adds no progress writer or picture host. It keeps existing edit fences and cache limits (`lib/application/manual_progress_controller.dart:157-170,603-607`, `docs/adr/0069-cache-catalog-pictures-together.md:14-18`). |

TIER: FULL

## Context

- Manual branch gate. The owner approved reuse of the Orca checkout. The pinned `sw` reported version 0.39.1 and interface 3; `sw vcs state` reported a clean Git branch `feat/add-quest-list-view` at `8d8c19fab559f07299aade77860ecb2ce59a03b8`. Planning and code resolve to the same worktree. After fetching `origin/main`, `origin/main...HEAD` was `0 0`, and neither main ref contained an archive of this name. No bootstrap or branch creation was needed.
- `ManualProgressController` exposes the corrected catalog and joined task-state winners with a current flag and a scoped write fence (`lib/application/manual_progress_controller.dart:144-174,200-205`). Recorded quest state and source are currently separate calls; UI code supplies edit admission (`lib/application/quest_tree_controller.dart:383-399`, `lib/ui/quests/quest_edit_feedback.dart:11-15`). A task's pending write and failed edit are not progress winners (`lib/application/quest_tree_controller.dart:396-400,445-458`).
- M11 evaluates all tasks once in catalog order. It treats Started as available and marked started, Finished as done, and Failed as done unless the catalog confirms restartability (`packages/targrid_progress/lib/src/task_rules.dart:18-69`). A result can be available with unchecked reasons; `QuestSuggestion.finishNow` requires available and no unchecked reasons (`packages/targrid_progress/lib/src/quest_graph.dart:262-274`). The graph's suggestion query omits done quests (`packages/targrid_progress/lib/src/quest_graph.dart:183-210`). The same result explains loyalty, dialogue and alternative gates (`packages/targrid_progress/lib/src/task_rules.dart:84-127,163-189,222-238`).
- The goal query accounts for missing Lightkeeper coverage (`packages/targrid_progress/lib/src/quest_graph.dart:237-259`). The next-loyalty query checks a recorded rank against the catalog and returns only the next level's thresholds (`packages/targrid_progress/lib/src/quest_catalog_queries.dart:145-169`). The existing objective rule uses recorded completion or an attained counter target; raw objective registers preserve explicit zero and false (`lib/domain/objective_progress.dart:5-27`, `lib/application/quest_checklist.dart:6-18`, `lib/domain/local_progress.dart:110-128`).
- The task catalog retains an objective's explicit maps and the task's optional map (`packages/targrid_progress/lib/src/parse_progress_catalog.dart:95-109,171-172`). The map checklist inventory comes only from markers (`lib/application/map_controller.dart:162-181`), so it cannot cover an objective without a pin. The shipped marker source carries the original map ID; Map's normalizer already joins its normalized name to a prepared map source key (`pubspec.yaml:57-63`, `lib/maps/live_map_normalizer.dart:148-166`). The prepared pack supplies labels and IDs without opening artwork (`lib/maps/prepared_map_loader.dart:37-38,84-90`, `lib/maps/prepared_map.dart:87-112,498-514`). The palette resolves prepared IDs or source keys, not raw source IDs (`lib/application/command_palette_sources.dart:94-102`). Map artwork replacement republishes a pack object with the same version (`lib/application/map_controller.dart:395-401`).
- View order and mount policy come from `QuestView`; the top bar measures the enum's widest label and number of segments (`lib/ui/quests/quests_screen.dart:27-62,495-517`, `lib/ui/shell_top_bar.dart:33-46`). Existing shell quest links use `openQuest`, which returns to Tree (`lib/ui/shell_area_descriptions.dart:194-208`, `lib/ui/quests/quests_screen.dart:219-244`). Palette map selection already saves settings, guards stale navigation, and restores Map focus (`lib/ui/shell_palette.dart:145-173`).
- `TraderBadge` has one visibility and lease mechanism; its ring currently takes recorded state only (`lib/ui/trader_badge.dart:95-111,132-178,297-351`). The cache already supports quest pictures (`lib/application/picture_cache.dart:216-232`). The real-font Tree harness loads bundled fonts explicitly (`test/ui/quests/quest_tree_geometry_test.dart:34-40`).

## Decisions

### D1: One pure state projection over a current publication

- **Choice:** Add a pure application projection keyed by quest ID. Feed it the effective catalog and current joined winners, or no winners if the projection is not current. Convert the winning player, loyalty and task registers to M11 inputs once and call `evaluateTasks` once per changed catalog or current winner publication. Extract M11's readiness and goal membership into shared package queries used by both the existing suggestion and the new projection. Reuse `traderLoyaltyProgress` for current and next levels and pass through unchecked standing. Use the same typed result in List, the menu and the inspector. Attach the current edit-disabled reason and saving state for the requested ID without re-evaluating the catalog. Move the current UI admission helper into that projection path; writes, retry, undo and their fences stay with their existing owners.
- **Rejected:** Have three widgets evaluate facts, use the advice projection's raw winners, or use `QuestGraph.suggest` as the List inventory. The last omits terminal quests and depends on a valid graph, which browsing does not need.
- **Reversal cost:** Medium.
- **Important:** yes, shared interface for the Tree redesign.
- **Chosen by:** agent. Present at build approval.

### D2: Separate recorded state from the List's availability

- **Choice:** Started goes to Active and Finished to Done. M11 puts a Failed quest in Done when restartability is false or unknown; the word and ring remain Failed. When the catalog confirms restartability, the entry gates decide Available now or Locked. The ring names that display status and the recorded state still says Failed. With readable current progress, no state or a clear leaves the record Unknown; M11 can still confirm availability.
- **Locked is a display group.** It means the List cannot confirm availability. M11's status and ADR-0043 and ADR-0055 rules do not change; unchecked reasons stay visible and are not described as failed checks. With no current readable projection, put every row in Locked with its scope-specific reason, no ring and no known state or source. Do not pass an empty substitute snapshot to M11. Show unknown trader availability counts instead of zero.
- **Reason text:** Show the first checked blocker, then the first unchecked fact if there is no checked blocker, on the row and in the menu. Show all reasons in the inspector. Preserve exact versus inferred alternative wording. Name the loyalty comparison; include the player's level only if the loyalty query can display it as a valid catalog rank. M11 keeps comparing the recorded event even when the UI cannot confirm that rank.
- **Rejected:** Treat M11's available status alone as confirmed, put all Failed records together as finished, or substitute empty progress while a wipe loads. Those cases would claim an unlock or a past state without evidence.
- **Reversal cost:** Medium.
- **Important:** yes, group membership and labels are visible.
- **Chosen by:** agent recommendation for explicit owner approval before apply.

### D3: Map ranking uses explicit objective maps, not marker coverage

- **Choice:** Rank distinct candidate quests across the current mode, regardless of the List's visible status and filters. An Active or confirmed Available quest can count once per exact known map with an objective marked required and not recorded complete. Use the existing completion rule for count and complete registers. An unrecorded objective counts as still to do for ranking; its displayed progress remains Unknown. An optional or unknown-optional objective does not contribute, but stays in the quest details. Do not use a quest-level map in place of an objective's map or expand a missing or any-map objective to all maps. Rank by total quests, then Active quests, then prepared map order. Separate active quests from pickup quests, naming the known trader. Other ideas shows the remaining ranked maps. No time estimate or Plan this raid action.
- **Fixture coverage:** No optional flags are missing among the 1,416 objectives in the shipped raw quest catalog (`pubspec.yaml:64`). The raw regular and PvE excerpts also have no missing flags among 117 and 110 objectives, respectively (`packages/targrid_progress/test/fixtures/tarkov_dev/regular_tasks.json`, `packages/targrid_progress/test/fixtures/tarkov_dev/pve_tasks.json`). The graph projections retain neither objective maps nor optional flags and do not test ranking coverage.
- **Rejected:** Rank by number of objectives, visible markers, a raw unchecked `available` result, or a proposed duration. None answers how many distinct quests have supported work on that map.
- **Reversal cost:** Medium.
- **Important:** yes, changes the card's recommendation.
- **Card states:** Keep one status line of stable height when the card cannot show a recommendation. Check the current progress input first, then the map lookup. Distinguish checking from unavailable in either case. If the List already shows the same cause and its recovery action, the card does not repeat either. A same-scope refresh that retains usable inputs leaves the recommendation visible.
- **Chosen by:** agent (Ormy chose the ranking, required-objective rule and missing-input treatment for the plan). Present the rule at build approval; the owner checks it in play at milestone close.

### D4: Resolve exact map identities through the prepared inventory

- **Choice:** Factor the existing source ID to normalized-name join out of marker normalization. Use it with the shipped source and the current prepared inventory, without downloading artwork, scanning pins or reading a second live snapshot. Key the lookup by `PreparedMapPack.version`, not the pack object's identity. Replacing an artwork record with the same version neither discards nor reloads the join. Load once on first use and parse the bundled source off the UI isolate; do not keep the source body. Accept exact prepared IDs, source keys and uniquely joined original IDs. Do not guess unresolved identities or fold a variant into its base map for a raid recommendation. In particular Night Factory and Ground Zero level 21+ are not recommendations for the base map. For grouping, use an explicit filtered map first, then the quest's known primary map, then the single known objective map, then Multiple maps or Map not known. No single Map action is shown for Multiple maps unless the filter supplies the destination. Preserve catalog order inside a group. Route Map actions through the existing guarded shell navigation; do not select a quest marker.
- **Rejected:** Extract source IDs from marker IDs, hard-code a table that drifts from the pack, or require a new live map publication. The existing pinned map facts can answer the identity join, even for objectives without markers.
- **Reversal cost:** Low.
- **Important:** yes, defines what the player can group or open; Ormy approved the exact join.
- **Chosen by:** agent (the coordinator approved the join; grouping order is the implementation recommendation).

### D5: Keep the views and details independent of loading and focus

- **Choice:** Add List before Tree in `QuestView` and choose it initially. Keep the existing mounted Tree, its scroll and Ctrl F, palette quest picks and inspector tree links. Keep List controls and selection session-local and mode-scoped, separate from the Tree's trader, reward filter and selection. One inspector instance renders the visible view's selection; Progress keeps its existing Tree selection behavior. List takes current data even if the graph cannot render. In that case the inspector still shows known state and rewards but says the path and unlocks cannot be drawn. Follow the frame's focus order and restore the List row if it is still visible; otherwise restore List's default control. Reuse the current pane, filter and tab treatments. Add List specifics to X15 and update X24 for labels and rings; X16 and X23 own frame and empty-state behavior. Use Geist for list text and tabular counts, Literata in headers and existing trader initials. The 210 px sidebar becomes a trader picker when the actual pane cannot fit both columns. Map headings identify groups when By map is on. The list scrolls vertically and builds rows on demand. Do not introduce a data table. Put the 4 px row bar in a final task and use the shared bar from `restyle-quest-progress`; ask Ormy before implementing another if that change has not merged.
- **Map action (Ormy, pre-ship):** Keep the row's Map button. Name its destination in the tooltip and accessible label using the existing map name. No new column or action.
- **Row wording (Ormy, after archive):** Available and Locked rows omit Unknown when there is no recorded state. The inspector still shows Unknown under State; recorded states and sources remain on rows.
- **Graph failure:** Read the selected List task directly from the effective catalog. The inspector and existing state writer use that catalog identity independently of graph construction. Keep Tree-only links, graph traversal and Tree focus gated on a usable graph. A graph failure alone does not disable a valid List quest's existing state controls; Manual still validates the write. A damaged catalog with duplicate quest IDs is not a usable List catalog and gets an Item and map data recovery action. Do not select one of the conflicting rows or use it to confirm availability.
- **Rejected:** Reuse the selected tree node as List's only selection, duplicate the inspector, depend on the desktop window width alone, or build a local copy of the Progress bar.
- **Reversal cost:** Medium.
- **Important:** yes, tab, keyboard and layout behavior.
- **Chosen by:** agent, within the approved design and Ormy's shared bar decision.

### D6: Add the quest picture to the existing lease path

- **Choice:** Keep trader portraits on rows and quest pictures in the inspector only. This follows the approved List layout but differs from the M14 roadmap sentence that puts both pictures on quest rows. Correct the roadmap in the implementation task only after owner approval. Reuse the badge viewport's show and clip admission and the existing quest-kind cache lookup. Share their lease lifecycle. Draw the picture in a fixed 2:1 frame with a neutral placeholder until ready; never reuse an old quest's image. Show objective descriptions and current recorded values with the existing objective progress rules and no new objective edits. Count recorded completion against the listed objectives and name that scope. With no recorded objective progress, show neither an empty bar nor a zero; a recorded zero is valid.
- **Rejected:** Eagerly load pictures from the list, hold a lease when hidden, or manufacture completion from a Finished record. The quest picture belongs to the shown inspector; objective records are independent.
- **Reversal cost:** Low.
- **Important:** yes, player-visible and extends the shared picture lease consumer.
- **Chosen by:** agent (Ormy chose inspector-only quest pictures and recorded-only objective progress for the plan; the owner confirms the roadmap correction at build approval).

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Scope | List and shared state | Three view restyles | Medium | Yes | User |
| S2 | List controls | Map and Kappa filters, grouping, existing Map and state actions, trader portraits on rows, quest picture and objective readout in the inspector | Smaller list, a second picture on each row or a raid planner | Medium | Yes | Agent (Ormy); owner confirms picture placement |
| D1 | State ownership | Pure shared projection from current joined inputs | Widget rules, raw facts or graph-only suggestions | Medium | Yes | Agent |
| D2 | Missing and Failed states | M11 terminal rule, explicit unknowns and named locks | Boolean availability, guessed progress | Medium | Yes | Agent, proposed for owner approval |
| D3 | Next raid | Distinct eligible quests with required objectives on exact maps, Active tiebreak, explicit missing inputs | Optional objectives, pin coverage, counts per objective or timing | Medium | Yes | Agent (Ormy) |
| D4 | Map identity | Existing source join and prepared inventory | Guesswork or second feed | Low | Yes | Agent; join approved by Ormy |
| D5 | Views and focus | List selection separate, shared inspector and bar | Duplicate inspector, bar or navigation | Medium | Yes | Agent; bar ownership set by Ormy |
| D6 | Picture and objectives | Quest picture in the inspector only, visible lease and recorded objective facts | Row quest thumbnails, eager download or inferred objective progress | Low | Yes | Agent (Ormy); owner confirms picture placement |

## Assumptions

None.

## Carried constraints

- **C1:** List groups and edit feedback cannot derive a recorded state or a new gate. Kind: invariant. Destination: spec: specs/quest-list/spec.md → Requirement: Every quest has exactly one status group.
- **C2:** Suggestions use explicit maps of required objectives only, count a quest once per map and do not claim inventory or turn-in readiness. Kind: invariant. Destination: spec: specs/quest-planning/spec.md → Requirement: Next-raid suggestions rank explicit objective maps.
- **C3:** Objective progress is read-only here. Unknown values do not become zero. The shown quest picture borrows a cache lease and can disappear without changing those facts. Kind: invariant. Destination: spec: specs/quest-list/spec.md → Requirement: Quest details show catalog pictures and recorded objectives.
- **C4:** A bad graph must not block List when catalog rows are usable. Kind: invariant. Destination: spec: specs/quest-list/spec.md → Requirement: List explains unavailable inputs.
- **C5:** List supplies no Tree node badge or new Map checklist word. Kind: deliberate gap. Destination: spec: specs/trader-badges/spec.md → Requirement: A badge ring describes a known quest state.
- **C6:** Locked is a Quests display group. It does not change M11's statuses or turn unchecked facts into failed checks. Kind: invariant. Destination: spec: specs/quest-list/spec.md → Requirement: Every quest has exactly one status group.
- **C7:** Unreadable progress is never substituted with an empty snapshot for the evaluator. Kind: invariant. Destination: doc comment: `lib/application/quest_state_projection.dart` `QuestStateProjection`.
- **C8:** Recommendations only join exact known map IDs. Unresolved or ambiguous IDs never match on display text. Kind: invariant. Destination: spec: specs/quest-planning/spec.md → Requirement: Next-raid suggestions rank explicit objective maps.

## Diagrams (FULL)

```mermaid
flowchart LR
  Reader[Corrected catalog and joined winners] --> State[Pure quest state projection]
  Rules[M11 gates and goals] --> State
  State --> Menu[Node menu]
  State --> Inspector[Quest inspector]
  State --> List[Quest List]
  Maps[Pack identity lookup] --> List
```

```mermaid
flowchart TD
  Quest[One quest and current progress] --> Ledger{Readable current projection?}
  Ledger -->|No| Locked[Locked with reason]
  Ledger -->|Yes| M11{M11 result}
  M11 -->|Started| Active[Active]
  M11 -->|Done| Done[Done]
  M11 -->|Ready with no unchecked gates| Available[Available now]
  M11 -->|Blocked or unchecked| Locked
```

```mermaid
sequenceDiagram
  participant P as Progress reader
  participant Q as Quest projection owner
  participant UI as List and details
  P->>Q: Retire current wipe on scope change
  Q->>UI: Unknown progress; new mode catalog only
  P->>Q: Publish matching winners and catalog
  Q->>UI: New status groups, reasons and summaries
```

```mermaid
flowchart LR
  Catalog[Objective map ID] --> Join[Exact identity join]
  Source[Bundled map ID and source key] --> Join
  Pack[Prepared key, ordered ID and name] --> Join
  Join --> Rank[Candidate map ranks]
  Join --> Navigation[Existing guarded Map action]
```

## State & Ownership (FULL)

| State | Owner | Lifetime and invalidation | Authoritative copy |
|---|---|---|---|
| Catalog, joined progress and edit fences | Progress reader and Manual own reads and write admission respectively | Invalidated by existing mode, scope and catalog rules | Current publication and ledger |
| Gate and goal results | Quest controller memoizes the pure projection by effective mode, catalog and current winners identities | Replace immediately on scope or current-flag change; no results from old wipes | Read-only derived snapshot |
| List controls and selected quest | List session owner | Per app session and mode; prune selected IDs and filters against current catalog and map inventory | In memory only. Tree's session remains separate. |
| Map identity lookup | Existing pack loader | One success or failure for the current `PreparedMapPack.version`; artwork updates within the version leave it alone | Shipped map source and prepared inventory |
| Image holds | Shown picture consumer; shared cache owns requests, storage and backoff | Release on hide, identity change or disposal | Catalog link and matching cache lease |

## Failure & Visibility (FULL)

| Component | Failure | Recovery | Who finds out |
|---|---|---|---|
| Catalog or progress | Loading, no data, or progress read failure | Existing catalog/progress refresh; no new retries or edits | List explains the missing input; past results disappear |
| Tree graph | Cycle or bad prerequisite prevents drawing | Existing Tree recovery; independent List rows remain | Inspector explains why path and unlocks are missing |
| Map identities | Loading, unreadable, or individual ID not resolved | Keep quest rows and omit unknown destinations. No automatic retry for a failed bundled lookup at the same version. A different pack version or new app session can read again. | Map not known for a row without an identity; "Checking map data" or "Map data unavailable" in the card if the input itself is missing |
| Next-raid card | Current progress is loading or unreadable, or usable inputs yield no candidate | Keep one status line of stable height. When the List already shows a progress read error, leave the card's status line empty. | "Checking progress", "Progress unavailable" when there is no read error above, or "No next raid suggestion" respectively |
| Pictures | Missing link, refused body or invalid image | Existing cache behavior on next show | Placeholder or initials; details do not wait |
| Map action | Settings save fails or navigation becomes stale | Keep the current area and the existing focused target; no second write or late switch | Existing error feedback for a failed save |

## Resource Bounds (FULL)

| Resource | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Quest facts and gate results | One current catalog and one transient progress conversion; one derived record per quest | Replace old projection, no history scan or retained copies per mode | Synchronous pure work | Linear in catalog and gates; do not recalculate on scroll, filtering or pending writes |
| Map groups and recommendation | At most one List row per quest and one rank entry per prepared map; each supported map and quest pair contributes once | Skip unresolved maps; no repeated marker traversal | Synchronous after metadata | Work grows with objective links; row widgets build only near the viewport |
| Bundled map source | One shipped source file per `PreparedMapPack.version`; once-only read and off-isolate parse | Keep only joined IDs. Reject a body larger than the existing 16 MiB map-source body ceiling (`lib/data/live_map_refresh.dart:10-14`) before decoding. | Existing asset read | No repeated decode on progress, view switch or same-version artwork replacement |
| Picture work | ADR-0069 cache bounds, one inspector picture plus shown badges | Existing queue, cancellation and revalidation | Existing 15-second GET deadline | No new downloading from the hidden view or hidden rows |

## Flow & State Gaps (FULL)

- When the mode or active wipe changes, remove the old publication before evaluating new gates. Use the catalog only from the effective mode. Catalog-only flags can still display. Do not call the M11 evaluator with an empty progress snapshot as a stand-in for an unreadable one.
- List selection cannot move Tree's viewport. If a selected row moves to a different group after an edit, its inspector can keep showing the selected quest until the player changes selection or its catalog entry leaves. If the opening row is gone when the overlay closes, restore the List region. An inspector link that names a Tree action still switches to Tree; a Map action uses the frame's existing guarded save and switch.
- The map source can still be loading while catalog and progress are ready. Keep rows and status counts usable; render map-dependent controls when identities arrive. Ignore a lookup result only if its version is no longer current. Do not match an unlisted ID by display text.
- A refresh that retains usable inputs leaves the current recommendation in place. If a necessary input is missing, the card names the input and distinguishes loading from unreadable. A catalog, progress or map banner can provide the recovery action; the card does not duplicate it. Reserve the no-suggestion line for usable inputs with no eligible map.
- Quest image readiness is independent of progress and mode reads. Do not display a late image from a hidden or rebound lease. The shared cache owns cancellation and read/write order.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why | Evidence that would change the call |
|---|---|---|---|
| Pure shared quest snapshot | Yes | Three consumers need matching classification and reasons | A caller that cannot use the current progress publication |
| Separate List and Tree selection | Yes | List must not reset Tree view or need a graph | An approved shared-selection workflow with a clear focus contract |
| Exact map identity lookup | Yes | Objectives without pins still need grouping from catalog evidence | The catalog supplying prepared map IDs directly |
| Second progress read, separate picture cache or new retry | No | Existing owners publish the needed state and own recovery | A source change with an approved owner and contract |
| Time estimate, suggested item quantities or raid planner | No | Gates and maps do not predict completion or duration | M16's raid plan and owner review |
| New shared table or local progress bar | No | List is a grouped browsing view; the Progress change owns the shared bar | Ormy decides if the Progress bar cannot be reused in this change |

## Risks / Trade-offs

- Unknown gates can put many quests in Locked early in a wipe. Reasons explain why without assuming the player lacks an unlock. The in-game comparison remains the owner's M14 check.
- Facts may name more than one map or lack an ID the prepared inventory can resolve. The recommendation can omit a useful map but never invents one. A surviving list row still shows when its map is unknown.
- Measure the List with real fonts in both Ember rooms at the X16 widths, including the first docked width. Use wrapped filters and complete lock text in the inspector. Do not change the app frame to address very narrow unqualified List widths.
- The work fits one change if the state projection stays pure, the scope excludes the raid planner, and the shared bar lands separately. The owner can instead split at the plain List after projection, leaving the recommendation and picture styling for a dependent change.

## ADRs

- **In force:** ADR-0043 and ADR-0055 (M11 availability remains unchanged; Locked in List is a display grouping), ADR-0053 (graph and catalog facts), ADR-0057 and ADR-0068 (joined quest progress), ADR-0058 and ADR-0059 (loyalty and goals), ADR-0066 (frame and focus), and ADR-0069 (picture policy).
- **To record during apply:** none. The new requirements are view behavior. Update `DESIGN.md` X15 and X24, the M14 roadmap picture placement, and the existing picture credits and architecture consumer entry.
