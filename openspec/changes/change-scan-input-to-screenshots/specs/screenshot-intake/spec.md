# Spec Delta

## ADDED Requirements

### Requirement: Wait before reading another picture

With Scanner attached, the automatic reader SHALL wait before reading the next eligible file into memory until Scanner finishes the previous delivery. It SHALL preserve the order, stable-file rules and per-reader holds, protecting waiting candidates against internal cleanup. It SHALL NOT keep encoded arrivals waiting behind the active scan. Neither an explicit read nor Map panel processing SHALL start a second Scanner read.

#### Scenario: Burst during a slow answer
- **WHEN** the first of 100 distinct stable files blocks in Scanner and cleanup selects the rest
- **THEN** no later payload is read for automatic delivery while blocked, none of those candidates is recycled, all 100 arrive once in order after release, and Map still chooses only its newest eligible evidence per scan

#### Scenario: Invalidation during a wait
- **WHEN** a folder is replaced with an active scan and more eligible files still on disk
- **THEN** no waiting file from the old binding is read, its unused holds release, the active reader keeps its hold to settlement, and the next binding establishes its own baseline

#### Scenario: File disappears while waiting
- **WHEN** the next candidate vanishes externally and a later one is stable
- **THEN** nothing is fabricated for the missing file and the later one still arrives
