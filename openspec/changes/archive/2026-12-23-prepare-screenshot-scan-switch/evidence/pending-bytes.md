# Pending encoded byte measurement (I3)

Measured offline through `IntakeScanInput.pendingEncodedBytes` in `test/application/scan_input_test.dart` (`pending bytes exclude the active head` and `rebind drops only waiting bytes`), using synthetic in-memory fixtures and a blocked head consumer.

## Observed synthetic runs

| Case | Arrivals | Fixture sizes | Active head bytes | Observed pending high water | After head advances / rebind | After drain and close | Releases |
|---|---|---|---|---|---|---|---|
| 3 arrivals (drain) | 3 | 8 B, 3 B, 5 B | 8 B (head 1), then 3 B (head 2) | 8 B (`3 + 5`) | 5 B while head 2 runs | 0 B | All 3 released after drain |
| 3 arrivals (rebind) | 3 | 8 B, 3 B, 5 B | 8 B (head 1) | 8 B (`3 + 5`) | 0 B immediately on rebind; only head 1 remains withheld from cleanup | 0 B | Queued 2 released immediately; active head released on return |
| 10 arrivals (burst) | 10 | 10 × 1,024 B (1 KiB) | 1,024 B | 9,216 B (`9 × 1,024`) | 0 B after drain | 0 B | All 10 IDs delivered in order; all 10 released |
| 100 arrivals (burst) | 100 | 100 × 1,024 B (1 KiB) | 1,024 B | 101,376 B (`99 × 1,024`) | 0 B after drain | 0 B | All 100 IDs delivered in order; all 100 released |

## Ceiling projection (from Design Resource Bounds)

`IntakeScanInput.pendingEncodedBytes` sums `entry.bytes.lengthInBytes` over the waiting queue on demand. It measures encoded payload only, not process RSS, decoded pixel buffers, or a hard memory limit.

The watcher's default per-file size limit is 64 MiB (`lib/data/screenshot_directory_watcher.dart`), and the offline adapter imposes no queue count cap so that no arrival is silently dropped:

- **1 MiB inputs, 1 active head:** 10 arrivals leave 9 MiB pending; 100 arrivals leave 99 MiB pending.
- **64 MiB watcher ceiling, 1 active head:** 10 arrivals leave 576 MiB pending; 100 arrivals leave 6,336 MiB pending.
- **Decode and transfer (serial, one head):** up to 8192 per side and 24 Mi pixels (`lib/data/vision/vision_image.dart`), up to 96 MiB per packed BGRX image plus decoder and admission copy, with no decoded backlog.

## Note for step 3b

Pending encoded payload is **not bounded** in step 3a. Step 3b must review these measured figures and projections before wiring any live screenshot subscription into the app. If a live limit requires changing delivery behavior, stop and ask the owner.
