# Spec Delta

## MODIFIED Requirements

### Requirement: Answer precedes the workspace
Map, Scanner and Quests SHALL show the current item picture and name, verdict plate, full reason, per-item Found in raid and a price block directly below the top bar, before workspace or configuration content. Found in raid SHALL be one segmented control (Unknown, Yes, No) with a "Found in raid" label, beside the verdict plate, with the reason below both. Under the item name, a provenance line SHALL say where the shown item came from and, where known, its relative age: "Accepted scan · 12 s ago" (or "Accepted scan · just now"), "Corrected from a scan · 3 min ago · chosen by hand", "Chosen by hand" for a manual selection, and "Current advice · saved 3 min ago" for a history inspection, followed by " in PvE" when the saved mode differs from the current one. The line SHALL use the history rows' relative-age wording, move on with the same periodic age update, and never show a scan number. The price block SHALL show the Flea price with its per-slot price, the best trader's price and name, and the freshness tag, as aligned label and value rows. Prices SHALL use thousands separators and tabular figures. The strip SHALL use DESIGN.md X10 in both rooms and in every area and grow to fit wrapped content or text scaling. Missing prices SHALL be labelled honestly. Empty and ordinary single-line selected content SHALL share one normal height of at most 100 logical pixels. Raw item IDs SHALL NOT appear below item names.

#### Scenario: Answer first in both areas
- **WHEN** Map, Scanner and Quests are each shown at 1660 by 870 and 960 by 720 logical pixels
- **THEN** the strip is visible without scrolling directly below the top bar and above the workspace, with no configuration panel above it

#### Scenario: Missing item and long reason
- **WHEN** no item is selected, or an item's reason is too long for one line
- **THEN** the strip shows an explicit empty state without a verdict, or wraps the complete reason without overflow respectively

#### Scenario: Price and stable normal height
- **WHEN** an ordinary single-line item is selected, including a Check / May Need item with available prices
- **THEN** price and freshness are visible in the strip, and its height equals the empty state's and is at most 100 logical pixels; missing prices are explicit and long reasons or enlarged text can grow without truncation

#### Scenario: Found in raid sits beside the verdict
- **WHEN** the strip shows a selected item at 1660 by 870 logical pixels
- **THEN** the Found in raid control starts within 24 logical pixels of the verdict plate's right edge, their vertical centres are within 4 logical pixels, and the reason's top is below both

#### Scenario: Provenance line
- **GIVEN** the current mode is PvP
- **WHEN** the strip shows a scan accepted 12 seconds ago, then an item corrected by hand 3 minutes ago, then a history row saved in PvE 3 minutes ago
- **THEN** the provenance line reads "Accepted scan · 12 s ago", then "Corrected from a scan · 3 min ago · chosen by hand", then "Current advice · saved 3 min ago in PvE"

#### Scenario: Provenance age moves on
- **GIVEN** the strip shows a scan accepted just now and nothing else changes
- **WHEN** the clock passes 3 minutes and the periodic age update runs
- **THEN** the provenance line reads "Accepted scan · 3 min ago"

#### Scenario: Price block with both prices
- **GIVEN** an item with a Flea price of 21800, 2 slots, and Therapist at 9400
- **WHEN** the strip is shown at 1660 by 870 logical pixels
- **THEN** the price block at the strip's right end reads Flea "₽21,800" with "₽10,900 / slot", Trader "₽9,400" with "Therapist", and the freshness tag

#### Scenario: Long reason with Found in raid at 1300px
- **GIVEN** a Check / May Need item whose reason is 120 characters long
- **WHEN** the strip is shown at 1300 by 870 logical pixels
- **THEN** the plate, the Found in raid control and the price block are fully visible with no overflow, the Found in raid control either follows the plate on its line or wraps directly under it, and the reason wraps without truncation

#### Scenario: Price block without a Flea price
- **GIVEN** an item that cannot be sold on the Flea and has no trader cash offer
- **WHEN** the strip is shown
- **THEN** the Flea row reads "Can't be sold on the Flea", the Trader row reads "Price unavailable", and no freshness tag is shown
