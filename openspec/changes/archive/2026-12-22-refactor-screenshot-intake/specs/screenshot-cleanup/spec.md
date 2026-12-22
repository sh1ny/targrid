# Spec Delta

## ADDED Requirements

### Requirement: Active reads exclude recycling

Before each dispatch cleanup SHALL exclude files held by Targrid readers from the final picked batch, count them as not moved and continue without retry. Intake SHALL prevent overlapping reads of names submitted for recycling until that call settles. Holds SHALL last through the last reader's release, including across folder changes, but not across restarts.

#### Scenario: Readers outlast selection
- **WHEN** two readers hold a candidate during the raid claim, the folder is rebound and only one releases before dispatch
- **THEN** cleanup skips that file, reports one not moved and submits the other eligible files only

#### Scenario: No movable files
- **WHEN** the only candidate is being read during dispatch
- **THEN** cleanup reports one not moved without sending an empty batch or retrying after release

#### Scenario: Move already pending
- **WHEN** a read targets a submitted name before the recycle reply, including after a timeout and cancellation request
- **THEN** no read starts on that file until the original call settles, after which a remaining file can be read, and the refused read leaves the screenshot input status unchanged

#### Scenario: Read ends in failure
- **WHEN** a watched or explicit read fails or is discarded and no reader retains the file
- **THEN** the next eligible cleanup can submit it
