# Proposal

## Why

Two Windows artwork-install tests failed after ignoring an install result. An injected publication rename failure reproduces their symptoms, but neither failure recorded enough detail to establish its cause.

## What Changes

- Keep the affected map, failed step and any OS error code in the install result. Record those details in the existing app diagnostics without paths or user names.
- Check install outcomes, expected ready maps and fixture resolution before using installed artwork in tests.
- Test rename refusal without timing, including atomic publication, continued access to earlier maps and reuse of cached downloads on an explicit retry.
- Show the latest failure in Settings > Diagnostics > Map inputs until a newer failure or app restart. Leave existing install messages, download rules, timeouts and retry behavior unchanged. This is a standalone follow-up, not part of M14. Refs #246.

DECISION_MAKING: important

### Scope decisions

- **S1 (owner):** Requested cancellation, including shutdown, is not a failure. Keep any storage failure that happened first. Logging deliberate cancellation as a failure would obscure unexpected stops.
- **S2 (owner):** Show one in-memory failure line in Diagnostics as well as logging it. Console output alone is not normally visible in the installed app.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `prepared-map-packs`: Record runtime installation failures without changing installation or fallback behavior.

## Impact

Runtime artwork installer, store, application controller, the existing Map inputs diagnostics and offline tests. No roadmap, map pack or dependency changes.

## Release Notes

Settings > Diagnostics shows the last map artwork install failure, without personal file paths.

### Fixed

- Map artwork download failures now identify the affected map and any operating system error code in the diagnostic output.
