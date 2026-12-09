# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| `interface-theme` → Controls and numbers use the interface face | An item title beside controls | `test/ui/real_fonts_layout_test.dart` | item title keeps Literata beside Geist search and results | green |
| `interface-theme` → Controls and numbers use the interface face | An open picker is still a control | `test/ui/real_fonts_layout_test.dart` | map picker trigger and options use Geist | green |
| `interface-theme` → Controls and numbers use the interface face | Different digits occupy the same space | `test/ui/real_fonts_layout_test.dart` | grouped prices and counts have tabular advances | green |
| `interface-theme` → Controls and numbers use the interface face | Times keep their time format | `test/ui/freshness_tag_test.dart`, `test/ui/raid_timer_strip_test.dart` | quote time uses tabular Geist; scav countdown renders 31:42 in tabular Geist | green |
| `interface-theme` → Controls and numbers use the interface face | Diagnostic durations keep their precision | `test/ui/scan_diagnostics_test.dart` | diagnostic durations use tabular Geist without grouping | green |
| `interface-theme` → Controls and numbers use the interface face | A volume percentage keeps its unit | `test/ui/settings_page_alerts_test.dart` | volume percent uses tabular Geist | green |
| `player-facing-text` → Prices and counts use thousands separators | Large prices and counts | `test/domain/number_text_test.dart`, `test/ui/stats_dialog_test.dart`, `test/ui/requirement_rows_test.dart` | groups the whole part without changing precision; shows the current mode's maps by count, total and sales; groups fractional needs and yield independently | green |
| `player-facing-text` → Prices and counts use thousands separators | Below the grouping threshold or unavailable | `test/domain/number_text_test.dart` | leaves small counts and a missing price alone | green |
| `player-facing-text` → Prices and counts use thousands separators | Numbers that are not amounts | `test/ui/scan_diagnostics_test.dart`, `test/ui/map_workspace_controls_test.dart` | scan identifiers are not grouped; numeric pin editing retains raw digits | green |
| `player-facing-text` → Prices and counts use thousands separators | An accessible quest reward quantity | `test/application/quest_tree_controller_test.dart` | groups reward badges and their accessible grant quantities | green |
| `player-facing-text` → Prices and counts use thousands separators | The answer and verdict agree on formatting | `test/ui/shell_test.dart` | the answer, verdict and reason group the same prices | green |
| `scanner-workspace` → Why lists the item's needs | Needs for a selected item | `test/ui/scanner_workspace_test.dart` | scanner-workspace: Needs for a selected item | green |
| `scanner-workspace` → Why lists the item's needs | A large still-needed total | `test/ui/scanner_workspace_test.dart` | scanner-workspace: A large still-needed total | green |
| `scanner-workspace` → Why lists the item's needs | No item or unavailable item data | `test/ui/scanner_workspace_test.dart` | scanner-workspace: No item or unavailable item data | green |
| `scanner-workspace` → Why lists the item's needs | Warning that repeats the found-in-raid question | `test/ui/scanner_workspace_test.dart` | scanner-workspace: Warning that repeats the found-in-raid question | green |
| `scanner-workspace` → Why lists the item's needs | Recording stopped | `test/ui/scanner_workspace_test.dart` | scanner-workspace: Recording stopped | green |
| `scanner-workspace` → Why lists the item's needs | Needs unknown | `test/ui/scanner_workspace_test.dart` | scanner-workspace: Needs unknown | green |
| `scanner-workspace` → Prices breaks the price down | Item with both prices | `test/ui/scanner_workspace_test.dart` | scanner-workspace: Item with both prices | green |
| `scanner-workspace` → Prices breaks the price down | Item that cannot be sold on the Flea | `test/ui/scanner_workspace_test.dart` | scanner-workspace: Item that cannot be sold on the Flea | green |
| `scanner-workspace` → Prices breaks the price down | Missing prices | `test/ui/scanner_workspace_test.dart` | scanner-workspace: Missing prices | green |
| `verdict-presentation` → Price on the Flea and Trader plates | Flea plate with its price | `test/ui/verdict_plate_test.dart` | Flea plate shows its gross price in ink | green |
| `verdict-presentation` → Price on the Flea and Trader plates | A plate whose verdict has no price | `test/ui/verdict_plate_test.dart` | plates without a price show only the word | green |
| `verdict-presentation` → One-line verdict reason | Keep names the need that decided it | `test/domain/verdict_reason_test.dart` | Keep names the first actionable need with its count | green |
| `verdict-presentation` → One-line verdict reason | Keep shows a large count | `test/domain/verdict_reason_test.dart` | Keep groups a large remaining quantity | green |
| `verdict-presentation` → One-line verdict reason | Keep with an unknown count | `test/domain/verdict_reason_test.dart` | Keep with an unknown count has no number | green |
| `verdict-presentation` → One-line verdict reason | Keep for later names the future need | `test/domain/verdict_reason_test.dart` | Keep for later names the first future need | green |
| `verdict-presentation` → One-line verdict reason | Check names the first open question | `test/domain/verdict_reason_test.dart` | Check with only found in raid open names it | green |
| `verdict-presentation` → One-line verdict reason | Check picks questions in a fixed order | `test/domain/verdict_reason_test.dart` | Check names the first open input in the fixed order | green |
| `verdict-presentation` → One-line verdict reason | Check wording for each open input | `test/domain/verdict_reason_test.dart` | Check wording for each open input | green |
| `verdict-presentation` → One-line verdict reason | Found in raid unknown outranks the needs it leaves open | `test/domain/verdict_reason_test.dart` | found in raid outranks an unresolved found-in-raid need | green |
| `verdict-presentation` → One-line verdict reason | Found in raid unknown names the first need that requires it | `test/domain/verdict_reason_test.dart` | Found in raid unknown names the first need that requires it | green |
| `verdict-presentation` → One-line verdict reason | Needs that do not apply are skipped | `test/domain/verdict_reason_test.dart` | Needs that do not apply are skipped | green |
| `verdict-presentation` → One-line verdict reason | Found in raid unknown with no need that requires it | `test/domain/verdict_reason_test.dart` | Check with only found in raid open names it | green |
| `verdict-presentation` → One-line verdict reason | Flea and Trader compare the prices | `test/domain/verdict_reason_test.dart` | Flea compares gross prices with the best trader | green |
| `verdict-presentation` → One-line verdict reason | Trader for each way the engine reaches it | `test/domain/verdict_reason_test.dart` | Trader wording for each engine path | green |
| `verdict-presentation` → One-line verdict reason | Flea with no trader offer | `test/domain/verdict_reason_test.dart` | Flea with no trader offer | green |
| `verdict-presentation` → One-line verdict reason | Price unavailable | `test/domain/verdict_reason_test.dart` | Price unavailable wording | green |
| `verdict-presentation` → One-line verdict reason | A long reason at the narrowest card | `test/ui/shell_test.dart` | long catalog reason wraps fully inside the shared strip | green |
| `workspace-shell` → Answer precedes the workspace | Answer first in both areas | `test/ui/shell_test.dart` | workspace-shell: Answer first in both areas (all sizes and rooms) | green |
| `workspace-shell` → Answer precedes the workspace | Missing item and long reason | `test/ui/shell_test.dart` | workspace-shell: Missing item and long reason | green |
| `workspace-shell` → Answer precedes the workspace | Price and stable normal height | `test/ui/shell_test.dart` | workspace-shell: Price and stable normal height | green |
| `workspace-shell` → Answer precedes the workspace | Found in raid sits beside the verdict | `test/ui/shell_test.dart` | workspace-shell: Found in raid sits beside the verdict | green |
| `workspace-shell` → Answer precedes the workspace | Provenance line | `test/ui/shell_test.dart` | workspace-shell: Provenance line | green |
| `workspace-shell` → Answer precedes the workspace | Provenance age moves on | `test/ui/shell_test.dart` | workspace-shell: Provenance age moves on | green |
| `workspace-shell` → Answer precedes the workspace | Price block with both prices | `test/ui/shell_test.dart` | workspace-shell: Price block with both prices | green |
| `workspace-shell` → Answer precedes the workspace | Long reason with Found in raid at 1300px | `test/ui/real_fonts_layout_test.dart` | workspace-shell: Long reason with Found in raid at 1300px | green |
| `workspace-shell` → Answer precedes the workspace | Price block without a Flea price | `test/ui/shell_test.dart` | workspace-shell: Price block without a Flea price | green |

## 1. Group prices and decision counts

- [x] 1.1 Set the grouped expectations for verdict reasons, price rows and plate, answer strip and Stats first. Add boundary cases for a fractional amount, a large exact integer, a price that rounds across 999, 999, zero and no quote; observe the intended red assertions on the existing display paths.
- [x] 1.2 Implement D1's formatter and migrate the verdict, answer strip and Scanner price and need labels, requirement rows and Stats. Run their test files, including all carried verdict, answer and Scanner scenarios. Confirm that the grouped examples and the new text requirement carry C1 and C5 without changing the pricing or decision rules.

## 2. Group the remaining counts at display time

- [x] 2.1 Write failing tests for large, read-only objective counts, quest reward amounts in the badge and accessible label, transfer quantities and a Settings summary with large counts. Check that the cases fail on the missing grouping, not on setup.
- [x] 2.2 Route the remaining amounts in the display inventory through the same formatter, including optional-use totals, quest screens, Map floors, marker counts, import and Diagnostics, log replay and screenshot cleanup. Verify the named caller files and unchanged numeric input and scan identifier. Keep zero, missing, ordering and quantity-edit behavior as before.

## 3. Use Geist for controls and numeric data

- [x] 3.1 Verify A1: inspect the pinned `material_ui` defaults for input text and list rows, and confirm what they inherit in the widget harness. Red-test effective fonts on the selected item, search input, hint, results and picker trigger/options in both rooms with the real fonts. Check the existing field and option row sizes. Red-test tabular digits where the font feature is missing, including quote time, the raid timer value within its named entry, scan duration and slider percent.
- [x] 3.2 Implement D2 through the app theme and explicit styles. Add bundled-font width checks for equal-length prices and counts and for grouped content at 960 px and wide; re-run the 1300 px strip test. Confirm C2 in the interface-theme spec, the title-only rule next to the shared hierarchy in DESIGN.md, and the updates to Fields, X13 and `.impeccable/design.json`. The override must cover user material in inputs and lists, title and description fields, and tabular digits for Label-role counts. Confirm C3 and C4 already live in ADRs 0037 and 0066; change neither ADR nor the shared kit.

## 4. Verify the combined change

- [x] 4.1 Run format, targeted tests and strict OpenSpec validation after the last edit. Run the pre-push analysis and fast test checks if the gaming gate allows; otherwise record the local deferral and require both checks on the PR head in CI. Do not launch the app or the game. The owner checks the new frame separately at M13 close.

## Workflow follow-up

- Run Claude pre-ship review. Open and watch the PR as KintsugiBot, applying the review request and CI rules. When ready, archive on the PR branch and wait for CI on the archive head. Leave the merge to the owner.
- Changes 5 and 8 must keep the grouped examples and separator and tabular rules when rewriting the shared blocks; use the archived main text before syncing their deltas.
