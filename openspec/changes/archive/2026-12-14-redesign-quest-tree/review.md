# Review

## Metadata

- **Round:** 4
- **Prior round:** Round 3, VERDICT: APPROVE_WITH_CHANGES, CHANGES_APPLIED: yes, with no required changes remaining.
- **Reviewer:** Claude CLI
- **Reviewed:**
  - **Change files:** `.openspec.yaml`, `proposal.md`, `design.md`, `tasks.md`, `review.md` and `specs/{quest-tree,trader-badges}/spec.md`
  - **Roadmap and canonical specs:** `openspec/roadmap.md` and the canonical `quest-tree`, `quest-list` and `trader-badges` specs
  - **Design system:** `DESIGN.md` X15
  - **Tracked sources, in full:** `lib/ui/quests/quests_screen.dart`, `quest_canvas.dart` and `quest_visuals.dart`
  - **Tracked sources, in part:** `lib/ui/quests/quest_inspector.dart`, `quest_tree_layout.dart`, `lib/ui/shell.dart` and `shell_area_descriptions.dart`
  - **Skills:** all five named skills; none conflicts with the plan
- **Limits:** This was a read-only text review. I ran no tests, analyzer or `openspec validate`. The change folder is untracked, so there is no earlier version to diff. I checked for drift against the round 3 record, the canonical specs and the sources.

## Findings

### Critical

None.

### Moderate

None.

### Suggestions

None.

### Removal of Open in List

| Check | Result | Evidence |
|---|---|---|
| Scope statement | Consistent | `proposal.md:12` puts opening a quest in List from Tree outside this change. The Release Notes do not promise it. |
| Design | Consistent | `design.md:18` says no new inspector action ships. S3 and D3 are gone, with no remaining references to either. |
| Follow-up notes | Consistent | `design.md:137-139` assigns the action to change 10 and says no reveal code ships here. |
| Spec deltas | Consistent | There is no `quest-list` delta. Neither remaining delta requires the action or a List reveal. |
| Tasks | Consistent | No task or test-map row covers it. |
| Existing behavior | Unaffected | The canonical `quest-list` spec does not require the action. The existing "Open in Tree" and "Open in <trader>'s quests" buttons (`quest_inspector.dart:146-156`) stay. |
| Roadmap | Consistent | Change 10 (`roadmap.md:41`) holds zoom and fit, Around selected, Kappa path and Open in List. It depends on 5 and 7 and records the owner's 2026-12-14 decision. |

Change 7's roadmap entry (`roadmap.md:37`) promises none of the moved work. Change 9's "Show the path" opens the Tree, so it does not depend on change 10.

### Accepted scope

- **Round 2 fixes:** The three that still apply are intact:
  - node text priority (`specs/quest-tree/spec.md:202,233-235`)
  - Locked and Failed path borders (`:82,88-90`)
  - the three layout sizes (`:48-53`)

  The fourth, List scroll bounds, left with Open in List. Its considerations are kept in the follow-up notes.
- **Tree scope:** These items agree across the proposal, design and specs:
  - trader picker with match counts
  - projected states and badges
  - Ember prerequisite path
  - read-only minimap at 1,080 px pane width
- **#174:** Both parts remain, with visible-only drawing and the 16,384-piece dash limit. The existing fallback above 2,000 gutter crossings is unchanged. The cited hidden-layout and uncapped-dash code still matches the sources.
- **Constraints:** C1 and C2 each point to a requirement that still exists.
- **Test map:** All 63 `quest-tree` scenarios and all 6 `trader-badges` scenarios have a row, and no row is left over from the removed work.

## Verdict

VERDICT: APPROVE

The removal is coherent across the proposal, design, specs, tasks and roadmap. I found no drift in the rest of the accepted scope. Rendering, text fit and focus restoration still need to be proven by the implementation's tests.

## Required Changes

None.

CHANGES_APPLIED: n/a

## Rebuttals

None. Round 3 left no open changes, and no rebuttal was recorded.