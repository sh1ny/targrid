# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| quest-tree → Quests area shows one trader's quests | Default trader on first show | `test/ui/quests/quests_screen_test.dart` | quest-tree: Default trader on first show | red |
| quest-tree → Quests area shows one trader's quests | Switching trader keeps the area | `test/ui/quests/quests_screen_test.dart` | quest-tree: Switching trader keeps the area | red |
| quest-tree → Every quest is under one trader chip | Quest with no trader | `test/ui/quests/quests_screen_test.dart` | quest-tree: Quest with no trader | red |
| quest-tree → Every quest is under one trader chip | Link between two groups under Other | `test/ui/quests/quests_screen_test.dart` | quest-tree: Link between two groups under Other | red |
| quest-tree → Every quest is under one trader chip | Search reaches an Other quest | `test/ui/quests/quests_screen_test.dart` | quest-tree: Search reaches an Other quest | red |
| quest-tree → Quests view state is kept per mode | Current trader missing after a mode change | `test/ui/quests/quests_screen_test.dart` | quest-tree: Current trader missing after a mode change | red |
| quest-tree → Quests view state is kept per mode | Mode round trip | `test/ui/quests/quests_screen_test.dart` | quest-tree: Mode round trip | red |
| quest-tree → Nodes and edges never overlap | Every trader at both widths | `test/ui/quests/quest_tree_geometry_test.dart` | quest-tree: Every trader at both widths | red |
| quest-tree → Nodes and edges never overlap | Edge spanning several columns | `test/ui/quests/quest_tree_geometry_test.dart` | quest-tree: Edge spanning several columns | red |
| quest-tree → Nodes and edges never overlap | Long quest name | `test/ui/quests/quest_tree_geometry_test.dart` | quest-tree: Long quest name | red |
| quest-tree → Prerequisites from other traders appear in place | Cross-trader prerequisite | `test/ui/quests/quests_screen_test.dart` | quest-tree: Cross-trader prerequisite | red |
| quest-tree → Prerequisites from other traders appear in place | Opening the owning trader | `test/ui/quests/quests_screen_test.dart` | quest-tree: Opening the owning trader | green |
| quest-tree → Prerequisites from other traders appear in place | Owning trader not in the catalog | `test/ui/quests/quests_screen_test.dart` | quest-tree: Owning trader not in the catalog | green |
| quest-tree → Selecting a quest traces its unlock path | Path highlight | `test/ui/quests/quests_screen_test.dart` | quest-tree: Path highlight | red |
| quest-tree → Selecting a quest traces its unlock path | Locked and failed path nodes | `test/ui/quests/quests_screen_test.dart` | quest-tree: Locked and failed path nodes | red |
| quest-tree → Selecting a quest traces its unlock path | Path through another trader | `test/ui/quests/quests_screen_test.dart` | quest-tree: Path through another trader | red |
| quest-tree → Selecting a quest traces its unlock path | Unknown prerequisites on the path | `test/ui/quests/quests_screen_test.dart` | quest-tree: Unknown prerequisites on the path | red |
| quest-tree → Selecting a quest traces its unlock path | Clearing the selection | `test/ui/quests/quests_screen_test.dart` | quest-tree: Clearing the selection | green |
| quest-tree → Selecting a quest traces its unlock path | Selected quest leaves the data | `test/ui/quests/quests_screen_test.dart` | quest-tree: Selected quest leaves the data | red |
| quest-tree → Reward filter marks the quests that reward an item | Filter across traders | `test/ui/quests/quests_screen_test.dart` | quest-tree: Filter across traders | red |
| quest-tree → Reward filter marks the quests that reward an item | Quantity unknown | `test/ui/quests/quests_screen_test.dart` | quest-tree: Quantity unknown | red |
| quest-tree → Reward filter marks the quests that reward an item | Selection and filter together | `test/ui/quests/quests_screen_test.dart` | quest-tree: Selection and filter together | green |
| quest-tree → Reward filter marks the quests that reward an item | Trader with no match | `test/ui/quests/quests_screen_test.dart` | quest-tree: Trader with no match | green |
| quest-tree → Reward filter marks the quests that reward an item | Unknown reward phase | `test/ui/quests/quests_screen_test.dart` | quest-tree: Unknown reward phase | red |
| quest-tree → Reward filter marks the quests that reward an item | Clearing the filter | `test/ui/quests/quests_screen_test.dart` | quest-tree: Clearing the filter | red |
| quest-tree → The quest menu sets a quest's state by hand | Marking a quest finished | `test/ui/quests/quests_screen_test.dart` | quest-tree: Marking a quest finished | red |
| quest-tree → The quest menu sets a quest's state by hand | Clear and undo | `test/ui/quests/quests_screen_test.dart` | quest-tree: Clear and undo | red |
| quest-tree → The quest menu sets a quest's state by hand | Mark or Clear fails | `test/ui/quests/quests_screen_test.dart` | quest-tree: Mark or Clear fails | red |
| quest-tree → The quest menu sets a quest's state by hand | Undo conflict | `test/ui/quests/quests_screen_test.dart` | quest-tree: Undo conflict | red |
| quest-tree → The quest menu sets a quest's state by hand | Undo storage failure | `test/ui/quests/quests_screen_test.dart` | quest-tree: Undo storage failure | red |
| quest-tree → The quest menu sets a quest's state by hand | First save creates the wipe, then fails | `test/ui/quests/quests_screen_test.dart` | quest-tree: First save creates the wipe, then fails | red |
| quest-tree → The quest menu sets a quest's state by hand | Scope changes while the menu is open | `test/ui/quests/quests_screen_test.dart` | quest-tree: Scope changes while the menu is open | red |
| quest-tree → The quest menu sets a quest's state by hand | Stale pick after a mode change | `test/ui/quests/quests_screen_test.dart` | quest-tree: Stale pick after a mode change | red |
| quest-tree → The quest menu sets a quest's state by hand | Undo acts on the change the player saw | `test/ui/quests/quests_screen_test.dart` | quest-tree: Undo acts on the change the player saw | red |
| quest-tree → The quest menu sets a quest's state by hand | Stale pick after a wipe change | `test/ui/quests/quests_screen_test.dart` | quest-tree: Stale pick after a wipe change | red |
| quest-tree → The quest menu sets a quest's state by hand | Entries disabled | `test/ui/quests/quests_screen_test.dart` | quest-tree: Entries disabled | red |
| quest-tree → The quest menu sets a quest's state by hand | Escape returns focus | `test/ui/quests/quests_screen_test.dart` | quest-tree: Escape returns focus | red |
| quest-tree → Nodes show the recorded quest state | Mixed recorded states and confirmed availability | `test/ui/quests/quests_screen_test.dart` | quest-tree: Mixed recorded states and confirmed availability | red |
| quest-tree → Nodes show the recorded quest state | States from the store | `test/ui/quests/quests_screen_test.dart` | quest-tree: States from the store | red |
| quest-tree → Nodes show the recorded quest state | Cleared state | `test/ui/quests/quests_screen_test.dart` | quest-tree: Cleared state | red |
| quest-tree → Nodes show the recorded quest state | Missing progress and unchecked gates | `test/ui/quests/quests_screen_test.dart` | quest-tree: Missing progress and unchecked gates | red |
| quest-tree → Nodes show the recorded quest state | Only recorded objective progress is shown | `test/ui/quests/quests_screen_test.dart` | quest-tree: Only recorded objective progress is shown | red |
| quest-tree → Nodes show the recorded quest state | Long node text | `test/ui/quests/quests_screen_test.dart` | quest-tree: Long node text | red |
| quest-tree → Nodes show the recorded quest state | Several details compete for space | `test/ui/quests/quest_tree_geometry_test.dart` | quest-tree: Several details compete for space | red |
| quest-tree → Area states explain missing data | No quest data | `test/ui/quests/quests_screen_test.dart` | quest-tree: No quest data | red |
| quest-tree → Area states explain missing data | Unknown mode | `test/ui/quests/quests_screen_test.dart` | quest-tree: Unknown mode | red |
| quest-tree → Area states explain missing data | Loading | `test/ui/quests/quests_screen_test.dart` | quest-tree: Loading | red |
| quest-tree → Area states explain missing data | Catalog with no quests | `test/ui/quests/quests_screen_test.dart` | quest-tree: Catalog with no quests | red |
| quest-tree → Area states explain missing data | Refresh in the same mode | `test/ui/quests/quests_screen_test.dart` | quest-tree: Refresh in the same mode | green |
| quest-tree → Unreadable progress keeps the graph | Progress file locked | `test/ui/quests/quests_screen_test.dart` | quest-tree: Progress file locked | red |
| quest-tree → Unreadable progress keeps the graph | Read fails after a known state | `test/ui/quests/quests_screen_test.dart` | quest-tree: Read fails after a known state | red |
| quest-tree → Keyboard reaches every quest and action | Moving along a chain | `test/ui/quests/quests_screen_test.dart` | quest-tree: Moving along a chain | red |
| quest-tree → Keyboard reaches every quest and action | Every quest reachable | `test/ui/quests/quests_screen_test.dart` | quest-tree: Every quest reachable | red |
| quest-tree → Keyboard reaches every quest and action | No neighbour | `test/ui/quests/quests_screen_test.dart` | quest-tree: No neighbour | red |
| quest-tree → Keyboard reaches every quest and action | Focused Tree is hidden and shown again | `test/ui/shell_quests_test.dart` | quest-tree: Focused Tree is hidden and shown again | green |
| quest-tree → Quest menu and labels work without a pointer | Picking by keyboard | `test/ui/quests/quests_screen_test.dart` | quest-tree: Picking by keyboard | red |
| quest-tree → Quest menu and labels work without a pointer | Screen reader label | `test/ui/quests/quests_screen_test.dart` | quest-tree: Screen reader label | red |
| quest-tree → Wide panes show the viewport in a minimap | Wide graph and scrolling | `test/ui/quests/quest_tree_geometry_test.dart` | quest-tree: Wide graph and scrolling | red |
| quest-tree → Wide panes show the viewport in a minimap | Narrow and wide pane boundary | `test/ui/quests/quest_tree_geometry_test.dart` | quest-tree: Narrow and wide pane boundary | red |
| quest-tree → Tree drawing work stays bounded | Catalog or width changes outside Tree | `test/ui/shell_quests_test.dart` | quest-tree: Catalog or width changes outside Tree | green |
| quest-tree → Tree drawing work stays bounded | Long conditional links exceed dash work | `test/ui/shell_quests_test.dart` | quest-tree: Long conditional links exceed dash work | red |
| quest-tree → Tree drawing work stays bounded | Conditional link fits the budget | `test/ui/shell_quests_test.dart` | quest-tree: Conditional link fits the budget | red |
| quest-tree → Tree drawing work stays bounded | Settings covers Tree | `test/ui/shell_quests_test.dart` | quest-tree: Settings covers Tree | green |
| trader-badges → Trader identity has a stable badge | Catalog portrait is displayed | `test/ui/quests/quests_screen_test.dart` | quest-tree: Catalog portrait is displayed | red |
| trader-badges → Trader identity has a stable badge | Portrait cannot be shown | `test/ui/quests/quests_screen_test.dart` | quest-tree: Portrait cannot be shown | red |
| trader-badges → Trader identity has a stable badge | No specific trader | `test/ui/quests/quests_screen_test.dart` | quest-tree: No specific trader | red |
| trader-badges → A badge ring describes a known quest state | The quest has a recorded state | `test/ui/quests/quests_screen_test.dart` | quest-tree: The quest has a recorded state | red |
| trader-badges → A badge ring describes a known quest state | Availability without a recorded state | `test/ui/quests/quests_screen_test.dart` | quest-tree: Availability without a recorded state | red |
| trader-badges → A badge ring describes a known quest state | The badge has no known quest state | `test/ui/quests/quests_screen_test.dart` | quest-tree: The badge has no known quest state | red |

## 1. Bound Tree rendering and keep keyboard state

- [x] 1.1 Add failing geometry and shell cases for hidden Settings, other areas and tabs, restoring both offsets and keyboard focus, and dash fallback at and just above its budget. Check prerequisite condition descriptions survive fallback.
- [x] 1.2 Implement D2 visibility, scroll and focus restoration and bounded reusable strokes. Run the mapped tests and the existing gutter fallback and navigation cases. Check C2 remains in the Tree delta.

## 2. Show shared state, trader selection, path and minimap

- [ ] 2.1 Update the changed node, picker, badge and path fixtures first. Write real-font geometry cases for all three specified widths and the minimap threshold, projected word parity, save mark priority, missing progress, external and locked borders, focus, path and reward gestures. Verify new assertions fail on the old canvas.
- [ ] 2.2 Implement the shared projection and badge readout, picker options and active reward counts (including zero), reward filter chip total, path contrast, and a read-only minimap with dedicated space. Rerun the mapped screen/geometry tests and unchanged Tree behaviors; check C1 and update DESIGN.md X15/X24.

## 3. Check the finished Tree in both themes

- [ ] 3.1 Run the targeted Tree, List/Tree shell, badge and touched caller tests, then the pinned analyze and offline gates per the gaming check and CI policy. Run strict OpenSpec and the release-note check.
- [ ] 3.2 [evidence] Capture and inspect the compact Tree at 960 px in one Ember theme, using the bundled fonts and fixture states Done, Active, Available, Locked and Failed and a selected path → evidence/tree-960.png
- [ ] 3.3 [evidence] Capture and inspect the Tree at 1,920 px in the other Ember theme with the same fixture coverage and the minimap → evidence/tree-1920.png

## Workflow follow-up

- Run Claude pre-ship review. Ship and watch the PR, archive and sync the change on the PR branch, and verify CI on the final head. Link #174 with a closing keyword. Do not merge.
