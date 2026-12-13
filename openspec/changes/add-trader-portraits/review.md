# Review

## Metadata

- **Round:** 2 (recheck of Required Changes only)
- **Prior round:** round 2, APPROVE_WITH_CHANGES with eight Required Changes outstanding; round 1, REVISE
- **Reviewer:** Claude CLI
- **Tier:** FULL
- **Reviewed:**
  - **Change artifacts:** `review.md` (round 2), and the revised `proposal.md`, `design.md` and `specs/trader-badges/spec.md`, all in full.
  - **Rules:** `openspec/schemas/specwright/schema.yaml` (design, review and tasks steps), and the planning boundary in the `openspec-propose` skill.
  - **Planning:** `openspec/roadmap.md`, M14 changes.
  - **Source, in part:** `lib/ui/map_quests_section.dart`, `lib/ui/quests/quest_node_menu.dart`, `lib/ui/quests/quest_inspector.dart`.

**Not verified**
- This was not a new full review. I did not repeat the round 2 checks of other citations, ADRs or source.
- I had no earlier copy of the artifacts to diff, so I checked the current text against each Required Change.
- The project skills named in the request cover implementation and tests. I did not open them, because this recheck covers planning text only.
- I ran no tests, app launch or network requests.

## Findings

### Critical (blocking)

None. Both round 1 Criticals remain resolved:
- **State vocabulary and node space.** D2 leaves tree nodes, the legend and the current labels unchanged.
- **Tree hidden behind Progress.** D3 requires an explicit visibility gate, and the spec has a scenario for it.

### Moderate

**1. The ring requirement pointed at a written label that the checklist does not have and the inspector shows elsewhere. Closed.**

*Round 2 finding:* the delta said the ring appears "beside that state's existing written label". The Map checklist wrote no state word, and the inspector shows its word in a separate State section. An implementer could have shipped a checklist ring with no word, leaving state to shape and color alone.

*Recheck:*
- The spec now requires a written word and requires "Started" on the checklist's trader line. The scenario names where the word appears on each surface.
- D2 and the proposal agree with the spec.
- The source supports the new wording:
  - The checklist block has only the quest and trader names (`lib/ui/map_quests_section.dart:206-214`).
  - The inspector's State row has its own glyph and word (`lib/ui/quests/quest_inspector.dart:299-307`).
  - The menu header has its state text (`lib/ui/quests/quest_node_menu.dart:203-206`).

**2. D3 did not say what triggers a visibility check, so a badge could come into view without acquiring its portrait. Closed.**

*Round 2 finding:* extract rows above the checklist can change, or the window can be resized, with no scroll and no badge rebuild. An entering badge would keep its initials, and a leaving badge would keep its lease.

*Recheck:* D3 now names every trigger and covers layout changes explicitly. The new scenario tests both directions.

**3. The deferral of node badges and rings was not recorded where change 7 will find it. Closed, with the roadmap edit sequenced into apply.**

*Round 2 finding:* the roadmap still says "a state ring everywhere" for this change, and change 7's entry does not mention the deferred work. Once this change is archived, the owner-approved deferral would be lost.

*Recheck:*
- C4 records the deferral and names both receiving changes.
- `design.md:84` requires the roadmap edit during apply and says what changes 3, 5 and 7 must each say.
- The roadmap itself is unchanged (`openspec/roadmap.md:33,35,37`). That is expected at this stage.
- The harm arises only if the change is archived without the edit, and the design makes the edit part of the implementation tasks.

### Suggestions

These were optional in round 2 and do not affect the verdict. I did not recheck them.

1. **Semantics.** Exclude the initials, portrait and ring from semantics, as `ItemIcon` does for its image (`lib/ui/item_icon.dart:134`). Otherwise a trader chip can announce its initials before the name.
2. **Marker name matching.** Say whether the "unique current catalog match" ignores case. The existing trader filter does (`lib/domain/map_marker_query.dart:90`).
3. **Palette rows without a trader.** Keep an empty 28 px leading slot so quest names stay aligned (`lib/ui/command_palette.dart:550-565`).
4. **Green token.** `DESIGN.md:418` limits Saved Green to "the saved-state dot only". Have X24 state that its Available and Done rings are an exception.
5. **Test fake.** Extend `FakeItemIconCache.acquireTrader` first (`test/support/fake_item_icon_cache.dart:80-82`), recording the trader ID and link, so the hide, rebind and late-completion scenarios run offline.

## Verdict

Required Changes 1–7 are in the artifacts, either as written or with equivalent wording. Required Change 8 is recorded as required apply work. No concrete issue from round 2 remains open in the planning artifacts.

VERDICT: APPROVE_WITH_CHANGES

CHANGES_APPLIED: yes

## Required Changes

1. **`specs/trader-badges/spec.md`, "A badge ring describes a known quest state".** Replace the requirement's first sentence with:
   > In the selected quest inspector, node menu header and Map checklist, a badge for a quest with recorded state SHALL show that state's ring, and the same quest's details SHALL show the state as a written word. The Map checklist SHALL write "Started" on the trader line.

   **Recheck: applied** (`spec.md:55`).

2. **Same requirement.** Replace the **THEN** line of "The quest has a recorded state" with:
   > - **THEN** its badge shows the matching ring, and the state's word is written in the inspector's State section, the menu header or the checklist's trader line

   **Recheck: applied** (`spec.md:59`).

3. **`design.md`, D2.**
   - In the table, replace the Map Raid ring cell with: `Active shape; add a visible "Started" label to the trader line, which has no state word today`.
   - After "neither nodes nor the legend change.", add: "The inspector's State row keeps its glyph and word; the ring on the trader line is additional. The menu header keeps its existing state text."

   **Recheck: applied** (`design.md:37,51`). The added citation in the table cell supports its claim.

4. **`proposal.md`, What Changes, second bullet.** Replace its first sentence with:
   > Pair a quest-state ring with the written status in the quest inspector and node menu, and add a written "Started" label with the ring in the Map checklist.

   **Recheck: applied** (`proposal.md:10`).

5. **`design.md`, D3.** After "or any canvas-wide check.", add:
   > Schedule that update when the scroll offset changes, when the viewport or content extent changes, when a visibility gate changes, and when a badge is mounted or rebound. A layout change with no scroll or badge rebuild must still admit or release badges.

   **Recheck: applied in equivalent wording** (`design.md:58`). All the triggers and the layout-change rule are present.

6. **`specs/trader-badges/spec.md`, "Portraits follow picture-cache policy".** Add this scenario after "Trader is outside the shown surface":
   > #### Scenario: Layout moves a badge without scrolling
   > - **WHEN** content above a portrait-enabled badge grows or shrinks, or the window is resized, so the badge enters or leaves its viewport without a scroll
   > - **THEN** an entering badge can obtain its portrait without further input, and a leaving badge releases its hold

   **Recheck: applied** (`spec.md:45-47`).

7. **`design.md`, Carried constraints.** Add:
   > - **C4:** Tree node badges and rings are deferred to `redesign-quest-tree`, and Active/Done wording to `add-quest-list-view`. Kind: deliberate gap. Destination: `openspec/roadmap.md` → M14 changes 3, 5 and 7.

   **Recheck: applied with a corrected destination** (`design.md:82`). The schema allows only a doc comment, a spec requirement or an ADR as a destination (`openspec/schemas/specwright/schema.yaml:313-315`), so the roadmap destination I asked for was invalid. C4 points to the ring requirement, which already says that tree nodes show no ring. The roadmap handoff sits directly below the list. C4 also covers Available and Locked usage, which matches D2.

8. **`openspec/roadmap.md`, M14 changes.**
   - **Change 3:** replace "trader monograms with a state ring everywhere, replaced by the cached portrait once it is there" with "trader monograms on the existing quest views, replaced by the cached portrait once it is there, with a state ring where a quest's recorded state is shown. Tree nodes wait for change 7".
   - **Change 5:** add "Uses the Active and Done wording and the Available and Locked rings from DESIGN.md X24."
   - **Change 7:** add "Adds the trader badge and state ring to tree nodes, deferred from change 3."

   **Recheck: closed by documented sequencing; the roadmap has not been edited yet** (`design.md:84`). The propose workflow creates planning artifacts only (`.claude/skills/openspec-propose/SKILL.md:15`), so the edit belongs to apply. `tasks.md` does not exist yet. When it is written, it must include a tracked task for this edit, separate from the C4 task, because C4's destination is the spec.

## Rebuttals

| Item | Author's position | Status |
|---|---|---|
| Required Change 7, destination | The schema requires a spec destination, so the roadmap handoff is named separately | Accepted by reviewer |
| Required Change 8, timing | The roadmap edit is an apply task, because planning may only edit change artifacts | Accepted by reviewer |

Status of the round 1 findings:

| Round 1 finding | Status |
|---|---|
| Critical 1: state vocabulary, marks and node space | Resolved by D2; leftover wording closed under Moderate 1 |
| Critical 2: Tree behind `Offstage` | Resolved by D3 and its scenario |
| Moderate 1: catalog trader per surface | Resolved by D1 |
| Moderate 2: admission cost per node | Resolved; nodes have no badge |
| Moderate 3: palette fallback label | Resolved by D1 and its scenario |
| Moderate 4: initials rule | Resolved by D1 |
| Moderate 5: incorrect source claims | Resolved |
| Moderate 6: spec broader than the table | Resolved; inspector references are excluded |
| Moderate 7: interrupted-work scenarios | Resolved; layout changes without a scroll closed under Moderate 2 |
| Moderate 8: carried constraints | Resolved by C2, C3 and C4 |
| Suggestions 1 and 2 | Adopted in the ADRs section, except the Saved Green wording (Suggestion 4 above) |