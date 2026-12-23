# Spec Delta

## MODIFIED Requirements

### Requirement: Answer precedes the workspace
Scanner SHALL show its answer block first: picture, name, verdict, reason, price block and Found in raid for the current item. Map SHALL show a floating card only for a current item with a decision, and a separate notice only for a pending correction. Neither answer SHALL show raw item IDs below the name. No other area or dialog SHALL show either answer. Map floats SHALL take no space while hidden and SHALL NOT take focus when shown.

#### Scenario: Answer first in both areas
- **WHEN** Scanner and Map are shown with a current item at 960 × 720, 1,081 × 720 and 1,920 × 1,080 in either Ember room
- **THEN** Scanner's answer starts above Why, Prices and Scan evidence; on Map the card sits inside the viewport, with no answer block above the map

#### Scenario: No answer in other areas
- **WHEN** an item with a decision is current and the player uses Quests, Settings, Stats or Import
- **THEN** the area's visible contents or dialog show no item answer

#### Scenario: Missing item and long reason
- **WHEN** no item is selected, or an item's reason is too long for one line
- **THEN** Scanner retains its no-item state without a verdict, or wraps the complete reason without overflow respectively; Map shows no item card without a decision

#### Scenario: Price and stable normal height
- **WHEN** Scanner shows an ordinary single-line item, including a Check decision with available prices, with space for the wide answer layout
- **THEN** price and freshness are visible and the normal answer height matches the empty state and is at most 100 logical pixels; missing prices are explicit and long reasons or enlarged text can grow without truncation

#### Scenario: Found in raid sits beside the verdict
- **WHEN** Scanner shows a selected item at 1,920 × 1,080 with normal text size
- **THEN** its Geist Found in raid segmented control (Unknown, Yes, No) starts within 24 logical pixels of the verdict plate's right edge, their vertical centres are within 4 logical pixels, and the reason starts below both

#### Scenario: Provenance line
- **GIVEN** the current mode is PvP
- **WHEN** either area shows a scan accepted 12 seconds ago, an item corrected by hand 3 minutes ago, a manual selection and a history row saved in PvE 3 minutes ago in turn
- **THEN** its provenance line reads "Accepted scan · 12 s ago", "Corrected from a scan · 3 min ago · chosen by hand", "Chosen by hand" and "Current advice · saved 3 min ago in PvE", respectively

#### Scenario: Provenance age moves on
- **GIVEN** the answer shows a scan accepted just now and nothing else changes
- **WHEN** the clock passes 3 minutes and the periodic age update runs
- **THEN** the provenance line reads "Accepted scan · 3 min ago"

#### Scenario: Price block with both prices
- **GIVEN** an item with a Flea price of 21800, 2 slots, and Therapist at 9400
- **WHEN** Scanner shows the item at 1,920 × 1,080
- **THEN** its price block reads Flea "₽21,800" with "₽10,900 / slot", Trader "₽9,400" with "Therapist", and the freshness tag

#### Scenario: Long reason with Found in raid at 1300px
- **GIVEN** a Check item whose reason is 120 characters long
- **WHEN** Scanner is shown at 1300 × 870
- **THEN** the plate, control and price block are fully visible without overflow, the control follows the plate or wraps directly below it, and the reason wraps without truncation

#### Scenario: Price block without a Flea price
- **GIVEN** an item that cannot be sold on the Flea and has no trader cash offer
- **WHEN** Scanner shows the item
- **THEN** the Flea row reads "Can't be sold on the Flea", the Trader row reads "Price unavailable", and no freshness tag is shown
