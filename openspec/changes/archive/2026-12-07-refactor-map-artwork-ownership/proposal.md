# Give map artwork one owner

## Why

The runtime and pack tool derive the same artwork file list separately, and Map and Settings infer availability from different state. This is M13 change 2. Its offline tests prove that the refactor preserves the download and display behavior before the new app frame uses these interfaces.

## What Changes

- Use one pure module for each map's paths and expected hashes. The runtime plan, candidate and receipt checks, loader, and pack validator use it. The Pillow pixel check stays independent.
- Give the artwork module ownership of resolved generations, file leases, local artwork reads, and per-map status. Map asks whether it can draw a map; Settings reads the same status.
- Keep what Targrid downloads and its normal Map and Settings behavior unchanged. If a later saved-artwork check fails while a map is drawn, keep the map on screen and say in Settings that the previous map is still available. Leave cache policy, pack and receipt formats, marker refresh rules, and the app frame out of scope.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `runtime-map-artwork`: Specify the shared output contract and how Map and Settings agree on availability without changing player behavior.

## Impact

The change affects the prepared-pack loader, runtime generation checks, pack validator, Map controller, and Maps section in Settings. It changes no shipped map data, download pins, dependencies, or stored formats.

## Decision Making

DECISION_MAKING: important

Source: setting

### S1. Share the closure with the tool

- Choice: The pack validator uses the app's output closure. Pillow still checks PNG pixels independently.
- Rejected: Keep a second implementation of path and hash selection in the tool.
- Reversal cost: medium.
- Important: yes, sets the contract between the runtime and pack tool.
- Chosen by: user, December 5 architecture review.

### S2. Put availability in the artwork module

- Choice: The artwork module answers whether a map can be drawn. Map asks it and Settings reads its per-map status.
- Rejected: Keep Map as a separate authority for availability.
- Reversal cost: medium.
- Important: yes, sets the contract for later Map and Settings changes.
- Chosen by: user, December 5 architecture review.

### S3. Keep downloads and the UI unchanged

- Choice: Add offline tests for the existing behavior and leave download and UI changes out of this refactor.
- Rejected: Change the download flow or start the M13 frame here.
- Reversal cost: low.
- Important: yes, fixes the player-facing scope.
- Chosen by: user.

## Branch gate

The owner approved reusing the clean Orca branch `feat/refactor-map-artwork-ownership` as a workaround for sh1ny/specwright#258. Before creating this change, `HEAD`, `main`, and `origin/main` all resolved to `1b9474c138ac77f7948892f794ebeff22dda385e`; `origin/main...HEAD` was `0 0`. The pinned `sw` reported version `0.39.1`, interface 3. No new branch or bootstrap was needed.

## Release Notes

Map downloads and the Maps controls stay the same. If saved artwork fails a check while you have a map open, Maps in Settings says the previous map is still available.

### Changed

- Use the same artwork file checks in Targrid and the map pack tool.
