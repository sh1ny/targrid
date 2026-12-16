# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| Frame and compact controls use Targrid line icons | Icons and labels agree | `test/ui/app_frame_test.dart` | approved rail and labelled tools fit the first compact width | green |
| Frame and compact controls use Targrid line icons | An icon replaces a full search label | `test/ui/app_frame_test.dart` | Search has the same accessible name at 1920, 960 and 640 px; the icon-only form preserves its tooltip, click action and Ctrl+K | green |
| Interface text does not inherit extra tracking | Control text is not spread out | `test/ui/ember_theme_test.dart` | interface roles do not inherit letter spacing | green |
| Interface text does not inherit extra tracking | Intentional tracking is not cleared | `test/ui/app_frame_test.dart` and `test/ui/ember_theme_test.dart` | wide frame fits real-font labels and shows Inspector pressed; body text uses Geist and title roles use Literata | green |
| Quests and Map use the workspace edges | Wide docked workspace | `test/ui/app_frame_test.dart` | workspace edges at 1920 px | green |
| Quests and Map use the workspace edges | Overlay and adjacent area | `test/ui/app_frame_test.dart` | workspace edges at 960 px | green |
| Frame chrome exposes its active state and fits its labels | Wide frame | `test/ui/app_frame_test.dart` | wide frame fits real-font labels and shows Inspector pressed | green |
| Frame chrome exposes its active state and fits its labels | Narrow frame or unavailable inspector | `test/ui/app_frame_test.dart` | wide frame fits real-font labels and shows Inspector pressed (disabled fill in Settings); header retains usable actions at 640.0 and 1.0 | green |
| Frame chrome exposes its active state and fits its labels | Focused rail item remains outlined | `test/ui/app_frame_test.dart` | focused rail item keeps its entire outline while scrolling | green |
| Compact controls share the Ember treatment | Consistent controls at default scale | `test/ui/ember/compact_controls_test.dart`, `test/ui/marker_preferences_test.dart`, `test/ui/quests/quest_list_layout_test.dart` and `test/ui/shell_quests_test.dart` | 18 px portraits fit 24 px Map and List filters; a 20 px portrait fits the 28 px Tree picker; shared controls preserve selection | green |
| Compact controls share the Ember treatment | Narrow or unavailable controls | `test/ui/ember/compact_controls_test.dart` and caller tests | pill picker distinguishes dismissal from choosing a null value | green |
| Loading rows do not animate | Waiting for rows | `test/ui/quests/quests_screen_test.dart` | quest loading uses still rows at the target height | green |
| Loading rows do not animate | Refresh with usable rows | `test/ui/quests/quests_screen_test.dart` | usable List rows remain during refresh | green |
| Error and offline banners stay inline | An offline refresh keeps content | `test/ui/ember/view_states_test.dart` and `test/ui/settings_data_state_test.dart` | offline banner preserves content and shows one compact action | green |
| Error and offline banners stay inline | No usable data after a non-connection failure | `test/ui/ember/view_states_test.dart` | error banner wraps at enlarged text and keeps action reachable | green |
| Loading rows do not animate | Map checklist waits for usable rows | `test/ui/map_quests_section_test.dart` | a Map quest skeleton reserves the height of a one-objective block | green |
| Loading rows do not animate | List waits for usable rows | `test/ui/quests/quest_list_view_test.dart` | the loading row matches a Windows quest row with a Map action | green |

## 1. Frame and glyphs

- [x] 1.1 Add real-font frame and theme tests for the frame, glyph, tracking and workspace scenarios; observe failures for the old layout and glyphs.
- [x] 1.2 Implement the Targrid icon catalog and migrate the frame first. Align the rail, toolbar, pressed state and workspace edges. Verify frame and theme tests; update DESIGN.md Shapes, typography and X9, X11, X15 and X16. Cover C1 in the workspace delta; retain the ADR-0023 map glyphs unchanged (C2) and run their existing tests.

## 2. Compact controls

- [x] 2.1 Add focused widget tests for sizes, popup dismissal and selection, focus return, disabled controls and affected caller layouts; observe the old control failures.
- [x] 2.2 Extract the Map tab design and migrate the named List, Tree, inspector, Map and Settings controls. Use the symbol sheet in the migrated controls. Run compact and caller tests, including the real-font 960 px and 1920 px layouts. Update DESIGN.md component sizes and X24 badge sizes.

## 3. Inline states

- [x] 3.1 Add or extend fixture tests for static loading dimensions, retained rows and inline banner geometry/actions; observe new geometry tests fail before implementation.
- [x] 3.2 Implement banner tone glyphs, compact actions and optional picture skeleton rows without retries or animation. Preserve C3 in the interface delta and rerun state and affected caller tests; update DESIGN.md X23.

## 4. Fixture comparison

- [x] 4.1 Capture frame, List, Tree, quest inspector, Map Markers, Settings, banners and loading at 960 px dark and 1920 px light, plus frame, List and Settings at 1920 px dark. Pair each with the matching design render; save the pictures and a classified difference list outside the checkout. Resolve every unexplained difference and recapture after visual fixes.
- [x] 4.2 Run pinned offline verification under the gaming gate, confirm scoped tests and OpenSpec validation pass, and record remaining Material glyphs for the PR. No live-game or real profile checks.

## Workflow follow-up

- Run Claude pre-ship review, ship as KintsugiBot, handle review and CI, then archive on the PR branch and verify the final head. The owner merges.
