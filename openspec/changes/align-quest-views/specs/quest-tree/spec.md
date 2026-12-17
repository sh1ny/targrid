## ADDED Requirements

### Requirement: Tree keeps dimmed quests readable
Tree SHALL distinguish path and reward emphasis without making dimmed quest text unreadable in either Ember room. Its canvas SHALL use a faint dotted grid. Narrower column gutters SHALL still contain the link curves; crossings through columns SHALL use empty slots only.

#### Scenario: Selection dims unrelated quests
- **WHEN** a selected path leaves other quests dimmed
- **THEN** their names and secondary text meet at least 4.5:1 contrast against their rendered background in both Ember rooms

#### Scenario: A link spans occupied columns
- **WHEN** an edge requires both gutter curves and crossings between distant columns
- **THEN** curve control points stay inside the corresponding gutters and straight segments cross only reserved empty slots

### Requirement: Tree focus and pointer selection remain distinct
Tree SHALL show a separate focus outline for keyboard focus, not for pointer-only selection. The pointer SHALL still select a quest and highlight its path. Keyboard actions SHALL remain available after pointer selection.

#### Scenario: Keyboard movement
- **WHEN** the player moves focus between nodes using the keyboard
- **THEN** the focus outline follows the focused node without changing which quest is selected

#### Scenario: Keyboard activation keeps focus visible
- **WHEN** the player selects the focused node with Enter
- **THEN** the node shows the separate keyboard outline as well as its selected edge

#### Scenario: A click follows keyboard navigation
- **WHEN** the player selects a quest with the pointer after using the keyboard
- **THEN** the selected quest shows its selected edge without a keyboard focus outline, and keyboard navigation and the node menu remain available

## MODIFIED Requirements

### Requirement: Inspector shows the selected quest

The Quests inspector SHALL show the quest selected in List or Tree. It SHALL show its trader with a star labelled "Kappa" beside the trader metadata for required membership, including on Kappa path, with one accessible name "Needed for Kappa". Affirmative Lightkeeper membership and unchecked goal flags SHALL use tags, with non-applicable tags shown only on Kappa path. It SHALL show availability and lock reasons, recorded state with source and controls, unlock path, direct unlocks with their required states, and start and finish item rewards. An unknown flag SHALL read "not checked" with a dashed tag, except the Kappa tag in Kappa path SHALL read "Kappa: Unknown" when its flag is unknown. If Lightkeeper requirements are unavailable for the mode, its tag SHALL read "Lightkeeper: not checked" with a dashed border, not "Lightkeeper: not required". With no selection and no reward filter it SHALL say "No quest selected". Goal totals and the full trader loyalty list SHALL stay in Progress. A selected quest can show its trader's known loyalty and next level requirements without claiming standing is met.

#### Scenario: Full details
- **WHEN** Gunsmith Part 13 is selected
- **THEN** the inspector lists 12 quests before it in unlock order, each with its recorded state and "needed finished", what it unlocks, and its rewards by phase

#### Scenario: Kappa membership has one spoken label
- **WHEN** a quest needed for Kappa is selected in List or Tree, including on Kappa path
- **THEN** the inspector shows a star and the word "Kappa" beside the trader metadata, with the single spoken label "Needed for Kappa"

#### Scenario: Unknown flags and rewards
- **GIVEN** a quest with an unknown Kappa flag and unknown finish rewards
- **WHEN** it is selected
- **THEN** the Kappa tag reads "Kappa: not checked" with a dashed border, and the finish rewards read "Finish rewards are not known"

#### Scenario: Lightkeeper requirements are unavailable
- **WHEN** a quest flagged false for Lightkeeper is selected and no quest in that mode is flagged true
- **THEN** its Lightkeeper tag reads "Lightkeeper: not checked" with a dashed border, not "Lightkeeper: not required"

#### Scenario: Reward item missing from item data
- **GIVEN** a reward item ID with no entry in the item catalog
- **WHEN** the rewards are listed
- **THEN** the row reads "Item not in item data" instead of a name

#### Scenario: Prerequisite needing a status other than finished
- **WHEN** an unlock edge accepts only active or failed
- **THEN** its edge is dashed, and the inspector row says "needs it active" or "needs it failed"

#### Scenario: Locked quest has the same reason in both views
- **WHEN** a trader level locks a quest the player views in List and then opens from Tree
- **THEN** the List row, node menu and quest inspector show the same availability and trader requirement, and the menu and inspector both preserve any recorded state and source

### Requirement: Quest navigation from Progress returns to Tree

Ctrl F and Find in Quests SHALL show Tree before focusing search. Find from Progress SHALL close an overlay that would cover search but SHALL keep a docked inspector open. While an overlay already covers List or Tree, Ctrl F SHALL do nothing and the palette SHALL NOT offer Find in Quests. An inspector action on List that opens a quest in Tree SHALL show Tree before revealing the quest. Switching views without invoking Tree navigation SHALL NOT move focus into Tree while it is hidden.

#### Scenario: An inspector quest link returns to Tree
- **GIVEN** List shows a selected quest in its inspector
- **WHEN** the player chooses its Open in Tree action
- **THEN** Tree opens with that quest and trader selected and the quest revealed

#### Scenario: Find takes precedence over a covering overlay
- **GIVEN** List had an open inspector at 960 px before the player switched to Progress
- **WHEN** the player presses Ctrl F or chooses Find in Quests
- **THEN** Tree opens without the overlay and search receives focus

#### Scenario: A visible overlay keeps Find unavailable
- **WHEN** the inspector overlay is open on List or Tree at 960 px and the player presses Ctrl F or opens the palette
- **THEN** the overlay stays open with focus inside it after Ctrl F, and the palette does not list Find in Quests

#### Scenario: Find preserves a docked inspector
- **WHEN** the player uses Find from Progress after leaving an open docked inspector
- **THEN** Tree opens with search focused and the inspector docked

#### Scenario: Ctrl F returns to Tree
- **GIVEN** Progress is shown and the quest catalog is ready
- **WHEN** the player presses Ctrl F
- **THEN** Quests shows Tree with its quest search focused

#### Scenario: An ordinary switch keeps Tree hidden
- **WHEN** the player switches to Progress without invoking Tree navigation
- **THEN** Tree's toolbar and canvas are hidden and Tree cannot receive keyboard focus

#### Scenario: Tree destinations work from List
- **GIVEN** List is shown and the quest catalog is ready
- **WHEN** the player presses Ctrl F or activates an inspector link to a quest in Tree
- **THEN** Tree opens with search focused or with the requested quest selected and revealed, respectively

### Requirement: Progress fits both Quests widths with the real fonts

Progress SHALL fit the Quests pane with the bundled Geist and Literata fonts at 960 by 720, 1081 by 720, 1660 by 870 and 1920 by 1080 logical pixels. Goal cards SHALL stack at 960 px and sit side by side when the pane fits them. The table SHALL keep trader identity, current level and next-level requirements when optional columns hide. Labels SHALL wrap rather than overlap. Requirements below the pane SHALL remain reachable by vertical scrolling.

#### Scenario: Both real-font widths
- **WHEN** the player opens Progress at each specified size
- **THEN** the view control fits, the cards follow the available pane width, and text and requirements do not overlap or overflow horizontally

#### Scenario: Narrowest docked pane
- **WHEN** the player opens Progress at 1081 by 720 after leaving List or Tree with its inspector open
- **THEN** each row shows the trader, current level and next-level requirements, including the unchecked standing threshold, without horizontal scrolling

#### Scenario: Long names or many traders
- **WHEN** a trader name wraps or the trader rows do not fit in the viewport
- **THEN** names and requirements stay separate, the full trader name is available, and the final row is reachable by scrolling

### Requirement: Goal text distinguishes listed quests from unavailable requirements

Kappa SHALL show recorded finishes out of listed quests and print the unchecked quest count only when positive. Accessible count information SHALL explain that trader loyalty, player level and Collector’s item hand-ins are separate and do not count. Lightkeeper SHALL show its existing quest counts when requirement data is available, and "Requirements unavailable for this mode" instead of any quest counts when it is not. This view SHALL NOT offer a Lightkeeper path action.

#### Scenario: Kappa counts recorded finishes only
- **WHEN** a fixture lists four Kappa quests with one log finish, one manual finish, one failure and one without a recorded state
- **THEN** Kappa shows "2 of 4" with the accessible label "2 of 4 listed quests finished"; an information control names the three excluded requirements without printing a zero unchecked count

#### Scenario: Lightkeeper root missing
- **WHEN** the mode’s task catalog has no affirmative Lightkeeper flag and the current wipe has recorded quest finishes
- **THEN** Lightkeeper says "Requirements unavailable for this mode" and shows no zero out of zero, unchecked quest count or path action

### Requirement: Progress cards show known quest counts

Progress SHALL show Kappa and Lightkeeper in separate cards with their written counts and unchecked states, omitting a zero unchecked count. Headline bars SHALL represent known finishes out of a positive count of listed or required quests. The completion color applies only when all of those quests are finished and no flags are unchecked. It does not indicate an unlock. Manual Lightkeeper access SHALL remain independent of the requirement flags and follow the first-write guard defined in Manual progress.

#### Scenario: Known goal counts
- **WHEN** Progress has one recorded finish out of four listed Kappa quests and two recorded finishes out of two required Lightkeeper quests, with no unchecked flags
- **THEN** the cards show the written counts, a quarter-length Kappa fill and a complete Lightkeeper fill

#### Scenario: All listed quests finished with unchecked flags
- **WHEN** all listed Kappa quests are finished but some goal flags are unchecked
- **THEN** the fill shows the ratio of listed quests finished without the completion color, and the card still prints the unchecked count

#### Scenario: A fraction cannot be shown
- **WHEN** a goal has unknown finished progress, unavailable requirements, or zero known required quests
- **THEN** that card shows the existing state or count in words without a progress bar
