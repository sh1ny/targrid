# Integrated frame verification (3.1)

- The 63-test focused run included the bundled-font matrix in `test/ui/app_frame_test.dart`: 960 × 720, 1,081 × 720 and 1,920 × 1,080 in both themes, and 150% text at 1,081 × 720. It checked the formatted Pins count, keyboard reachability, all eight group-chip hit targets and chip text colours.
- The same run checked the counterpart Quests inspector, extract handoff, floor changes, Show filters, no-fit summary and the final tab labels in the sentence-case test.
- `openspec validate redesign-map-inspector --strict` and `mise run release-notes -- --check openspec/changes/redesign-map-inspector/proposal.md` passed. The owner performs the live-game and second-monitor checks at M13 close.
