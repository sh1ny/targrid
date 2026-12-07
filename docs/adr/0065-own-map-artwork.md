# 0065 - Give map artwork one owner

- Status: accepted
- Date: 2026-12-07
- Change: `refactor-map-artwork-ownership` (M13)
- Extends: [ADR-0062](0062-install-verified-map-artwork-on-the-player-pc.md) and [ADR-0063](0063-ship-map-download-plans-not-artwork.md).

## Context

The runtime and pack tool derived artwork paths and hashes separately. Map inferred availability from the bound record while Settings read the artwork controller's last resolution. The controller inferred which generation to retain by watching Map notifications.

## Decision

- One pure Dart module derives each map's output paths and expected hashes. The release plan, runtime candidate and receipt checks, metadata loader and pack validator use it. Canonical hashes apply only to tiles and witnesses made from admitted canonical PNGs. The independent Pillow proof still checks pixels. An earlier installed map is checked against its own compatible receipt before comparison with the current release.
- The artwork module owns bound and offered generations, their leases, and local artwork reads. Map owns scene demand and reports when it has bound an offer, before it notifies listeners. The old generation keeps its lease until the handoff completes. Generation-specific asset keys never fall back to bundled bytes.
- Map and Settings read the artwork module's per-map status. A saved verification failure with no verified replacement keeps the already drawn scene and tells the player what failed. New reads still check the file hash. If a separate earlier generation verifies, Settings shows it as an earlier download and reports any rejected files separately.

## Consequences

Targrid keeps the existing download pins, file formats, one profile writer, and current-then-earlier resolution order. Marker refresh still uses metadata independently of the artwork. Map retains its existing viewport, floors and scene fencing.
