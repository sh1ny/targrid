# Spec Delta

## REMOVED Requirements

### Requirement: The labelled rail switches areas

**Reason:** New now opens a dialog. The replacement keeps the rail navigation rules and changes the scenario that made New inert.

**Migration:** See "The labelled rail opens areas and dialogs".

## ADDED Requirements

### Requirement: The labelled rail opens areas and dialogs
The 64 logical pixel rail SHALL always show labelled items in the order Map, Scanner, Market, Quests, Hideout, Loadout, Stats, Import, New and Settings. Stats, Import and New SHALL open their dialogs without becoming current. The rail SHALL keep one Tab stop, arrow and Home/End navigation, and Enter/Space activation. It SHALL scroll its upper group as needed while keeping New and Settings pinned below.

#### Scenario: Active area and keyboard navigation
- **WHEN** the player tabs into the rail, navigates with arrows or Home/End and activates an available area with Enter or Space
- **THEN** the rail occupies one Tab stop, focus is visible, available items with a shortcut name it in their tooltip, such as "Map (1)", and the selected area alone has the current semantic state

#### Scenario: Future areas do not open
- **WHEN** Market, Hideout or Loadout is focused or activated
- **THEN** its label is visible at 45% opacity, its tooltip says it is coming later, and the current area or dialog state does not change

#### Scenario: New opens What's New without changing areas
- **WHEN** the player clicks New or activates it through rail keyboard traversal
- **THEN** its label is "New" and tooltip is "What's new", the dialog opens over the current workspace or Settings, and New does not become current

#### Scenario: New shows its unread state
- **WHEN** the installed release has unread notes
- **THEN** New shows a 6 logical pixel Ink dot with an accessible indication that the notes are unread; the tooltip and label stay the same

#### Scenario: Window and text focus guard single keys
- **WHEN** Targrid has focus and no text field does, and the player presses 1, 2, 4, comma or I
- **THEN** Map, Scanner, Quests or Settings opens, or the inspector toggles when enabled, respectively; 3, 5 and 6 do nothing, and none of these shortcuts acts while another window or a text field has focus

#### Scenario: Frame keys while Settings is open
- **WHEN** Settings is open and a non-text control has focus
- **THEN** I leaves the inspector state alone, comma leaves Settings open without resetting it, and each of 1, 2 and 4 closes it to the corresponding area

#### Scenario: Dialog and menu own the keys
- **WHEN** Stats, Import, What's New or the mode menu is open and the player presses a frame shortcut
- **THEN** the frame neither changes area nor toggles the inspector, and Escape closes only the open layer

### Requirement: What's New restores focus in the frame

What's New SHALL take focus when it opens and retain keyboard traversal until dismissed. Closing it SHALL restore focus by the shared frame rule, without changing any area, Settings section or inspector state. No new standalone shortcut or palette command SHALL open What's New.

#### Scenario: Close returns to New
- **WHEN** the player opens What's New from the visible rail and dismisses it by Close or Escape
- **THEN** focus returns to New and the previously visible workspace or Settings remains open

#### Scenario: The dialog keeps its keys and skips covered targets
- **WHEN** the overlay inspector is open behind What's New and the player presses Ctrl K, `?`, Tab or Escape
- **THEN** the first two keys do not open a second dialog, Tab remains inside What's New, and a fresh Escape closes only What's New and restores focus to New if eligible or the active inspector tab otherwise
