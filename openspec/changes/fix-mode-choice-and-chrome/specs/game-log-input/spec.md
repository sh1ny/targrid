## ADDED Requirements

### Requirement: A new game mode report replaces a manual choice
A saved manual mode SHALL take precedence until a recognized application mode record is demonstrably appended after the choice in the running app or has a strictly later timestamp. Rereading older records SHALL NOT undo a choice. Reports SHALL NOT write preferences. Log loss SHALL keep the current mode in memory; on restart without a readable report, the saved mode SHALL be the fallback. The chip and Map diagnostics SHALL identify the source. Log-event attribution SHALL remain independent.

#### Scenario: Another record repeats the reported mode
- **GIVEN** the game last reported PvP and the player then chose Seasonal
- **WHEN** another PvP record is appended after the choice on the continuously followed input, even if its timestamp is not later
- **THEN** the app switches back to PvP and identifies it as detected from logs

#### Scenario: Earlier records are read again
- **GIVEN** the game last reported PvP and the player then chose Seasonal
- **WHEN** startup, rescan, rebind or retry reads that earlier record again
- **THEN** the app stays on Seasonal, even if the earlier record was not read before the choice

#### Scenario: Equal timestamps without append proof
- **GIVEN** the saved choice and a historical report have the same timestamp
- **WHEN** startup or replay reads the report
- **THEN** the saved choice stays active

#### Scenario: A new report is first read after restart
- **GIVEN** the player chose Seasonal and closed the app
- **WHEN** the app starts and reads a PvP mode record with a later timestamp than the saved choice
- **THEN** the app uses PvP, not Seasonal, without writing the report to preferences

#### Scenario: The next session has no recognized mode yet
- **GIVEN** a new PvP report replaced a manual Seasonal choice
- **WHEN** the current log disappears, becomes unreadable, or a new folder has no recognized mode record
- **THEN** the running app stays on PvP; if it restarts without a readable report, it uses the saved Seasonal choice

#### Scenario: An existing preference has no choice time
- **GIVEN** a setting from an older version or legacy import has Seasonal without a timestamp
- **WHEN** the app has a recognized PvP report
- **THEN** the app uses PvP while Seasonal remains its saved fallback

#### Scenario: Report arrives while a choice is saving
- **GIVEN** the player chose Seasonal and its save is still pending
- **WHEN** a recognized PvP report is appended after the choice and the choice save succeeds
- **THEN** PvP is effective and Seasonal remains the saved mode; the report did not write preferences

#### Scenario: Two appended reports have reversed timestamps
- **GIVEN** a manual Seasonal choice
- **WHEN** one scan reads an appended PvE report followed by an appended PvP report with an earlier timestamp
- **THEN** the app uses PvP

#### Scenario: A failed edit leaves the previous choice's append evidence intact
- **GIVEN** Seasonal is the saved choice and a later PvE choice fails to save
- **WHEN** the game appends a PvP mode report with a timestamp no later than the Seasonal choice
- **THEN** the app uses PvP

#### Scenario: Log events arrive while a different mode is chosen
- **GIVEN** the app shows manually chosen Seasonal while the log session reports PvP
- **WHEN** task, raid and flea sale records are read for that session
- **THEN** the corresponding history is attributed to PvP, not Seasonal
