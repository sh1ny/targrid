# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| quest-list → List menu entries with details are distinct | Short and long trader lists | test/ui/quests/quest_list_layout_test.dart | Other ideas entries are distinct | green |
| quest-list → List menu entries with details are distinct | Wrapped details at larger text | test/ui/quests/quest_list_layout_test.dart | Other ideas entries are distinct | green |
| quest-list → List menu entries with details are distinct | Choose an entry | test/ui/shell_quest_list_test.dart | Picking a raid alternate after the popup closes; Picking a raid alternate with the keyboard | green |
| quest-list → List menu entries with details are distinct | Screen reader reads an entry | test/ui/quests/quest_list_layout_test.dart | Other ideas entries are distinct | green |
| quest-list → List menu entries with details are distinct | Compact trader picker | test/ui/quests/quest_list_layout_test.dart | Compact trader picker entries are distinct | green |

## 1. Separate the entries

- [x] 1.1 Add the two layout tests with the bundled fonts, in both themes and at 100% and 200% text. They measure painted text lines: the gap between entries against the gap between lines of one entry, the detail style, and one menu item per entry with its full spoken text. Verify that both fail on the current code because the entries touch.
- [x] 1.2 Add a keyboard test for choosing an entry next to the existing pointer test, and find the pointer test's entry by its map name. Verify that both pass on the current code and after 1.3.
- [x] 1.3 Lay out both menus' entries with one private helper (D1, D2) and write C1 in its doc comment. Verify that the tests from 1.1 and 1.2, `quest_list_view_test.dart`, `compact_controls_test.dart` and `app_frame_test.dart` pass, then set the test map rows to green.
- [x] 1.4 Describe entries with details in DESIGN.md (Menus, Next raid). Verify that the text matches the built spacing and style.
- [x] 1.5 Compare screenshots before and after with the owner's: both menus in both themes at 100% and 200% text, and the single-line map menu. Verify that the map menu images are identical.
