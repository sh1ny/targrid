# 0068 - One progress reader for the applied mode

- Status: accepted
- Date: 2026-12-12 (change `refactor-progress-reader`)
- Source: owner-approved M14 scope and reviewed design D1–D3
- Extends: ADR-0041
- Supersedes: ADR-0046 D1 only where `ProgressAuthority` owns the mode subscription and read loop

## Context and problem

Advice and Manual each read the active wipe through the same progress queue. They follow different mode signals and order requests separately. The quest list needs the recorded values and corrected catalog for one applied mode without adding a third reader. The ledger also stores an enum ordinal in its index even though the canonical event already names its source.

## Decision

- `ProgressReader` follows `catalog.mode` and owns the read loop. It reads through the queue in ADR-0044. It publishes only matching mode and wipe results and pairs the winners with that mode's catalog publication. `ProgressAuthority` exposes the same advice status and facts without reading the store itself.
- Advice, timers and spoken reminders still use raw facts. Quest consumers use the corrected catalog and joined task-state winners under ADR-0057. The join does not move objective records or change stored events. Manual keeps validation, write fences and action feedback. A Manual-only refresh does not change the advice status or facts.
- Schema 13 stores `manual` or `log` in the indexed source field. The winner order stays occurrence time, source precedence, device ID, then event ID. Log ranks higher than manual at an equal time. The upgrade converts the index in one transaction without changing canonical payloads, revisions, sequence numbers or references. A rank that failed validation before still fails in that scope.

## Rejected alternatives

- Keep two read loops or make each consumer pair progress with the catalog. Both put mode, wipe and ordering checks back in every caller.
- Rebuild heads or infer an indexed rank from the payload during upgrade. A format conversion must not hide a disagreement that previously made a wipe unreadable.

## Consequences

The applied mode, unavailable and loading rules, event format and winner order stay in force. The ledger conversion copies the existing event table once. It requires temporary disk space proportional to that table, not a Dart copy of its history. No later quest view, availability rule or summary is introduced by this decision.
