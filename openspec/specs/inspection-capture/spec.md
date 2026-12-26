# inspection-capture Specification

## Purpose

Keep window acquisition and the native capture interface out of the product. Scanner reads owned screenshot images.

## Requirements

### Requirement: No window acquisition
Targrid SHALL NOT inspect the game window, acquire pixels from a screen or window, open the game process, read or write its memory, inject input or load a capture library. No Windows build target SHALL provide this capability.

#### Scenario: Saved images only
- **WHEN** the offline audit examines the product sources and Windows build
- **THEN** it finds the saved image path and no window capture implementation, capture target or library loader

#### Scenario: Acquisition returns outside the application entry graph
- **WHEN** an unused product source contains a desktop pixel copy or a lookup of the retired capture library
- **THEN** the audit fails and identifies the file
