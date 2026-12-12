# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| map-controls: A selected pin has an action bar on the map | Pin selected | `test/ui/map_workspace_controls_test.dart` | map-controls: Pin selected | green |
| map-controls: A selected pin has an action bar on the map | Pin closed | `test/ui/map_workspace_controls_test.dart` | map-controls: Pin closed | green |
| map-controls: A selected pin has an action bar on the map | Actions while saving | `test/ui/map_workspace_controls_test.dart` | map-controls: Actions while saving | green |
| map-controls: A selected pin has an action bar on the map | Markers and pins replace each other | `test/maps/marker_popup_test.dart`, `test/ui/map_inspector_test.dart` | selecting a pin clears marker and retains pin details; map-controls: Selected pin gives way | green |
| map-controls: A selected pin has an action bar on the map | A pin loses selection and does not regain it | `test/ui/map_workspace_controls_test.dart` | a cleared saved pin does not become selected again (map change, removal, filter) | green |
| map-controls: A selected pin has an action bar on the map | A cleared pin does not consume Escape | `test/ui/map_answer_card_test.dart` | the first Escape dismisses the answer after a selected pin is hidden | green |
| map-controls: A selected pin has an action bar on the map | A failed hide or removal keeps the pin selected | `test/ui/map_workspace_controls_test.dart` | a failed pin write keeps the selected pin (hide, removal) | green |
| map-controls: A selected pin has an action bar on the map | Search dims a selected pin | `test/ui/map_answer_card_test.dart`, `test/ui/map_marker_painting_test.dart` | answer, notice and Map tools fit at 1081.0 × 720.0 with scale 1.0; a pin not matching the search paints at 0.22 alpha | green |
| marker-preferences: Clicking a row shows or hides its category | Hide one category | `test/ui/marker_preferences_test.dart` | marker-preferences: Hide one category | green |
| marker-preferences: Clicking a row shows or hides its category | Click while saving | `test/ui/marker_preferences_test.dart` | a second tap on the same row reverses its pending edit | green |
| marker-preferences: Markers groups can be switched together | All-on group turns off together | `test/ui/marker_preferences_test.dart` | a group toggles all and only its current categories in one save | green |
| marker-preferences: Markers groups can be switched together | Mixed group turns on together | `test/ui/marker_preferences_test.dart` | a chip reverses a pending detail edit for a mixed group | green |
| marker-preferences: Markers groups can be switched together | Writes leave inapplicable categories alone | `test/ui/marker_preferences_test.dart` | a group toggles all and only its current categories in one save | green |
| marker-preferences: Markers groups can be switched together | Write is pending or fails | `test/ui/marker_preferences_test.dart` | a failed group save restores committed choices without disabling controls | green |
| marker-preferences: Markers groups can be switched together | Group and detail states agree after bulk actions | `test/ui/marker_preferences_test.dart` | bulk actions update chips and detail switches together | green |
| marker-preferences: Markers controls accept edits while saving | Markers reopens during a save | `test/ui/marker_preferences_test.dart` | reopening Markers shows committed values without canceling the save | green |
| marker-preferences: Markers controls accept edits while saving | Bulk and quest choices queue independently | `test/ui/marker_preferences_test.dart` | bulk and quest choices queue without changing the map before save | green |
| marker-preferences: Markers controls accept edits while saving | A failed edit leaves other edits queued | `test/ui/marker_preferences_test.dart` | a failed group edit leaves later choices queued | green |

## 1. Map selection

- [x] 1.1 Capture the red Escape fixture result and verify the pin lifecycle cases against the old behavior. Cover committed startup pins without reading the real profile. Use the existing marker/pin tests for unchanged selection paths.
- [x] 1.2 Move ownership and pin eligibility into `MapController` and publish both Maps settings inputs from `AppServices`. Remove independent workspace selection, keep marker behavior and focus order, and clear the pin before notifying on invalidation (C1, C2, C4, C6). Verify the controller, marker popup, viewport, Map inspector, answer card, pin paint and controls tests, including failed writes and no selection resurrection.

## 2. Markers edits during saves

- [x] 2.1 Update pinned busy assertions and add held-write tests for a repeated row, a chip and detail row touching the same key, bulk plus Show all quests, reopening Markers, and independent results on failure. Confirm the new queue behavior is red before editing the controls.
- [x] 2.2 Show shared pending values in Markers and submit only the affected fields to the existing writer (C3, C5); update DESIGN.md X13. Verify Markers tests and the Map integration that a failed Saved pins write keeps the pin selected.

## Workflow follow-up

- Run Claude pre-ship review. Ship and watch as KintsugiBot, with the configured sh1ny review requests.
- Archive and sync both specs on the PR branch after review. Wait for CI and report the archived head to the coordinator. The owner merges.
