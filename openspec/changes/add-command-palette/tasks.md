# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| interface-theme: Controls and numbers use the interface face | An item title beside controls | `test/ui/real_fonts_layout_test.dart`, `test/ui/command_palette_layout_test.dart` | item title keeps Literata beside Geist palette controls; X22 floats preserve hit targets and footer with shipped fonts | green |
| interface-theme: Controls and numbers use the interface face | An open picker is still a control | `test/ui/real_fonts_layout_test.dart` | map picker trigger and options use Geist ($room) | green |
| interface-theme: Controls and numbers use the interface face | Different digits occupy the same space | `test/ui/real_fonts_layout_test.dart` | grouped prices and counts have tabular advances ($room) | green |
| interface-theme: Controls and numbers use the interface face | Times keep their time format | `test/ui/freshness_tag_test.dart` and `test/ui/raid_timer_strip_test.dart` | quote time uses tabular Geist; scav countdown renders 31:42 in tabular Geist | green |
| interface-theme: Controls and numbers use the interface face | Diagnostic durations keep their precision | `test/ui/scan_diagnostics_test.dart` | diagnostic durations use tabular Geist without grouping | green |
| interface-theme: Controls and numbers use the interface face | A volume percentage keeps its unit | `test/ui/settings_page_alerts_test.dart` | volume percent uses tabular Geist | green |
| map-controls: Map shortcuts step floors and reach the rail | Step with multiple overlays active | `test/ui/map_floor_rail_test.dart` | A saved floor step replaces overlays and announces the destination | green |
| map-controls: Map shortcuts step floors and reach the rail | At the end of the floor stack | `test/ui/map_floor_rail_test.dart` | A saved boundary step keeps selection and Auto | green |
| map-controls: Map shortcuts step floors and reach the rail | Shortcuts outside the map | `test/ui/map_floor_rail_test.dart`, `test/ui/settings_page_shell_test.dart` | Map shortcuts ignore popups and unfocused views; settings-page: Map keys while Settings is open | green |
| map-controls: Map shortcuts step floors and reach the rail | No rail accepts floor shortcuts | `test/ui/map_floor_rail_test.dart` | Rebound floor keys do nothing without a rail | green |
| map-controls: Map shortcuts step floors and reach the rail | Canvas uses the rebound fit and player keys | `test/ui/map_floor_rail_test.dart` | Rebound fit and player actions use only the canvas | green |
| map-help: Help lists the map controls | Controls section content | `test/ui/map_help_test.dart` | the help lists every map control | green |
| map-help: Help lists the map controls | Help uses committed bindings | `test/ui/shortcuts_sheet_test.dart`, `test/ui/shortcut_settings_test.dart` | Sheet, Map help and dispatch use the committed key, not a held edit; Only the edited control previews a pending key; commit and restart use the new key | green |
| map-help: Help lists the map controls | Help text has no developer wording | `test/ui/map_help_test.dart` | the help text has no filter keys or raw identifiers | green |
| player-facing-text: Developer wording stays out of the open view | Search field hint | `test/ui/shell_test.dart` | Empty query hint names all four kinds without developer terms | green |
| player-facing-text: Developer wording stays out of the open view | Searching by ID still works | `test/ui/shell_test.dart` | A tarkov.dev ID returns its item by name in Items | green |
| player-facing-text: Developer wording stays out of the open view | Name does not resolve | `test/ui/history_panel_test.dart` | a row whose item has no name shows its id | green |
| player-facing-text: Developer wording stays out of the open view | Term check over the UI sources | `test/ui/plain_language_source_test.dart` | no scanned literal contains a banned term | green |
| player-facing-text: View states name the next step | An empty result has a way forward | `test/ui/command_palette_test.dart` | No result shows one query-aware line and keeps editing available | green |
| player-facing-text: View states name the next step | A failed map picture does not show file details | `test/ui/map_answer_card_test.dart` | picture failure banner keeps a usable scene and reachable controls | green |
| player-facing-text: View states name the next step | Failure has no automatic retry | `test/ui/settings_data_state_test.dart` | offline item data retains one manual Refresh in $brightness | green |
| settings-page: Settings opens as a page | Open and go back | `test/ui/settings_page_shell_test.dart` | settings-page: Open and go back | green |
| settings-page: Settings opens as a page | Inspector hidden while open | `test/ui/settings_page_shell_test.dart` | settings-page: Inspector hidden while open | green |
| settings-page: Settings opens as a page | Switch area from Settings | `test/ui/settings_page_shell_test.dart` | settings-page: Switch area from Settings | green |
| settings-page: Settings opens as a page | Choose the area Settings was opened from | `test/ui/settings_page_shell_test.dart` | settings-page: Choose the area Settings was opened from | green |
| settings-page: Settings opens as a page | Item search from Settings | `test/ui/app_frame_test.dart` | confirmed item pick from $area opens ScannerScreen (Settings: true) | green |
| settings-page: Settings opens as a page | Escape with an unsaved invalid edit | `test/ui/settings_page_shell_test.dart` | settings-page: Escape with an unsaved invalid edit | green |
| settings-page: Settings opens as a page | Map keys while Settings is open | `test/ui/settings_page_shell_test.dart` | settings-page: Map keys while Settings is open | green |
| settings-page: Settings opens as a page | Escape with a valid edit | `test/ui/settings_page_shell_test.dart` | settings-page: Escape with a valid edit | green |
| settings-page: Settings opens as a page | Scan while Settings is open | `test/ui/settings_page_shell_test.dart` | settings-page: Scan while Settings is open | green |
| settings-page: Settings opens as a page | Settings action while open | `test/ui/settings_page_shell_test.dart` | settings-page: Settings action while open | green |
| settings-page: Settings opens as a page | Back to Quests | `test/ui/settings_page_shell_test.dart` | settings-page: Back to Quests | green |
| settings-page: Settings opens as a page | Settings Back and Escape return focus | `test/ui/shortcuts_sheet_test.dart` | Settings Back and Escape return to the rail over a covered Map | green |
| settings-page: Settings sections and their order | Sidebar order | `test/ui/settings_page_test.dart` | sidebar lists the sections in order | green |
| settings-page: Settings sections and their order | Jump to a section | `test/ui/settings_page_test.dart` | settings-page: Jump to a section | green |
| settings-page: Settings sections and their order | Jump to Alerts | `test/ui/settings_page_test.dart` | settings-page: Jump to Alerts | green |
| settings-page: Settings sections and their order | Jump to Shortcuts | `test/ui/settings_page_test.dart` | Shortcuts sidebar link focuses the section | green |
| settings-page: Settings sections and their order | Jump to Diagnostics | `test/ui/settings_page_test.dart` | settings-page: Jump to Diagnostics | green |
| settings-page: Shortcuts saves six map bindings without key conflicts | Existing preferences retain today's keys | `test/domain/settings_test.dart` | Old preferences restore six shortcut defaults and keep other settings | green |
| settings-page: Shortcuts saves six map bindings without key conflicts | Future keys are reserved without acting | `test/ui/shortcut_settings_test.dart` | T and 6 name their future actions but do not run them | green |
| settings-page: Shortcuts saves six map bindings without key conflicts | A binding takes effect only after a successful save | `test/ui/shortcut_settings_test.dart` | Only the edited control previews a pending key; commit and restart use the new key | green |
| settings-page: Shortcuts saves six map bindings without key conflicts | A failed shortcut write keeps the committed key | `test/ui/shortcut_settings_test.dart` | Failed shortcut save keeps the old binding and its row error | green |
| settings-page: Shortcuts saves six map bindings without key conflicts | Conflicts name the action in both directions | `test/ui/shortcut_settings_test.dart` | Both settings sections name the other owner and leave keys unchanged | green |
| settings-page: Shortcuts saves six map bindings without key conflicts | Two queued edits cannot claim a single key | `test/application/scan_coordinator_hotkey_test.dart` | two held Map edits cannot claim the same key; a held app save wins against the later scan claim; a later app claim waits for native acceptance | green |
| settings-page: Shortcuts saves six map bindings without key conflicts | Corrupt shortcut data does not corrupt other preferences | `test/domain/settings_test.dart` | Invalid and duplicate saved tokens fall back without touching scan or unrelated preferences | green |
| verdict-presentation: One plate per verdict | Each verdict has its style | `test/ui/verdict_plate_test.dart` | each verdict has its plate style in both rooms | green |
| verdict-presentation: One plate per verdict | Verdicts differ without colour | `test/ui/verdict_plate_test.dart` | Keep, Flea and Price unavailable differ by fill and border | green |
| verdict-presentation: One plate per verdict | No plate is drawn in the accent | `test/ui/verdict_plate_test.dart` | no plate uses accent or accent-text | green |
| verdict-presentation: One plate per verdict | Palette preview uses the manual verdict | `test/ui/command_palette_test.dart` | Menu preview and manual confirmation agree after an FIR override | green |
| verdict-presentation: Price on the Flea and Trader plates | Flea plate with its price | `test/ui/command_palette_test.dart` | Scanner keeps price in the plate and both compact surfaces put it beside | green |
| verdict-presentation: Price on the Flea and Trader plates | A plate whose verdict has no price | `test/ui/verdict_plate_test.dart` | plates without a price show only the word | green |
| verdict-presentation: Price on the Flea and Trader plates | Map price fallback does not change the verdict | `test/ui/shell_test.dart` | Map price projects $expected without a second verdict price | green |
| verdict-presentation: Price on the Flea and Trader plates | Palette price fallback does not add another line | `test/ui/command_palette_test.dart` | Compact row uses trader fallback or No price without a second line | green |
| verdict-presentation: One-line verdict reason | Keep names the need that decided it | `test/domain/verdict_reason_test.dart` | Keep names the first actionable need with its count | green |
| verdict-presentation: One-line verdict reason | Keep shows a large count | `test/domain/verdict_reason_test.dart` | Keep groups a large remaining quantity | green |
| verdict-presentation: One-line verdict reason | Keep with an unknown count | `test/domain/verdict_reason_test.dart` | Keep with an unknown count has no number | green |
| verdict-presentation: One-line verdict reason | Keep for later names the future need | `test/domain/verdict_reason_test.dart` | Keep for later names the first future need | green |
| verdict-presentation: One-line verdict reason | Check names the first open question | `test/domain/verdict_reason_test.dart` | Check with only found in raid open names it | green |
| verdict-presentation: One-line verdict reason | Check picks questions in a fixed order | `test/domain/verdict_reason_test.dart` | Check names the first open input in the fixed order | green |
| verdict-presentation: One-line verdict reason | Check wording for each open input | `test/domain/verdict_reason_test.dart` | Check wording for each open input | green |
| verdict-presentation: One-line verdict reason | Found in raid unknown outranks the needs it leaves open | `test/domain/verdict_reason_test.dart` | found in raid outranks an unresolved found-in-raid need | green |
| verdict-presentation: One-line verdict reason | Found in raid unknown names the first need that requires it | `test/domain/verdict_reason_test.dart` | Found in raid unknown names the first need that requires it | green |
| verdict-presentation: One-line verdict reason | Needs that do not apply are skipped | `test/domain/verdict_reason_test.dart` | Needs that do not apply are skipped | green |
| verdict-presentation: One-line verdict reason | Found in raid unknown with no need that requires it | `test/domain/verdict_reason_test.dart` | Check with only found in raid open names it | green |
| verdict-presentation: One-line verdict reason | Flea and Trader compare the prices | `test/domain/verdict_reason_test.dart` | Flea compares gross prices with the best trader | green |
| verdict-presentation: One-line verdict reason | Trader for each way the engine reaches it | `test/domain/verdict_reason_test.dart` | Trader wording for each engine path | green |
| verdict-presentation: One-line verdict reason | Flea with no trader offer | `test/domain/verdict_reason_test.dart` | Flea with no trader offer | green |
| verdict-presentation: One-line verdict reason | Price unavailable | `test/domain/verdict_reason_test.dart` | Price unavailable wording | green |
| verdict-presentation: One-line verdict reason | A long reason at the narrowest card | `test/ui/shell_test.dart` | answer strip renders all six verdicts and a full long reason in both rooms | green |
| verdict-presentation: One-line verdict reason | Compact Map plate has no reason line | `test/ui/command_palette_test.dart` | Only Scanner shows a verdict reason for the same item | green |
| workspace-shell: Top bar keeps navigation and timers reachable | Wide navigation | `test/ui/shell_test.dart` | workspace-shell: Wide navigation | green |
| workspace-shell: Top bar keeps navigation and timers reachable | Narrow navigation and disabled timers | `test/ui/shell_test.dart` | workspace-shell: Narrow navigation and disabled timers | green |
| workspace-shell: Top bar keeps navigation and timers reachable | Anchored search results and explicit selection | `test/ui/command_palette_test.dart` | Full and compact Search open one palette and typing records nothing | green |
| workspace-shell: Top bar keeps navigation and timers reachable | Confirmed item picks lead to a visible answer | `test/ui/app_frame_test.dart` | confirmed item pick from $area opens $answer (Settings: false) | green |
| workspace-shell: Top bar keeps navigation and timers reachable | Tools reach the right edge on a very wide window | `test/ui/shell_test.dart` | workspace-shell: Tools reach the right edge on a very wide window | green |
| workspace-shell: Top bar keeps navigation and timers reachable | Wide tools alignment | `test/ui/shell_test.dart` | workspace-shell: Wide tools alignment | green |
| workspace-shell: Top bar keeps navigation and timers reachable | Terminal top bar fallback | `test/ui/app_frame_test.dart` | header retains usable actions at $width and $scale | green |
| workspace-shell: Top bar keeps navigation and timers reachable | Segmented area switch | `test/ui/app_frame_test.dart` | Quests view controls are in the top bar and follow Ctrl F | green |
| workspace-shell: Top bar keeps navigation and timers reachable | Three segments at 960 pixels | `test/ui/app_frame_test.dart` | approved rail and labelled tools fit the first compact width | green |
| workspace-shell: Top bar keeps navigation and timers reachable | Areas stay mounted | `test/ui/command_palette_test.dart` | Leaving and returning keeps Map viewport and Tree selection | green |
| workspace-shell: The command palette searches current data and available actions | An existing menu or dialog keeps its keyboard | `test/ui/shortcuts_sheet_test.dart` | Existing menu or dialog keeps both X22 keys | green |
| workspace-shell: The command palette searches current data and available actions | One query matches all four groups | `test/ui/command_palette_test.dart`, `test/ui/ember_surfaces_test.dart` | Mixed-source results render in order with ink matches and correct metadata; the highlighted palette row uses opaque ink and the hover fill | green |
| workspace-shell: The command palette searches current data and available actions | Empty query lists current commands | `test/ui/command_palette_test.dart` | Empty query shows working commands, keys and keyless destinations only | green |
| workspace-shell: The command palette searches current data and available actions | Source loading or failure does not hide other results | `test/ui/command_palette_test.dart` | An unavailable source changes from loading to recovery without hiding matches | green |
| workspace-shell: The command palette searches current data and available actions | Retained data is still searchable | `test/ui/command_palette_test.dart`, `test/application/command_palette_results_test.dart` | Retained mode data stays searchable after a refresh fails; Accepted items, corrected quests and maps without artwork are searchable | green |
| workspace-shell: The command palette searches current data and available actions | Browsing results makes no request | `test/ui/command_palette_test.dart`, `test/application/item_icon_cache_test.dart` | Browsing leaves icon and source clients idle until confirming an item; Read-only icon lookup makes no request or cache write | green |
| workspace-shell: The command palette searches current data and available actions | No query or row leaks across modes | `test/ui/command_palette_test.dart`, `test/application/command_palette_results_test.dart` | A mode switch retires old item and quest rows without clearing query; Loading and failure rows give way to usable data without reviving old mode IDs | green |
| workspace-shell: The command palette bounds the results and keeps the selected row visible | Expand and refine a large group | `test/application/command_palette_results_test.dart` | Expansion selects row nine, caps at 200 and resets on query change | green |
| workspace-shell: The command palette bounds the results and keeps the selected row visible | Move the highlight and cycle focus | `test/ui/command_palette_test.dart` | Arrows wrap and Tab cycles group starts and the footer without leaving the dialog | green |
| workspace-shell: The command palette bounds the results and keeps the selected row visible | Refresh preserves an identity, not a row number | `test/application/command_palette_results_test.dart` | Re-ranking keeps the same result or falls back to the first runnable row | green |
| workspace-shell: Confirming a palette result uses the existing destination | Item confirmation with the overlay inspector open | `test/ui/command_palette_test.dart` | Map item selection preserves the overlay and restores the inspector opener | green |
| workspace-shell: Confirming a palette result uses the existing destination | Confirm an item away from Map | `test/ui/app_frame_test.dart` | confirmed item pick from $area opens $answer (Settings: false) | green |
| workspace-shell: Confirming a palette result uses the existing destination | Confirm a quest, a map or a command | `test/ui/command_palette_test.dart` | Results use Quest Tree, the map hand-pick and the Stats dialog | green |
| workspace-shell: Confirming a palette result uses the existing destination | A failed or delayed map write preserves newer navigation | `test/ui/command_palette_test.dart` | A failed map write keeps the current area and a late save preserves newer focus; A late Map save does not steal focus moved within the same area | green |
| workspace-shell: Confirming a palette result uses the existing destination | Failed-source recovery names a destination over the inspector | `test/ui/command_palette_test.dart` | Recovery over Map’s overlay focuses Item and map data at 960 pixels | green |
| workspace-shell: Confirming a palette result uses the existing destination | A quest result takes focus over the inspector | `test/ui/command_palette_test.dart` | A quest result closes a covering overlay and focuses its Tree node | green |
| workspace-shell: Confirming a palette result uses the existing destination | Dismiss without performing an action | `test/ui/app_frame_test.dart` | Escape only closes the top layer and records no item, even on repeat | green |
| workspace-shell: The shortcuts sheet is modal and window-local | Open with a local key, not while typing or unfocused | `test/ui/shortcuts_sheet_test.dart` | Question mark needs window focus and a noneditor; Ctrl K opens from an editor | green |
| workspace-shell: The shortcuts sheet is modal and window-local | All shortcuts preserves the original opener | `test/ui/shortcuts_sheet_test.dart` | All shortcuts preserves the original opener without reopening the palette | green |
| workspace-shell: The shortcuts sheet is modal and window-local | The palette and sheet fit the frame | `test/ui/command_palette_layout_test.dart` | X22 floats preserve hit targets and footer with shipped fonts at $size ($room) | green |

## 1. Save and dispatch the six map keys

- [x] 1.1 Add red cases for default and malformed preferences, valid round trips, fixed and reserved conflicts, scan collisions and concurrent claims in the settings and scan-coordinator suites. Use a held write or native reply rather than a timed wait. Check both ordering directions and a rejected first claim. Record the failing targeted checks.
- [x] 1.2 Implement D6 and C4 in the existing preferences row and writer. Preserve native-first registration, stop fences, rollback and import behavior. Rerun the red cases and all existing `scan_coordinator_hotkey_test.dart` rebind cases; turn covered rows green.
- [x] 1.3 Add red Settings and Map cases for section order and focus, pending and refused saves, canvas and rail scopes, an unfocused view, reassignment, absent rail and reserved keys. Verify failure on the old bindings. Use the existing Map fixture and signalled saves.
- [x] 1.4 Build the Shortcuts settings rows and wire committed bindings through Map, including C5 and Map help. Run the Settings and Map cases, retain the old floor and help coverage, and turn covered rows green. The full sheet's agreement check lands with group 4.

## 2. Bound palette results and preview item decisions

- [x] 2.1 Write failing model cases for group ordering, exact, prefix, substring and alias matches, stable ties, capped expansion, first newly visible row, source changes and mode-scoped identities. Use small fixtures except the case that proves the limit. Record the targeted red check.
- [x] 2.2 Implement D2's bounded projection and row navigation model over the accepted item, quest, map and command inputs. Rerun the model cases and turn the model rows green.
- [x] 2.3 Write red application cases for previewing a manual decision with an FIR override present, the shared compact quote, and read-only cached icon results. Use the existing catalog clock and counting client. Verify red without starting the app or the game.
- [x] 2.4 Implement D4, C2, C6 and C7 with the existing owners. Verify verdict and quote agreement, no preview history or scan mutation, and no icon lease, write or client call. Keep the existing Map price and verdict reason checks green. Group 3 verifies the same contract through the laid-out rows.

## 3. Replace search and run palette rows

- [x] 3.1 Settle A1 for the palette before wiring it to the shell: write the bundled-font layout check with the approved widths, both rooms and long result labels. Prove the old search cannot meet it, then use the same test to check the input, bounded list, compact plate and always-visible footer as the new widget is built. Group 4 checks the sheet portion of A1.
- [x] 3.2 Write failing widget cases for the new Search opener, key loop, no-match text, rendering, cached or generic images, no browse-time request, source failures and stable confirmation. Include the two 960 × 720 inspector destinations, mode change, held and failed map writes, and Settings-over-Map item routing. Record red in the targeted shell and palette files.
- [x] 3.3 Install the single X22 palette, delete the obsolete item-only UI path and migrate its callers. Wire items, quests, maps and commands through their current owners and enforce C1, C2, C3, C6 and C7 at the UI boundary. Verify with the group checks, update superseded assertions in the shell callers and keep mounted area, inspector and page focus behavior. Turn covered rows green.
- [x] 3.4 Rerun the carried shell, recovery, wording, layout and typography checks the new opener and rows affect. Verify the docs and tested routes agree; record any very narrow issue without claiming it is covered at the required sizes.

## 4. Show the shortcuts sheet and verify frame arbitration

- [x] 4.1 Add the sheet portion of the A1 test before wiring its opener. Write failing widget cases for ? with focus, a text editor and an unfocused view; menu and dialog priority; palette-to-sheet focus restoration; and shared committed help and map bindings. Record red in the targeted files.
- [x] 4.2 Build the sheet and wire its named first focus, footer handoff and Escape behavior. Apply C3 and C8 using ADR-0066 and the approved X22 exception; update X22 to say Ctrl K and ? do not open over menus or separate dialogs and to record the approved command rows and Shortcuts section treatment. Run both float layouts, the window and layer tests, Map help and the remaining font checks, then turn covered rows green.

## 5. Verify the combined change

- [x] 5.1 Run the applicable offline analyzer and test gates on the final code and check strict OpenSpec validation and release notes. Before heavy local checks or a map-cache fetch, run the gaming check. If it reports active play, use the matching CI checks, and keep local work to targeted offline checks. Do not start a live-game test. The owner checks the frame in a raid and on a second monitor at M13 close.

## Workflow follow-up

- Run Claude pre-ship review. Open and watch the PR as KintsugiBot, with review requests posted as sh1ny. Address CI failures and concrete findings.
- Archive on the PR branch after review and CI settle, then wait for the archive head's CI. Report the PR link, final head, CI run and test evidence. The owner merges.
