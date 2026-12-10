# verdict-presentation Specification

## Purpose
Defines how a keep/sell verdict is shown to the player so it reads at a glance: one distinct plate per verdict, a one-line reason below it, and a tag that says how old the price is.

## Requirements

### Requirement: One plate per verdict
The Scanner answer SHALL show the verdict word on a 44 logical pixel plate in Geist 600 at 22 logical pixels. The Map card and command palette item rows SHALL show the verdict on a compact 26 logical pixel plate with 6 logical pixel corners in Geist 600 at 12.5 logical pixels. All plates SHALL use the verdict tones, fills, borders and dashes in X1, and SHALL NOT use the accent colour. The palette SHALL compute the row's verdict as a manual pick of that item with Found in raid reset.

#### Scenario: Each verdict has its style
- **WHEN** the Scanner answer block and Map card show each verdict in turn, in either room
- **THEN** Keep has a solid `ok-fill` plate with `ok-on-fill` text; Keep for later has an `ok-bg` fill, an `ok-line` border and `ok-strong` text; Check / May Need has a `warn-bg` fill, a `warn-line` border and `warn-strong` text; Flea and Trader have a `raised` plate with `ink-secondary` text; Price unavailable has no fill and a dashed `ink-tertiary` border

#### Scenario: Verdicts differ without colour
- **WHEN** the plates of Keep, Flea and Price unavailable are compared
- **THEN** Keep is a solid fill, Flea is a raised surface with no solid accent fill, and Price unavailable is dashed with no fill

#### Scenario: No plate is drawn in the accent
- **WHEN** any of the six plates is rendered in either room
- **THEN** none of its fill, border or text colours equals the room's `accent` or `accent-text` value

#### Scenario: Palette preview uses the manual verdict
- **GIVEN** a selected item with a Found in raid override that would change its verdict
- **WHEN** the player finds that item in the palette and confirms it with the same source facts
- **THEN** the compact row preview uses the reset Found in raid verdict, and the confirmed manual pick has that verdict

### Requirement: Price on the Flea and Trader plates
Scanner SHALL show the deciding price after the Flea or Trader verdict word in the same type role and Ink. Map and palette item rows SHALL show that price beside the compact plate and never inside it. Keep, Keep for later and Check on Map and in the palette SHALL use an eligible Flea quote, else the best trader cash price, else "No price". Prices SHALL use grouped, tabular Geist figures. A missing price SHALL NOT change the plate.

#### Scenario: Flea plate with its price
- **GIVEN** a decision of Flea with a Flea price of 38277 roubles
- **WHEN** the plate is rendered
- **THEN** Scanner reads "Flea" followed by "₽38,277" within the plate and Map and the palette show "₽38,277" beside the plate

#### Scenario: A plate whose verdict has no price
- **WHEN** the verdict is Keep, Keep for later, Check / May Need or Price unavailable
- **THEN** the plate shows only the verdict word

#### Scenario: Map price fallback does not change the verdict
- **GIVEN** a Keep, Keep for later or Check item that cannot be sold on the Flea but carries an incidental Flea quote
- **WHEN** Map shows its card, first with a trader quote and then without one
- **THEN** the card shows the grouped trader price with the trader name and "Not on the Flea", then "No price". Neither shows a Flea age or changes the verdict

#### Scenario: Palette price fallback does not add another line
- **GIVEN** Keep, Keep for later or Check items with an ineligible Flea quote
- **WHEN** the palette shows one with a trader price and one without a trader price
- **THEN** the first shows the grouped trader price and the second shows "No price", alongside their compact plates

### Requirement: One-line verdict reason
Below its plate the Scanner answer block SHALL show one plain-language reason, derived from the decision alone, never empty. It SHALL wrap onto further lines rather than clip, fade or truncate, at every width. Prices and counts in the reason SHALL use thousands separators. Developer terms and internal IDs SHALL NOT appear in it. The Map card and palette rows SHALL NOT show a verdict reason line.

#### Scenario: Keep names the need that decided it
- **GIVEN** a Keep decision whose first actionable need is the task "Shortage" needing 3 found-in-raid items
- **WHEN** the reason is derived
- **THEN** it reads "Needed now for Shortage: 3 found in raid"

#### Scenario: Keep shows a large count
- **GIVEN** a Keep decision whose first actionable need is the task "Shortage" needing 1234 found-in-raid items
- **WHEN** the reason is derived
- **THEN** it reads "Needed now for Shortage: 1,234 found in raid"

#### Scenario: Keep with an unknown count
- **GIVEN** a Keep decision whose first actionable need is "Shortage" with no known remaining count
- **WHEN** the reason is derived
- **THEN** it reads "Needed now for Shortage", with no number

#### Scenario: Keep for later names the future need
- **GIVEN** a Keep for later decision whose first future need is the hideout station "Medstation" needing 2 items with no found-in-raid rule
- **WHEN** the reason is derived
- **THEN** it reads "Needed later for Medstation: 2"

#### Scenario: Check names the first open question
- **GIVEN** a Check / May Need decision with item data and progress known, found in raid unknown, and no unresolved need that requires a found-in-raid item
- **WHEN** the reason is derived
- **THEN** it reads "Found in raid unknown for this item"

#### Scenario: Check picks questions in a fixed order
- **GIVEN** a Check / May Need decision where several inputs are open
- **WHEN** the reason is derived
- **THEN** it names the first open input in this order: item data, progress, found in raid, an unresolved need (naming its source), Flea eligibility, price time

#### Scenario: Check wording for each open input
- **WHEN** the first open input of a Check / May Need decision is each kind in turn
- **THEN** the reason reads, for item data, "Item data missing or out of date"; for progress, "Progress unavailable"; for an unresolved need from "Shortage", "Can't tell yet if Shortage needs it"; for Flea eligibility, "Not known if it can be sold on the Flea"; for a price time over an hour old, "Flea price is over an hour old"; and for a price time that is missing or in the future, "Flea price time unknown"

#### Scenario: Found in raid unknown outranks the needs it leaves open
- **GIVEN** a Check / May Need decision with found in raid unknown and the need "Shortage" unresolved because it needs a found-in-raid item
- **WHEN** the reason is derived
- **THEN** it reads "Found in raid unknown: Shortage needs it found in raid"

#### Scenario: Found in raid unknown names the first need that requires it
- **GIVEN** a Check / May Need decision with found in raid unknown, where the hideout need "Medstation" level 1 and then the task "Shortage" are unresolved because each requires a found-in-raid item
- **WHEN** the reason is derived
- **THEN** it reads "Found in raid unknown: Medstation level 1 needs it found in raid", naming only the first such need in the decision's reason order

#### Scenario: Needs that do not apply are skipped
- **GIVEN** a Check / May Need decision with found in raid unknown, where an optional barter and a task for the other faction that need a found-in-raid item come first and the task "Shortage" is unresolved because it needs a found-in-raid item
- **WHEN** the reason is derived
- **THEN** it reads "Found in raid unknown: Shortage needs it found in raid"

#### Scenario: Found in raid unknown with no need that requires it
- **GIVEN** a Check / May Need decision with found in raid unknown as its first open input and no need that requires a found-in-raid item
- **WHEN** the reason is derived
- **THEN** it reads "Found in raid unknown for this item"

#### Scenario: Flea and Trader compare the prices
- **GIVEN** a Flea decision with a Flea price of 38277 and the best trader Therapist at 7695, both gross prices as the engine compares them
- **WHEN** the reason is derived
- **THEN** it reads "Flea pays more than Therapist (₽7,695)"

#### Scenario: Trader for each way the engine reaches it
- **GIVEN** a Trader decision whose best trader is Therapist at a gross price of 7695
- **WHEN** the item cannot be sold on the Flea, has no Flea price, or has a Flea price no higher than 7695
- **THEN** the reason reads "Can't be sold on the Flea; Therapist pays ₽7,695", "No Flea price; Therapist pays ₽7,695" or "Therapist pays at least the Flea (₽7,695)" respectively

#### Scenario: Flea with no trader offer
- **GIVEN** a Flea decision where no trader buys the item for roubles
- **WHEN** the reason is derived
- **THEN** it reads "No trader buys it for roubles"

#### Scenario: Price unavailable
- **WHEN** the decision is Price unavailable
- **THEN** the reason reads "No Flea or trader cash price for this item"

#### Scenario: A long reason at the narrowest card
- **GIVEN** a reason whose need source name is 80 characters long
- **WHEN** the Scanner answer block is rendered at its narrowest width in a 960px window
- **THEN** the whole reason text is laid out on two or more lines, with no ellipsis and no overflow

#### Scenario: Compact Map plate has no reason line
- **WHEN** Map and the palette show an item and verdict
- **THEN** neither compact treatment has reason text and Scanner still shows the reason for the same decision

### Requirement: Price freshness tag
The Scanner answer price block and Prices Updated row SHALL retain their Flea freshness tag unless the item cannot be sold there. Map SHALL show the tag only when its shown price is a Flea quote. A time within one hour SHALL read "Prices <local time>" in Ink Tertiary; stale, missing and future times SHALL use Warning and say so in words.

#### Scenario: Current prices
- **GIVEN** a price time of 11:08 today and a current time of 11:40
- **WHEN** a Flea price is rendered in the Scanner answer or Map card
- **THEN** the tag reads "Prices 11:08" in the plain style

#### Scenario: Stale prices
- **GIVEN** a price time 3 hours and 10 minutes before now
- **WHEN** a Flea price is rendered in the Scanner answer or Map card
- **THEN** the tag reads "price 3 h old" in the warning style; and a price time 2 days old reads "price 2 d old"

#### Scenario: Unknown or future price time
- **WHEN** the item has no price time, or its price time is later than now
- **THEN** the tag reads "price time unknown" in the warning style

#### Scenario: The tag turns stale while shown
- **GIVEN** the answer shows "Prices 11:08" and nothing else changes
- **WHEN** the clock passes 12:08 and its periodic age update runs
- **THEN** the tag reads "price 1 h old" in the warning style

#### Scenario: No tag when the Flea price cannot matter
- **GIVEN** a decision for an item that cannot be sold on the Flea, with no price time
- **WHEN** Scanner and Map render the item
- **THEN** no Flea freshness tag or warning style appears in the Scanner answer, its Prices section or the Map card

#### Scenario: Trader price has no quote age on Map
- **WHEN** Map shows a trader price even though an eligible Flea quote exists
- **THEN** Map names the trader but shows no freshness tag for either quote
