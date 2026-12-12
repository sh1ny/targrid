# Local progress delta

## ADDED Requirements

### Requirement: Named source migration preserves existing progress

The upgrade from ordinal to named source ranks SHALL run once in a transaction. It SHALL preserve every event, its canonical payload, its sequence and scope, and every readable cycle's revision and winning event IDs. A damaged rank SHALL remain distinguishable from either valid source. A cycle that was unreadable because of a damaged rank SHALL remain unavailable without affecting readable cycles.

#### Scenario: Upgrade and reopen an existing ledger
- **WHEN** a ledger with both source ranks, equal-time conflicts, explicit clears and multiple cycles is upgraded and opened again
- **THEN** the history and its order, the current winners and revisions, and the next history sequence agree with the old ledger, and the conversion is not run again

#### Scenario: Unknown or inconsistent stored rank
- **WHEN** an existing event's rank cannot be read as a known source under the old schema, or the source it reads as does not agree with its canonical payload
- **THEN** the upgrade retains the event and the evidence of damage, reads still report that cycle as unavailable, and other cycles retain their winners

#### Scenario: Old rank decodes to a known source
- **WHEN** an existing event's stored rank uses an unusual representation that the old schema reads as a known source and that source agrees with the payload
- **THEN** the upgrade retains that event under the same source name and preserves its place in the winner order

#### Scenario: Interrupted migration
- **WHEN** the upgrade fails before commit
- **THEN** the old schema and ledger remain intact, and a later successful upgrade starts from that unchanged data

## MODIFIED Requirements

### Requirement: Database upgrade preserves existing application behavior
Upgrading storage SHALL preserve settings, pins, activity, caches, statistics and their existing semantics. An upgrade from a schema without local progress SHALL add empty local-progress storage; an upgrade from a schema with local progress SHALL preserve it. A newer unsupported database SHALL still be refused without mutation. Upgrading SHALL NOT initiate progress ingestion or synchronization.

#### Scenario: Upgrade and reopen
- **WHEN** an existing database with user records and no local-progress storage is upgraded and reopened
- **THEN** existing records retain their values, and local progress starts empty

#### Scenario: Upgrade with recorded progress
- **WHEN** an existing database with user records and recorded local progress is upgraded and reopened
- **THEN** existing records and the recorded local progress are retained

#### Scenario: Newer database
- **WHEN** the database has a schema newer than the supported version
- **THEN** opening fails with the existing newer-database error and leaves its bytes unchanged
