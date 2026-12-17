# Tasks

## Test map

The Test name column names scenario coverage; extend the existing assertion where a test already covers that scenario. Green rows carry forward behavior and are rerun in their task group.

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| map-controls → The map takes the main column | Wide and narrow windows | `test/ui/map_workspace_controls_test.dart` | Wide and narrow windows | green |
| map-controls → The map takes the main column | Inspector closes over a loaded map | `test/ui/map_workspace_controls_test.dart` | Inspector closes over a loaded map | green |
| map-controls → The map takes the main column | Card, notice and map controls share the top band | `test/ui/map_answer_card_test.dart` | Card, notice and map controls share the top band | green |
| map-controls → The map takes the main column | Card beside selected pin actions | `test/ui/map_answer_card_test.dart` | Card beside selected pin actions | green |
| map-controls → The map credit names the map's creator | Map with an author | `test/ui/map_workspace_controls_test.dart` | Map with an author | green |
| map-controls → The map credit names the map's creator | Map without an author | `test/ui/map_workspace_controls_test.dart` | Map without an author | green |
| map-controls → The map credit names the map's creator | Long credit on a narrow map | `test/ui/map_workspace_controls_test.dart` | Long credit on a narrow map | green |
| map-controls → Marker notes sit below the answer and lead to filters | Note and Map controls are reachable | `test/ui/map_answer_card_test.dart` | Note and Map controls are reachable | green |
| map-controls → Marker notes sit below the answer and lead to filters | Note uses the measured fallback | `test/ui/map_answer_card_test.dart` | Note uses the measured fallback | green |
| map-controls → Marker notes sit below the answer and lead to filters | Bubble takes precedence | `test/ui/map_answer_card_test.dart` | Bubble takes precedence | green |
| map-controls → Marker notes sit below the answer and lead to filters | Selected marker without a bubble | `test/ui/map_answer_card_test.dart` | Selected marker without a bubble | green |
| map-controls → Marker notes sit below the answer and lead to filters | Open and return from filters | `test/ui/map_answer_card_test.dart` | Open and return from filters | green |
| map-controls → Read latest screenshot is in the picker | Reading the latest screenshot | `test/ui/map_workspace_controls_test.dart` | Reading the latest screenshot | green |
| map-controls → Read latest screenshot is in the picker | No screenshot folder | `test/ui/map_workspace_controls_test.dart` | No screenshot folder | green |
| map-controls → Read latest screenshot is in the picker | A read is running | `test/ui/map_workspace_controls_test.dart` | A read is running | green |
| map-controls → Read latest screenshot is in the picker | Empty folder | `test/ui/map_workspace_controls_test.dart` | Empty folder | green |
| map-controls → Read latest screenshot is in the picker | Screenshot cannot be read | `test/ui/map_workspace_controls_test.dart` | Screenshot cannot be read | green |
| map-controls → Read latest screenshot is in the picker | Screenshot folder is unavailable | `test/ui/map_workspace_controls_test.dart` | Screenshot folder is unavailable | green |
| map-controls → Read latest screenshot is in the picker | Superseded read | `test/ui/map_workspace_controls_test.dart` | Superseded read | green |
| map-controls → Map actions stay on the map | Actions are reachable | `test/ui/map_workspace_controls_test.dart` | Actions are reachable | green |
| map-controls → Map actions stay on the map | No position or no artwork | `test/ui/map_workspace_controls_test.dart` | No position or no artwork | green |
| map-controls → Map actions stay on the map | Keyboard on an on-map control | `test/ui/map_workspace_controls_test.dart` | Keyboard on an on-map control | green |
| map-controls → Map actions stay on the map | Browse from the overlay | `test/ui/map_workspace_controls_test.dart` | Browse from the overlay | green |
| map-controls → Map actions stay on the map | Add pin before layout | `test/ui/map_workspace_controls_test.dart` | Add pin before layout | green |
| map-controls → Map actions stay on the map | Add pin without drawable artwork | `test/ui/map_workspace_controls_test.dart` | Add pin without drawable artwork | green |
| map-controls → The map picker shows quests to work on | Known count | `test/ui/map_workspace_controls_test.dart` | Map counts match the unfiltered next-raid plan | green |
| map-controls → The map picker shows quests to work on | Missing counts | `test/ui/map_workspace_controls_test.dart` | Missing counts | green |
| map-controls → The map picker shows quests to work on | Known map with no eligible work | `test/ui/map_workspace_controls_test.dart` | Map counts match the unfiltered next-raid plan | green |
| map-controls → Raid rows remain readable | A quest has objectives | `test/ui/map_inspector_test.dart` | Raid shows this map's objectives without an extract reading | green |
| map-controls → Raid rows remain readable | No matched extracts | `test/ui/map_inspector_test.dart` | No reading | green |
| map-help → The map toolbar has a help button | Open and close the help | `test/ui/map_help_test.dart` | Open and close the help | green |
| map-help → The map toolbar has a help button | Help without artwork | `test/ui/map_help_test.dart` | Help without artwork | green |
| map-help → The map toolbar has a help button | Escape closes only the dialog | `test/ui/map_help_test.dart` | Escape closes only the dialog | green |
| settings-page → Game files section | Save a folder on Enter | `test/ui/settings_page_test.dart` | Save a folder on Enter | green |
| settings-page → Game files section | Save on leaving | `test/ui/settings_page_test.dart` | Save on leaving | green |
| settings-page → Game files section | Save fails | `test/ui/settings_page_test.dart` | Save fails | green |
| settings-page → Game files section | The cleanup switch sits under the screenshot folder | `test/ui/settings_page_test.dart` | The cleanup switch sits under the screenshot folder | green |
| settings-page → Game files section | Switching cleanup on | `test/ui/settings_page_test.dart` | Switching cleanup on | green |
| settings-page → Game files section | Folder and newest file found | `test/ui/settings_page_test.dart` | empty folders are healthy; newest matching files replace the empty status | green |
| settings-page → Game files section | No path discovered | `test/ui/settings_page_test.dart` | No path discovered | green |
| settings-page → Game files section | A saved folder is missing | `test/ui/settings_page_test.dart` | empty folders are healthy; newest matching files replace the empty status | green |
| settings-page → Game files section | A folder is unreadable | `test/ui/game_folder_checks_test.dart` | a pending or unreadable binding reports the right status | green |
| settings-page → Game files section | Cancel folder selection | `test/ui/settings_page_test.dart` | Change saves a typed draft before choosing the replacement | green |
| settings-page → Game files section | Return to automatic | `test/ui/settings_page_test.dart` | Change saves a typed draft before choosing the replacement | green |
| settings-page → Game files section | Folder resolution is pending | `test/ui/game_folder_checks_test.dart` | a pending or unreadable binding reports the right status | green |
| settings-page → Game files section | Replace a stalled log folder | `test/application/map_session_controller_test.dart` | a saved replacement resolves before the previous first scan returns | green |
| settings-page → Game files section | Change after typing a draft | `test/ui/settings_page_test.dart` | Change saves a typed draft before choosing the replacement | green |
| settings-page → Game files section | Recheck or changed preference | `test/ui/game_folder_checks_test.dart` | a retired scan cannot replace the new binding; rechecks retain the result | green |
| settings-page → Game files section | Save fails when hiding the field | `test/ui/settings_page_test.dart` | hiding a path keeps an unsaved draft and its error visible | green |
| settings-page → Item and map data section | Refresh map data | `test/ui/settings_page_test.dart` | Refresh map data | green |
| settings-page → Item and map data section | Unknown mode | `test/ui/settings_page_test.dart` | Unknown mode | green |
| settings-page → Item and map data section | No map data available | `test/ui/settings_page_test.dart` | No map data available | green |
| settings-page → Item and map data section | Map data refresh fails | `test/ui/settings_page_test.dart` | Map data refresh fails | green |
| settings-page → Settings navigation distinguishes problems from status | Missing folder and stale data | `test/ui/settings_page_test.dart` | empty folders are healthy; newest matching files replace the empty status; catalog-authority: Failure shown in the panel | green |
| settings-page → Settings navigation distinguishes problems from status | Empty but readable folder | `test/ui/settings_page_test.dart` | empty folders are healthy; newest matching files replace the empty status | green |
| release-awareness → What's New separates installed notes from an available release | Offline installed notes | `test/ui/whats_new_test.dart` | Offline installed notes | green |
| release-awareness → What's New separates installed notes from an available release | Available release and explicit navigation | `test/ui/whats_new_test.dart` | Available release and explicit navigation | green |
| release-awareness → What's New separates installed notes from an available release | The result cannot name a different browser target | `test/ui/whats_new_test.dart` | The result cannot name a different browser target | green |
| release-awareness → What's New separates installed notes from an available release | Missing installed notes or browser launch failure | `test/ui/whats_new_test.dart` | Missing installed notes or browser launch failure | green |
| release-awareness → What's New separates installed notes from an available release | Formatted notes and the release index | `test/ui/whats_new_test.dart` | Formatted notes and the release index | green |
| workspace-shell → The palette keeps input and results visually distinct | Search for a quest | `test/ui/command_palette_layout_test.dart` | Search for a quest | green |
| workspace-shell → The palette keeps input and results visually distinct | Narrow row or missing map | `test/ui/command_palette_layout_test.dart` | a narrow palette keeps long quest labels inside and omits an unknown map | green |

## 1. Map controls and Raid

- [x] 1.1 Add failing cases for the picker counts and menu order, four compact buttons, lower-right placement, shared Pin origin, inspector browse handoff, Raid rows and credit contrast; confirm the intended red assertions.
- [x] 1.2 Implement Map placement, actions and Raid rows; carry C1 in the map-controls delta. Record measured values in DESIGN.md X13. Run the changed Map workspace, inspector, answer card, marker browser/help and shortcut tests.

## 2. Game folders and Settings

- [x] 2.1 Add failing fixture tests for pending and replaced bindings, empty and unreadable folders, retained results, newest file ages, chooser cancellation and draft ordering, attention dots and table/row geometry. Use temporary folders and injected clocks and chooser fakes.
- [x] 2.2 Publish the authoritative folder binding, add bounded metadata checks and the Windows chooser, and preserve the Settings save queue. Carry C2 in the settings-page delta and C5 in the Map session doc comment. Run probe, Map session and Settings tests.
- [x] 2.3 Align the 220 px sidebar, row separators, labels, sliders, four-column data table and section leads. Record the settled values and folder wording in X12; prove 960 px and wide layout and preserved refresh/shortcuts behavior.

## 3. What's New and palette

- [x] 3.1 Add failing notes rendering, release-index activation and failure, and palette geometry and keyboard hint tests using shipped fonts where specified.
- [x] 3.2 Render installed notes locally with the version title, preserve Close and add the fixed runner launch action; carry C3 and C4 in release-awareness. Run release and frame tests with a recording channel fake; Windows CI compiles the runner.
- [x] 3.3 Align palette query, quest rows and footer, update X22 and the What's New text in X16, and run palette and caller tests.

## 4. Fixture comparison and integration

- [x] 4.1 Capture and compare Map, Settings, What's New and palette at 960 px dark and 1920 px light plus 1920 px dark for key states. Include bright and dark map ground. Keep pairs and comparison notes outside the worktree; classify every difference and recapture any changed surface.
- [x] 4.2 Run pinned analysis and the relevant offline tests. Validate the OpenSpec change and proposal release notes. Integrate the UI icon source workflow if it has landed, or report the new icons and keep their sources in this change.

## Workflow follow-up

- Run Claude pre-ship review. Ship and watch the PR with the assigned identities.
- Archive and sync on the PR branch after review and CI. Verify the archive head without merging the PR.
