## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| New mode report | Another record repeats the reported mode | `test/application/map_session_controller_test.dart` | Manual Seasonal survives old PvP and yields to a same-mode append | red |
| New mode report | Earlier records are read again | same | Rebind and retry cannot replace a newer saved choice | red |
| New mode report | Equal timestamps without append proof | same | Historical timestamp ties preserve the choice | red |
| New mode report | A new report is first read after restart | same | Startup applies a report later than the saved pick without writing it | red |
| New mode report | The next session has no recognized mode yet | same | Log loss retains the running mode; restart falls back to the saved choice | red |
| New mode report | An existing preference has no choice time | same | Undated preferences and import remain fallbacks | red |
| New mode report | Report arrives while a choice is saving | same | An append read during the save wins once the choice commits | red |
| New mode report | Two appended reports have reversed timestamps | same | Current report follows application byte order | red |
| New mode report | A failed edit leaves the previous choice's append evidence intact | same | Failed save preserves the first pick's append proof | red |
| New mode report | Log events arrive while a different mode is chosen | `test/application/app_services_test.dart` | Conflicting displayed mode does not redirect task, raid or sale history | red |
| Timer chip | All three timers are visible | `test/ui/real_fonts_layout_test.dart` | Clock insets and baselines with all three timers | red |
| Timer chip | A full timer chip does not fit | same | Compact clock insets agree with measured fit | red |
| Popup menus | Open the mode menu | same | Mode menu opens beneath its chip and marks the active mode | red |
| Popup menus | Use game log with a report | `test/ui/settings_page_shell_test.dart` | Top bar clears a saved pick with a known log mode | red |
| Popup menus | Use game log without a report | same | Top bar clears a saved pick without a known log mode | red |
| Popup menus | Dismiss or use a Quests popup | `test/ui/quests/quest_list_view_test.dart` | Ember popup dismisses without change and still applies selection | red |
| Settings sidebar | Scroll to another section | `test/ui/settings_page_shell_test.dart` | Scrolling updates selected semantics without taking focus | red |
| Settings sidebar | Keyboard focus scrolls to another section | same | Keyboard content scroll updates highlight when the title reaches the top | red |
| Settings sidebar | Return to the top | same | General becomes selected again at the top | red |
| Settings sidebar | Choose a section near the bottom | same | Shortcuts and Diagnostics remain selected at clamped positions | red |
| General mode | Make a choice after detection | same | General applies a manual pick even with a known log mode | red |
| General mode | A later report replaces the choice | same | General and top bar follow a newer report | red |
| General mode | General uses an available report | same | General clears a saved pick with a known log mode | red |
| General mode | General uses the game log without a report | same | General clears a saved pick without a known log mode | red |
| General mode | Mode report arrives while the catalog is still loading | same | General does not report a save failure after a log mode transition | red |
| Scav cooldown | Counting down | `test/domain/raid_timers_test.dart` | Countdown uses matching start and length | green |
| Scav cooldown | Ready | same | Ready after the cooldown elapses | green |
| Scav cooldown | Reputation changed while counting | `test/application/raid_timers_controller_test.dart` | Fence reputation recomputes cooldown | green |
| Scav cooldown | Mode switched | same | Active mode selects its own cooldown start | green |
| Scav cooldown | Mode from the logs | same | Log-detected mode drives the scav entry | green |
| Scav cooldown | No mode known | `test/domain/raid_timers_test.dart` | Unknown mode has no cooldown calculation | green |

## 1. Mode choice and log evidence

- [ ] 1.1 Record the ADR amending the precedence clause of ADR-0031 D6 and index it in architecture (C2). Confirm A1 in the existing log-time parser and deterministic replay fixtures.
- [ ] 1.2 Reproduce the old PvP/Seasonal precedence bug in the existing session-controller test before production edits. Capture the failing assertion; add ordering, preference codec, legacy import, retained mode, save-race and conflicting-history tests from the map.
- [ ] 1.3 Save mode and submission time together, disclose the effective source, consume one current application report with replay and append provenance, and keep quest, raid and sale writes independent (C1). Update the mode statements in README and the Map diagnostics; run the focused session, persistence, lifecycle, history and cooldown tests.

## 2. Popup menus and raid timer chip

- [ ] 2.1 Write regression tests for bundled-font timer layout, top bar popup, the clear action and Quests selection/dismissal; run them against the old chrome first.
- [ ] 2.2 Share Ember popup surface and item treatment, wire the top bar mode controls, and use symmetric timer padding for measure and paint while retaining the existing shared baseline; rerun the focused widget and layout tests.

## 3. Settings section and mode controls

- [ ] 3.1 Write Settings regression tests for navigation, scrolling, focus, semantics, short sections and the General mode action; run them against the old Settings UI first.
- [ ] 3.2 Use the same mode preference operation as the chip, highlight the current section (C3), and document the sidebar indicator in DESIGN.md X12; pass the Settings fixture tests.

## 4. Offline visual and integration proof

- [ ] 4.1 Capture and compare fixture screenshots at 960 px and 1920 px, dark and light between them, for the timer trio, mode menu, one Quests menu and Settings at a middle and last section; record shareable PNG paths and comparison notes without redistributing the private reference.
- [ ] 4.2 Run strict OpenSpec validation, release-note validation, pinned analysis and offline tests (before heavy work, run the gaming check; use equivalent CI if the owner is playing). Live-game testing belongs to the owner and is not part of this fixture proof.

## Workflow follow-up

- Pass Claude pre-ship review, ship as KintsugiBot, handle reviews and CI, and archive and sync on the PR branch before reporting ready. Never merge.
