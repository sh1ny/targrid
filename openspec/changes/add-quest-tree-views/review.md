# Review

## Metadata

- **Round:** 3 (recheck of the eight Required Changes only, not a full review)
- **Prior round:** Round 2, APPROVE_WITH_CHANGES. It had 0 Critical, 7 Moderate, 4 Suggestions and 8 Required Changes.
- **Reviewer:** fresh-context Claude (claude-opus-5-5), read-only
- **Tier:** FULL, as stated on the `TIER:` line in `design.md`.
- **Reviewed:**
  - **Change:** `proposal.md`, `design.md`, both delta specs and the round 2 `review.md`.
  - **In-force spec:** `openspec/specs/quest-tree/spec.md`, to compare the `MODIFIED` text.
  - **Source, for the citations in Required Change 8:** `lib/ui/shell.dart:285-439` and `lib/ui/quests/quest_tree_layout.dart:130-229`.
- **Not checked:**
  - I had no shell, so I did not run `openspec validate --strict`, `openspec context --json` or `git ls-files`. Strict validation is unconfirmed, and referenced stores were not resolved.
  - I did not open the five named skill files, because this recheck covers planning text only.
  - No tests were run. Design content outside the eight changes was not reviewed again.

## Findings

### Round 3 recheck

| Required Change | Result | Evidence |
|---|---|---|
| 1. Remembered center | Applied | D7 Choice (`design.md:72`) separates the center from the selection and covers dimming, inspector content, trader picks and clearing. The State row is at `design.md:159`. |
| 2. Hidden selection scenarios | Applied | `specs/quest-tree/spec.md:41-43` and `:236-239`. |
| 3. Trader names and jump | Applied | D4 (`design.md:51`), the separate requirement and Kappa path scenario (`specs/quest-tree/spec.md:45-54`), and the `MODIFIED` menu requirement (`:321-322`). The menu copy keeps all 12 in-force scenarios. |
| 4. Reward scroll rule | Applied | `specs/quest-tree/spec.md:261` and D4 (`design.md:52`) state the same rule. It agrees with "Trader with no match" (`:277-280`). |
| 5. Zoom values and active Fit | Applied, with one wording difference | The values are in `specs/quest-tree/spec.md:86-87` and D5 (`design.md:59`). The bounded manual scale is at `:83`, and the two new scenarios are at `:89-91` and `:97-99`. See the note below. |
| 6. Player input cancels the reveal | Applied | D6 (`design.md:65`) and `specs/quest-list/spec.md:24-26`. |
| 7. Graph-view control location | Applied | D4 (`design.md:51`) puts it in the Tree toolbar, keeps ADR-0066 C1 for List, Tree and Progress, and names DESIGN.md X15. |
| 8. Citations | Applied | Context cites `:187-217`, which covers slots, rectangles and routes. D6 cites `lib/ui/shell.dart:299-324` and `:367-433`, which show the navigation revision and the normal restore. |

**Note on Required Change 5.** In the spec, the active Fit rule appears as a scenario, not as the quoted `SHALL` sentences. The scenario names the same three triggers (graph view, drawn graph and viewport) and the same two results (Fit is recalculated, a manual scale is kept). The rule is complete and testable, so I count it as applied.

**Requirement splits.** Two new requirements hold text that round 2 assigned to longer ones: "Narrowed Tree views identify each quest's trader" and "Tree zoom uses bounded manual steps". Both keep the required meaning. All four Carried constraints still point to requirements that exist.

The recheck found no new problems in the edited text.

### Critical (blocking)

None.

### Moderate

All seven round 2 findings are fixed.

**M1. The hidden "remembered center" has no defined state.** *Fixed by Required Changes 1 and 2.*
D7 and the "Trader pick and return to Around selected" scenario kept a hidden quest as the next center, but the State table listed only one "selection". If that hidden quest stayed in `selectedId`:
- `nodeDimmed` would fade every node off its path (`quest_tree_controller.dart:272-274`), so Whole trader could open almost entirely dimmed with nothing selected.
- The inspector would still show the hidden quest (`quest_inspector.dart:59-64`).
- Reward dimming would stay off.

The modified "Selected quest leaves the data" scenario also cleared a quest that moved to another trader, while D7 pruned only retired IDs.

**M2. Narrowed views have no rule for trader names or the owning-trader jump.** *Fixed by Required Change 3.*
D4 called these "presentation facts" but did not say which nodes get them. Today all three uses depend on `isExternal`: the node label (`quests_screen.dart:949-951`), the menu action (`quest_node_menu.dart:179`) and the inspector button (`quest_inspector.dart:147-148`). D4 makes every narrowed-view quest local, so all three would have disappeared there.

**M3. The reward filter's scroll rule contradicts its own scenario.** *Fixed by Required Change 4.*
The requirement scrolled to "the first drawn match, if any", while "Trader with no match" says the pane does not scroll. Both applied when the current trader had no match but a drawn prerequisite from another trader did. Today the code does not scroll there (`quest_tree_controller.dart:728-730`, `quests_screen.dart:446-451`).

**M4. The zoom scenarios still cannot be asserted, and Fit across view changes is undefined.** *Fixed by Required Change 5.*
"Zoom stays bounded" gave no bounds, and the default, range, step and below-50% rule were only in D5. D5 also did not say whether an active Fit is recalculated when the view or the Around selected center changes.

**M5. Player input does not cancel a List reveal in progress.** *Fixed by Required Change 6.*
D6 takes one viewport step per layout, so a distant row can take many frames. The cancellations omitted scrolling, changing a List filter, selecting another row and moving focus. The session's filter methods do not touch the shell's navigation revision (`quest_list_session.dart:118-153`). The reveal could have scrolled against the player and then taken focus.

**M6. The graph-view control has no stated location.** *Fixed by Required Change 7.*
ADR-0066 C1 says "an area's views are top-bar tabs". The design added three "graph views" without saying where their control goes or why C1 does not cover them.

**M7. Two claims about existing behavior lack adequate citations.** *Fixed by Required Change 8.*
- Context cited `quest_tree_layout.dart:187-204` for rectangles and routes, but routes are emitted at `:212-217`.
- D6 relied on the shell's navigation revision and normal focus restore with no citation.

### Suggestions

These are optional and carried over from round 2. They were not part of this recheck.

- **S1.** Say which links Around selected draws. An unlock can also depend directly on one of the selected quest's ancestors. Drawing every known link between drawn quests is the simplest rule.
- **S2.** An unlock in Around selected may need other quests that are not drawn. A short note in the inspector or header would stop the view from implying the selected quest is enough.
- **S3.** The Standalone label ends with "nothing they unlock for this trader" (`quests_screen.dart:852`). Reword it for narrowed views.
- **S4.** Test the reveal on the largest status group and record the number of frames. If the scan is visibly slow, revisit D6 before shipping.

## Verdict

All eight Required Changes are in the design and delta specs, and no Critical or Moderate finding remains open. Strict OpenSpec validation still needs to be run.

VERDICT: APPROVE_WITH_CHANGES

## Required Changes

All eight are retained from round 2 and verified as applied.

1. **`design.md`, D7 and the State table.** Add to D7's Choice: "The remembered center is separate from the visible selection. When the center is not drawn, the Tree has no selection: there is no path or path dimming, reward dimming applies, and the inspector shows its no-selection or reward content. A trader pick also keeps a valid center. Escape or an empty-canvas click clears both." Add a State table row: "Remembered center | Tree controller | Session, per mode | Cleared by the player or when its ID leaves the catalog | Current mode session".
2. **`specs/quest-tree/spec.md`.**
   - In "Trader pick and return to Around selected", change the second `WHEN` to "an ordinary view switch or trader pick hides a valid selected quest". Add to its `THEN`: "no path dimming is applied and the inspector does not show the hidden quest".
   - In "Selected quest leaves the data", replace the `THEN` with: "no quest is visibly selected and no path stays marked; a quest still in the catalog remains the center for Around selected, and a removed quest does not".
3. **`design.md` D4 and `specs/quest-tree/spec.md`.**
   - Add to D4 and to "Tree offers three graph views": "In Around selected and Kappa path, every node SHALL show its trader's written name, or 'Other trader' when unknown. The node menu and the Tree inspector SHALL offer 'Open in <trader>'s quests' for every quest whose trader is listed."
   - Add a scenario that opens the owning trader from a Kappa path node.
   - Add a `MODIFIED` copy of "The quest menu sets a quest's state by hand" that offers the jump "for external quests in Whole trader and for every quest with a listed trader in a narrowed view".
4. **`specs/quest-tree/spec.md`, "Reward filter marks the quests that reward an item".** Replace "the pane SHALL scroll to the first drawn match, if any" with "the pane SHALL scroll to the first match owned by the current trader in Whole trader, or the first drawn match in a narrowed view, if any". In D4, replace "Reveal the first applicable drawn match" with the same rule.
5. **`specs/quest-tree/spec.md`, "Tree zoom uses the drawn geometry", and `design.md` D5.**
   - Add to the requirement: "Tree SHALL open at 100%. Each manual step SHALL multiply or divide the scale by 1.25 within 50–200%. Fit SHALL not exceed 100% and MAY go below 50%; from there Zoom in SHALL go to 50% and Zoom out SHALL be disabled."
   - Add to both files: "While Fit is active, it SHALL be recalculated when the graph view, drawn graph or viewport changes. A manual scale SHALL be kept."
   - Replace "zoom stays bounded" with "a manual scale stays within 50–200%". Add a scenario for a Fit below 50% and one for switching views while Fit is active.
6. **`design.md` D6 and `specs/quest-list/spec.md`.**
   - Add to D6's cancellation list: "player scrolling, a List filter, status or grouping change, another row selection, or the player moving focus". Add: "A reveal canceled by player input does not run the normal focus restore."
   - Add a scenario: "**WHEN** the player scrolls, changes a List control, selects another row or moves focus while a reveal is pending **THEN** the reveal stops and does not scroll or take focus again".
7. **`design.md` D4.** Add: "The graph-view control sits in the Tree toolbar with the trader picker. It sets the scope of the Tree view and is not an area view, so ADR-0066 C1 still applies to List, Tree and Progress only. DESIGN.md X15 records it."
8. **`design.md` Context and D6.** Change `:187-204` to `:187-217`. In D6, cite `lib/ui/shell.dart:299-324` and `:367-433` for the navigation revision and normal restore.

CHANGES_APPLIED: yes

## Rebuttals

None. The author rebutted no findings.