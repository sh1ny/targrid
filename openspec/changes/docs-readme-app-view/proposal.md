# Proposal

## Why

The README opens with an obsolete two-area screenshot. The first steps still describe item search rather than the command palette and leave out Quests.

## What Changes

- Describe the M13 and M14 controls shipped in v0.13.0, including the Map inspector, Scanner and Quests.
- Remove the obsolete preview from the page. Check developer instructions and links against the repository and keep the release recovery instructions intact.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. This change documents existing behavior.

## Impact

Only README.md changes outside the planning files. No runtime, build or release behavior changes.

## Decision Making

DECISION_MAKING: important
- **Source:** openspec/specwright.yaml

### S1: Omit the old preview

- **Choice:** Keep the image file available at its original path but remove the preview.
- **Rejected:** A caption about the old name leaves the wrong navigation on display.
- **Reversal cost:** low
- **Important:** no, a current owner capture can be added independently.
- **Chosen by:** agent

## Release Notes

The README explains how to use the three areas in Targrid v0.13.0.

### Fixed

- Corrected the README instructions for finding items and using the Map inspector after the navigation update in #264.
