# Review

## Metadata

- **Round:** 5
- **Prior round:** Round 4, REVISE, with two Critical findings, five Moderate findings and one suggestion.
- **Reviewer:** OpenAI Codex, static design review.
- **Reviewed:** The supplied round-4 review and diff, current `design.md`, the Specwright review template, and the relevant specs, ADRs and source.
- **Scope:** Only the round-4 fixes and problems introduced by those fixes. No files changed or runtime checks run.

## Findings

### Critical (blocking)

**C1. The second placement pass still does not guarantee an operable Close button.** D4 now checks both dimensions, but its fallback only gives back the top and bottom stacks. A narrow or short pane can still fail the compact fit check after those stacks are released: the side columns remain reserved, and the popup needs room for its controls, padding and viewport insets (`lib/ui/marker_popup.dart:38–72`). Define a final dismissal path for that case. Keep the three test sizes and the separate no-marker fixture. In the fallback test, prove that Close works by pointer and keyboard, that displaced controls are unavailable while the bubble is open, and that they return on dismissal. The current instruction to assert that *every* control is reachable contradicts the fallback.

### Moderate

**C2. The Settings focus fix works, but the shortcuts sheet loses the palette’s opener.** D1 and C11 now prioritize the named Settings section, and D1 adds the requested inspector-open test. But D9 replaces the explicit return to the palette’s original opener with D1’s generic rule. If the player opens Search, activates **All shortcuts**, then presses Escape, the immediate opener was in the now-closed palette. The new rule can send focus to the inspector or canvas even though Search is still visible. Carry the palette’s original opener into the shortcuts sheet and use D1’s fallback only if it is no longer eligible.

**M1. The handoff promises to rerun an overlap scenario that D4 rules out.** D4 restores rail-first Escape, and D13 names the right requirements and X13. But `map-controls` explicitly tests an overlapping popup before, during and after rail focus (`spec.md:137–141`), while D4 says the bubble never overlaps the rail. D13 also promises to recheck these behaviors with the no-marker note present, which cannot coexist with the bubble. Assign the overlap scenario’s revision to change 5. Test non-overlap and rail-first Escape with the card and bubble, and test the note separately.

**M2. Polling-only mode hides the failures D3 now distinguishes.** A watch can fail to start because the folder is missing, and polling can still report that it is missing or inaccessible (`lib/data/screenshot_directory_watcher.dart:124–145,157–201`). D3’s “whatever the status” rule replaces those actionable messages with “Checking screenshots by polling.” Keep polling mode visible without masking folder and file failures. Also, the cited “changed while scanning” error can come from a file `stat` before the read (`:285–296,311–318`); it does not establish that the file changed during the read. Label that error accordingly and keep an unstable read under `unavailable`.

**M4. The conflict rule does not say what happens when M16 introduces `T`.** D9 gives the clock a frame scope and rejects scan-key collisions in both directions. It does not say whether change 8 reserves `T` before the clock ships. If a player has already bound Fit map to `T`, M16 would introduce a duplicate under the new rule. Reserve `T` from change 8 or specify how M16 chooses a non-conflicting initial binding without silently replacing the saved one.

**M9. The top bar still has no terminal fallback.** Minimum heights fix vertical clipping, and the status bar gets a scrolling fallback. The top bar only gets two more width reductions. The logo, named view control, Search, mode and labelled Inspector still have a combined minimum width, with no rule for when they cannot fit. Define how the top bar reflows while keeping those actions reachable. Keep the 150% test and add a case that forces the terminal fallback.

### Suggestions

- In the revised Price times summary, use `failed` for the status and describe the error separately. A failed refresh with retained data is `stale` with an error; `error` is not a catalog status (`lib/application/catalog_controller.dart:33,237–239`).

## Verdict

VERDICT: USER_OVERRIDE

User decision: "Approve as fixed, start building." (owner, 2026-12-08, Orca item 353)

The round-5 reviewer returned REVISE and asked that the remaining marker-bubble dismissal gap go to the owner before apply. Every round-5 finding was fixed in `design.md`: D4 now drops the bubble when even the fallback cannot fit it, keeps the selection, shows the details in the Markers tab and clears the selection with Escape or a click on empty map. The owner saw the findings and the fixes and approved the design as fixed, without a sixth round.

## Required Changes

Not applicable for this verdict. Outstanding revisions are listed under Findings.

CHANGES_APPLIED: n/a

## Rebuttals

| Round-4 item | Round-5 disposition |
|---|---|
| C1 | **Partly fixed.** Fit is checked in both dimensions and the note gets a separate case. The fallback can still fail to fit, and its test must distinguish active controls from temporarily unavailable ones. |
| C2 | **Partly fixed.** Named Settings and dialog destinations take focus, and the requested Settings test is present. The palette-to-shortcuts transition still needs to preserve the original opener. |
| M1 | **Partly fixed.** Rail-first Escape and the named requirements are in the handoff. The overlap scenario and the note fixture need to match the new geometry. |
| M2 | **Partly fixed.** The watcher owns the polling flag and its reset, oversized files have copy, and `unavailable` is in Failure & Visibility. Polling must not mask actionable failures, and the scan-error copy must not imply a read took place. |
| M3 | **Fixed.** Download age and automatic expiry are distinct from the authority’s status, including stale-on-cache and stale-on-failure. The status name is a wording correction. |
| M4 | **Partly fixed.** Clock scope and two-way scan-key rejection are specified. The design still needs a rule for a binding already using `T` when the clock ships. |
| M9 | **Partly fixed.** Bars grow with text, the status bar scrolls, and a 150% test is specified. The top bar still needs a fallback after its last compaction step. |
| Suggestion | **Fixed.** D6 ends guidance when its target no longer exists on the active map, including pin deletion and map changes. |
## Pre-ship review

Pre-ship decision: USER_OVERRIDE

User decision: "Fix all three, open the PR" (owner, 2026-12-08, Orca item 353)

The OMP pre-ship review ran four times on this branch. After round 3 the owner approved a third fix round and waived the 320 px guide card and clock popover finding: "Fix all but the 320 px case, one more review" (owner, 2026-12-08). The fourth review, on a1a31e7, raised three P1 findings: the Map hid a pending scan review while an earlier item was current, two specs were missing from the handoff, and the 640 px test could not prove the top bar wraps. The `Preship-Round: 4` commit fixes all three. On the owner's decision no further pre-ship review ran on that head, and the PR reviewers check it.
