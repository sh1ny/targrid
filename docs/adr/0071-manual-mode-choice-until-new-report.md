# ADR-0071: Manual mode choice lasts until a new report

- **Status:** Accepted
- **Date:** 2026-12-16
- **Supersedes:** ADR-0031 D6's log-first precedence clause only

## Context

A report in the newest game log kept winning over a later manual pick even after the game closed. Rereading that report is not new information.

## Decision

Save the manual mode and its UTC pick time together. The game replaces the choice only with a recognized application mode record that is newer than the pick. For historical reads, compare the record's timestamp to the pick time; ties keep the pick. In the running app, a complete record beyond the pick's file-end bookmark in the same verified application input also qualifies. Do not infer this from read order or a batch's live flag. If the input is lost, replaced or replayed, do not reuse its append proof.

Do not save log reports to preferences. Keep the active mode through log loss for this run. On restart without a readable report that supersedes the choice, use the saved mode. An undated old preference or imported preference is a fallback behind log reports. **Use game log** clears the saved choice and uses the last report in this run, or Unknown if there was none.

## Consequences

The active mode still drives the catalog and its consumers, including the displayed scav cooldown. Quest events, raids, sales and cooldown starts use their own log session or raid mode; a choice does not rewrite it. A clock correction between runs can make a report's actual order ambiguous; use the recorded time, without guessing from file discovery time.
