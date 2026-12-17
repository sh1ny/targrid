# Proposal

## Why

Two Windows artwork-install tests failed after ignoring an install result. The new assertions caught Windows error 5 at publication for Factory and Customs in separate local runs. They did not identify what held the folder open.

## What Changes

- Keep the first failure’s map, step and any OS error code in the install result. Record those details in the existing app diagnostics without paths or user names.
- Check install outcomes, expected ready maps and fixture resolution before using installed artwork in tests.
- Test rename refusal without timing, including atomic publication, continued access to earlier maps and reuse of cached downloads on an explicit retry.
- Show the latest failure in Settings > Diagnostics > Map inputs until a newer failure or app restart.
- Retry only a Windows publication rename refused with error 5 or 32, within a short, cancellable wait budget. Leave existing install messages, download rules, timeouts and other file operations unchanged. This is a standalone follow-up, not part of M14. Refs #246.

DECISION_MAKING: important

### Scope decisions

- **S1 (owner):** Requested cancellation, including shutdown, is not a failure. Keep any storage failure that happened first. Logging deliberate cancellation as a failure would obscure unexpected stops.
- **S2 (owner):** Show one in-memory failure line in Diagnostics as well as logging it. Console output alone is not normally visible in the installed app.
- **S3 (owner):** Check for an owned stage handle. If no fixable handle is found or refusals remain, retry just the Windows publication rename on error 5 or 32.

- **S4 (owner):** Keep the first real failure of each install. A later cleanup or lease-close error does not replace it; record cleanup if it is the first failure.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `prepared-map-packs`: Record runtime installation failures and briefly retry a refused Windows publication rename, without changing fallback behavior.

## Impact

Runtime artwork installer, store, application controller, the existing Map inputs diagnostics and offline tests. No roadmap, map pack or dependency changes.

## Release Notes

Settings > Diagnostics shows the last map artwork install failure, without personal file paths.

### Fixed

- Map artwork download failures now identify the affected map and any operating system error code in the diagnostic output.
- If Windows temporarily refuses to move a verified map into place, Targrid tries again briefly without downloading it again.
- Cancelling a map artwork install lets the current file operation finish before Targrid removes its unfinished files.
