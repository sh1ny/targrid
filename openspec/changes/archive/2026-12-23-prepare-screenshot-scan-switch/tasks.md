# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| local-data-durability → Targrid has its own local data | First launch with no local profiles | `test/data/local_paths_test.dart` | a fresh profile opens a Targrid database with defaults | green |
| local-data-durability → Targrid has its own local data | Blackgrid profile exists at first launch | `test/data/local_paths_test.dart` | a legacy-only profile stays untouched and its settings are not loaded | green |
| local-data-durability → Targrid has its own local data | Both profiles exist | `test/data/local_paths_test.dart` | both profiles exist and only Targrid data is reopened | green |
| local-data-durability → Targrid has its own local data | Targrid profile cannot be opened | `test/data/local_paths_test.dart` | a blocked Targrid root does not fall back | green |
| scan-frame-recording → No new frame recordings | Scan without a session folder | `test/application/app_services_scan_test.dart` | only live triggers select items | green |
| scan-frame-recording → No new frame recordings | Previous session was interrupted | `test/application/app_services_scan_test.dart` | new scans leave previous sessions and v3 lines alone | green |
| scan-pipeline → Each finished scan is logged as one JSON line | Accepted scan line | `test/application/scan_report_test.dart` | accepted fallback report encodes v3 with started and decided | green |
| scan-pipeline → Each finished scan is logged as one JSON line | Hotkey scan line | `test/application/scan_report_test.dart` | hotkey report encodes trigger hotkey | green |
| scan-pipeline → Each finished scan is logged as one JSON line | Recording on | `test/application/app_services_scan_test.dart` | new scans leave previous sessions and v3 lines alone | green |
| scan-pipeline → Each finished scan is logged as one JSON line | Recording turned on mid-scan | `test/application/app_services_scan_test.dart` | new scans leave previous sessions and v3 lines alone | green |
| scan-pipeline → Each finished scan is logged as one JSON line | Rejected scan line | `test/application/scan_report_test.dart` | rejected report has fallback started and no decided | green |
| scan-pipeline → Each finished scan is logged as one JSON line | Superseded scan line | `test/application/scan_report_test.dart` | superseded report encodes only the stages reached | green |
| scan-pipeline → Scans acquire only recognition frames | Targeted acceptance | `test/application/scan_coordinator_flow_test.dart` | accepted targeted scan requests no fallback | green |
| scan-pipeline → Scans acquire only recognition frames | Fallback and abandonment | `test/application/scan_coordinator_flow_test.dart` | superseded fallback releases without submission | green |
| scanner-workspace → Scanner main column sections | Wide window places Why beside Prices | `test/ui/scanner_workspace_test.dart` | scanner-workspace: Wide window places Why beside Prices | green |
| scanner-workspace → Scanner main column sections | Narrow window stacks the sections | `test/ui/scanner_workspace_test.dart` | scanner-workspace: Narrow window stacks the sections | green |
| scanner-workspace → Scanner main column sections | No bordered card | `test/ui/scanner_workspace_test.dart` | scanner-workspace: No bordered card | green |
| scanner-workspace → Why lists the item's needs | Needs for a selected item | `test/ui/scanner_workspace_test.dart` | scanner-workspace: Needs for a selected item | green |
| scanner-workspace → Why lists the item's needs | A large still-needed total | `test/ui/scanner_workspace_test.dart` | scanner-workspace: A large still-needed total | green |
| scanner-workspace → Why lists the item's needs | No item or unavailable item data | `test/ui/scanner_workspace_test.dart` | scanner-workspace: No item or unavailable item data | green |
| scanner-workspace → Why lists the item's needs | Warning that repeats the found-in-raid question | `test/ui/scanner_workspace_test.dart` | scanner-workspace: Warning that repeats the found-in-raid question | green |
| scanner-workspace → Why lists the item's needs | Recording stopped | `test/ui/scanner_workspace_test.dart` | Why follows the answer without a recording note | green |
| scanner-workspace → Why lists the item's needs | Needs unknown | `test/ui/scanner_workspace_test.dart` | scanner-workspace: Needs unknown | green |
| screenshot-scan-input → Ordered held input | Equal saves and late completion | `test/application/scan_input_test.dart` | keeps equal bytes and late arrivals distinct | green |
| screenshot-scan-input → Ordered held input | Failure and rebind | `test/application/scan_input_test.dart` | drains active and abandons queued on rebind | green |
| screenshot-scan-input → Ordered held input | Another listener changes folders during delivery | `test/application/scan_input_test.dart` | raw listener rebind cannot deliver stale input | green |
| screenshot-scan-input → Ordered held input | Close during a failed read | `test/application/scan_input_test.dart` | close suppresses a late consumer error | green |
| screenshot-scan-input → Pending encoded byte measurement | A burst waits for the reader | `test/application/scan_input_test.dart` | pending bytes exclude the active head | green |
| screenshot-scan-input → Pending encoded byte measurement | A folder change discards pending work | `test/application/scan_input_test.dart` | rebind drops only waiting bytes | green |
| settings-diagnostics → Problems the player must act on stay reachable from the main windows | Rejected scan still explains itself | `test/ui/scan_evidence_panel_test.dart` | rejected report gives a plain reason with the best candidate not accepted | green |
| settings-diagnostics → Problems the player must act on stay reachable from the main windows | Errors the player must act on stay visible | `test/ui/shell_test.dart` | Scanner keeps catalog errors reachable without recording | green |
| settings-diagnostics → Problems the player must act on stay reachable from the main windows | Local progress error stays reachable | `test/ui/settings_page_shell_test.dart` | settings-diagnostics: Local progress error stays reachable | green |
| settings-page → Settings rows | Toggle by row | `test/ui/settings_page_test.dart` | settings-page: Toggle by row | green |
| settings-page → Settings rows | Wide window | `test/ui/settings_page_test.dart` | settings-page: Wide window | green |
| settings-page → Settings rows | Setting disabled while saving | `test/ui/settings_page_test.dart` | settings-page: Setting disabled while saving | green |
| settings-page → Settings rows | Second switch while saving | `test/ui/settings_page_test.dart` | settings-page: Second switch while saving | green |
| settings-page → General, Live scan and Map sections | Game mode | `test/ui/settings_page_test.dart` | settings-page: Game mode | green |
| settings-page → General, Live scan and Map sections | General shows version and update consent | `test/ui/settings_page_test.dart` | General shows the stamped version and update consent off by default | green |
| settings-page → General, Live scan and Map sections | Saving update consent fails | `test/ui/settings_page_test.dart` | A failed update preference save keeps the committed choice | green |
| settings-page → General, Live scan and Map sections | Another instance saves an unrelated setting | `test/data/release_awareness_store_test.dart` | A stale theme edit cannot restore withdrawn consent | green |
| settings-page → General, Live scan and Map sections | Scan key refused | `test/ui/settings_page_test.dart` | settings-page: Scan key refused | green |
| settings-page → General, Live scan and Map sections | Live scan unavailable | `test/ui/settings_page_test.dart` | settings-page: Live scan unavailable | green |
| settings-page → General, Live scan and Map sections | Ready with a saved key | `test/ui/live_scan_settings_test.dart` | only live scan and key remain when ready | green |
| settings-page → Every setting stays reachable | All controls present | `test/ui/settings_page_test.dart` | settings-page: All controls present | green |
| settings-page → Every setting stays reachable | Disabled rule kept | `test/ui/settings_page_test.dart` | live scan off keeps key without recorder | green |
| vision-worker → Answers carry monotonic stage timestamps | Timestamps of a completed request | `test/data/vision/vision_service_test.dart` | completed answer reports ordered submit, start and end timestamps | green |
| vision-worker → Answers carry monotonic stage timestamps | Request answered without running | `test/data/vision/vision_service_test.dart` | superseded answer reports submission only | green |
| vision-worker → Answers carry monotonic stage timestamps | Owned images without capture installed | `test/data/vision/vision_service_test.dart` | owned images complete without capture | green |
| vision-worker → Answers carry monotonic stage timestamps | Vision fails on an owned image | `test/data/vision/vision_service_test.dart` | failed owned jobs retain clock stamps | green |
| workspace-shell → Answer precedes the workspace | Answer first in both areas | `test/ui/shell_test.dart` | workspace-shell: Area-local inspection | green |
| workspace-shell → Answer precedes the workspace | No answer in other areas | `test/ui/shell_test.dart` | workspace-shell: Area-local inspection | green |
| workspace-shell → Answer precedes the workspace | Missing item and long reason | `test/ui/shell_test.dart` | workspace-shell: Missing item and long reason | green |
| workspace-shell → Answer precedes the workspace | Price and stable normal height | `test/ui/shell_test.dart` | workspace-shell: Price and stable normal height | green |
| workspace-shell → Answer precedes the workspace | Found in raid sits beside the verdict | `test/ui/shell_test.dart` | workspace-shell: Found in raid sits beside the verdict | green |
| workspace-shell → Answer precedes the workspace | Provenance line | `test/ui/shell_test.dart` | workspace-shell: Provenance line | green |
| workspace-shell → Answer precedes the workspace | Provenance age moves on | `test/ui/shell_test.dart` | workspace-shell: Provenance age moves on | green |
| workspace-shell → Answer precedes the workspace | Price block with both prices | `test/ui/shell_test.dart` | workspace-shell: Price block with both prices | green |
| workspace-shell → Answer precedes the workspace | Long reason with Found in raid at 1300px | `test/ui/real_fonts_layout_test.dart` | workspace-shell: Long reason with Found in raid at 1300px | green |
| workspace-shell → Answer precedes the workspace | Price block without a Flea price | `test/ui/shell_test.dart` | workspace-shell: Price block without a Flea price | green |

Use test-map.md for layers, inputs, supporting cases and expected failures. A green row is a guard, not a result from this planning run. Rerun it in its group. Where a new case strengthens an existing guard, keep the old assertions too. For a red removal row, exercise the still-available feature first. Keep the observable assertion after the old setup goes away. Flip each red row only after the named test passes. Use `mise exec -- flutter test <file>` for focused tests. Follow AGENTS.md. Run the gaming check before heavy work. No visible windows or game operations. Use a new temporary profile and temporary screenshot folders, never the player's files.

## 1. Remove recording and keep the live Scanner

- [x] 1.1 Before deleting code, render U3's planned views. Write R1 to R4 and U1 to U2 tests. See red on recording output, extra capture, timing flag, row and stop note, not on unrelated setup. For the two restart scenarios keep the seeded session and log comparison as a guard and first exercise the old enabled writer on the new scan to expose a new file and true flag. Include the same negative UI checks for the fresh and interrupted profiles. Keep normal mouse, key, fallback, history, cleanup, layout and error checks green. Verify the planned captures and record the failing assertions.
- [x] 1.2 Implement D1 in one cut through the design's removal list, including callers, harnesses, UI, mixed tests, legacy replay filename and documentation. No producer, no extra capture, no live screenshot subscription. Carry C1 to No new frame recordings and C2 to Each finished scan is logged as one JSON line in the deltas. Update the purpose, architecture index and guides as listed, not accepted ADRs. Verify R1 to R4 and U1 to U2, all mapped rows except screenshot-scan-input and vision-worker, the historical reader cases, the removal searches and analyzer. Keep both trigger sources and the real fallback working. Mark those rows green.
- [x] 1.3 Run U3 using the built widgets. Place each planned image on the left and built image on the right, with matching dimensions and fixture state. Compare every pair and give the owner and reviewer the local paths. Verify no unapproved difference, blank row, lost focus path or missing error. Stop for any new UI decision. Do not commit the images.

## 2. Fence offline arrivals and measure waiting bytes

- [x] 2.1 Write I1 and I2. Show that a rebind inside the earlier raw listener admits stale A on the base, and that ordinary failures, close and independent holds have working guards. Add I3's deterministic byte cases before implementing the observation. Verify the missing measurement is the only obstacle to running those cases.
- [x] 2.2 Implement D2 using one ordered subscription, existing retains and existing drain. Write C3 at IntakeScanInput and carry C4 to Pending encoded byte measurement in its delta. Add only the on-demand measurement. Verify all six screenshot-scan-input rows and the cleanup and watcher guards in I2. Require no lost arrival, stale callback or premature release. Mark the rows green.
- [x] 2.3 [evidence] Run I3 at 3, 10 and 100 arrivals. Record fixture sizes, actual pending high water, separate active bytes, observations after rebind and drain, and the ceiling projection from Resource Bounds. Verify the expected byte counts and releases. State that payload is not bounded and 3b must review the figures before wiring anything. Save only aggregate synthetic results → evidence/pending-bytes.md

## 3. Remove capture from vision timing

- [x] 3.1 Write V1 over the real worker and fake runtime with the capture DLL absent. Verify the base fails at the clock dependency rather than a missing vision fixture. Keep completed, superseded, frame handoff and worker recovery checks. Cover a clock open failure. No game, hook, live window or wall-time threshold.
- [x] 3.2 Implement D3 and migrate all service, worker, test clock and qualification callers in the removal list. Keep the registry lazy for actual tickets. Update clock comments and the architecture index, and carry C5 to Answers carry monotonic stage timestamps in its delta. Verify all vision-worker rows, V1 and V2 including failure stamps, fake tick order across isolates, ticket release and the still-live mouse and key paths. Mark the rows green.
- [x] 3.3 Verify V3 headlessly with the prescribed bundle and fixtures. Check R4's remaining searches and the integration boundary: key and mouse still work through fakes, held screenshots stay offline and owned vision needs no capture bundle. Format changed Dart files, run `mise run analyze` and `mise run test` serially, then `openspec validate prepare-screenshot-scan-switch --strict`. Check every mapped row is green and all required evidence is available. Report missing qualifications as unverified, never passed. No version bump, release or change to packaging.

## Workflow follow-up

- At archive sync the ten reviewed deltas, preserving C1, C2, C4 and C5. Recheck the independent review requirements in design.md. No release before 3c merges.
- After 3a merges, measure 3b again and take excess size to the owner. Its planner owns the switch, ADR, remaining UI decisions, timing report and both private comparisons. Use the gates in the roadmap and test-map.md. Leave the play check to the owner at milestone close.
