# Tasks

## Test map

No spec delta: run the existing workspace and Quests behavior assertions and add the baseline coverage in group 1 before moving production code. Do not force a red test for behavior that already works.

## 1. Capture current behavior

- [x] 1.1 Extend frame widget tests for ordered rail tooltips, icons and reserved keys, and cover compact Quests view selection and remembering Progress across an area round trip and Settings. Use bundled fonts for layout assertions. Run the affected tests against the existing implementation.
- [x] 1.2 Cover the shortcuts sheet's ordered area rows and key caps, and Map binding conflict and restore for keys 1 to 6. Run those tests against the existing implementation.

## 2. Share destination descriptions

- [x] 2.1 Extract numeric area names and keys, carry C2 in `AreaKey`, and consume the definition in Map shortcut validation without changing reservation or restore policy. Run the relevant shortcut tests.
- [x] 2.2 Route rail, frame keys, palette areas, shortcut sheet, headings, mounted workspaces, inspectors, menus and area focus through typed descriptions. Remove numeric workspace dispatch and the Map defaults. Keep action, focus and Settings policies intact. Run frame, palette, shortcut and settings caller tests.

## 3. Share Quests view descriptions

- [ ] 3.1 Replace the boolean with ordered `QuestView` definitions and shell-owned selection; carry C1 in `QuestView`. Derive segmented and compact controls, width and mount policy from the same definitions. Adapt the Quests harness without changing its assertions. Run the frame and Quests tests, including their existing real-font layout and focus cases.
- [ ] 3.2 Verify the integrated refactor with the pinned analysis and offline test tasks (use equivalent PR CI if the gaming check bars heavy local work). Run strict OpenSpec validation. Do not launch the app or access the real profile database.

## Workflow follow-up

- Claude pre-ship review, then ship and watch the PR.
- Archive on the PR branch and report the archived head and CI to the coordinator. Do not merge.
