# 0069 - Cache catalog pictures together

- Status: accepted
- Date: 2026-12-13 (M14 change `extend-picture-cache`)
- Source: owner-approved Specwright design D1–D4
- Amends: [ADR-0022](0022-item-icons-runtime-cache.md), for picture kinds, the shared connection pause, storage identity, request slots and the disk budget

## Context and problem

The Quests list needs trader portraits and quest pictures. The existing trader and task datasets contain the links. A second cache or host is not needed, and opening Quests must not force existing item icons out of the cache.

## Decision

- Retain `imageLink` for traders and `taskImageLink` for quests in the applied mode's catalog. All picture links come from that catalog, pass the same `https://assets.tarkov.dev` check, and use the exact accepted link. Do not derive URLs from IDs or use local correction data as a picture source. The cache matches kind, ID and link before serving a file.
- Keep one cache under the existing `item-icons` directory. Schema 14 moves metadata to a table keyed by kind and record ID in one transaction. Existing item files and filenames stay in place. New filenames include a kind prefix before the ID and byte hashes. The startup sweep checks each kind's filename form.
- All kinds use ADR-0022's on-show leases, 256 KiB body limit, redirect ban, 15-second deadline, 30-day revalidation and per-link failure wait. They share four FIFO request slots. An item response frees its slot on response as before. A non-item response carrying bytes keeps its slot until storage finishes, so queued file writes cannot accumulate non-item bodies. Do not unify these two slot lifetimes.
- A connection failure before headers pauses new picture GETs for 60 seconds in this app run. Sent requests can finish. Skipped requests get no per-link wait and do not retry without a new show. Other download and local failures do not pause unrelated links.
- All kinds share one 64 MiB recorded-file budget. Item icon writes evict non-item pictures first. Non-item writes use only the space left by item icons and held pictures; they may evict unheld non-item pictures, least recently shown first. A non-item body that cannot fit leaves stored files alone and sets the per-link wait. Evicting a non-item file does not clear an active wait.

## Consequences

Item icon filenames, installed bytes, validators and existing fallback stay usable. This change adds no screen that displays a portrait or quest picture. The change that first displays new picture kinds updates the credits and rights notice; no game artwork is bundled.
