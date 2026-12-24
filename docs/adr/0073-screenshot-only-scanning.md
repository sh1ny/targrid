# ADR-0073: Scan items only from saved screenshots

- **Status:** Accepted in stages. The offline reader and strict v4 format apply in `prepare-screenshot-scan-reader`. Application changes take effect only when `change-scan-input-to-screenshots` merges.
- **Date:** 2026-12-24
- **Supersedes at cutover:** ADR-0010, ADR-0014, ADR-0015, ADR-0016, ADR-0019; partly supersedes ADR-0017 (`AcceptedScanSource` listener and consumed-report mark only) and ADR-0018 (`AcceptedScanSource.latest` and separate offered mark only)
- **Amends for screenshots:** ADR-0011, ADR-0012, ADR-0013, ADR-0020

## Context

Targrid enters this change scanning inspected items by installing a global mouse hook and scan hotkey in `blackgrid_capture.dll`, running targeted and fallback screen captures with settle waits, and gating the feature behind a live-scan switch. Map already reads stable files from the game's screenshot folder under `ScreenshotIntake` and its in-process read holds (ADR-0072). Reading the player's own saved screenshots removes global input hooks, desktop capture, hotkey registration, and capture settings from the application while keeping Map, found-in-raid evidence, selection, history, and correction rules intact.

Until cutover, Live scan, mouse and scan key remain the only application path. The app writes v3 and does not subscribe Scanner to screenshots. The offline reader implements pacing, the shared clock, lazy recognition, matching and strict v4 timing. The application behavior and consequences below describe the cutover.

## Decision at cutover

1. **No application route into retired input (C1).** After the atomic switch, Targrid scans only new, stable files from the watched screenshot folder through one app-scoped `ScreenshotScanner` subscribed before folder binding. No application entry point, argument, saved preference, or UI control may reach trigger coordination, a global hook, key registration, window inspection, or screen capture. Old `liveScan` and `scanHotkey` preferences are ignored silently and omitted on subsequent saves.
2. **Producer pacing and held full images (amends ADR-0012, ADR-0013).** `ScreenshotIntake` and its watcher wait before reading the next eligible file into memory while Scanner is draining the current arrival, keeping waiting basenames reserved against internal cleanup without buffering encoded bursts, spooling to disk, or discarding arrivals. Each arrival is decoded once into an owned full-resolution `VisionImage` and submitted to one warm vision worker started lazily on the first decodable screenshot. Matching resolves the current catalog snapshot at matching entry and uses the existing off-isolate title index and screenshot matching rules.
3. **One shared clock and one saved-time order (C4; partly supersedes ADR-0017, ADR-0018).** Admission, vision, matching, decision, and publication share one required run context (UTC wall clock, one running monotonic stopwatch, and the scan epoch reader). Raw QPC ticks remain private to native vision work inside the worker (reconciling ADR-0011: the worker reads Windows `QueryPerformanceCounter` directly without opening the capture DLL, keeping the warm worker, 1.5 s deadline, overrun contract, and 2 s close drain). `ScanDecisionFeed` receives each current `ScreenshotReport` synchronously and compares `(modifiedAtUtc, arrivalId)` across all outcomes (acceptances, refusals, and failures) for the life of the app run. Only a strictly newer pair may replace main evidence, change selection, advance `SessionScanState`, replace a correction offer, or record activity. Existing epoch, mode, catalog, selection ownership, FIR (ADR-0040), manual history, and correction rules stay in force.
4. **Strict v4 timing log (reconciles ADR-0020).** New completions write strict v4 JSONL lines (`v`, `utc`, `end`, `futureSave`, `ms`) measured from file save time to `received`, `vision`, `matching`, and `total` (decision for applied acceptances, publication for rejections and failures), with no overflow metadata or extra fields. Historical v2 and v3 lines remain readable in the offline latency report and are kept separate from v4 figures.
5. **No disk spool, recording, target retry, or worker respawn (C7).** Targrid does not spool screenshots to disk, record scan frames (existing `scan-frames` folders on disk remain untouched), run a second pass or targeted wait, or automatically respawn a lost vision worker.
6. **Staged deletion of inert remnants (C8).** Capture binaries (`blackgrid_capture.dll`, its hash sidecar, and CMake targets) stay packaged but unreachable from any application route until removed in part 4, and the disconnected `ScanCoordinator`, waits, triggers, and dormant test-only key types remain isolated for explicit-port tests until deleted in part 3. None of these remnants is a runtime fallback.

## Consequences after cutover

- Running Targrid installs no global mouse hook, registers no global hotkey, and performs no screen capture.
- A burst of screenshots stays bounded to one active encoded payload in Scanner without dropping files or letting internal cleanup move waiting candidates.
- Late older files cannot overwrite newer answers or explanations across rebinds, mode switches, or session changes.
- Parts 3 and 4 delete the remaining inert Dart coordinator/trigger code and native capture artifacts without changing application behavior.
