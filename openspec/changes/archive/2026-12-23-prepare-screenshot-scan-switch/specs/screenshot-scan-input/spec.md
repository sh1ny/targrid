# Spec Delta

## MODIFIED Requirements

### Requirement: Ordered held input

The adapter SHALL subscribe before binding and consume every current arrival once in the same event order as binding changes without replay, retaining each read synchronously until completion or abandonment. Each delivery SHALL have a distinct ID and the original file modification time. Closed or replaced bindings SHALL NOT publish late results or errors.

#### Scenario: Equal saves and late completion
- **WHEN** two paths with equal time and content arrive in path order and a later scan supplies an older file while the first consumer is blocked
- **THEN** all three remain protected and complete in that delivery order with distinct IDs and unchanged times, without waiting for scan end or replaying at resubscription

#### Scenario: Failure and rebind
- **WHEN** one consumer fails, the next blocks and the folder changes with a third queued
- **THEN** the first releases its hold, the queued read releases without decoding and the active read remains protected until it finishes without publishing, independent of other readers

#### Scenario: Another listener changes folders during delivery
- **WHEN** an earlier raw arrival listener switches folders before intake can issue the ordered arrival event
- **THEN** the adapter neither retains nor decodes that stale arrival, emits no result or error for it and accepts the first new arrival with no gap in IDs

#### Scenario: Close during a failed read
- **WHEN** the adapter closes with a consumer running and another arrival queued, and the consumer then throws
- **THEN** the queued hold releases without a decode, the active hold releases when the consumer ends, close drains and no late error or result reaches the caller

## ADDED Requirements

### Requirement: Pending encoded byte measurement

Offline qualification SHALL measure the encoded payload waiting behind the active arrival separately from the active input, without copying, discarding or reordering arrivals. It SHALL distinguish pending bytes from total process memory.

#### Scenario: A burst waits for the reader
- **WHEN** an 8-byte head blocks while two more arrivals of 3 and 5 bytes wait
- **THEN** the measurement shows 8 pending bytes in addition to the 8 active bytes, then 5 pending while the second runs and zero after drain

#### Scenario: A folder change discards pending work
- **WHEN** the folder changes while the same two arrivals wait
- **THEN** the old queue contributes zero pending bytes immediately and the active input stays protected until its consumer settles
