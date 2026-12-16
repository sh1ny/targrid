## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| New mode report | Another record repeats the reported mode | `test/application/map_session_controller_test.dart` | manual Seasonal survives old PvP and yields to a same-mode append | green |
| New mode report | Earlier records are read again | same | a previously unread line already present at the pick is not an append | green |
| New mode report | Equal timestamps without append proof | same | historical ties and unread older rows do not override the choice on replay | green |
| New mode report | A new report is first read after restart; the next session has no recognized mode yet | same | startup learns a later report without persisting it and log loss is not news | green |
| New mode report | An existing preference has no choice time | same; `test/domain/settings_test.dart` | detected mode outranks fallback; mode picks round-trip without changing fallback import behavior | green |
| New mode report | Report arrives while a choice is saving; two appended reports have reversed timestamps | `test/application/map_session_controller_test.dart` | an append while saving takes effect in file order despite reversed timestamps | green |
| New mode report | A failed edit leaves the previous choice's append evidence intact | same | failed save preserves the first pick’s append proof | green |
| New mode report | Log events arrive while a different mode is chosen | `test/application/app_services_test.dart` | conflicting displayed mode does not redirect task, raid or sale history | green |
| Timer chip | All three timers are visible | `test/ui/real_fonts_layout_test.dart` | clock has equal rendered end insets | green |
| Timer chip | A full timer chip does not fit | `test/ui/real_fonts_layout_test.dart`; `test/ui/shell_test.dart` | icon-only clock fits its slot with equal end insets; workspace-shell: Wide tools alignment compact | green |
| Popup menus | Open the mode menu | `test/ui/real_fonts_layout_test.dart` | mode menu opens below the chip and marks its mode | green |
| Popup menus | Use game log with a report | `test/ui/settings_page_shell_test.dart` | Top bar clears a saved pick with a known log mode | green |
| Popup menus | Use game log without a report | same | Top bar clears a saved pick without a known log mode | green |
| Popup menus | Dismiss or use a Quests popup | `test/ui/quests/quest_list_view_test.dart` | List filters keep one row under its selected map | green |
| Settings sidebar | Scroll to another section; return to the top; choose a section near the bottom | `test/ui/settings_page_shell_test.dart` | Shortcuts and Diagnostics remain selected at clamped positions | green |
| Settings sidebar | Keyboard focus scrolls to another section | same | keyboard focus scroll updates the sidebar without taking focus | green |
| General mode | Make a choice after detection; a later report replaces the choice; General uses an available report; mode report arrives while the catalog is still loading | same | General clears a saved pick with a known log mode; Seasonal catalog load is held while a later report wins | green |
| General mode | General uses the game log without a report | same | General clears a saved pick without a known log mode | green |
| Scav cooldown | Counting down | `test/domain/raid_timers_test.dart` | Countdown uses matching start and length | green |
| Scav cooldown | Ready | same | Ready after the cooldown elapses | green |
| Scav cooldown | Reputation changed while counting | `test/application/raid_timers_controller_test.dart` | Fence reputation recomputes cooldown | green |
| Scav cooldown | Mode switched | same | Active mode selects its own cooldown start | green |
| Scav cooldown | Mode from the logs | same | Log-detected mode drives the scav entry | green |
| Scav cooldown | No mode known | `test/domain/raid_timers_test.dart` | Unknown mode has no cooldown calculation | green |

## 1. Mode choice and log evidence

- [x] 1.1 Record the ADR amending the precedence clause of ADR-0031 D6 and index it in architecture (C2). Confirm A1 in the existing log-time parser and deterministic replay fixtures.
- [x] 1.2 Reproduce the old PvP/Seasonal precedence bug in the existing session-controller test before production edits. Capture the failing assertion; add ordering, preference codec, legacy import, retained mode, save-race and conflicting-history tests from the map.
- [x] 1.3 Save mode and submission time together, disclose the effective source, consume one current application report with replay and append provenance, and keep quest, raid and sale writes independent (C1). Update the mode statements in README and the Map diagnostics; rerun the focused session, settings and AppServices tests.

## 2. Popup menus and raid timer chip

- [x] 2.1 Reproduce the unequal timer insets and the missing Use game log popup row in the bundled-font shell tests before editing chrome.
- [x] 2.2 Share Ember popup surface and item treatment, wire the top bar mode controls, and use symmetric timer padding for measure and paint while retaining the existing shared baseline. Run the Quests menu and focused shell and bundled-font tests.

## 3. Settings section and mode controls

- [x] 3.1 Reproduce the missing selected state for short Settings sections before editing the UI. Add navigation, scroll, focus and General mode regressions.
- [x] 3.2 Use the same mode preference operation as the chip, highlight the current section (C3), and document the sidebar indicator in DESIGN.md X12; pass the Settings fixture tests.

## 4. Offline visual and integration proof

- [x] 4.1 Capture and compare dark 960 × 720 and light 1920 × 1080 fixture PNGs for the timer trio, mode menu, Quests trader menu, and Settings at Game files and Diagnostics. Confirm even timer insets, mode popup placement and selected mark, and the sidebar fill at both destinations.
- [x] 4.2 Pass strict OpenSpec and release-note validation and run focused offline regressions. Confirm `.github/workflows/ci.yml` runs the pinned analysis and offline suite in `gates.yml`. The gaming check blocked heavy local checks; CI verifies them on the PR head.

## Workflow follow-up

- Pass Claude pre-ship review, ship as KintsugiBot, handle reviews and CI, and archive and sync on the PR branch before reporting ready. Never merge. Live-game testing was not run and belongs to the owner.
