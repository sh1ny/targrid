# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| Artwork checks agree on the file inventory | Mixed artwork uses its authorized representations | `test/maps/artwork_output_closure_test.dart` | `lists vector parts, raster dependencies and one witness per source with admitted hashes` | green |
| Artwork checks agree on the file inventory | Candidate file inventory differs | `test/maps/runtime_artwork_prepare_test.dart`; `test/maps/map_preparation_qualification_test.dart` | `refuses incomplete or corrupted output and a mismatched scene or codec`; `promotion refuses an artwork inventory outside the map records` | green |
| Artwork checks agree on the file inventory | A compatible prior receipt uses older pins | `test/maps/runtime_artwork_store_test.dart` | `ignores staging and chooses current, earlier, or unavailable local art` | green |
| Artwork checks agree on the file inventory | An existing receipt is reopened | `test/maps/runtime_artwork_store_test.dart` | `reopens an unchanged receipt from the previous publisher without fetching` | green |
| Artwork checks agree on the file inventory | A saved receipt does not match its own map | `test/maps/runtime_artwork_store_test.dart`; `test/ui/runtime_artwork_settings_test.dart` | `refuses a resealed receipt whose outputs or substitutions exceed its map`; `reports a saved verification failure without losing an earlier download` | green |
| Map and Settings agree on usable artwork | Saved artwork opens without downloading again | `test/application/runtime_map_artwork_controller_test.dart`; `test/ui/runtime_artwork_settings_test.dart` | `an app restart resolves and renders the committed local map without any GET`; `a saved current map is available offline in Map and Settings` | green |
| Map and Settings agree on usable artwork | A replacement fails while an earlier map is displayed | `test/application/runtime_map_artwork_controller_test.dart`; `test/ui/runtime_artwork_settings_test.dart` | `rejecting an offered generation keeps the earlier bytes and retires only the offer`; `shows the previous map after a replacement fails` | green |
| Map and Settings agree on usable artwork | Metadata arrives before artwork | `test/application/app_services_refresh_test.dart`; `test/ui/runtime_artwork_settings_test.dart` | `first run without map artwork still refreshes marker data automatically and manually`; `unavailable viewport exposes no canvas markers or pins` | green |
| Map and Settings agree on usable artwork | Rechecking saved files fails while a map is drawn | `test/application/runtime_map_artwork_controller_test.dart`; `test/ui/runtime_artwork_settings_test.dart` | `a saved check with no verified replacement keeps the bound scene but refuses changed bytes`; `reports a previous map when saved verification finds no replacement` | green |
| Map and Settings agree on usable artwork | A rejected saved generation falls back to an earlier one | `test/ui/runtime_artwork_settings_test.dart` | `reports a saved verification failure without losing an earlier download` | green |

## 1. Record map artwork authority

- [x] 1.1 Record the closure and artwork owner in a new ADR extending ADR-0062 and ADR-0063. Update the architecture's module and ownership rows. Check that the ADR preserves existing download pins, byte formats, store writer and marker ownership.

## 2. Share artwork output checks

- [x] 2.1 Write small closure and sealed-receipt regressions before changing the implementation. Cover both SVG intermediates, compiled and uncompiled projections, raster dependencies, original and canonical PNGs, deduplicated witnesses, and missing, extra and incorrect outputs. Freeze a minimal receipt written by the previous publisher and prove same-release and earlier resolution. Run the new tests and record the failing assertions before implementing.
- [x] 2.2 Move path and hash selection into the pure closure, with C9 on its interface. Migrate the runtime plan, candidate verification, receipt verification, loader and tool. Keep the loader's drawable-path projection, the tool's frozen-input and reproduction checks and its independent Pillow proof. Document the original raster hash rule in the downloaded manifest writer (C5). Run the closure, plan, candidate, store and loader tests. Run the targeted pack qualification when the gaming check permits it, otherwise require the same check in hosted CI.

## 3. Own map leases and status

- [x] 3.1 Write held-offer and verification-failure tests first. Test that rejecting a replacement retires only the offer, a saved failure without replacement keeps the bound scene but refuses changed bytes, and a rejected generation with a verified fallback keeps the earlier-download label. Exercise lease and status transitions through the binding interface without a database or native decode. Use widget tests for the existing Maps copy, prompt, actions and available canvas. Record the red regression results before replacing the ownership path.
- [x] 3.2 Move the local namespace reader and bound and offered leases into the artwork module. Publish status with successful scene binding and keep old bytes through the handoff. Route Map availability and Settings through the same status, keeping marker refresh independent. Record C4, C7 and C8 on their owning interfaces. Run the artwork owner, Map controller, marker continuity and Settings widget tests; flip the mapped rows green only after their checks pass.

## 4. Verify the app and tool together

- [ ] 4.1 Run the download and install regressions for consent, availability before the rest of the queue finishes, request identities and resume without new requests. Run `mise run analyze`, `mise run test`, and `mise run maps:check` if the gaming check permits; otherwise record the reason and require the same checks from hosted CI. Keep C1, C2, C3, C6 and C10 in the spec. Record the commands and outcomes in the PR.

## Workflow follow-up

- Pass Claude pre-ship review before opening the PR.
- Wait for CI and answer review feedback. Archive on the PR branch, sync its spec and wait for CI on the archive head without merging it.
- Require release-mode reproduction in hosted CI. In a fresh worktree, `maps:check` must fill the verified cache before any cache-dependent qualification runs.