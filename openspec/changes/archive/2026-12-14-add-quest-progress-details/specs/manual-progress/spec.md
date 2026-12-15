# Spec Delta

## ADDED Requirements

### Requirement: Collector found marks use guarded manual entries

Progress SHALL accept manual Boolean found marks only for listed Collector items in the mode and wipe shown. Only the last row with a saved change since opening SHALL offer guarded Undo or Redo of that change. Edits and compensation SHALL await readback. A failed operation SHALL leave the previous saved value and report why.

#### Scenario: Mark, unmark and compensate
- **WHEN** the player marks a listed item, unmarks it, undoes the unmark and redoes it
- **THEN** the found value follows the four saved action results, with the readback required before the next action is offered
- **AND** no objective or task record changes

#### Scenario: Mark survives restart and stays in its scope
- **WHEN** the player saves a mark, changes modes or starts a different wipe, and later reopens the original wipe
- **THEN** only the original wipe shows the mark

#### Scenario: First mark creates the wipe
- **WHEN** the mode has no wipe, one mark is waiting to be saved and the player activates another row
- **THEN** the other row stays focusable but queues nothing until the new wipe is read back, after which it can be marked in that wipe

#### Scenario: Only one Progress action can create the first wipe
- **WHEN** the mode has no wipe and either a Collector mark or a Lightkeeper access edit is pending
- **THEN** Progress does not offer or queue a second write from the other control until the first action finishes and any new wipe is read back
- **AND** after a failed action, the other control can be used once the current scope is known again

#### Scenario: An edit or Undo is stale
- **WHEN** the shown scope is stale, a refreshed catalog no longer lists the item, or a newer mark replaces the shown winner before compensation
- **THEN** the action appends nothing; a same-scope winner conflict is reported through the existing guarded Undo behavior

#### Scenario: Marking fails
- **WHEN** the store fails to save or compensate a Collector mark in the current wipe
- **THEN** the row explains the failure and leaves the previous checkbox and count unchanged
