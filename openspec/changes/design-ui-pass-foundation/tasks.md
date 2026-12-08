# Tasks

## Test map

The change has no specs (`skip_specs: true`). It writes design documents and changes no behaviour, so the rows below are mechanical checks, not scenarios.

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| n/a (no specs) | The change validates | `openspec validate design-ui-pass-foundation` | exit 0 | n/a: mechanical check, no code |
| n/a (no specs) | The proposal's release notes parse | `mise run release-notes -- --check openspec/changes/design-ui-pass-foundation/proposal.md` | exit 0 | n/a: mechanical check, no code |
| n/a (no specs) | DESIGN.md and its sidecar stay readable by impeccable | user-level impeccable skill: `scripts/impeccable doctor --json` | no finding beyond those on `main` | n/a: mechanical check, no code |
| n/a (no specs) | The app is unchanged | `git diff --name-only main...HEAD` | no path under `lib/`, `test/`, `assets/`, `windows/` or `tool/` | n/a: mechanical check, no code |

## 0. Branch gate and assumptions

- [x] 0.1 Record the branch gate, run by hand on 2026-12-08 because of sh1ny/specwright#258 (the owner approved reusing the Orca worktree): `sw` 0.39.1 present and reporting interface 3; the tree clean apart from this change's folder; `feat/design-ui-pass-foundation` at `f9a3da7`, equal to `origin/main`, 0 commits ahead; no archived change named `design-ui-pass-foundation`
- [x] 0.2 Verify A1: read `openspec/roadmap.md:19` and confirm it records the UI pass the owner approved on 2026-12-01; the mockups themselves are checked by the owner at the M13 close

## 1. ADR

- [x] 1.1 Write `docs/adr/0066-one-app-frame.md` (MADR, status accepted, dated 2026-12-08) from design D1 to D4, D11 and D13, carrying C1, C2, C3, C4, C5, C6, C7, C8, C9, C10 and C11, and add it to "In-force ADRs" in `openspec/architecture.md`; verify every carried id's fact is in the ADR text and the index row links the file

## 2. DESIGN.md

- [ ] 2.1 Add the frontmatter components of D12 (`rail-labelled`, `rail-item-labelled`, `answer-card`, `guide-card`, `raid-clock`, `data-table-row`, `data-table-header`, `palette`, `palette-row`, `kbd`, `empty-state`), built only from existing tokens; verify no existing token value changed (`git diff` of the frontmatter shows additions only)
- [ ] 2.2 Write X16 labelled rail (D1, D2), amend X11 into the frame's top bar, inspector and status bar (D3), amend X4 (the listening dot becomes Ink; Off, Starting and Stopping use Ink Tertiary) and point X12 at the clock slot (D7); X11 states A2 (the 960 px one-line top bar is a sum of widths, settled by `redesign-app-shell`'s layout tests at 960 px); verify each entry cites its decision
- [ ] 2.3 Write X18 answer card and amend X10 (D4), point X7 at the Scanner rule, and write X17 data table (D5); verify the X10 owner table of 2026-11-06 stays as history
- [ ] 2.4 Write X19 guide card (D6), X20 raid clock with the M13 interim chip (D7) and the same A2 note, X21 quest spot styles and the player marker (D8), X22 command palette and shortcuts sheet (D9) and X23 empty, loading, error and offline states (D10); verify each entry's sizes and keys match the design
- [ ] 2.5 Add the "Owner decisions (2026-12-01)" table and the "Owner answers (2026-12-08)" table with the seven answers, and the second use of the Verdict role (D11, D12); verify the seven answers match D2, D4, D7 and D9
- [ ] 2.6 Update `.impeccable/design.json` with the new extensions and components; run `impeccable doctor --json` and confirm no finding beyond those on `main`
- [ ] 2.7 Run `ce-noslop` in `mode:edit` on the new DESIGN.md text and the ADR, keeping every value, name and identifier; verify with a re-read that no size, token or key changed

## 3. Verification

- [ ] 3.1 Run `openspec validate design-ui-pass-foundation` and the release-notes check, and confirm with `git diff --name-only main...HEAD` that no file under `lib/`, `test/`, `assets/`, `windows/` or `tool/` changed; `mise run analyze` and `mise run test` run in the PR's CI, since no Dart file changes

## Workflow follow-up

- The owner signs off the frame against the mockups at the M13 close (`openspec/roadmap.md:31`); this change has no `[user]` task.
- Pre-ship review (OMP), PR as KintsugiBot, archive on the PR branch before reporting ready.
