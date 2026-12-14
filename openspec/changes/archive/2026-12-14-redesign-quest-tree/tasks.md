# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| quest-tree → Quests area shows one trader's quests | Singular quest counts | `test/ui/quests/quest_tree_evidence_test.dart` | Tree uses a singular count for a one-quest trader | green |
| quest-tree → Quests area shows one trader's quests | Default trader on first show | `test/application/quest_tree_controller_test.dart` | quest-tree: Default trader on first show | green |
| quest-tree → Quests area shows one trader's quests | Switching trader keeps the area | `test/ui/quests/quests_screen_test.dart` | quest-tree: Switching trader keeps the area | green |
| quest-tree → Every quest is under one trader chip | Quest with no trader | `test/application/quest_tree_controller_test.dart` | quest-tree: Quest with no trader | green |
| quest-tree → Every quest is under one trader chip | Link between two groups under Other | `test/ui/quests/quest_tree_layout_test.dart` | quest-tree: Link between two groups under Other | green |
| quest-tree → Every quest is under one trader chip | Search reaches an Other quest | `test/application/quest_tree_controller_test.dart` | quest-tree: Search reaches an Other quest | green |
| quest-tree → Quests view state is kept per mode | Current trader missing after a mode change | `test/application/quest_tree_controller_test.dart` | quest-tree: Current trader missing after a mode change | green |
| quest-tree → Quests view state is kept per mode | Mode round trip | `test/application/quest_tree_controller_test.dart` | quest-tree: Mode round trip | green |
| quest-tree → Nodes and edges never overlap | Every trader at both widths | `test/ui/quests/quest_tree_geometry_test.dart` | quest-tree: Every trader at both widths | green |
| quest-tree → Nodes and edges never overlap | Edge spanning several columns | `test/ui/quests/quest_tree_layout_test.dart` | quest-tree: Edge spanning several columns | green |
| quest-tree → Nodes and edges never overlap | Long quest name | `test/ui/quests/quest_tree_geometry_test.dart` | quest-tree: Long quest name | green |
| quest-tree → Prerequisites from other traders appear in place | Cross-trader prerequisite | `test/ui/quests/quests_screen_test.dart` | quest-tree: Cross-trader prerequisite | green |
| quest-tree → Prerequisites from other traders appear in place | Opening the owning trader | `test/ui/quests/quests_screen_test.dart` | quest-tree: Opening the owning trader | green |
| quest-tree → Prerequisites from other traders appear in place | Owning trader not in the catalog | `test/ui/quests/quests_screen_test.dart` | quest-tree: Owning trader not in the catalog | green |
| quest-tree → Selecting a quest traces its unlock path | Path highlight | `test/ui/quests/quests_screen_test.dart` | quest-tree: Path highlight | green |
| quest-tree → Selecting a quest traces its unlock path | Locked and failed path nodes | `test/ui/quests/quest_tree_evidence_test.dart` | Tree states and selected path | green |
| quest-tree → Selecting a quest traces its unlock path | Path through another trader | `test/application/quest_tree_controller_test.dart` | quest-tree: Path through another trader | green |
| quest-tree → Selecting a quest traces its unlock path | Unknown prerequisites on the path | `test/ui/quests/quest_inspector_test.dart` | quest-tree: Unknown prerequisites on the path | green |
| quest-tree → Selecting a quest traces its unlock path | An unlock path has no recorded state for a quest | `test/ui/quests/quest_tree_evidence_test.dart` | Tree states and selected path | green |
| quest-tree → Selecting a quest traces its unlock path | Clearing the selection | `test/ui/quests/quests_screen_test.dart` | quest-tree: Clearing the selection | green |
| quest-tree → Selecting a quest traces its unlock path | Selected quest leaves the data | `test/application/quest_tree_controller_test.dart` | quest-tree: Selected quest leaves the data | green |
| quest-tree → Reward filter marks the quests that reward an item | Filter across traders | `test/application/quest_tree_controller_test.dart`; `test/ui/quests/quests_screen_test.dart` | quest-tree: Filter across traders ; quest-tree: Picker keeps all reward match counts | green |
| quest-tree → Reward filter marks the quests that reward an item | Quantity unknown | `test/application/quest_tree_controller_test.dart` | quest-tree: Quantity unknown | green |
| quest-tree → Reward filter marks the quests that reward an item | Selection and filter together | `test/ui/quests/quests_screen_test.dart` | quest-tree: Selection and filter together | green |
| quest-tree → Reward filter marks the quests that reward an item | Trader with no match | `test/ui/quests/quests_screen_test.dart` | quest-tree: Trader with no match | green |
| quest-tree → Reward filter marks the quests that reward an item | Unknown reward phase | `test/application/quest_tree_controller_test.dart` | quest-tree: Unknown reward phase | green |
| quest-tree → Reward filter marks the quests that reward an item | Clearing the filter | `test/application/quest_tree_controller_test.dart`; `test/ui/quests/quests_screen_test.dart` | quest-tree: Clearing the filter ; quest-tree: Picker keeps all reward match counts | green |
| quest-tree → The quest menu sets a quest's state by hand | Marking a quest finished | `test/ui/quests/quest_menu_test.dart` | quest-tree: Marking a quest finished | green |
| quest-tree → The quest menu sets a quest's state by hand | Clear and undo | `test/ui/quests/quest_menu_test.dart` | quest-tree: Clear and undo | green |
| quest-tree → The quest menu sets a quest's state by hand | Mark or Clear fails | `test/ui/quests/quest_menu_test.dart` | quest-tree: Mark or Clear fails | green |
| quest-tree → The quest menu sets a quest's state by hand | Undo conflict | `test/ui/quests/quest_menu_test.dart` | quest-tree: Undo conflict | green |
| quest-tree → The quest menu sets a quest's state by hand | Undo storage failure | `test/ui/quests/quest_menu_test.dart` | quest-tree: Undo storage failure | green |
| quest-tree → The quest menu sets a quest's state by hand | First save creates the wipe, then fails | `test/ui/quests/quest_menu_test.dart` | quest-tree: First save creates the wipe, then fails | green |
| quest-tree → The quest menu sets a quest's state by hand | Scope changes while the menu is open | `test/ui/quests/quest_menu_test.dart` | quest-tree: Scope changes while the menu is open | green |
| quest-tree → The quest menu sets a quest's state by hand | Stale pick after a mode change | `test/ui/quests/quest_menu_test.dart` | quest-tree: Stale pick after a mode change | green |
| quest-tree → The quest menu sets a quest's state by hand | Undo acts on the change the player saw | `test/ui/quests/quest_menu_test.dart` | quest-tree: Undo acts on the change the player saw | green |
| quest-tree → The quest menu sets a quest's state by hand | Stale pick after a wipe change | `test/ui/quests/quest_menu_test.dart` | quest-tree: Stale pick after a wipe change | green |
| quest-tree → The quest menu sets a quest's state by hand | Entries disabled | `test/ui/quests/quest_menu_test.dart` | quest-tree: Entries disabled | green |
| quest-tree → The quest menu sets a quest's state by hand | Escape returns focus | `test/ui/quests/quest_menu_test.dart` | quest-tree: Escape returns focus | green |
| quest-tree → Nodes show the recorded quest state | Short lock reasons show the useful part first | `test/ui/quests/quest_tree_evidence_test.dart` | Tree states and selected path | green |
| quest-tree → Nodes show the recorded quest state | Mixed recorded states and confirmed availability | `test/ui/quests/quest_tree_evidence_test.dart` | Tree states and selected path | green |
| quest-tree → Nodes show the recorded quest state | States from the store | `test/ui/quests/quests_screen_test.dart` | quest-tree: States from the store | green |
| quest-tree → Nodes show the recorded quest state | Cleared state | `test/ui/quests/quests_screen_test.dart` | quest-tree: Cleared state | green |
| quest-tree → Nodes show the recorded quest state | Missing progress and unchecked gates | `test/ui/quests/quests_screen_test.dart` | quest-tree: Progress file locked | green |
| quest-tree → Nodes show the recorded quest state | Only recorded objective progress is shown | `test/ui/quests/quest_tree_evidence_test.dart` | Tree states and selected path; quest-tree: Only recorded objective progress is shown | green |
| quest-tree → Nodes show the recorded quest state | Long node text | `test/ui/quests/quest_tree_geometry_test.dart` | quest-tree: Long quest name | green |
| quest-tree → Nodes show the recorded quest state | Several details compete for space | `test/ui/quests/quest_menu_test.dart` | quest-tree: Several details compete for space | green |
| quest-tree → Area states explain missing data | No quest data | `test/application/quest_tree_controller_test.dart` | quest-tree: No quest data | green |
| quest-tree → Area states explain missing data | Unknown mode | `test/application/quest_tree_controller_test.dart` | quest-tree: Unknown mode | green |
| quest-tree → Area states explain missing data | Loading | `test/application/quest_tree_controller_test.dart` | quest-tree: Loading | green |
| quest-tree → Area states explain missing data | Catalog with no quests | `test/application/quest_tree_controller_test.dart` | quest-tree: Catalog with no quests | green |
| quest-tree → Area states explain missing data | Refresh in the same mode | `test/ui/quests/quests_screen_test.dart` | quest-tree: Refresh in the same mode | green |
| quest-tree → Unreadable progress keeps the graph | Progress file locked | `test/ui/quests/quests_screen_test.dart` | quest-tree: Progress file locked | green |
| quest-tree → Unreadable progress keeps the graph | Read fails after a known state | `test/ui/quests/quests_screen_test.dart` | quest-tree: Read fails after a known state | green |
| quest-tree → Keyboard reaches every quest and action | Moving along a chain | `test/ui/quests/quest_keyboard_test.dart` | quest-tree: Moving along a chain | green |
| quest-tree → Keyboard reaches every quest and action | Every quest reachable | `test/ui/quests/quest_keyboard_test.dart` | quest-tree: Every quest reachable | green |
| quest-tree → Keyboard reaches every quest and action | No neighbour | `test/ui/quests/quest_keyboard_test.dart` | quest-tree: No neighbour | green |
| quest-tree → Keyboard reaches every quest and action | Focused Tree is hidden and shown again | `test/ui/shell_quests_test.dart` | workspace-shell: Areas stay mounted | green |
| quest-tree → Quest menu and labels work without a pointer | Picking by keyboard | `test/ui/quests/quest_menu_test.dart` | quest-tree: Picking by keyboard | green |
| quest-tree → Quest menu and labels work without a pointer | Screen reader label | `test/ui/quests/quests_screen_test.dart` | quest-tree: Screen reader label | green |
| quest-tree → Wide panes show the viewport in a minimap | Wide graph and scrolling | `test/ui/shell_quests_test.dart` | quest-tree: Wide graph and scrolling | green |
| quest-tree → Wide panes show the viewport in a minimap | Narrow and wide pane boundary | `test/ui/shell_quests_test.dart` | quest-tree: Narrow and wide pane boundary | green |
| quest-tree → Tree drawing work stays bounded | Catalog or width changes outside Tree | `test/ui/shell_quests_test.dart` | quest-tree: Catalog or width changes outside Tree | green |
| quest-tree → Tree drawing work stays bounded | Long conditional links exceed dash work | `test/ui/quests/quest_dash_test.dart; test/ui/quests/quest_inspector_test.dart` | quest-tree: Long conditional links exceed dash work; quest-tree: Prerequisite needing a status other than finished | green |
| quest-tree → Tree drawing work stays bounded | Conditional link fits the budget | `test/ui/quests/quest_dash_test.dart` | conditional routes consume whole dash strokes within the budget | green |
| quest-tree → Tree drawing work stays bounded | Settings covers Tree | `test/ui/shell_quests_test.dart` | quest-tree: Settings covers Tree | green |
| trader-badges → Trader identity has a stable badge | Catalog portrait is displayed | `test/ui/shell_quests_test.dart; test/ui/trader_badge_test.dart` | portraits appear in the Quests toolbar and selected quest inspector; portrait replaces initials at the same size | green |
| trader-badges → Trader identity has a stable badge | Portrait cannot be shown | `test/ui/trader_badge_test.dart` | missing and undecodable portraits leave initials | green |
| trader-badges → Trader identity has a stable badge | No specific trader | `test/ui/quests/quests_screen_test.dart` | quest-tree: Owning trader not in the catalog | green |
| trader-badges → A badge ring describes a known quest state | The quest has a recorded state | `test/ui/quests/quests_screen_test.dart` | recorded quest rings keep written state labels | green |
| trader-badges → A badge ring describes a known quest state | Availability without a recorded state | `test/ui/quests/quest_tree_evidence_test.dart` | Tree states and selected path | green |
| trader-badges → A badge ring describes a known quest state | The badge has no known quest state | `test/ui/quests/quests_screen_test.dart` | quest-tree: Progress file locked | green |

## 1. Bound Tree rendering and keep keyboard state

- [x] 1.1 Add failing geometry and shell cases for hidden Settings, other areas and tabs, restoring both offsets and keyboard focus, and dash fallback at and just above its budget. Check prerequisite condition descriptions survive fallback.
- [x] 1.2 Implement D2 visibility, scroll and focus restoration and bounded reusable strokes. Run the mapped tests and the existing gutter fallback and navigation cases. Check C2 remains in the Tree delta.

## 2. Show shared state, trader selection, path and minimap

- [x] 2.1 Update the changed node, picker, badge and path fixtures first. Write real-font geometry cases for all three specified widths and the minimap threshold, projected word parity, save mark priority, missing progress, external and locked borders, focus, path and reward gestures. Verify new assertions fail on the old canvas.
- [x] 2.2 Implement the shared projection and badge readout, picker options and active reward counts (including zero), reward filter chip total, path contrast, and a read-only minimap with dedicated space. Rerun the mapped screen/geometry tests and unchanged Tree behaviors; check C1 and update DESIGN.md X15/X24.

## 3. Check the finished Tree in both themes

- [x] 3.1 Run the targeted Tree, List/Tree shell, badge and touched caller tests, then the pinned analyze and offline gates per the gaming check and CI policy. Run strict OpenSpec and the release-note check.
- [x] 3.2 [evidence] Capture and inspect the compact Tree at 960 px in one Ember theme, using the bundled fonts and fixture states Done, Active, Available, Locked and Failed and a selected path → evidence/tree-960.png
- [x] 3.3 [evidence] Capture and inspect the Tree at 1,920 px in the other Ember theme with the same fixture coverage and the minimap → evidence/tree-1920.png

## Workflow follow-up

- Run Claude pre-ship review. Ship and watch the PR, archive and sync the change on the PR branch, and verify CI on the final head. Link #174 with a closing keyword. Do not merge.
