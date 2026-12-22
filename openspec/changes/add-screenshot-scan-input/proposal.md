# Proposal

## Why

M15 needs to prove that a saved screenshot identifies one inspected item before replacing live scanning. The current matcher can choose one of several windows.

## What Changes

- Deliver ordered screenshot arrivals and local fixtures through one owned-image interface. Protect each read from cleanup.
- Check the whole image for one intact inspect window before ranking its title. Distinguish several windows, incomplete titles, name ties and decoding failures.
- Compare results offline without changing the app's input, decisions or UI. Commit generated pictures only.
- Record the owner's four-change sequence in the roadmap. Build this change only after `refactor-screenshot-intake` merges.

## Capabilities

### New Capabilities

- `screenshot-scan-input`: ordered image delivery, full-frame item recognition and offline comparison.

### Modified Capabilities

- `inspection-recognition`: limit the existing per-peak full-client rule to requests without the screenshot policy. Live behavior stays unchanged.

## Impact

The new adapter uses the existing vision worker and matcher. Qualification gains a local folder source. No new dependency, persistent data or player setting. Estimate: 11 tasks in 3 groups, one new capability and one modified. Of 290 KB, allow 100 KB for code, 125 KB for tests, zero generated files and 65 KB for planning. Estimate 85,000 review tokens. Stop and revisit at 50 percent growth.

## Decision Making

DECISION_MAKING: important
- **Source:** `openspec/specwright.yaml`

### S1: Prove input before changing play

- **Choice:** Land offline input first, fix missed items next, switch inputs third and read standing fourth.
- **Rejected:** A single large cutover exceeds the review limits and prevents independent checks.
- **Reversal cost:** medium
- **Important:** yes, binds the following changes.
- **Chosen by:** user

## Release Notes

The Scanner still uses the current controls.

### Added

- Offline checks can now read full screenshots and reject competing item windows before choosing an item.
