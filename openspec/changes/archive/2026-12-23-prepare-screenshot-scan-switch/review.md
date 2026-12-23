# Review

## Metadata

- **Round:** 1
- **Prior round:** none
- **Reviewer:** Claude Opus 5.6 (`claude-opus-5-6`), separate context, read-only
- **Reviewed:** `proposal.md`, `design.md`, `test-map.md`, the ten `specs/*/spec.md` deltas and their canonical specs, the M15 section of `openspec/roadmap.md`, `openspec/architecture.md`, ADR-0011, ADR-0015, and the cited source and tests at 867fc9e plus the uncommitted planning files. This was a static review: no tests, analyzer or builds were run. The review covers 3a only.

## Findings

**What would an experienced operator set up here?** Three small things, and the design chooses all of them:

- Delete the recorder and leave the player's files alone.
- Listen once to the ordered intake stream that already exists.
- Read the operating system's own counter for timing.

I found no simpler standard solution that meets every requirement.

**What can we delete?**

- **Product code:** the whole recorder path, as listed. The adapter also loses its raw listener, and vision loses its capture-platform clock parameters. I found no recorder reference in `lib` that the removal list misses.
- **Must stay:** the literal `"recording":false`. The current reader rejects a v3 line without it (`tool/qualification/scan_latency_report.dart:162-163`).
- **Optional trims:** where two tests assert the same recorder absence, one is enough.
- **Unrequested work:** none found. The pending-byte observation is requested by the brief.

**Main checks**

- **D1 holds.** `_conclude` only adds recording work around `_finish`. Pending triggers are still retired in `_run`'s `finally` (`lib/application/scan_coordinator.dart:2468-2490,2831-2867`).
- **D2 fixes a real defect.** A raw listener that rebinds first lets the adapter stamp the old arrival with the new epoch (`lib/application/screenshot_intake.dart:268-311`, `lib/application/scan_input.dart:182-193`). The ordered event is suppressed by the revision check. By reading, I1 fails on main for the stated reason.
- **D3 keeps the time base.** The capture export is a plain `QueryPerformanceCounter` call (`windows/capture/capture.cpp:254-263`). A missing capture DLL still makes live scan unavailable, but at the coordinator's own capture open.
- **Deltas and numbers hold.** No canonical scenario was dropped from a MODIFIED requirement. The byte and memory examples are arithmetically correct.

### Critical (blocking)

None. I found no breach of the brief or specs, no harm by an in-scope actor, and no regression from main.

### Moderate

These are non-blocking notes. The generic citation rules set their severity, and none contradicts a decision.

- **M1: Incomplete citation in D2.** The design says a stale error never reaches its callback and cites `lib/application/scan_input.dart:148-159,225-253`. The error check is at `:162-165`, outside that range. The claim is true, so behaviour is unaffected.
- **M2: Binding appearance cites files outside this repository.** `design.md` points to Mastermind's `decisions.md` and `mockup.html`. I did not open either. The owner's decisions were supplied with the request, but the mockup was not, so I did not check agreement with it. The design restates the 3a rows, strings and layout, so the builder does not depend on the mockup for this step.

### Suggestions

These are non-blocking notes.

- **S1: One R2 count cannot survive the removal.** `test-map.md` R2 says to keep the same counts after deletion, including no pixel lend. The removal list deletes the fake's views and lend log. Only the capture, vision, release and publication counts can remain, and they are enough for the ordinary path.
- **S2: Some scenario titles describe retired behaviour.** "Recording on", "Recording turned on mid-scan" and "Recording stopped" now head scenarios about its absence. A later reader of the specs could be misled.
- **S3: Confirm reviewer independence.** The design requires an independent model family. The files I read do not name the design's author model. If it was a Claude model, this review does not meet that rule.

## Verdict

VERDICT: APPROVE

## Required Changes

None.

CHANGES_APPLIED: n/a

## Rebuttals

None.