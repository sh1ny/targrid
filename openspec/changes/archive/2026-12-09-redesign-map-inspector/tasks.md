# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| map-controls: This raid lists the matched extracts | Matched extracts | `test/ui/map_inspector_test.dart` | map-controls: Matched extracts | green |
| map-controls: This raid lists the matched extracts | No reading | `test/ui/map_inspector_test.dart` | Raid shows this map's objectives without an extract reading | green |
| map-controls: This raid lists the matched extracts | Matched extract is hidden | `test/ui/map_inspector_test.dart` | map-controls: Matched extract is hidden | green |
| map-controls: This raid lists the matched extracts | Matched extract outside the view | `test/ui/map_inspector_test.dart` | map-controls: Matched extract outside the view | green |
| map-controls: This raid lists the matched extracts | Choosing an off-view row | `test/ui/map_inspector_test.dart` | map-controls: Choosing an off-view row | green |
| map-controls: This raid lists the matched extracts | Choosing an in-view row | `test/ui/map_inspector_test.dart` | map-controls: Choosing an in-view row | green |
| map-controls: This raid lists the matched extracts | Selected pin gives way | `test/ui/map_inspector_test.dart` | map-controls: Selected pin gives way | green |
| map-controls: This raid lists the matched extracts | Reveal from the overlay | `test/ui/map_inspector_test.dart` | revealing a Raid extract closes the sheet and focuses the canvas | green |
| map-controls: This raid lists the matched extracts | An outdated extract row does nothing | `test/application/map_controller_test.dart` and `test/ui/map_inspector_test.dart` | outdated extract admission leaves selection and view alone; a Raid row cannot reveal a hidden category or floor; an extract row cannot reveal the same ID in a newer generation; a rejected reveal keeps the overlay and focus | green |
| map-controls: This raid lists the matched extracts | Age advances | `test/ui/map_inspector_test.dart` | map-controls: Age advances | green |
| map-controls: This raid lists the matched extracts | Later non-panel screenshot | `test/ui/map_inspector_test.dart` | map-controls: Later non-panel screenshot | green |
| marker-preferences: Markers groups can be switched together | All-on group turns off together | `test/ui/marker_preferences_test.dart` | a group toggles all and only its current categories in one save | green |
| marker-preferences: Markers groups can be switched together | Mixed group turns on together | `test/ui/marker_preferences_test.dart` | a mixed group is announced off and switches its categories on | green |
| marker-preferences: Markers groups can be switched together | Writes leave inapplicable categories alone | `test/ui/marker_preferences_test.dart` | a group toggles all and only its current categories in one save | green |
| marker-preferences: Markers groups can be switched together | Write is pending or fails | `test/ui/marker_preferences_test.dart` | failed group save keeps committed state and releases disabled controls | green |
| marker-preferences: Markers groups can be switched together | Group and detail states agree after bulk actions | `test/ui/marker_preferences_test.dart` | bulk actions update chips and detail switches together | green |
| marker-preferences: Marker group chips show map-wide counts | Counts use the map inventory | `test/ui/marker_preferences_test.dart` | group counts use the selected map rather than current visibility | green |
| marker-preferences: Marker group chips show map-wide counts | Map with no applicable markers | `test/ui/marker_preferences_test.dart` | a map without shipped markers still offers Yours | green |
| quest-checklist: Quests lists the mode's started tasks | Current map's quests first | `test/ui/map_inspector_test.dart` and `test/application/quest_checklist_test.dart` | changing the selected map replaces its Raid objectives; the current map scopes objectives before ordering | green |
| quest-checklist: Quests lists the mode's started tasks | Map membership uses both IDs | `test/application/quest_checklist_test.dart` | a reused objective ID does not add the other task with that same ID | green |
| quest-checklist: Quests lists the mode's started tasks | Marker filters and floors do not scope the checklist | `test/ui/map_inspector_test.dart` | Raid keeps one objective row after its markers are hidden | green |
| quest-checklist: Quests lists the mode's started tasks | No quest markers loaded | `test/ui/map_quests_section_test.dart` | a bound map with no matches does not fall back to other maps | green |
| quest-checklist: Quests lists the mode's started tasks | Selected map metadata is still loading | `test/ui/map_inspector_test.dart` | Raid follows inventory loading and bind without reopening | green |
| quest-checklist: Quests lists the mode's started tasks | Map list could not be opened | `test/ui/map_inspector_test.dart` | Raid explains a failed inventory load instead of no match | green |
| quest-checklist: Quests lists the mode's started tasks | Unsupported map | `test/ui/map_inspector_test.dart` | Raid asks for a supported map when no inventory can bind | green |
| quest-checklist: Quests lists the mode's started tasks | Missing artwork | `test/ui/map_inspector_test.dart` | Raid lists objectives when artwork is missing | green |
| quest-checklist: Quests lists the mode's started tasks | Finished and failed tasks are not listed | `test/application/quest_checklist_test.dart` | finished and failed tasks leave the list on the next read | green |
| quest-checklist: Quests lists the mode's started tasks | No started task | `test/ui/map_quests_section_test.dart` | no started quest shows how to start one | green |
| quest-checklist: Quests lists the mode's started tasks | Unknown task ID | `test/application/quest_checklist_test.dart` | a started ID missing from the catalog is not listed | green |
| quest-checklist: Objectives show their progress | Counter objective | `test/ui/map_quests_section_test.dart` | large objective counts group without changing the step | green |
| quest-checklist: Objectives show their progress | Count reached | `test/application/quest_checklist_test.dart` | a counter objective at its target reads done | green |
| quest-checklist: Objectives show their progress | Missing description | `test/ui/map_quests_section_test.dart` | an objective without a description shows its type and keeps its controls | green |
| quest-checklist: Ticks never finish a task | Every objective done | `test/ui/map_quests_section_test.dart` | finishing the listed objectives does not finish the task | green |
| quest-checklist: Ticks never finish a task | Turn-in from the logs | `test/application/quest_checklist_test.dart` | a task finished from the logs leaves the list and keeps its objective values | green |
| quest-checklist: Shared objectives share one value | Tick a shared objective | `test/ui/map_quests_section_test.dart` | a shared objective updates under both mapped tasks | green |
| quest-checklist: Shared objectives share one value | Shared with an unlisted task | `test/application/quest_checklist_test.dart` | a reused objective ID does not add the other task with that same ID | green |
| quest-checklist: Quests follows the effective mode and fresh values | Mode switch | `test/ui/map_quests_section_test.dart` | changing mode replaces the active checklist and its values | green |
| quest-checklist: Quests follows the effective mode and fresh values | Catalog unavailable | `test/ui/map_quests_section_test.dart` | without a task catalog Quests shows the reason and no controls | green |
| quest-checklist: Quests follows the effective mode and fresh values | Unavailable wipe | `test/ui/map_quests_section_test.dart` | an unavailable wipe shows its reason and no controls | green |
| workspace-shell: Inspector preserves the workspace | Docked details | `test/ui/shell_test.dart` | workspace-shell: Docked details | green |
| workspace-shell: Inspector preserves the workspace | Resize with open details | `test/ui/shell_test.dart` | workspace-shell: Resize with open details | green |
| workspace-shell: Inspector preserves the workspace | Scanner history leads the inspector | `test/ui/shell_test.dart` | workspace-shell: Scanner history leads the inspector | green |
| workspace-shell: Inspector preserves the workspace | Initial inspector state follows window width | `test/ui/shell_test.dart` | workspace-shell: Initial inspector state follows window width | green |
| workspace-shell: Inspector preserves the workspace | Map inspector holds working lists | `test/ui/shell_test.dart` | workspace-shell: Map inspector holds working lists | green |
| workspace-shell: Inspector preserves the workspace | Plan stays empty | `test/ui/map_inspector_test.dart` | Plan remains selectable without inheriting Raid content | green |
| workspace-shell: Inspector preserves the workspace | Map tab survives changes to the workspace | `test/ui/app_frame_test.dart` | Pins survives inspector close, Settings and map changes | green |
| workspace-shell: Inspector preserves the workspace | Saved-pin count follows the selected map | `test/ui/map_inspector_test.dart` | Pins counts saved pins on the selected map, grouped in Geist | green |
| workspace-shell: Inspector preserves the workspace | Overlay focuses the current Map tab | `test/ui/app_frame_test.dart` and `test/ui/map_answer_card_test.dart` | the overlay focuses the active Map tab from outside; Show filters opens, focuses and returns from Markers | green |
| workspace-shell: Inspector preserves the workspace | Focus returns to the current Map tab | `test/ui/app_frame_test.dart` | overlay fallback returns to the selected Map tab | green |
| workspace-shell: Inspector preserves the workspace | Quests without quest data | `test/ui/shell_test.dart` | workspace-shell: Quests without quest data | green |
| workspace-shell: Inspector preserves the workspace | Quests inspector follows the selection | `test/ui/shell_quests_test.dart` | workspace-shell: Quests inspector follows the selection | green |
| workspace-shell: Inspector preserves the workspace | Focus goes to the top layer | `test/ui/app_frame_test.dart` | Escape closes search and then the overlay only | green |

## 1. Raid, Plan and inspector focus

- [x] 1.1 Resolve A1 before choosing the header layout. Use the bundled fonts to measure the four labels, the grouped Pins count and the X11 insets against the 352 px inspector. Verify the resulting layout and actual hit targets in the widget matrix after implementation.
- [x] 1.2 Write or update the red projection, Raid and shell tests in the test map. Run the new or changed scenarios before production edits and record the failing assertions. Use a held inventory load, real-font widget fixtures and a stale row activated after its highlight, category or map changes.
- [x] 1.3 Implement the final segmented tabs, selected-map pin count, Raid checklist and the guarded extract handoff. Preserve C1's empty Plan, C3's inventory-based membership and C4's focus priorities. Verify the relevant spec text and ADR-0066 rather than editing the accepted ADR. Run the projection, inspector, shell and checklist tests, including the carried green cases, and mark the red rows green on success.

The real-font header measured 292.66 px including insets and a Pins count of 1,234. Before implementation, the projection listed Farming on the wrong map and duplicated a shared objective under an unmapped task. The stale extract selected `west` instead of leaving `east` selected. Widget tests found no Plan, no grouped pin count and no objectives in Raid. The first implementation run passed 263 tests; all four failed assertions passed on rerun after fixing their fixtures. The rerun also passed the hidden-floor, hidden-category and stale-generation admission checks.

## 2. Marker group chips

- [x] 2.1 Write and run the failing group-chip tests in `test/ui/marker_preferences_test.dart`. Use an explicit write-start and write-result signal for the busy and failure path. Check pointer, keyboard, semantics, count formatting and one committed edit for a whole group.
- [x] 2.2 Implement group chips in the existing Markers body with one settings edit per press. Update DESIGN.md X13 with the owner-approved placement and behavior. Keep C2 in the marker-preferences delta. Run `test/ui/marker_preferences_test.dart` and the Show filters and no-fit cases in `test/ui/map_answer_card_test.dart`; mark the group-chip rows green on success.

The new tests initially found no group toggle, help line or group counts. Both test files passed after implementation (61 tests), including the held and failed save, keyboard activation, chip semantics, no-fit summary order and Show filters focus.

## 3. Integrated frame verification

- [x] 3.1 Run the installed-font inspector layout and style tests from groups 1 and 2 at 960 × 720, 1,081 × 720 and 1,920 × 1,080 in both rooms, plus 150% at 1,081 × 720. Run the mapped counterpart Quests inspector and existing Map control cases. Verify `openspec validate redesign-map-inspector --strict` and the proposal release notes. Before heavy local checks use the gaming check; use matching PR CI checks on the same head when the owner is playing.

The 63-test focused run passed. The bundled fonts fit all four tabs with a Pins count of 1,234 at the three requested sizes in both themes. At 150% text, Pins remained reachable by Tab. The same fixtures checked all eight group-chip hit targets, neutral tabular counts and the selected label colour. The run also covered the Quests inspector, extract handoff, floor changes, Show filters, no-fit summary and the old section-label assertion updated for the final tabs. Strict change validation and the release-notes check passed. The live-game and second-monitor checks remain with the owner at M13 close.

## Workflow follow-up

- Run Claude pre-ship review. Ship and watch the PR as KintsugiBot. Post requested reviews as sh1ny and leave merging to the owner.
- Archive on the PR branch after reviews and CI pass. Wait for the archive head's CI and report the PR, head and CI run. The owner performs the live-game and second-monitor check at M13 close.
