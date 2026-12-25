# Spec Delta

## MODIFIED Requirements

### Requirement: Timing log is bounded and never blocks scanning
Log writes SHALL run asynchronously, one at a time and in scan order. At most 32 lines SHALL wait to be written. Further lines SHALL be dropped and counted in memory. The next written v3 line SHALL carry this count; a v4 line SHALL NOT include it. Before a write would grow the file past 1 MiB, it SHALL be renamed to `scan-timings.1.jsonl`, replacing any earlier one. A failed write SHALL make the log status `unavailable` with the error, and scanning SHALL go on.

#### Scenario: Rotation
- **WHEN** the log file holds 1 MiB minus 10 bytes and a 200-byte line is written
- **THEN** the old file is now `scan-timings.1.jsonl`, and `scan-timings.jsonl` holds only the new line

#### Scenario: Disk stalled
- **WHEN** a write does not complete while 40 more scans end
- **THEN** 32 lines wait, 8 are dropped, and the count is 8 without adding fields to the next v4 line

#### Scenario: Log folder not writable
- **WHEN** the log file cannot be opened for writing
- **THEN** the log status is `unavailable` with the error, and the scan still publishes its evidence
