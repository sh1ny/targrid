# ADR-0072: Coordinate screenshot reads and cleanup in process

- **Status:** Accepted
- **Date:** 2026-12-22
- **Supersedes:** ADR-0049's uncoordinated read/cleanup clause only

## Context

Screenshot cleanup lists the folder and recycles game screenshots after a raid ends. Without in-process coordination, cleanup can move a file while Targrid is reading it, and a read can start on a file that cleanup already submitted to the recycle port.

## Decision

One app-scoped screenshot intake owns an in-memory coordination set keyed by case-folded game basename on Windows and exact basename elsewhere. Each entry holds either a positive reader count or a moving marker.

Read holds coordinate Targrid only, with no staging, file lock, or durable hold. Both watched and explicit reads acquire a hold before the stability wait, keep it through synchronous delivery, and release it once on every exit path, including failures and stale completions. A listener that continues asynchronously may call `retain()` during synchronous delivery for a separately releasable count. Rebinding does not clear live entries.

After the durable raid claim and normal dispatch gates, cleanup synchronously excludes held names from each slice of at most 64 names, counts them as not moved, marks the remaining names moving, and calls the recycle port without yielding. Empty slices are skipped without retry. A moving marker clears only when the original recycle call settles or throws synchronously, never on a timeout wrapper, cancellation request, or controller disposal. While a name is moving, a manual read returns not-ready without changing screenshot input status, and watch scans leave the file eligible for a later pass.

All other ADR-0049 rules remain in force, including accepted concurrent same-name replacement risk, junction behavior, and no file-identity locking or staging.

## Consequences

Targrid does not recycle a screenshot it is reading and does not start reading a screenshot already submitted to the recycle port. Holds do not survive process exit and do not block external programs. Keying by basename can briefly block an identically named file in another folder during a rebind. A recycle call that never settles keeps at most one batch of up to 64 names excluded until exit.
