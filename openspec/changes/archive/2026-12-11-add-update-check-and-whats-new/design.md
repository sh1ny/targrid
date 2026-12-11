# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | The rail opens a new dialog and General gains an update switch (`lib/ui/shell_rail.dart:12-24`, `lib/ui/settings/general_settings.dart:81-89`). |
| T2 State | Yes | The existing settings row stores choices (`lib/data/database.dart:631-654`); the daily reservation, latest tag and read version also need to survive restart. |
| T3 Concurrency | Yes | A background request can overlap the serial Settings write and app shutdown (`lib/application/settings_controller.dart:205-224`, `lib/application/app_services.dart:555-576`). |
| T4 Boundaries | Yes | The design adds one public HTTPS source, a profile record, a bundled notes file and an explicit browser action. |
| T5 Volume | Yes | Release metadata comes from outside Targrid; cap the response before decoding. The release tooling retains historical sections (`docs/adr/0029-release-notes-come-from-each-proposal.md:15-19`); the bundle should hold one. |
| T6 Risk | Yes | The new network contact must stay off until consent commits. The browser may open only a Targrid release page, not an arbitrary URL or asset. |

TIER: FULL

## Context

- Manual branch gate approved for sh1ny/specwright#258. The planning root and code share this checkout. Pinned `sw` 0.39.1 reported interface 3 and a clean `feat/add-update-check-and-whats-new`; `HEAD`, `main` and refreshed `origin/main` were `455be556016b20d7569b278615f528f6acccd25d`. The branch was zero ahead and zero behind. Neither main ref had an archive of this name.
- The foundation hands off enabling New and makes it a non-current dialog action. X16 gives the rail label, tooltip, Ink dot and focus order (`docs/adr/0066-one-app-frame.md:34-37,49-51`, `DESIGN.md:720-728,738-745`). New is currently still dimmed (`lib/ui/shell_rail.dart:14-24`); rail activation passes the focus node (`:53-70`). The shell already restores eligible focus with route and navigation guards (`lib/ui/shell.dart:325-376,393-410`). X22 keeps separate dialogs ahead of palette and shortcuts (`DESIGN.md:839-840,859-860`).
- General already renders `Version` from `app_version.appVersion` through `SettingsPage` (`lib/ui/settings/settings_page.dart:43-52,302-312`, `lib/ui/settings/general_settings.dart:81-88`). The source is `BLACKGRID_VERSION`, or `dev` when absent (`lib/application/app_version.dart:1-6`). `build:release` stamps `<version>+<count>` in that define (`tool/release/src/build_step.dart:50-68`).
- `SettingsController` applies queued edits to the last saved value and publishes only after a successful database write (`lib/application/settings_controller.dart:166-224`). `AppServices` loads Settings before starting saved features and drains writes before database close (`lib/application/app_services.dart:389-415,555-576`). SQLite keys preferences by integer ID. Settings reads and writes only ID 1, and legacy import checks that same row (`lib/data/database.dart:26-31,631-654,817-824`, `lib/data/legacy_import.dart:45`).
- `verify-tag` takes the exact current tag's changelog section and writes `notes.md` for publication (`tool/release/src/verify_tag_step.dart:78-90,102-109,117-130`). The build stage uses only its existing version stamp and integrity check (`tool/release/src/build_step.dart:50-88`); the asset list has no notes (`pubspec.yaml:51-75`). Packaging includes all bundle files (`tool/release/src/package_step.dart:275-282`, `windows/installer/targrid.iss:62`). The Windows runner already uses `ShellExecuteW` for an explicit native settings action (`windows/runner/audio_channel.cpp:488-496`).
- GitHub documents the [Latest release endpoint](https://docs.github.com/en/rest/releases/releases#get-the-latest-release). An unauthenticated GET with the headers in D2 returned stable `v0.12.0` on 2026-12-10.

## Decisions

### D1. Save consent separately from each attempt

- **Choice:** Add one optional Boolean to the existing settings payload, defaulting to off when absent or invalid. Only `SettingsController` saves it. The row can show the pending choice; the scheduler reads only committed consent. Start one app-scoped controller after settings load, independent of Map, Scanner, Settings and dialog rendering. With a valid stamped build and committed consent, schedule the next eligible attempt with one one-shot timer and an injected clock. Trigger immediately on startup or opt-in if due. Use UTC elapsed time, not the calendar date or time zone. A clock moved backwards does not erase the reservation.
- Store the last attempt UTC time, latest verified stable tag and the read installed version in one reserved SQLite row at `preferences.id = 2`. The Settings writer and legacy import keep writing only row 1. Only a dedicated opt-in edit on the existing Settings queue can change consent. Every other row-1 save keeps the consent read from row 1 in the same transaction, rather than copying the writer's in-memory value. `SettingsController` publishes the value actually written. This split avoids a schema bump and leaves older Targrid builds able to open the profile.
- Reserve an attempt with one conditional SQLite write that checks the stored opt-in and atomically claims the due slot across connections. Commit before calling HTTP. If a valid saved attempt is more than 24 hours ahead of the current UTC clock, atomically rebase that reservation to now and wait the full 24 hours without sending. An unreadable or unsaveable reservation stops the attempt. In that case, re-evaluate no sooner than the next daily interval in the same process, or next startup. Do not retry network errors within a reservation. Off or shutdown cancels the timer and aborts the same controller's current request.
- `AppServices.dispose()` closes the release controller before `settings.dispose()` and `database.close()` (`lib/application/app_services.dart:560-576`). Closing detaches the Settings listener, cancels the timer, aborts the request and refuses new admissions. It awaits any reservation, result or read-marker write that already started. Do not start a result write for a response that completes during or after close.
- Check the consent generation after each asynchronous admission step. Recheck stored consent and reservation ownership when saving a result, so a separate instance cannot start from a stale local copy of consent or save a stale result. Each row-2 update changes only the field it owns as part of the same statement or transaction, not a JSON snapshot read earlier. Turning off hides the verified tag without refunding the attempt slot. Retain the last verified tag locally so a restart or failure within the interval does not erase it. Do not persist a remote response, URL or failure.
- **Rejected:** An in-memory last-check time resets on every restart. Recording only successful responses retries outages. Putting the attempt in a second settings writer risks losing either a player's edit or the reservation.
- **Reversal cost:** Medium.
- **Important:** Yes. Defines the consent and profile-data contracts.
- **Chosen by:** User for opt-in and daily ceiling. Agent for the race, failure and restart rules within the owner's delegation.

### D2. Get one bounded GitHub response

- **Choice:** Use a dedicated unauthenticated client for `GET https://api.github.com/repos/sh1ny/targrid/releases/latest`, with no query or body. Set fixed `Accept: application/vnd.github+json`, `User-Agent: Targrid` and `X-GitHub-Api-Version: 2026-03-10`. Request identity encoding and no persistent connection. Use ordinary TLS and no application proxy, authentication, cookies, referrer, ETag, machine information, installed version or identifiers. DNS, TLS and connection metadata, including the source IP as seen by GitHub, still apply. Do not read the environment or credential stores for the request. Refuse redirects. The adapter exposes only a validated stable tag or no result. It ignores remote note text, URLs and assets and never requests them. Read only a bounded 200 response. Require `draft: false`, `prerelease: false` and a strict stable `vMAJOR.MINOR.PATCH` tag with representable components. Compare the tag with the installed SemVer without build metadata. Share the existing strict SemVer code (`tool/release/src/semver.dart:5-56,60-89`) rather than copying precedence rules; reject out-of-range network components without throwing into app startup. A valid equal or older result replaces a previously known newer one. Offline, timeout, rate limit, any non-200, malformed data or oversized data keeps the last verified result and leaves installed notes usable. No banner or retry button for quiet background failure.
- **Rejected:** Send the installed version or a token to a custom endpoint, follow a redirect, or let a returned `html_url` control navigation. None is needed to compare a tag.
- **Reversal cost:** Medium.
- **Important:** Yes. Defines the sole automatic network request.
- **Chosen by:** User for the GitHub source and credential boundary. Agent for headers, validation and failure policy within the owner's delegation.

### D3. Bundle the same notes once; acknowledge only installed notes

- **Choice:** Share the exact section extraction between `verify-tag`, `build:release` and bundle validation. Stage `data/targrid-release-notes.json` in the built Windows bundle before its integrity check. Store the release version without build metadata and the nonempty section body. Validate the installed file against that version at runtime and against the source section during the offline bundle check. Zip and installer packaging continue to copy the checked bundle. Ship one release's notes, not the whole changelog. Dev, missing, unreadable, malformed and version-mismatched notes show the same dialog with an unavailable message. The dialog uses the local copy only, rendered as text and simple sections or bullets; no links, images or markup that can load anything. It cannot change notes when a remote check completes.
- Load and validate the small bundled file once per app run without blocking startup. If no read version exists, the first readable installed version is the baseline. A strictly newer installed version with valid notes shows the Ink dot; build count changes and older versions do not. Persist the maximum read version only after a current dialog has rendered those notes. Do not acknowledge missing notes or clear on pointer-down, focus or a remote response. If the read marker cannot be saved, keep the dot; a later successful display can try the save again. The baseline works without update consent.
- **Rejected:** Download GitHub notes to show in the dialog or store a complete changelog in Flutter assets. The former breaks offline use; the latter grows with every release and exposes unrelated sections to the app.
- **Reversal cost:** Low.
- **Important:** Yes. Defines the packaged and visible notes contract.
- **Chosen by:** User for publishing the same source offline and the installed-release dot. Agent for exact version matching, baseline and acknowledgement within the owner's delegation.

### D4. Use the existing rail, General and dialog conventions

- **Choice:** Owner decision, 2026-12-10 (Orca `msg_2021306b6d4d`): put the switch beside Version in General, and use the standard Ember dialog with a Close button and scrollable installed notes. When a newer stable release is known and consent is on, show `Version X is available` with an `Open release page` button. Use the default browser only on activation. No asset link, download or install. Record this decision in `DESIGN.md` X12/X16 as well as here; no new rail position, keyboard binding, palette command or status bar action. Keep the 6 px Ink dot readable to assistive technology without changing the existing label or tooltip. Use the X13 Ink switch, Geist for notes and controls, and Literata only for titles.
- Use the existing frame route guard and focus restoration. The dialog takes initial focus on Close once mounted. Tab stays inside; a fresh Escape closes only the dialog. After dismissal go to the still-eligible New rail opener, otherwise the existing Settings region when Settings is visible, the current overlay inspector tab, or the area region. A held Escape and Ctrl K or `?` cannot act on the layer underneath. Browser failure stays in the dialog. Pass the validated stable version as three integers, not a URL or arbitrary string, across a small Windows channel. The runner requires exactly three nonnegative integers and constructs `https://github.com/sh1ny/targrid/releases/tag/v<version>` from their decimal forms. A Dart channel test proves the outgoing values; the Windows build compiles the corresponding native guard. This action is separate from the automatic request. The browser can use its own session on a click; Targrid supplies no cookies or credentials.
- **Rejected:** Add a general browser launcher, an update toast, a manual check, or a second Settings section. None is part of the approved interface.
- **Reversal cost:** Low.
- **Important:** Yes. Defines visible behavior and what the explicit browser action can do.
- **Chosen by:** User for placement, contents and the button. Agent for initial and restore focus and local error handling within the owner's delegation.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Release discovery | Off by default, daily metadata only | Default-on, tokens or install | Medium | Yes | User |
| S2 | Visible scope | New dialog and General, one browser button | New section, toast, palette or browser on discovery | Low | Yes | User |
| D1 | Consent and cadence | Committed preference, atomic daily reservation | In-memory or success-only throttle | Medium | Yes | User and agent |
| D2 | Network | One bounded public GitHub GET | Auth, redirects and remote URLs | Medium | Yes | User and agent |
| D3 | Notes | One versioned bundle file, acknowledge actual display | Network notes and whole changelog | Low | Yes | User and agent |
| D4 | Dialog | Ember modal, fixed release page on click | Arbitrary links and new frame actions | Low | Yes | User and agent |

## Assumptions

None.

## Carried constraints

- **C1:** Check consent is durable, off by default, and independent of browsing and reading notes. A durable attempt is required before sending. Kind: invariant. Destination: ADR 0067.
- **C2:** The automatic request has one credential-free destination and cannot fetch or install assets. The browser action accepts only the confirmed stable version and is click-only. Kind: invariant. Destination: ADR 0067.
- **C3:** The build and release publisher extract the same section without introducing a second authored notes source. Kind: invariant. Destination: spec: `specs/release-versioning/spec.md` → Requirement: The Windows release includes its own notes.
- **C4:** The dot belongs only to unread installed notes and does not depend on network results. Kind: invariant. Destination: spec: `specs/release-awareness/spec.md` → Requirement: Unread notes belong to an installed release.
- **C5:** New is a modal action, not an area. It follows the existing frame focus rule and does not add a shortcut or palette row. Kind: invariant. Destination: spec: `specs/workspace-shell/spec.md` → Requirement: What's New restores focus in the frame.
- **C6:** Settings writes only `preferences.id = 1`, including during import, and preserves stored consent on saves that do not edit it. The release-awareness adapter writes only `preferences.id = 2` and may read row 1 to check consent. State changes update only their own field. Kind: invariant. Destination: ADR 0067.

## Diagrams (FULL)

T1, app modules and their callers:

```mermaid
flowchart LR
  General --> Settings[Settings writer]
  Settings -->|committed choice| Controller[Release awareness]
  Controller -->|notes, read state, known version| New[New dialog and rail]
  New -->|button activation only| Browser[Windows default browser]
```

T2, independent stored outcomes:

```mermaid
flowchart LR
  Reserve[Due and opted in] --> Attempt[Stored attempt time]
  Verify[Valid current result] --> Tag[Stored stable tag]
  Show[Installed notes shown] --> Read[Stored read version]
```

T3, admission and cancellation:

```mermaid
sequenceDiagram
  participant P as Settings writer
  participant C as Release controller
  participant D as SQLite
  participant G as Release client
  P-->>C: Committed on
  C->>D: Claim daily attempt if still on
  D-->>C: Slot committed
  C->>G: Start metadata GET
  P-->>C: Committed off
  C->>G: Abort request
  Note over C,D: Ignore late results; keep reservation
```

T4, separation of the two sources:

```mermaid
flowchart LR
  Changelog --> Extract[Exact version section]
  Extract --> Publish[GitHub publication]
  Extract --> Bundle[Windows bundle]
  Bundle -->|read locally| Dialog[What's New]
  Latest[GitHub Latest metadata] -->|valid stable tag only| Hint[Available release hint]
  Hint --> Dialog
```

## State & ownership (FULL)

| State | Owner | Lifetime and invalidation | Authoritative copy |
|---|---|---|---|
| Opt-in and pending button | Settings writer for the committed value, General for its pending choice | Profile or current Settings row | Preferences row and published Settings |
| Daily slot and verified tag | Release controller through its SQLite adapter | Profile; a newer successful check replaces the tag, not a failure | Singleton release-awareness record |
| Timer, request, abort token and consent generation | Release controller | App session; cancel when off or closing | Controller |
| Installed version and notes | Build tooling; runtime reads without rewriting | Installed bundle | `BLACKGRID_VERSION` and bundled notes file |
| Read baseline or acknowledgement | Release controller through its SQLite adapter | Profile; it only moves to a later installed release | Singleton release-awareness record |
| Dialog focus, launch busy or failure | Shell and dialog | One modal; no earlier asynchronous action writes to a new dialog | Current modal and focus tree |

## Failure & visibility (FULL)

| Component | Failure | Recovery and retry | Who finds out |
|---|---|---|---|
| Settings | Save fails | The previous choice stays active and the existing Settings error is shown | Player in General |
| Daily reservation | Storage refused or unreadable | Do not contact GitHub. Keep local notes usable. | Local diagnostics without raw data |
| GitHub | Offline, rate limit, timeout, redirect, non-200, oversized or malformed result | Keep the prior verified result, if any. Wait for the next daily slot. | No new player message |
| Notes | Missing, unreadable or wrong version | Show that notes are unavailable for this build; no network fallback or dot | Player in the dialog |
| Read marker | Profile write fails | Keep the dot; the next display can save it | Player sees unread remain; local diagnostics |
| Browser | The OS refuses the launch | Say “Couldn't open the release page.” Keep the dialog open for another explicit attempt. | Player at the action |
| Focus | The opener is no longer eligible | Restore the next eligible X16 target, not a covered area | Player |

## Resource bounds (FULL)

| Work | Bound | At the bound | Timeout and growth |
|---|---|---|---|
| Metadata | One attempt per local profile per rolling 24 hours, one request in flight per controller, 256 KiB accepted response | Reject an oversized declared or streamed body; abort the stream without decoding more | One 10-second whole-request deadline, using a fake clock in tests; no redirect or retry |
| Profile metadata | One last attempt, stable tag and read version | Replace the matching field, never keep history | At most one timer and no queue of due checks |
| Local notes | One 512 KiB versioned bundle file | Runtime reports unavailable, and the offline bundle check rejects an oversized or mismatched file | Read once; history size does not grow the bundle |
| Modal | One notes scroll region and one explicit browser launch in flight | Keep Close reachable and suppress repeat activation while launch is pending | A late result cannot affect a closed dialog |

## Flow & state gaps (FULL)

- A saved-on start and an enable notification can race. Only a committed reservation dispatches a request. Another profile connection must lose that reservation rather than overwriting it.
- Off can commit while admission or a request is pending. Recheck the local generation before dispatch, discard stale results and abort the owned transport on off or shutdown. An admitted request may already have reached GitHub. A result persisted from another app instance must still see opted-in storage and match the current attempt.
- Closing an unread dialog before its notes are rendered must not acknowledge anything. Closing after display cannot erase the acknowledgement; app shutdown drains that write. A dev build or a different build number does not create an update or unread note by itself.
- Settings, a selected rail area, an open overlay inspector and an active inspector tab are not replaced by the dialog. The dialog retains shortcuts and traversal until it exits. Use the shipped fonts in both Ember rooms at 960 × 720, 1,081 × 720 and 1,920 × 1,080, plus 150% at the first docked width. The owner excluded very narrow issues such as 320 px as blockers. The owner alone tests the running-game frame at milestone close.

## Mechanism ledger (FULL)

| Mechanism | Build? | Reason |
|---|---|---|
| Atomic reservation before HTTP | Yes | Starting two instances or restarting before a response must not duplicate a daily attempt. |
| Dedicated abortable HTTP adapter | Yes | It can refuse redirects and credentials, bound bytes and stop the sole request when consent changes. |
| One versioned notes file and shared extraction | Yes | An offline dialog must not show notes for a different build or drift from publication. |
| General browser API, retry queue, push notification, background process, updater | No | The approved button only opens a fixed release page; the app needs no other outbound path or update machinery. |

## Risks / trade-offs

- Settings and legacy import must not overwrite the separate release record, and attempts must not rewrite Settings. Verify both directions with the real SQLite adapter. The older writer may drop the unknown consent key if it saves Settings; the next new build then defaults to off and keeps the separate daily slot and read version.
- The first version with this feature cannot know which version an existing profile ran before it could record the baseline. It shows notes without a dot on that first run. Later version changes are compared with the recorded baseline.
- Integration checks use fixed clock, temp databases and fake HTTP and browser adapters. No automated test targets GitHub, opens a real browser or runs against the game. The Windows CI bundle check proves packaging without a running game.

## ADRs

- **In force:** ADR-0009 and ADR-0029 for versions and notes, ADR-0026 for publishing, ADR-0064 for Settings, and ADR-0066 for the app frame.
- **To record during apply:** ADR-0067, opt-in release checks send no player data. Update the network and Windows-runner entries and the ADR index in `openspec/architecture.md`.
