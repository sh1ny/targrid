# Proposal

## Why

Targrid players have to visit GitHub to find out whether there is a new release or what changed in the one they installed. This is M13 change 9: it makes those answers available in the approved frame and advances the exit criterion that update checks make no request unless enabled and never download or install anything. The owner's second-monitor and in-raid sign-off stays at the milestone close, where the owner can judge the whole frame together.

## What Changes

- Make New open a What's New dialog with the installed version's bundled release notes, including offline. Use the rail's 6 px Ink dot for unread installed release notes, not for a release available to install.
- Keep the stamped build version in Settings → General. Add a separate, off-by-default Check for updates switch there.
- When enabled, check GitHub for a newer stable release at most once in 24 hours. If one is known, the dialog names its version and offers Open release page. Only the player's click opens that release page in their default browser. Targrid never downloads or installs a release.
- Record what the request sends and what it never sends in an ADR. Keep all existing credentials, game inputs, keyboard bindings and other app surfaces unchanged.

## Capabilities

### New Capabilities

- `release-awareness`: Opt-in, read-only release discovery; offline notes and their read state; explicit release-page navigation.

### Modified Capabilities

- `workspace-shell`: The New rail action, its unread dot and the modal's focus behavior.
- `settings-page`: The update preference beside the stamped version in General.
- `release-versioning`: Include the already-published notes source for the installed version in the Windows build.

## Impact

Touches Settings persistence, app startup and shutdown, a GitHub metadata adapter, the Windows release bundle and the existing rail and dialog paths. No authentication, new package, account, manual check command, automatic navigation, download or installer action.

## Decision Making

DECISION_MAKING: important

Source: setting. The owner delegates offline, rate-limit, malformed-response, unread and focus mechanics for review together at the apply go-ahead. Anything outside the approved visible design goes back to the owner first.

- **S1. Read-only update check.** Choice: a separate opt-in check of public GitHub release metadata, once per 24 hours at most. Rejected: default-on, authenticated, manual or automatic installer paths. Reversal cost: medium. Important: yes, defines consent and the network boundary. Chosen by: user.
- **S2. One place to see what changed.** Choice: the approved New dialog and Ink dot, the existing General version row, the switch beside it, and an explicit Open release page action for an available stable release. Rejected: a new Settings section, a toast, a palette command or opening a browser on discovery. Reversal cost: low. Important: yes, defines what the player sees. Chosen by: user (2026-12-10, Orca `msg_2021306b6d4d`).

## Release Notes

Open New in the rail to see what changed in your installed version, even offline. In Settings → General, you can turn on a daily check for new releases. Targrid never downloads or installs an update.

### Added

- A What's New dialog with the installed version's release notes. The dot on New clears after you open those notes.
- An optional daily update check. When a newer stable release is available, the dialog can open its GitHub page in your browser.
