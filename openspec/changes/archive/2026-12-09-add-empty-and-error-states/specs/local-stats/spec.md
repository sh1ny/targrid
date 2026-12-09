## ADDED Requirements

### Requirement: Stats says what is needed before totals appear
The Stats dialog SHALL distinguish an unknown mode, pending totals, no recorded activity, and a read that failed. It SHALL offer the next step in words without adding a tracking or retry control. A read failure SHALL keep "Stats could not be read." as its message and give the hint on a separate line. A failure SHALL NOT present an unknown total as zero or label a failed read as empty. Existing read, write and clear feedback lifetimes SHALL remain separate.

#### Scenario: Stats for a known mode with no activity
- **WHEN** Stats opens after a successful read of a mode with no stored raids or sales
- **THEN** the empty state says that no raids or flea sales have been counted and explains that Targrid counts them from the game logs

#### Scenario: Read failed before any totals loaded
- **WHEN** Stats opens for a known mode whose totals could not be read
- **THEN** it shows the read failure inline with a recovery hint instead of claiming there are no raids or sales

#### Scenario: Totals still loading
- **WHEN** Stats opens for a known mode before its first read finishes
- **THEN** it says the stats are loading and shows no empty-stats text or zero totals

#### Scenario: A later read fails
- **WHEN** a same-mode reread fails after totals loaded
- **THEN** the loaded totals stay visible with the read failure above them

#### Scenario: Mode changes before a read finishes
- **WHEN** the mode changes and a read for the previous mode returns
- **THEN** the previous mode's totals are no longer shown, and Stats waits for the current mode's read
