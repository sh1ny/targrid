# Proposal

## Why

Map needs one recent position. A reader that needs every screenshot cannot reconstruct a burst from that position. Cleanup also has no way to tell whether Targrid is reading a file it selected.

## What Changes

Give one intake module responsibility for the folder, stable reads, ordered delivery and coordination with cleanup. Keep newest-only selection in Map. Qualify ADR-0049 through a narrow successor during apply.

## Capabilities

### New Capabilities

- `screenshot-intake`: publish stable arrivals once in order, independently of Map and manual reads.

### Modified Capabilities

- `screenshot-cleanup`: exclude active reads from recycling and prevent reads during a move.

## Impact

Dart folder adapters, application composition, Map and cleanup controllers, offline tests and architecture index. No new dependency, native protocol, migration, controls or Scanner behavior.

## Decision Making

DECISION_MAKING: important
- **Source:** openspec/specwright.yaml

### S1: Separate intake from its consumers

- **Choice:** M15 change 2 only. Coordinate within Targrid, without filesystem locks.
- **Rejected:** Move Scanner now. That would couple this refactor to a new input and recognition workflow.
- **Reversal cost:** medium
- **Important:** yes, binds the next change.
- **Chosen by:** user

## Release Notes

Map still uses the newest screenshot.

### Changed

- Screenshot cleanup leaves files alone while Targrid reads them.
