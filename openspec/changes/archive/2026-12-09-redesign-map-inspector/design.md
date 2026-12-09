# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | The shell holds the tab and focus state. Map inspector, marker preferences and the quest checklist change together. Extract reveal crosses `MapScreen` into `MapWorkspace` to focus the canvas (`lib/ui/shell.dart:80-96,671-682`, `lib/ui/map_inspector.dart:117-152`, `lib/ui/map_screen.dart:55-62`, `lib/ui/map_workspace.dart:154`). |
| T2 State | Yes | Four session tabs replace the interim set. Group controls derive all-on, mixed and off from existing category preferences (`lib/ui/map_inspector.dart:19-35`, `lib/ui/marker_preferences.dart:427-448`). |
| T3 Concurrency | Yes | Overlay focus waits for layout and marker writes use the serial settings writer (`lib/ui/shell.dart:193-218`, `lib/application/settings_controller.dart:204-221`). No new timer or worker. |
| T4 Boundaries | Yes | The checklist interface shifts from separate task and objective sets to a task-scoped membership lookup (`lib/application/manual_progress_controller.dart:446-458`). |
| T5 Volume | Yes | Pin counts and objective lists are projections of existing records. No new retained history or independently growing queue. |
| T6 Risk | No | The change does not add permissions or change which progress and settings records the existing writers may save. |

TIER: FULL

## Context

- The owner approved reusing the clean Orca branch for sh1ny/specwright#258. Manual branch gate: the planning root and code checkout are the same repo; pinned `sw` 0.39.1 reported interface 3; `sw vcs state` reported clean `feat/redesign-map-inspector`; `HEAD`, `main` and refreshed `origin/main` were all `c0ceeca30266f77c1b8ed4eac3ab1ace5c4b363b`. The branch was zero commits ahead and neither main ref had an archive of this name.
- The shell holds the Map tab alongside the no-fit marker summary (`lib/ui/shell.dart:80-84,671-682`). Show filters sets Markers as current and moves focus to Find markers after layout (`lib/ui/shell.dart:203-218`). General overlay entry currently asks traversal for the first focus target (`lib/ui/shell.dart:193-200`), and restoration checks opener eligibility (`lib/ui/shell.dart:275-296`).
- Map publishes the full selected map inventory separately from viewport projections (`lib/application/map_controller.dart:114-118,466-491`). `MarkerFacts` caches counts, traders and two independent identity sets per content generation and map (`lib/ui/marker_preferences.dart:36-77`). Both placed quest items and objective zones carry the original objective ID in `details.id` and the task ID in `details.quest.id` (`lib/maps/live_map_normalizer.dart:627-635,748-758`). The catalog can share an objective ID across tasks (`packages/targrid_progress/lib/src/progress_catalog_tasks.dart:467-470`).
- The current checklist orders started quests with map markers first, but still builds every started task and objective. Shared register values and cross-task attribution come from the catalog and winners, not from map data (`lib/application/quest_checklist.dart:173-224,234-252`). The widget separates unknown mode, unavailable progress, initial load and missing catalog (`lib/ui/map_quests_section.dart:86-121`). `ManualProgressController` keeps mode-matched corrected catalog data and joins the task-state winners (`lib/application/manual_progress_controller.dart:248-261,779-785`).
- The Raid section already reads eligible extracts independently of the visible viewport and has an injected age clock (`lib/application/map_controller.dart:514-552`, `lib/ui/map_inspector.dart:197-252`). Existing pins use the selected Map ID with the settings Map ID as the startup fallback, and disable actions while saving (`lib/ui/map_inspector.dart:265-320`).
- Category keys and group order come from one table (`lib/domain/marker_categories.dart:33-42,54-64`). The detail switches and bulk actions use `markerFilters`; `Show all quests` has its own saved field (`lib/ui/marker_preferences.dart:339-364,427-457`, `lib/application/settings_controller.dart:325-332`). ADR-0064 keeps edits on one writer and publishes after a successful save.
- The Map inventory has its own `_inventoryLoading` flag and pack failure. The separate `loading` flag also covers picture requests, so it cannot tell the checklist when metadata is missing (`lib/application/map_controller.dart:204-231,810-825`).

## Decisions

### D1: Keep one Map tab selection and one scrollable body

- **Choice:** Keep the shell's session tab state. Use Raid, Plan, Markers and Pins in that order, with Raid the initial tab. Use the X11 segmented header and existing Ember roles. Only Pins has a count in this change, after its name when nonzero, as in the mockup. Use one pin subset for the count and rows, keyed by selected map and saved-pin list identity so a pan does not recount it. The new tab body starts at the top. Place extracts above the checklist in Raid with 14 px between sections. Give Plan an empty body with no placeholder, disabled action or count.
- **Rejected:** Persist the tab or mount all tab bodies in a stack. Session state is enough and inactive tabs should not keep progress listeners or timers running.
- **Reversal cost:** Low.
- **Important:** Yes. Defines the tab contents and what survives navigation.
- **Chosen by:** User for the tabs and Plan's scope. Agent for ordering, scroll reset and the nonzero Pins count from the Map mockups, within the owner's delegation.

### D2: Join objectives by map inventory and task-scoped identity

- **Choice:** Build one task-to-objective membership lookup in the existing `MarkerFacts` pass. Admit only `QuestItems` and `QuestObjectives`; don't use the looser `isQuest` check (`lib/domain/map_marker_query.dart:52-55`). Pass membership to `ManualProgressController.questChecklist` and the pure checklist projection. Filter before building rows. Keep only started tasks with at least one match, trader and task order, and catalog order within each task. Use the controller's existing corrected catalog and joined progress winners. Keep shared progress and its attribution even if the other task is not listed. Remove the old per-row "On this map" tag because every row in the section now belongs to this map. Keep optional, done, count, pending, failure and Undo or Redo labels and controls.
- **Rejected:** Filter by objective ID alone, widen a task match to every objective in that task, or infer locations from text or from unjoined source map IDs. These paths can show another task's variant or an objective without a place on the selected map. Using currently visible markers would make a completed objective disappear from its own checklist when its marker goes away.
- **Reversal cost:** Low. It changes a read projection, not identity or storage.
- **Important:** Yes. Defines which objectives can be edited in Raid.
- **Chosen by:** Agent within the owner's delegation. The owner chose current-map objectives and no new data source.

### D3: Use existing category preferences for both control levels

- **Choice:** Record the owner's 2026-12-01 UI pass decision 4 and Orca reply `msg_0e86647ffc50` in `DESIGN.md` X13. The order is any read-only no-fit summary, the approved help line, wrapping group chips, Find markers, quest name and trader filters, Show all and Hide all, then the grouped rows. Use each applicable group's existing name, order and saveable keys. Count all of its map markers, not merely the eligible or onscreen ones. Count stored map pins for Yours. Use Ember selected-chip colours for the label and keep the count in Ink Tertiary. Announce each chip as a toggle with its label, count, pressed state and whether it is disabled. A group is pressed only when all its applicable categories are on. A press on an all-on group turns them all off; a press on a mixed or all-off group turns them all on.

  Submit one edit through `SettingsController.save` with just the group's applicable keys. Derive the target state against the committed settings the writer passes to the edit. The keys describe the map at activation. Keep the existing busy disable rule and committed presentation for detail and bulk controls. No search, quest filter, Show all quests or other map's inapplicable category preference changes.
- **Rejected:** Save group state independently, or make one write per category. Both would let the group chip and detail rows disagree during a save or after a failure.
- **Reversal cost:** Low.
- **Important:** Yes. Adds an action and defines which settings it changes.
- **Chosen by:** User for the visible chips and their semantics. Agent for the single existing write path and map-wide counting against applicable rows.

### D4: Keep focus with the command's destination, then the opener

- **Choice:** On Map, `_focusOverlay` and the covered fallback in `_restoreFocus` use the active tab's actual header control, not the first focusable control. A docked-to-overlay resize keeps existing focus if it was already inside the inspector. Show filters wins over the default and focuses Find markers after the tab mounts, in either layout. When that opener disappears, ADR-0066 chooses the current overlay tab if the overlay remains open, otherwise the Map region. User tab activation keeps focus on its header control. Programmatic active-tab focus scrolls that control into view if needed. No-fit publication only updates the Markers summary. It never opens the panel or selects another tab, and offscreen, cleared and now-fitting selections do not leave a summary. Changes to group or quest filters, the tab or the inspector do not change X18/X23 geometry or Escape layer priority.

  A Raid extract action submits the row's marker ID and rendered content generation to the controller. Check generation and current raid highlight membership before the existing category and floor eligibility check. Reuse the selection and pan rules of `revealMarker`, and return whether the request was admitted. A stale row cannot select, pan, move focus or close a sheet. On success, close only an overlay inspector and use the Map canvas focus node (`lib/ui/map_workspace.dart:154`) through a named `MapScreen` seam. Pass it as the close's destination so the shell skips the opener restoration (`lib/ui/shell.dart:236-240`) and focuses the canvas once the scrim no longer covers it. Keep the docked inspector open and keep its existing row interaction.
- **Rejected:** Always focus the first tab, always restore the last inspector opener after a reveal, or auto-open Markers when a bubble has no room. The first can focus a different tab from the current one. The second ignores the destination. The third would interrupt the chosen tab and cover a compact Map without a player action.
- **Reversal cost:** Low.
- **Important:** Yes. Defines which layer receives focus after a command or resize.
- **Chosen by:** Agent within the owner's delegation. The owner approved ADR-0066 and the change 5/6 focus paths.

### D5: Keep extract and quest states independent

- **Choice:** Leave the extract age timer in the extracts subtree. The checklist retains its existing unavailable, loading and missing catalog states ahead of any empty result. With usable progress, keep the no-started-quest guidance if no known task is started. Otherwise, when the selected inventory is loading, show an X23 static loading state. Expose `MapController.inventoryLoading` as a read of `_inventoryLoading`, not picture `loading`. On pack failure, show that map data could not be opened and suggest restarting Targrid.

  Once the pack is loaded with no failure, `preparedMap == null` means the selected ID has no supported inventory: `_bindSelectedMap` resolves the ID through the pack, and `publishMarkers` installs live inventories only for IDs in that pack (`lib/application/map_controller.dart:367-376,476-482`). Suggest choosing a supported map. Do not use `MapController.unavailable`: it also covers a bound map whose artwork cannot draw (`lib/application/map_controller.dart:177-182`). A bound inventory can supply its objectives before its artwork is available. Only a bound inventory with no matching objectives gets the current-map empty state. A different map or mode never shows the previous scope's objective controls, and a same-scope reread retains usable rows under the existing controller rules.
- **Rejected:** Hide objectives until extracts are read, hide extracts on a quest failure, or fall back to all tasks on an empty marker inventory. Each would turn one source's state into a misleading result for the other.
- **Reversal cost:** Low.
- **Important:** Yes. Defines what appears while data is missing or changes scope.
- **Chosen by:** Agent within the owner's delegation.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Map tabs | Raid, Plan, Markers and Pins; no planning yet | Keep the interim tabs or add M16 actions | Low | Yes | User |
| S2 | Group switch location | Chips and detail switches inside Markers | Map controls or detail switches alone | Low | Yes | User |
| D1 | Tab lifecycle | Session selection, one body, Pins count by map and saved pins | Persistent tab or mounted inactive bodies | Low | Yes | User and agent |
| D2 | Objective membership | Match task and objective in the active inventory | Unscoped ID, task-wide match or visible markers | Low | Yes | Agent |
| D3 | Group writes | Accessible chips and one edit of existing category keys | Separate state or multiple writes | Low | Yes | User and agent |
| D4 | Focus and reveal | Current overlay tab by default; admitted reveal names the canvas | First tab or automatic Markers | Low | Yes | Agent |
| D5 | Data states | Independent extracts and objective states; metadata readiness precedes no-match | Wait for extracts or list other maps' objectives | Low | Yes | Agent |

## Assumptions

- **A1:** The four tabs and grouped Pins count fit without horizontal scrolling at the specified sizes and normal scale with bundled fonts. Verify at 960 × 720, 1,081 × 720 and 1,920 × 1,080 in both rooms; also check reachability at 1,081 × 720 with 150% text. Depends on D1.

## Carried constraints

- **C1:** Plan remains selectable and empty until M16. Kind: deliberate gap. Destination: spec: `specs/workspace-shell/spec.md` → Requirement: Inspector preserves the workspace.
- **C2:** Group chips and detail switches stay in Markers, never on the map. Kind: invariant. Destination: spec: `specs/marker-preferences/spec.md` → Requirement: Markers groups can be switched together.
- **C3:** Objective membership is independent of floor, search, viewport and marker visibility. Kind: invariant. Destination: spec: `specs/quest-checklist/spec.md` → Requirement: Quests lists the mode's started tasks.
- **C4:** The covered map stays mounted and out of keyboard order; focus follows a named destination before an eligible opener. Kind: invariant. Destinations: `specs/workspace-shell/spec.md` → Inspector preserves the workspace; `specs/map-controls/spec.md` → This raid lists the matched extracts (Reveal from the overlay). ADR-0066 C11 gives the frame-wide rule.

## Diagrams (FULL)

T1 and T4. Inspector dependencies and projection boundaries:

```mermaid
flowchart LR
  Shell -->|session tab and focus| Inspector
  Map -->|current inventory| Facts[Marker facts]
  Facts -->|task and objective membership| Checklist
  Progress[Manual progress] -->|catalog and winners| Checklist
  Facts -->|group keys and counts| Groups[Group chips and detail switches]
  Settings -->|committed category preferences and pins| Groups
  Checklist --> Raid
  Map -->|eligible extracts| Raid
  Raid --> Inspector
  Groups --> Inspector
```

T2. Only explicit actions change the tab:

```mermaid
stateDiagram-v2
  [*] --> Raid
  Raid --> Plan: select Plan
  Plan --> Pins: select Pins
  Pins --> Markers: Show filters or select Markers
  Markers --> Raid: select Raid
  Markers --> Markers: close or reopen, switch area or map
```

T3. Group save through the same writer as detail switches:

```mermaid
sequenceDiagram
  actor Player
  participant Markers
  participant Settings
  participant Store
  Player->>Markers: Activate group chip
  Markers->>Settings: Submit one category edit
  Settings->>Store: Save next committed value
  alt Success
    Store-->>Settings: Saved
    Settings-->>Markers: Publish group and detail state
  else Failure
    Store-->>Settings: Write failed
    Settings-->>Markers: Keep last saved value and report failure
  end
```

## State & ownership (FULL)

| State | Owner | Lifetime | Rebuild | Authoritative copy |
|---|---|---|---|---|
| Inspector open, Map tab and current focus target | Shell and Flutter focus tree for their respective state | Session | Toggle, tab action, Show filters, overlay threshold or focus restoration | Shell and focus tree |
| Read-only marker summary | Map layout is the only publisher | Current selection and layout | A bubble fits, becomes offscreen, or selection clears | Map layout result |
| Group counts, applicable keys and objective membership | Marker facts derive from Map inventory; saved pins come from Settings | Current inventory and selected map | Content or map changes; pin save updates pin counts | Map and Settings publications |
| Category and pin edits | `SettingsController` | Existing durable settings and pins | Existing write and readback rules | Committed settings and saved pins |
| Quest states, objective values and failures | `ManualProgressController` and existing progress writer | Active mode and wipe | Existing notifications; membership comes from the current map on each projection | Progress and catalog publications |
| Matched extracts and screenshot age | Map for matches, map session for time; extracts subtree formats age | Current evidence and visible Raid body | Existing matching rules and age tick | Map and map session |

## Failure & Visibility (FULL)

| Component | Failure | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| Group save | The writer does not commit the edit | Existing settings error; group and rows keep committed state and accept another action when idle | Yes, manual action | Player |
| Objectives | Missing mode, progress unavailable or no task catalog | Existing compact message or banner and next step | Existing Settings controls only | Player |
| Objective membership | Inventory still loading, pack failed, loaded pack has no inventory for the selected ID, or bound inventory has no matching objective | Loading or compact failure with next step while inventory is unavailable; map-specific empty only after binding. Missing artwork does not change the result. | No request from the inspector | Player |
| Extract row | No match, or an old row has become ineligible | Keep existing empty copy or ignore the old action | Yes, once eligible | Player |
| Overlay opener | Opener is removed, hidden or under a scrim | Existing ADR-0066 focus fallback | Not applicable | Player |

## Resource Bounds (FULL)

| Work | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Group presentation and one edit | Eight groups, at most 19 saveable keys, current map pins | Use one settings edit per press; existing busy rule | Existing save behavior | Fixed key set; count pins when selected map or saved pins change, not per map paint |
| Marker membership | One cached facts snapshot per controller, with one entry per distinct mapped task and objective | Replace on map or inventory change, never accumulate old entries | None | Linear in current inventory only when it changes; multiple positions deduplicate |
| Checklist rows and shared attribution | At most the accepted catalog objective entries | Use the one inspector scroll owner; allocate display rows only for map matches | Existing progress read | Membership lookups precede row building; no work per extract age tick or pan |
| Tab and focus | Four labels and their focus targets, one mounted body | Keep the header reachable by horizontal scrolling if necessary below the required sizes | None | Fixed number |

## Flow & State Gaps (FULL)

- If the map or marker generation changes while Raid is open, membership is replaced, not merged. While changing mode, old objective controls do not accept new entries. Already admitted settings and progress writes still finish through their existing owners.
- A marker or objective becoming done can remove its marker from the Map but not its Raid row. Both views keep their existing progress rules. Panning, changing floors and marker searches do not change which objectives are on the selected map.
- An extract reveal clears a competing pin through the existing marker selection path. No-fit fallback still publishes its summary to Markers. No background change opens the inspector or moves focus on its own.
- Group takeover of a mixed state enables every applicable category. The committed settings determine the painted state after success or failure, across a close, map switch or restart. Restart uses the existing Save marker filters preference; the inspector always starts on Raid.
- A Tab press in empty Plan remains within the overlay's focus order. In docked mode the existing traversal can leave the inspector. Preserve Settings return and Escape behavior; don't restore a covered or detached opener.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why | Evidence that would change the call |
|---|---|---|---|
| Task-scoped membership | Yes | Different tasks can share an objective ID without sharing a location | None for the current inventory contract |
| Atomic group edit using settings writer | Yes | Partial saves could leave one chip and its switches disagreeing | None for this write contract |
| Successful-reveal signal | Yes | An outdated extract row must not close the overlay or take focus | None for command routing |
| Broaden `QuestMapSource.questObjectivesFor` | No | The alert path deliberately scans objective zones (`lib/application/map_controller.dart:121-138`). The inspector also needs quest-item rows. Derive their membership in the existing inspector inventory pass without changing alerts. | An approved alert change that needs quest-item positions |
| New preference, map fetch or focus manager | No | Existing authorities already own these states and actions | A future approved requirement that needs a new lifetime |
| Standalone quest list in Map, plan placeholder, or X21 quest-spot legend | No | Not part of M13's inspector; the corresponding milestone changes own them | The relevant later change |

## Risks / Trade-offs

- Tests at 960 × 720, 1,081 × 720 and 1,920 × 1,080 load both bundled fonts and cover light and dark. Assert that tabs and controls are hit-testable and that focus reaches the active tab or Find markers. Exercise 150% scaling at the first docked width. Record a 320 px limitation if encountered; it is not a shipping blocker.
- Prove membership and state permutations at the projection level. Use widget tests for tab and focus interactions, one settings save with a signalled test fake, current-map rows, grouping and style. Use existing small marker fixtures where possible. If a target test needs verified artwork, fill or verify the pinned cache with `mise run maps:check` after the gaming check, or run the matching check in CI.
- The owner's M13 second-monitor and in-raid check remains unverified. Agents do not launch or test the app against the game.

## ADRs

- **In force:** ADR-0066 for frame and focus, ADR-0064 for Settings writes, ADR-0065 for artwork ownership, ADR-0037 and ADR-0039 for Ember, and ADR-0057 for corrected quest identity.
- **To record during apply:** None. This change uses the accepted frame and existing data owners.
