# Review

## Metadata

- **Round:** 4
- **Prior round:** round 3, `APPROVE_WITH_CHANGES`, changes applied, none outstanding
- **Reviewer:** Claude (Opus 5.5), independent design review
- **Scope:** only the design changes made for pre-ship findings:
  - the D2 column share and row extent
  - removal of the redundant ADR-0058 carried constraint
  - the X15 completion color
  - the decision table Markdown and D3 attribution
- **Reviewed files:**
  - **Change files:** `review.md` (round 3), `proposal.md`, `design.md`, `specs/quest-tree/spec.md`, `tasks.md`
  - **Context:** `docs/adr/0058-catalog-trader-loyalty-floors.md`, and `DESIGN.md` Saved Green, X15, X16 widths, X17 and X24
  - **Feasibility only:** `quest_progress_view.dart`, `progress_bar.dart`, `quest_progress_layout_test.dart`
- **Skills:** I read `dart-write-documentation` and `flutter-add-widget-test`. I did not open the other three, which cover code, unit tests and static analysis.
- **Limits:**
  - I ran no tests, static analysis or OpenSpec validation.
  - I did not diff against the earlier design text. I checked the current text against round 3 and your description.
  - Pixel figures below are calculated from tokens and column shares. Text widths are estimates, not measurements.

## Findings

### Changes checked

| # | Change | Status | Evidence |
|---|---|---|---|
| 1 | Larger requirements share | **Sound** | `design.md:40` keeps Trader, Level and Next level needs visible and hides only Standing. This matches X17's column priority (`DESIGN.md:761`) and the narrow-pane scenario (`spec.md:53-55`). |
| 2 | Extra line in the row extent | **Sound** | `design.md:39` reserves one more Body line when the pane is narrow relative to its text scale. All rows share the extent, so X17's single row height still holds (`DESIGN.md:755`). |
| 3 | ADR-0058 constraint removed | **Correct** | C3 is gone and nothing in the design, spec or tasks refers to it. The ADR remains in D3 (`design.md:49,53`), the in-force list (`design.md:155`) and task 2.3. |
| 4 | X15 completion color | **Correct** | `DESIGN.md:715` allows Saved Green for a complete count only if no goal flags are unchecked. This agrees with D1, C2 and the spec (`spec.md:7,13-15`). |
| 5 | Decision table | **Fixed** | The separator at `design.md:58` now has seven columns, matching the header and every row. Round 3 S1 is closed. |
| 6 | D3 attribution | **Fixed** | `design.md:53` and `design.md:62` both say `agent (Ormy)`. Round 3 S2 is closed. |

### Layout reasoning

- **Narrowest docked pane, default text:** the main column is 665 px, which leaves a 633 px table. With Standing hidden, the requirements column has about 321 px of text width. Both next-level labels should fit on one line, so the 46 px row is enough.
- **Same pane, 150% text:** the labels may need to wrap, for example with an unknown player level. Two Body lines, one Label line and the vertical padding total about 63.4 px before scaling. The existing 46 px plus one 19 px line gives 65 px, so the reserved line covers it.
- **Sticky header and portraits:** the extent changes with pane width and text scale, not per row. The list therefore stays lazy with a fixed extent, and the pinned-header and badge-clip design is unaffected. C4 still holds.
- **Headings:** D2 still requires headings and rows to share column widths, so the new share cannot misalign them.

### Scope and ADR checks

- **ADR-0058 is fully covered without C3.** The spec requires unchecked standing, and D3 excludes both commerce and inferred standing. The ADR's decision on ranks, including zero, is unchanged.
- **Remaining constraint IDs are stable.** C1, C2, C4 and C5 keep their destinations, and the task references to them still resolve. The gap in numbering is harmless.
- **Nothing else moved.** The shared widget's constructor in D1 matches the current interface. I found no change to scope, goal or loyalty rules, or data.

### Critical (blocking)

None.

### Moderate

None.

### Suggestions

These are optional and do not affect the result.

- **S1.** Add the narrow-pane case to X17's read-only rows entry. `DESIGN.md:760` says rows grow together when text is enlarged, but D2 also adds a line based on pane width. One sentence would keep the lasting reference complete, for example: "Reserve one more Body line when the pane is narrow for its text scale."
- **S2.** Check single-word trader names visually at 1081 × 720 with 150% text. The larger requirements share leaves about 113 px for the name beside its badge. A name such as "Peacekeeper" may be close to that width and could break mid-word. D2 and the spec allow wrapping, and the full name remains available, so this is a polish check.

## Verdict

The pre-ship changes are consistent with the spec, ADR-0058, X15 and X17. The wider requirements column and the reserved line address the narrow and enlarged-text case without hiding required facts or changing the table's scroll and portrait design. Both round 3 suggestions are closed.

This verdict covers the design only. Code and tests still need their separate pre-ship pass.

VERDICT: APPROVE

CHANGES_APPLIED: n/a

## Required Changes

None.