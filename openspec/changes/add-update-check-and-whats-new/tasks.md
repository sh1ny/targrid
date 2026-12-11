# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| Release checks require consent and a daily slot | Opt in and reach the next eligible time | `test/application/release_awareness_test.dart` | A committed opt-in admits one attempt and schedules the next daily slot | green |
| Release checks require consent and a daily slot | No consent or no release identity | `test/application/release_awareness_test.dart`, `test/application/app_services_test.dart` | Default, saved off, refused on and unstamped builds never contact GitHub; release checks start only after the Settings writer commits consent | green |
| Release checks require consent and a daily slot | Concurrent attempts and restart | `test/data/release_awareness_store_test.dart` | Two SQLite connections and a restart share the same daily reservation | green |
| Release checks require consent and a daily slot | The reservation cannot be saved | `test/application/release_awareness_test.dart` | A failed reservation never sends a request | green |
| Release checks require consent and a daily slot | Consent is withdrawn | `test/application/release_awareness_test.dart` | Turning off aborts an owned request and preserves its slot | green |
| Release checks require consent and a daily slot | The app closes during a check | `test/application/release_awareness_test.dart` | Close drains an admitted write and never publishes a late result | green |
| Release checks require consent and a daily slot | The clock was set far ahead | `test/data/release_awareness_store_test.dart` | A far-future reservation rebases without admitting a request | green |
| The check reads stable metadata only | A newer stable release | `test/application/release_awareness_test.dart` | The same final version outranks its installed beta | green |
| The check reads stable metadata only | No newer stable release | `test/application/release_awareness_test.dart` | Equal and older stable results replace a previously verified newer tag | green |
| The check reads stable metadata only | Source is unavailable or untrusted | `test/data/github_release_client_test.dart`, `test/application/release_awareness_test.dart` | Rejects bad responses without another request; The whole-request deadline aborts a pending body; Failed checks retain only the last verified tag | green |
| The check reads stable metadata only | The exact request | `test/data/github_release_client_test.dart` | Sends only the fixed credential-free metadata GET | green |
| What's New separates installed notes from an available release | Offline installed notes | `test/ui/whats_new_test.dart` | New shows installed notes while checks are off | green |
| What's New separates installed notes from an available release | Available release and explicit navigation | `test/ui/whats_new_test.dart`, `test/data/release_page_port_test.dart` | Only Open release page launches; Windows receives the validated stable version as three integers | green |
| What's New separates installed notes from an available release | The result cannot name a different browser target | `test/data/github_release_client_test.dart`, `test/data/release_page_port_test.dart` | Remote URLs are ignored and noncanonical tags are rejected; No remote URL crosses the Windows channel | green |
| What's New separates installed notes from an available release | Missing installed notes or browser launch failure | `test/ui/whats_new_test.dart` | Missing notes and a refused browser launch keep Close available | green |
| Unread notes belong to an installed release | Read a newly installed release | `test/application/release_awareness_test.dart`, `test/ui/whats_new_test.dart` | Successful display acknowledges only this installed release across restart; Only visible installed notes clear the Ink dot | green |
| Unread notes belong to an installed release | No new installed notes | `test/application/release_awareness_test.dart`, `test/data/bundled_release_notes_test.dart` | First install, older builds, build count and remote releases do not add a dot; Reads only bounded nonempty notes for the exact installed version | green |
| Unread notes belong to an installed release | Notes close early or the read version cannot be saved | `test/application/release_awareness_test.dart`, `test/ui/whats_new_test.dart` | A failed acknowledgement remains unread after restart; Dismissing before notes load does not mark them read | green |
| The labelled rail opens areas and dialogs | Active area and keyboard navigation | `test/ui/app_frame_test.dart` | one rail traversal stop, reserved slots and focus after Settings | green |
| The labelled rail opens areas and dialogs | Future areas do not open | `test/ui/app_frame_test.dart` | Market, Hideout and Loadout still show their coming-later treatment | green |
| The labelled rail opens areas and dialogs | New opens What's New without changing areas | `test/ui/whats_new_test.dart` | Activate New by pointer and keyboard without changing the current area | green |
| The labelled rail opens areas and dialogs | New shows its unread state | `test/ui/whats_new_test.dart` | Only visible installed notes clear the Ink dot | green |
| The labelled rail opens areas and dialogs | Window and text focus guard single keys | `test/ui/app_frame_test.dart` | frame keys are window-local and leave an editor alone | green |
| The labelled rail opens areas and dialogs | Frame keys while Settings is open | `test/ui/app_frame_test.dart` | frame keys are window-local and leave an editor alone | green |
| The labelled rail opens areas and dialogs | Dialog and menu own the keys | `test/ui/app_frame_test.dart` | nav-whatsNew owns shortcuts until it closes, alongside existing Stats, Import and mode cases | green |
| What's New restores focus in the frame | Close returns to New | `test/ui/whats_new_test.dart` | Close and Escape return to New from the workspace and Settings | green |
| What's New restores focus in the frame | The dialog keeps its keys and skips covered targets | `test/ui/whats_new_test.dart` | Modal keys and traversal never activate the covered workspace; New is not a command palette action | green |
| General, Live scan and Map sections | Game mode | `test/ui/settings_page_test.dart` | settings-page: Game mode | green |
| General, Live scan and Map sections | General shows version and update consent | `test/ui/settings_page_test.dart` | General shows the stamped version and update consent off by default | green |
| General, Live scan and Map sections | Saving update consent fails | `test/ui/settings_page_test.dart` | A failed update preference save keeps the committed choice | green |
| General, Live scan and Map sections | Another instance saves an unrelated setting | `test/data/release_awareness_store_test.dart`, `test/application/release_awareness_test.dart` | A stale theme edit cannot restore withdrawn consent; Turning off aborts an owned request and preserves its slot | green |
| General, Live scan and Map sections | Scan key refused | `test/ui/settings_page_test.dart` | settings-page: Scan key refused | green |
| General, Live scan and Map sections | Live scan unavailable | `test/ui/settings_page_test.dart` | settings-page: Live scan unavailable | green |
| The Windows release includes its own notes | Release notes match the tag | `test/tool/release/build_test.dart` | Build and publication use the same exact version section | green |
| The Windows release includes its own notes | Missing, empty or changed notes | `test/tool/release/build_test.dart`, `test/tool/vision/check_bundle_test.dart` | Build rejects missing and empty notes; Bundle check rejects absent, changed and wrong-version notes | green |

## 1. Decisions and architecture

- [x] 1.1 Write ADR-0067 and update the network, Windows runner and ADR index entries in `openspec/architecture.md`. Carry C1, C2 and C6. Name the exact headers and request, source IP and ordinary DNS/TLS/connection metadata, data not sent, the two writable row keys and the rule that no other path rewrites or deletes either row. The browser action is separate and receives no Targrid credentials. Verify the decision, index link and transport contract agree with D1, D2 and D4.

## 2. Consent and the daily release check

- [x] 2.1 Write failing SQLite, application and HTTP tests first for C1, C2 and C6. Use two connections to one fixture database and compare committed state on restart. Hold reservation and response completion with signals. Use fake time for the deadline, 24-hour boundary and backwards clock. Verify a stale Settings save and import cannot overwrite a withdrawn choice or release metadata, and a bad Settings save cannot start HTTP.
- [x] 2.2 Implement the committed Settings edit, field-only profile record, app-scoped controller, abortable GitHub adapter and shutdown order. Use the existing strict version rules for numeric precedence and reject malformed or out-of-range remote versions. Run the tests in 2.1 and Settings writer regressions; turn their test map rows green after they pass. Prove that the production composition defaults to no GitHub request and that closing does not touch the database after it has closed.

## 3. Installed release notes

- [x] 3.1 Write failing build, publish, bundle and app-note tests for C3 and C4. Use synthetic changelog sections in test fixtures, including beta beside final, and a malformed or wrong-version bundled file. Assert exact notes match without reading repository prose as a test input. Verify the read marker cases at the application layer with a persisted baseline and controlled failures.
- [x] 3.2 Implement shared section extraction, version-tagged notes packaging and offline bundle validation. Load only the running build's notes. Bind the read version to actual display; keep independent of consent and remote state. Run the tests in 3.1, the release package regressions and strict version tests. Turn their test map rows green after they pass.

## 4. Settings and What's New in the frame

- [x] 4.1 Write failing widget and platform-channel tests for General, New, the modal and C5. Reuse the current frame test fixtures and verify both Ember rooms with real fonts at 960 × 720, 1,081 × 720, 1,920 × 1,080 and 150% at 1,081 × 720. Assert hit testing, semantic state, font roles and focus outcomes, not only the absence of overflow. Use a held notes read for early dismissal and a fake browser result for the launch failure.
- [x] 4.2 Implement the General update switch, dialog, rail action, unread dot, focus and explicit Windows release-page action. Record the owner's 2026-12-10 decision in DESIGN.md X12 and X16. Run the tests in 4.1, frame/palette/shortcuts and General regressions including `dev` and stamped version; turn the remaining test map rows green after they pass. The Windows build also compiles the browser adapter. Neither the fixture checks nor their application uses the live game.

## 5. Integration checks

- [ ] 5.1 Run the strict OpenSpec and proposal release-notes checks. After the mandated gaming check, run the pinned analyze and offline tests, plus any required map cache check; if the owner is playing, record which matching checks must run on the PR instead. Windows CI proves the release bundle and installer. Do not mark the owner's live frame and second-monitor sign-off as verified; it belongs to the M13 close.

## Workflow follow-up

- Run Claude pre-ship review, open the PR, handle CI and feedback, and archive and sync the change on the PR branch. Do not merge.
