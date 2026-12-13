# Trader portrait download check

On 2026-12-13, the gaming check confirmed no game was running before building and launching Targrid. A temporary Windows debug entry opened the Quests Tree in Seasonal mode and skipped the first-run artwork prompt. It used a temporary profile and logged outcomes from the production catalog, picture cache and badge. This was not a normal startup check. The earlier startup stopped at the artwork prompt and made no portrait requests.

All 11 trader portraits returned HTTP 200 on the first request, were stored at the byte sizes below and appeared in the Quests toolbar. No portrait was refused. The largest was 22,614 bytes; the 256 KiB cap, host and headers stayed unchanged.

| Trader | Result | Bytes |
|---|---|---:|
| Prapor | Loaded | 4,020 |
| Therapist | Loaded | 4,270 |
| Fence | Loaded | 998 |
| Skier | Loaded | 4,014 |
| Peacekeeper | Loaded | 3,500 |
| Mechanic | Loaded | 4,408 |
| Ragman | Loaded | 4,506 |
| Jaeger | Loaded | 4,310 |
| Lightkeeper | Loaded | 3,242 |
| BTR Driver | Loaded | 20,736 |
| Ref | Loaded | 22,614 |

Only the app made requests. After the check, the app was confirmed closed and the temporary entry, build and profile were removed. The real profile database was not opened. No image is shipped or committed.
