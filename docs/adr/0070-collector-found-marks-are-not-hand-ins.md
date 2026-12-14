# 0070 - Collector found marks are not hand-ins

- Status: accepted
- Date: 2026-12-14 (M14 change `add-quest-progress-details`)
- Source: owner-approved design D2 and reviewed storage contract
- Extends: ADR-0041

## Context and problem

The catalog lists the items Collector needs. Targrid has no record of finding them, and task logs do not record individual hand-ins. The player can mark each item found in Progress. Marking an objective complete instead would make advice treat that item need as satisfied and could tell the player to sell it.

## Decision

- Use the existing ledger and the named v1 target `collectorItem` / `<item ID>` / `found`. Accept only manual Boolean or manual unset. The mark belongs to the item's tarkov.dev ID and the existing mode and wipe. It does not belong to an objective ID.
- The mark changes neither task state nor objective count or completion. It does not feed item advice or act as inventory. Progress can separately count a recorded complete hand-in as found without saving a mark.
- Use the existing manual write queue, mode and wipe fence, and guarded Undo and Redo. Progress creates at most one first wipe action at a time across Collector and Lightkeeper. Use the same readback before either control can act in the new wipe.
- As with ADR-0059, an older reader must reject any affected wipe rather than skipping unfamiliar events. Undo adds a compensating event; it does not restore downgrade compatibility.

## Consequences

Existing wipes work without a database migration. A saved Collector mark makes that wipe unreadable to older versions, even after Undo. Reopen it in a version that supports the new register; no history is deleted. This trade-off avoids a second store with separate scope, undo and replay rules.
