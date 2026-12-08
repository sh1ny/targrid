# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | Verdict reasons call `rub` (`lib/domain/verdict_reason.dart:74-86`), as do Scanner Prices (`lib/ui/scanner_sections.dart:167-170`) and Stats (`lib/ui/stats_dialog.dart:121-123`). They and the current count renderers will share one display formatter. |
| T2 State | No | The existing price formatter returns text from a supplied amount, with no mutable state (`lib/domain/roubles.dart:1-6`). Counts and typography need no new state. |
| T3 Concurrency | No | The change replaces synchronous string and style selection, for example the Scanner summary (`lib/ui/scanner_sections.dart:103-114`); it adds no asynchronous work. |
| T4 Boundaries | Yes | Player-facing strings produced by the shared price formatter (`lib/domain/roubles.dart:1-6`) and independent count formatter (`lib/ui/requirement_rows.dart:197-199`) become a common display contract. No interchange or storage format changes. |
| T5 Volume | No | Format an amount already selected for display. Do not retain, fetch or traverse more records than the current views do. Stats already receives totals (`lib/ui/stats_dialog.dart:102-128`). |
| T6 Risk | No | The plate reads the existing decision's gross price (`lib/ui/verdict_plate.dart:92-96`); the change does not compute a new amount or change the verdict. |

TIER: FULL

## Context

The price formatter uses a rouble prefix and zero or two decimals, without grouping (`lib/domain/roubles.dart:1-6`). The Scanner's requirement rows and verdict reasons each have separate count-to-string logic (`lib/ui/requirement_rows.dart:197-199`, `lib/domain/verdict_reason.dart:26-34`). The Scanner also formats its whole totals separately (`lib/ui/scanner_sections.dart:63-65`, `lib/ui/scanner_sections.dart:106-113`). The quest reward presenter formats quantities for badges and accessibility labels before drawing (`lib/application/quest_tree_controller.dart:70-90`).

Ember Body has tabular Geist, while Heading, Control and Label omit the feature (`lib/ui/ember/ember_tokens.dart:321-345`). The plate uses its own Geist style without the feature (`lib/ui/ember/blackgrid_tokens.dart:100-108`, `lib/ui/verdict_plate.dart:113-119`). The current-map picker trigger uses a serif title style, while its options inherit the menu style (`lib/ui/map_workspace.dart:609-620`, `lib/ui/map_workspace.dart:644-656`). The app theme maps Material `bodyLarge` to Literata Prose and has separate Literata title roles (`lib/ui/ember/ember_theme.dart:41-53`). The answer item title uses Literata (`lib/ui/answer_strip.dart:194-198`).

The owner confirmed that the roadmap's rule takes precedence (`openspec/roadmap.md:26-37`) over the older serif picker and field examples (`DESIGN.md:683`, `DESIGN.md:502`). The approved examples use commas (`.impeccable/design.json:1051`, `.impeccable/design.json:1059`). The frame handoff assigns its layout changes to later changes (`docs/adr/0066-one-app-frame.md:26-37`). This change revises only the current specs that describe number and font output.

## Decisions

### D1: Format numbers once at the display boundary

- **Choice:** Give the existing pure `rub` formatter and the shared count formatter (`formatCount`) one home, `lib/domain/number_text.dart`. Keep `rub`'s missing label and decimal policy. Group after rounding when the display already rounds. Keep integer prices exact, preserve fractional counts, and group only the whole part. Replace the amount interpolation at the call sites below; do not feed grouped text back into editing, storage, calculation or matching.
- **Rejected:** Group the whole `Text` string at render time. That would rewrite names, identifiers and time strings and miss precomposed accessibility labels and verdict reasons.
- **Reversal cost:** low.
- **Important:** no; centralization is internal. The comma and display-only scope follow the approved examples and proposal.
- **Chosen by:** agent.

### D2: Apply the font rule in the app theme, not the shared kit

- **Choice:** Derive tabular Geist from the current Ember roles inside Targrid's theme and type extension. This includes the verdict price, value labels, controls and theme defaults. Material `bodyLarge` takes the existing Ember Body role: Geist 400, 13 px, 1.45 line height (`lib/ui/ember/ember_tokens.dart:321-327`). Use Ember Control for the map picker. Leave other deliberate sizes and standalone Literata title roles in place. Keep the current fixed search field and row boxes (`lib/ui/shell.dart:580-582`, `lib/ui/top_item_search.dart:50-52`, `lib/ui/top_item_search.dart:189-203`) and exercise their contents with the bundled fonts. Add the Targrid title-only rule next to the shared hierarchy and update Fields, X13 and `.impeccable/design.json` to refer to it. The shared hierarchy's roles and the generated Ember kit keep their values; the Targrid rule governs where this app uses them.
- **Rejected:** Edit the generated Ember token copy or rely on it alone. ADR-0037 keeps the shared token copy byte-identical; explicit value and control styles, such as the verdict price and the picker, can bypass the Material default.
- **Reversal cost:** low.
- **Important:** no; the application of the already-approved font rule is internal. The player-visible decision is S1.
- **Chosen by:** agent.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Controls are not titles | Geist for inputs, pickers and lists; Literata for standalone titles | Keep older Fields and X13 exceptions | low | yes | user |
| S2 | Change display, not the frame | Apply text rules to current surfaces | Build later frame components | low | yes | user |
| D1 | Number display boundary | One pure formatter for prices and counts | Post-process strings | low | no | agent |
| D2 | Font role ownership | Targrid changes; shared Ember kit unchanged | Change the kit or rely on its defaults | low | no | agent |

## Assumptions

- **A1:** Some Material inputs and list rows may use `bodyLarge` when no application style is set. The exact style comes from the resolved `material_ui` package, not the tracked call sites. Before applying D2, read the resolved component defaults and verify the actual input, hint and list styles in the test harness; set a Targrid role on any surface that does not take the intended theme default. Depends on it: the D2 style and font-test group.

## Carried constraints

- **C1:** Prices and counts group on display only; editable values, identifiers, times and names are not transformed. Kind: invariant. Destination: spec: `specs/player-facing-text/spec.md` → Requirement: Prices and counts use thousands separators.
- **C2:** In either room, controls and lists use Geist, numeric data uses tabular Geist, and Literata is only for standalone titles. Kind: invariant. Destination: spec: `specs/interface-theme/spec.md` → Requirement: Controls and numbers use the interface face.
- **C3:** The shared Ember kit is not a home for Targrid-only type changes. Kind: invariant. Destination: ADR 0037 (already recorded at `docs/adr/0037-interface-colours-come-from-the-ember-theme.md:14-15`; no edit).
- **C4:** This change keeps the current frame and does not implement the layout deltas assigned to later changes. Kind: deliberate gap. Destination: ADR 0066 (already recorded at `docs/adr/0066-one-app-frame.md:26-37`; no edit).
- **C5:** Replacing the answer strip or adding a palette must not remove grouping from prices and counts in the answer, verdict plate or reason. Kind: invariant. Destination: spec: `specs/player-facing-text/spec.md` → Requirement: Prices and counts use thousands separators.

## Display inventory

The test paths below are under `test/`. Cases for datasets of a bounded size keep their existing fixtures. Use values over 999 in focused tests where production counts can exceed the threshold, without constructing thousands of widgets.

| Surface and current source | Change | Test |
|---|---|---|
| Verdict plate and reasons (`lib/ui/verdict_plate.dart:92-119`, `lib/domain/verdict_reason.dart:26-34`, `lib/domain/verdict_reason.dart:74-86`) | `rub` for both cash paths, `formatCount` for the need | `ui/verdict_plate_test.dart`, `domain/verdict_reason_test.dart` |
| Answer strip per-item and per-slot prices (`lib/ui/answer_strip.dart:281-299`) | `rub` | `ui/shell_test.dart`, `ui/real_fonts_layout_test.dart` |
| Scanner totals and price rows (`lib/ui/scanner_sections.dart:63-65`, `lib/ui/scanner_sections.dart:106-113`, `lib/ui/scanner_sections.dart:167-205`) | `formatCount` after the existing whole-value conversion; `rub` for prices | `ui/scanner_workspace_test.dart`, `ui/real_fonts_layout_test.dart` |
| Requirement quantity, remaining, product multiplier and optional-use total (`lib/ui/requirement_rows.dart:74-85`, `lib/ui/requirement_rows.dart:147-161`, `lib/ui/evidence_panels.dart:245`) | `formatCount` | `ui/requirement_rows_test.dart`, `ui/requirement_panel_test.dart` |
| Stats total and per-map raids, sales and sold units, sales in other currencies and rouble proceeds (`lib/ui/stats_dialog.dart:102-129`) | `formatCount` for counts; `rub` for roubles | `ui/stats_dialog_test.dart` |
| Quest tree summary, chain/list sizes, trader and reward counts (`lib/ui/quests/quests_screen.dart:503-511`, `lib/ui/quests/quests_screen.dart:605-614`, `lib/ui/quests/quests_screen.dart:853-872`) | `formatCount` | `ui/quests/quests_screen_test.dart` |
| Quest reward total, accessible grant amounts, inspector needs/path, match and reward quantities (`lib/application/quest_tree_controller.dart:70-90`, `lib/ui/quests/quest_inspector.dart:121`, `lib/ui/quests/quest_inspector.dart:216-236`, `lib/ui/quests/quest_inspector.dart:268-269`) | `formatCount`; keep the accessible label in sync with the badge | `application/quest_tree_controller_test.dart`, `ui/quests/quests_screen_test.dart` |
| Quest progress finished, required and unchecked totals (`lib/ui/quests/quest_progress_view.dart:149-156`) | `formatCount` | `ui/quests/quest_progress_test.dart` |
| Map objective current and target next to the steppers, and the set-to-target action (`lib/ui/map_quests_section.dart:192-208`, `lib/ui/map_quests_section.dart:250-253`) | `formatCount` for both values. The fraction is a read-only label; the steppers still edit raw counts. | `ui/map_quests_section_test.dart` |
| Map marker transfer count (`lib/maps/marker_presentation.dart:76-82`) and marker group count (`lib/ui/marker_preferences.dart:586`) | `formatCount` | `maps/marker_presentation_test.dart`, `ui/marker_preferences_test.dart` |
| Map floor total, offscreen floor count and floor position spoken by the Map (`lib/ui/map_floor_rail.dart:382`, `lib/ui/map_floor_rail.dart:555`, `lib/ui/map_workspace.dart:587`) | `formatCount` for displayed and spoken counts; leave the deck label and identifier alone | `ui/map_floor_rail_test.dart`, `ui/map_workspace_controls_test.dart` |
| Import preview record, pin and history totals (`lib/ui/import_dialog.dart:181-186`) | `formatCount`, not the row identifiers (`lib/ui/import_dialog.dart:226-239`) | `ui/import_dialog_test.dart` |
| Diagnostics dataset, recorded/dropped frames and matched/retained exit totals (`lib/ui/evidence_panels.dart:330-333`, `lib/ui/live_scan_text.dart:38`, `lib/ui/map_diagnostics.dart:171-175`) | `formatCount` | `ui/settings_diagnostics_test.dart`, `ui/live_scan_settings_test.dart`, `ui/map_diagnostics_test.dart` |
| Local progress replay and screenshot cleanup result counts (`lib/ui/settings/local_progress_settings.dart:252-257`, `lib/ui/settings/screenshot_cleanup_settings.dart:47-67`) | `formatCount` | `ui/settings_local_progress_test.dart`, `ui/settings_page_test.dart` |
| Freshness time, raid countdown, scan milliseconds and volume percentage (`lib/ui/freshness_tag.dart:65-82`, `lib/ui/raid_timer_strip.dart:48-57`, `lib/ui/scan_evidence_panel.dart:360-364`, `lib/ui/settings/alerts_settings.dart:217-228`) | Tabular Geist. These are times, durations or percentages, not counts; keep their formats. | `ui/freshness_tag_test.dart`, `ui/raid_timer_strip_test.dart`, `ui/scan_diagnostics_test.dart`, `ui/settings_page_alerts_test.dart` |
| Player-level field and readout (`lib/ui/settings/your_progress_panel.dart:235-262`), pin coordinates in inputs (`lib/ui/pin_editor.dart:39-44`), scan identifier (`lib/ui/scan_evidence_panel.dart:594-600`) | Numeric controls and level readouts use Geist. A level is an ordinal; edit values and scan identifiers are not amounts. Keep their text without grouping. | `ui/settings/settings_your_progress_test.dart`, `ui/map_workspace_controls_test.dart`, `ui/scan_diagnostics_test.dart` |
| Names with digits and painted place/marker names (`lib/ui/map_workspace.dart:1299-1309`, `lib/ui/map_workspace.dart:1356-1388`) | Names are not numeric data; do not format them or change map art | Existing map layout and name tests |

## Diagrams (FULL)

T1, shared display owners and their consumers:

```mermaid
flowchart LR
  N[Number display] --> V[Verdict and answer strip]
  N --> S[Scanner and Stats]
  N --> M[Map and Quests counts]
  T[Targrid type roles] --> V
  T --> S
  T --> M
```

T4, the formatting boundary:

```mermaid
flowchart LR
  A[Raw numeric facts] --> B[Decision, progress and input logic]
  B --> C[Amount and display precision]
  C --> D[Grouping and currency decoration]
  D --> E[Visible text and accessible labels]
```

## State & Ownership (FULL)

| State | Owner | Lifetime | Invalidation / rebuild | Authoritative copy |
|---|---|---|---|---|
| Displayed amount | Widget or presenter building the label | Current build or projection | Rebuilt through the existing view update | The raw price or count; the text is never read back |
| Type rules | Targrid theme and type roles | Theme room | Existing theme rebuild | App typography roles derived from Ember |

## Failure & Visibility (FULL)

| Component | Fails / dies mid-operation | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| Formatter | No asynchronous operation; a missing amount takes the caller's existing unavailable path | None needed | Pure function | Player sees the same unavailable wording |
| Theme and views | No separate operation; wider amounts can wrap in the existing layout | Keep text reachable when space runs short at supported test widths | Rebuild is deterministic | Offline real-font width tests catch clipping or overflow |

## Resource Bounds (FULL)

| Resource | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Grouped label | Output grows by at most one comma per three whole digits | No truncation in the formatter; the widget lays out the result | None | A larger value adds digits and grouping, not more lookups |
| Font roles and number display | Fixed set of roles; one conversion for each label already constructed | No new cache, list construction or stored copies | None | More rows use the existing list/painter work; no new enumeration |

## Flow & State Gaps (FULL)

A refresh, mode change or room switch still reaches the same consumers. The display transforms the value each consumer already received, so no formatted state needs invalidation, ordering or recovery after restart. An absent value follows its existing branch, not the zero path. Editable count fields still read and parse the raw value.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why | Evidence that would change the call |
|---|---|---|---|
| Shared formatter | Yes | Existing callers demonstrably disagree on how to turn counts and prices into strings; align them without transforming arbitrary text | None for this contract |
| Locale selection, dependency or parser | No | The approved examples have one display convention and the input grammar is unchanged | A separately approved localization requirement |
| Formatted data cache | No | Conversion is local to the already displayed amount. A cache would need invalidation and add a second representation | Measurement showing a repeated formatting problem in a real caller |
| New type scale or shell layout | No | ADRs 0037 and 0066 preserve the kit and assign the frame to later changes | A separately approved UI change |

## Risks / Trade-offs

- Grouped text is wider. Exercise the current answer strip and Scanner Prices with bundled fonts at 960 px and wide, plus the existing 1300 px strip case. Check that the plate, reason and price remain readable and that Scanner values retain their aligned edge. The new frame's width matrix stays with change 5; very small windows are not a gate for this change.
- Font metadata alone cannot prove what a real widget uses. Check the rendered fonts of the item title, search field and results, and the closed and open picker in both rooms; compare equal-length numbers with different digits on a price and a count.
- A formatter can leave precomposed metadata behind. Cover real player-facing strings in Stats, requirement rows, quest progress/rewards, and the Map presenters. Tests with raw editable input, countdown and a scan identifier prove those strings did not acquire grouping.
- Changes 5 and 8 also replace whole requirement blocks in `workspace-shell` (\"Answer precedes the workspace\") and `verdict-presentation` (\"Price on the Flea and Trader plates\" and \"One-line verdict reason\"). Draft those deltas from main after change 4 is archived there, or refresh any earlier drafts from the archived text before syncing them. Keep the grouping and tabular-figure rules and use grouped examples in the new surfaces; the cross-surface text rule (C5) remains in force.

## ADRs

- **In force, constraining this change:** ADR-0037 (theme and shared tokens), ADR-0066 (frame ownership), and ADR-0031 (timer display must not change its projection).
- **To record during apply:** none. The new display rules belong to the existing interface and text specs, not a new architecture decision.
