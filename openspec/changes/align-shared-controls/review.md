# Review

## Metadata
- **Round:** 3
- **Prior round:** 2 (`APPROVE_WITH_CHANGES`, one required change in two edits)
- **Reviewer:** cross-model CLI (Claude)
- **Scope:** R1 only, under the owner's approved scope adjustment for the compact List trader picker. This is a planning review.
- **Reviewed:**
  - **Change files:** `design.md`, the round 2 `review.md`, both delta specs and the symbol declarations in `icons.svg`
  - **Source, in part:** `lib/ui/quests/quest_list_view.dart` and `lib/ui/trader_badge.dart`
  - **Searched only:** `proposal.md` and `openspec/roadmap.md` (entries 12 and 13)
- **Not done:** I did not open the project skill files. No tests or analysis were run.

## Findings

### Critical (blocking)
None.

### Moderate
None. R1 is resolved.

| R1 edit | Status | Evidence |
|---|---|---|
| Height and badge size | Resolved | D1's **Badge fit** makes the compact List trader filter a 24 px popup-trigger chip with an 18 px badge (`design.md:30`). The Tree picker stays 28 px with a 20 px badge. |
| Disclosure glyph | Resolved | D3's **List filters** row maps the compact trader choice to `down`, after the portrait when a trader is chosen (`design.md:56`). |

**Consistency checks**
- **Spec:** the interface theme delta already requires 24 px List and trader filter chips, a 28 px Tree trader picker, and badges that add no height (`specs/interface-theme/spec.md:10`). The design now agrees, so no spec edit is needed.
- **Icon sheet:** `down` is already defined (`icons.svg:71`), so no new symbol is needed.
- **Source:** the compact picker is still a popup trigger with an optional leading badge, a label and a trailing arrow (`quest_list_view.dart:539-551,630-644`). The design covers both parts that R1 flagged: the default-size badge and the Material arrow.
- **No portrait:** All traders and Other have no badge (`quest_list_view.dart:581-586`). "When a trader is chosen" therefore describes when the portrait appears. The chip keeps `down` in every state, because it always opens a menu.
- **Scope:** only the compact picker changes here. The wide trader roster is a separate branch (`quest_list_view.dart:554-578`), and roadmap entry 13 keeps the trader row work (`openspec/roadmap.md:45`).

### Suggestions
None.

## Verdict
VERDICT: APPROVE_WITH_CHANGES

## Required Changes
CHANGES_APPLIED: yes

Both round 2 edits are in `design.md`. No further changes are required for R1.