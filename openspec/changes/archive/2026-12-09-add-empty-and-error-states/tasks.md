# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| catalog-authority: Selecting a known mode starts one catalog refresh | Launch with a cached snapshot | `test/application/app_services_refresh_test.dart` | catalog: launch with a cached snapshot | green |
| catalog-authority: Selecting a known mode starts one catalog refresh | Launch with no cache | `test/application/app_services_refresh_test.dart` | catalog: launch with no cache | green |
| catalog-authority: Selecting a known mode starts one catalog refresh | Unreadable cache still refreshes | `test/application/app_services_refresh_test.dart` | catalog: unreadable cache still refreshes | green |
| catalog-authority: Selecting a known mode starts one catalog refresh | Unknown mode makes no request | `test/application/app_services_refresh_test.dart` | catalog: unknown mode makes no request | green |
| catalog-authority: Selecting a known mode starts one catalog refresh | Selection superseded during the cached load | `test/application/app_services_refresh_test.dart` | catalog: selection superseded during the cached load | green |
| catalog-authority: Selecting a known mode starts one catalog refresh | Manual refresh already succeeded during the cached load | `test/application/app_services_refresh_test.dart` | catalog: manual refresh already succeeded during the cached load | green |
| catalog-authority: Selecting a known mode starts one catalog refresh | Manual refresh during the automatic one | `test/application/app_services_refresh_test.dart` | catalog: manual refresh during the automatic one | green |
| catalog-authority: Selecting a known mode starts one catalog refresh | A late cache error does not replace a failed download | `test/application/app_services_refresh_test.dart` | late cache error keeps the completed download failure | green |
| interface-theme: Empty views explain what to do | Roomy empty pane in either room | `test/ui/quests/quests_screen_test.dart` | a roomy empty Quests pane uses X23 in Brightness.light | green |
| interface-theme: Empty views explain what to do | Compact inspector | `test/ui/map_inspector_test.dart` | map-controls: No pins | green |
| interface-theme: Loading rows do not animate | Waiting for rows | `test/ui/quests/quests_screen_test.dart` | quest loading uses still rows at the target height | green |
| interface-theme: Loading rows do not animate | Refresh with usable rows | `test/ui/quests/quests_screen_test.dart` | quest-tree: Refresh in the same mode | green |
| interface-theme: Error and offline banners stay inline | An offline refresh keeps content | `test/ui/settings_data_state_test.dart` | offline item data retains one manual Refresh in Brightness.dark | green |
| interface-theme: Error and offline banners stay inline | No usable data after a non-connection failure | `test/ui/settings_data_state_test.dart` | item data error and Refresh fit with enlarged real fonts | green |
| legacy-import: Import feedback stays with the current preview | Reading a preview | `test/ui/import_dialog_test.dart` | reading a preview names the work before Import now is enabled | green |
| legacy-import: Import feedback stays with the current preview | An import cannot be saved | `test/ui/import_dialog_test.dart` | a commit storage failure says the import could not be saved | green |
| legacy-import: Import feedback stays with the current preview | Saving a preview | `test/ui/import_dialog_test.dart` | saving an import names the work and keeps Import now disabled | green |
| legacy-import: Import feedback stays with the current preview | Saved import could not be reloaded | `test/ui/import_dialog_test.dart` | a reload failure after a saved import says the import was saved | green |
| local-stats: Stats says what is needed before totals appear | Stats for a known mode with no activity | `test/ui/stats_dialog_test.dart` | empty mode shows no raids or flea sales message | green |
| local-stats: Stats says what is needed before totals appear | Read failed before any totals loaded | `test/ui/stats_dialog_test.dart` | a failed first read never reports empty stats | green |
| local-stats: Stats says what is needed before totals appear | Totals still loading | `test/ui/stats_dialog_test.dart` | Stats names the first read instead of showing empty totals | green |
| local-stats: Stats says what is needed before totals appear | A later read fails | `test/ui/stats_dialog_test.dart` | a failed reread retains already loaded totals | green |
| local-stats: Stats says what is needed before totals appear | Mode changes before a read finishes | `test/application/local_stats_controller_test.dart` | a mode round trip does not publish totals read before it | green |
| map-controls: The Map explains why markers are absent | Group switches hide the floor's markers | `test/ui/map_answer_card_test.dart` | off groups name only the switches that hide markers on this floor | green |
| map-controls: The Map explains why markers are absent | No markers on the current floor | `test/maps/map_controller_test.dart` | marker absence follows exclusive floors and additive base geometry | green |
| map-controls: The Map explains why markers are absent | Quest filters remove every remaining marker | `test/ui/map_answer_card_test.dart` | quest name, trader and progress filters open the Markers controls | green |
| map-controls: The Map explains why markers are absent | Marker search has no matches | `test/ui/map_answer_card_test.dart` | bubble suppresses the no-match note until dismissal | green |
| map-controls: The Map explains why markers are absent | An eligible marker remains outside the viewport or a pin matches | `test/ui/map_answer_card_test.dart` | panning and a matching visible pin do not produce a false note | green |
| map-controls: The Map explains why markers are absent | Marker data is not ready | `test/ui/runtime_artwork_settings_test.dart` | unavailable viewport exposes no canvas markers or pins | green |
| map-controls: The Map explains why markers are absent | Usable picture is redrawn | `test/ui/map_answer_card_test.dart` | picture failure banner keeps a usable scene and reachable controls | green |
| map-controls: Marker notes sit below the answer and lead to filters | Note and Map controls are reachable | `test/ui/map_answer_card_test.dart` | Map state stack remains operable at 1081.0 × 720.0 in ThemeChoice.light | green |
| map-controls: Marker notes sit below the answer and lead to filters | Note uses the measured fallback | `test/ui/map_answer_card_test.dart` | answer, notice and Map tools fit at 320.0 × 720.0 with scale 1.5 | green |
| map-controls: Marker notes sit below the answer and lead to filters | Bubble takes precedence | `test/ui/map_answer_card_test.dart` | bubble suppresses the no-match note until dismissal | green |
| map-controls: Marker notes sit below the answer and lead to filters | Selected marker without a bubble | `test/ui/map_answer_card_test.dart` | no-fit marker uses its read-only summary and stays clearable | green |
| map-controls: Marker notes sit below the answer and lead to filters | Open and return from filters | `test/ui/map_answer_card_test.dart` | Show filters opens, focuses and returns from Markers at 960.0 | green |
| map-controls: Map artwork states preserve the usable map | Checking then using saved artwork | `test/ui/runtime_artwork_settings_test.dart` | a pending artwork check gives way to the ready picture | green |
| map-controls: Map artwork states preserve the usable map | No saved artwork | `test/ui/runtime_artwork_settings_test.dart` | unavailable viewport exposes no canvas markers or pins | green |
| map-controls: Map artwork states preserve the usable map | A picture fails after one was drawn | `test/ui/map_answer_card_test.dart` | picture failure banner keeps a usable scene and reachable controls | green |
| map-controls: Map artwork states preserve the usable map | Map data could not be opened | `test/ui/map_workspace_controls_test.dart` | map-controls: Map with no floors | green |
| map-controls: Read latest screenshot is in the picker | Reading the latest screenshot | `test/ui/map_workspace_controls_test.dart` | map-controls: Reading the latest screenshot | green |
| map-controls: Read latest screenshot is in the picker | No screenshot folder | `test/ui/map_workspace_controls_test.dart` | map-controls: No screenshot folder | green |
| map-controls: Read latest screenshot is in the picker | A read is running | `test/ui/map_workspace_controls_test.dart` | map-controls: A read is running | green |
| map-controls: Read latest screenshot is in the picker | Empty folder | `test/ui/map_workspace_controls_test.dart` | map-controls: Empty folder | green |
| map-controls: Read latest screenshot is in the picker | Screenshot cannot be read | `test/ui/map_workspace_controls_test.dart` | map-controls: Screenshot cannot be read | green |
| map-controls: Read latest screenshot is in the picker | Screenshot folder is unavailable | `test/ui/map_workspace_controls_test.dart` | map-controls: Screenshot folder is unavailable | green |
| map-controls: Read latest screenshot is in the picker | Superseded read | `test/application/map_session_controller_test.dart` | map-controls: Superseded read | green |
| player-facing-text: View states name the next step | An empty result has a way forward | `test/ui/shell_test.dart` | an empty item search asks for a different name | green |
| player-facing-text: View states name the next step | A failed map picture does not show file details | `test/ui/map_answer_card_test.dart` | picture failure banner keeps a usable scene and reachable controls | green |
| player-facing-text: View states name the next step | Failure has no automatic retry | `test/ui/settings_data_state_test.dart` | offline item data retains one manual Refresh in Brightness.dark | green |
| quest-tree: Area states explain missing data | No quest data | `test/ui/quests/quests_screen_test.dart` | a roomy empty Quests pane uses X23 in Brightness.dark | green |
| quest-tree: Area states explain missing data | Unknown mode | `test/ui/quests/quests_screen_test.dart` | unknown mode points to the top bar with no graph | green |
| quest-tree: Area states explain missing data | Loading | `test/ui/quests/quests_screen_test.dart` | quest loading uses still rows at the target height | green |
| quest-tree: Area states explain missing data | Catalog with no quests | `test/ui/quests/quests_screen_test.dart` | no data routes to Item and map data | green |
| quest-tree: Area states explain missing data | Refresh in the same mode | `test/ui/quests/quests_screen_test.dart` | quest-tree: Refresh in the same mode | green |
| quest-tree: Quest recovery keeps the appropriate view available | No quest selected | `test/ui/quests/quest_inspector_test.dart` | no selection, then reward-only details grouped by trader | green |
| quest-tree: Quest recovery keeps the appropriate view available | Progress cannot be read with quest data present | `test/ui/quests/quest_progress_test.dart` | read failure leaves catalog counts and names the failure (false) | green |
| quest-tree: Quest recovery keeps the appropriate view available | Graph failure is limited to the Tree | `test/ui/quests/quest_progress_test.dart` | invalid Tree does not hide Progress | green |
| scanner-evidence: Scanner shows the latest scan's evidence | Accepted scan | `test/ui/scanner_workspace_test.dart` | scanner-workspace: Accepted scan | green |
| scanner-evidence: Scanner shows the latest scan's evidence | Rejected scan | `test/ui/scan_evidence_panel_test.dart` | rejected report gives a plain reason with the best candidate not accepted | green |
| scanner-evidence: Scanner shows the latest scan's evidence | Failed scan | `test/ui/scan_evidence_panel_test.dart` | failed report gives a plain reason and no code | green |
| scanner-evidence: Scanner shows the latest scan's evidence | No scan yet | `test/ui/scanner_workspace_test.dart` | scanner-workspace: No scan yet | green |
| scanner-evidence: Scanner shows the latest scan's evidence | First scan in progress | `test/ui/scan_evidence_panel_test.dart` | fallback phase says it is trying a wider scan | green |
| scanner-evidence: Scanner shows the latest scan's evidence | Navigation keeps evidence | `test/ui/shell_test.dart` | scan evidence survives Map and back | green |
| scanner-evidence: Scanner shows the latest scan's evidence | Newer accepted scan replaces the shown one | `test/ui/scan_evidence_panel_test.dart` | a newer accepted scan replaces the shown item | green |
| scanner-workspace: Scan evidence follows the details | Accepted scan | `test/ui/scanner_workspace_test.dart` | scanner-workspace: Accepted scan | green |
| scanner-workspace: Scan evidence follows the details | No scan yet | `test/ui/scanner_workspace_test.dart` | scanner-workspace: No scan yet | green |
| scanner-workspace: Scanner inspector holds recent items and the live scan note | Recent items without clipping | `test/ui/scanner_workspace_test.dart` | scanner-workspace: Recent items without clipping | green |
| scanner-workspace: Scanner inspector holds recent items and the live scan note | Relative ages | `test/ui/history_panel_test.dart` | scanner-workspace: Relative ages | green |
| scanner-workspace: Scanner inspector holds recent items and the live scan note | Ages move on while shown | `test/ui/history_panel_test.dart` | scanner-workspace: Ages move on while shown | green |
| scanner-workspace: Scanner inspector holds recent items and the live scan note | Empty history | `test/ui/history_panel_test.dart` | empty history shows No items yet and no error | green |
| scanner-workspace: Scanner inspector holds recent items and the live scan note | History still loading | `test/ui/history_panel_test.dart` | first history read shows static rows and a later error keeps usable entries | green |
| scanner-workspace: Scanner inspector holds recent items and the live scan note | History read fails | `test/ui/history_panel_test.dart` | first history read shows static rows and a later error keeps usable entries | green |
| scanner-workspace: Scanner inspector holds recent items and the live scan note | An entry is skipped or a new entry cannot be recorded | `test/application/history_controller_test.dart` | an unreadable history row is skipped and counted in the error | green |
| scanner-workspace: Scanner detail sections name their missing input | Nothing selected | `test/ui/scanner_workspace_test.dart` | scanner-workspace: No item or unavailable item data | green |
| scanner-workspace: Scanner detail sections name their missing input | Selected history item is not available | `test/ui/scanner_workspace_test.dart` | scanner-workspace: No item or unavailable item data | green |
| scanner-workspace: Scanner shows the item data banner with the live answer | Item data failure on Scanner | `test/ui/scanner_workspace_test.dart` | live catalog failure keeps the Scanner answer and offers Refresh | green |
| scanner-workspace: Scanner shows the item data banner with the live answer | History of another mode | `test/ui/scanner_workspace_test.dart` | history opening and failure retain the existing exit actions | green |
| settings-page: Item and map data section | Refresh map data | `test/ui/settings_page_test.dart` | settings-page: Refresh map data | green |
| settings-page: Item and map data section | Unknown mode | `test/ui/settings_page_test.dart` | settings-page: Unknown mode | green |
| settings-page: Item and map data section | No map data available | `test/ui/settings_page_test.dart` | settings-page: No map data available | green |
| settings-page: Item and map data section | Map data refresh fails | `test/ui/settings_page_test.dart` | settings-page: Map data refresh fails | green |
| settings-page: Item data failure reports the cause and what stayed available | An offline catalog refresh keeps a snapshot | `test/ui/settings_data_state_test.dart` | offline item data retains one manual Refresh in Brightness.dark | green |
| settings-page: Item data failure reports the cause and what stayed available | No cache and bad item data | `test/ui/settings_data_state_test.dart` | item data error and Refresh fit with enlarged real fonts | green |
| settings-page: Item data failure reports the cause and what stayed available | Saved item data cannot be opened | `test/ui/settings_data_state_test.dart` | cache read failure names the saved file read and offers Refresh | green |
| settings-page: Item data failure reports the cause and what stayed available | Stale status without a download failure | `test/ui/settings_data_state_test.dart` | stale item data without failure does not use a failure banner | green |
| workspace-shell: Scanner preserves its recovery actions | History is loading or cannot be opened | `test/ui/scanner_workspace_test.dart` | history opening and failure retain the existing exit actions | green |
| workspace-shell: Scanner preserves its recovery actions | Correction and earlier-mode scan stay recoverable | `test/ui/scanner_screen_test.dart` | retired scan shows the scan-again message | green |
| workspace-shell: Screenshot polling keeps the next step | Reading screenshots by polling | `test/ui/shell_status_bar_test.dart` | polling keeps the screenshot state next step | green |
| workspace-shell: Screenshot polling keeps the next step | Polling does not hide a missing folder or read error | `test/ui/shell_status_bar_test.dart` | polling leaves folder and file errors actionable | green |

## 1. Ember states and item data

- [x] 1.1 Write and run the red catalog and Settings tests, including the late failed-cache-read ordering, the unchanged error body, one manual retry, stale without error, and the neutral and error banners at real-font widths. Repeat the carried catalog and Settings cases without changing them.
- [x] 1.2 Add the shared X23 presentation, catalog failure getter and saved-cache failure copy. Keep a completed download failure's cause, and use the shared item data banner in Settings with the existing refresh. Carry C3 in the Settings delta. Verify the group with `app_services_refresh_test.dart`, `catalog_controller_test.dart` if affected, and `settings_page_test.dart`.

## 2. Map states and Markers tab

- [x] 2.1 Write and run the red marker, canvas and geometry tests. Verify A1 with `map_answer_card_test.dart` using the real bundled fonts in both rooms at 960 × 720 with the inspector closed, 1,081 × 720 docked, 1,920 × 1,080 and a measured fallback. Use a fixture with every group represented and off; test note alone, with each answer float and both, and with pin actions and attribution. Assert pointer and Tab reachability. Cover existing read-only summary behavior with no bubble fit, offscreen and in-view bubble cases, and a retained scene under failure.
- [x] 2.2 Derive the marker reason from the existing eligibility predicates and actual saved pin visibility; reuse group labels. Render the note and retained-picture failure in the measured stack. Open and focus the existing Markers tab; preserve filter state and restore only an eligible opener. Use the existing artwork status and Settings action. Update X23 in `DESIGN.md` for D2. Verify C1–C2 and C4 against `map-controls`, ADR-0066 and ADR-0065; run the named Map controller and widget tests, plus affected marker paint, floor, help, inspector and shell tests.

## 3. Screenshot state recovery

- [x] 3.1 Write and run the red Read latest feedback and polling hint tests. For not-ready and unbound reads assert the typed cause at the watcher/session boundary, including the result reaching the caller without rereading the status report. Rerun the carried manual read, disabled, busy and superseded cases.
- [x] 3.2 Carry the manual read cause through the existing context and order checks. Name the next step for empty, missing, unreadable and not-ready cases. Keep X11's screenshot labels and settings target; append polling information to the existing hint. Carry C5 in the shell delta. Verify the watcher, session controller, Map control and shell status test files in the map.

## 4. Scanner recovery and recent items

- [x] 4.1 Write and run the red Scanner and history tests. Use a controlled first read and failed same-session reread to distinguish pending, empty and retained history. Check exact catalog banner copy for the live answer and its absence for history in another mode. Rerun the carried evidence, history layout and age cases.
- [x] 4.2 Keep the answer first, recover from history and scans using the current actions, and put the existing catalog failure banner in the answer block when applicable. Distinguish history readiness, read and record feedback at their owner. Keep valid price and needs text, grouping, and previous evidence unchanged. Verify the Scan evidence, Scanner workspace, recent history, correction and latest-scan caller tests.

## 5. Quests, panels and search

- [x] 5.1 Write and run the red Quests, inspector and search tests, including real fonts in both rooms, static loading rows, and retained requirements after a progress failure. Rerun the carried same-mode refresh check.
- [x] 5.2 Apply X23 to the existing Quests Tree and Progress states and the quest and Map inspector empty panels (Raid, Pins and Quests) without moving controls. Name the next step in existing item, marker and quest search results and Settings progress states. Verify the Quests, Map inspector, Settings and shell search tests in the map and their affected callers.

## 6. Stats and Import

- [x] 6.1 Write and run the red Stats and Import tests. Gate slow operations with explicit fixture signals. Cover no data, a failed read with and without retained totals, mode change before a read completes, preview versus save and a saved import whose reload fails.
- [x] 6.2 Render Stats and Import feedback in their existing dialogs. Keep Stats' separate errors and current reload triggers. Preserve Import preview, Details and commit behavior; a successful commit is never reported as a failed save. Verify `local_stats_controller_test.dart`, `stats_dialog_test.dart`, `import_dialog_test.dart` and the affected shell tests.

## 7. Offline integration

- [x] 7.1 Run format, strict OpenSpec validation and the release-notes check. Before broad local Dart checks, run the gaming check. If it permits them run `mise run analyze` and `mise run test`; otherwise run the targeted offline tests locally and require the same two gates in PR CI. Use fixtures for state and layout tests; run `mise run maps:check` before checks that require the verified cache, subject to the same gaming gate. Record live-game verification as not run; the owner checks it at the M13 close.

Verification: format, strict OpenSpec, release notes and analysis passed. After the Map data failure fix the pinned offline suite passed 4,121 app tests and 165 progress package tests. After the checklist fix, 24 Map inspector and Quests checklist tests passed, including a held first read and an objective reread that keeps the checklist and focus. The offline suite does not use the artwork qualification cache. Live-game verification was not run; the owner checks it at the M13 close.

## Workflow follow-up

- Pass Claude pre-ship review, then open and watch the PR as KintsugiBot. Post the configured Codex review request as sh1ny and the review-bot mention after fix pushes only.
- Archive on the PR branch after review settles. Confirm archive-only scope, CI on the archive head and review resolution before reporting the PR ready. Leave the merge to the owner.
