# Proposal

## Why

M15 change 4 addresses missed items without introducing wrong answers. The offline scanner found all 23 single inspect windows in the 1.3.5.1 sample but refused four titles. Two have evidence worth using. The other two share their names with distinct catalog items. The owner judges play and first run at milestone close because this change does not switch inputs.

## What Changes

- Use evidence from the same clear title to resolve a close model number or a repeated model followed by an added name. Preserve ordinary matches, ambiguous duplicates and the live scanner.
- Check each result against the private samples and the labelled October captures. Keep provisional readings separate from owner-confirmed labels. Require the comparison before change 5.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `item-title-matching`: define the two narrow screenshot rules and retain the normal gates everywhere else.
- `screenshot-scan-input`: apply them only after the single-window check. Require per-case evidence for gains.

## Impact

Only the offline matcher, its adapter and qualification need changes. No new dependency, stored data, control or player text. Estimate including deletions: 4 tasks, 1 group, 0 new and 2 changed capabilities. Allow 12 KB of handwritten code, 17 KB of tests, 0 generated and 46 KB of planning, 75 KB total and about 24,000 pre-ship review tokens. The measured cases, test map and baseline procedure account for the larger planning share. Stop and report at 50% growth or a size limit.

## Decision Making

DECISION_MAKING: important
- **Source:** setting

### S1: Fix only supported screenshot misses

- **Choice:** Require a clear window and evidence for one identity. Leave the switch and player interaction to later changes.
- **Rejected:** Relaxing all margins can turn a correct refusal into wrong advice.
- **Reversal cost:** low
- **Important:** yes, binds the cutover criteria.
- **Chosen by:** user

## Release Notes

The Scanner still uses the same controls.

### Fixed

- Offline screenshot recognition can distinguish a clearly printed model number and recognise a rifle with an added name. Items with identical titles still need a choice.
