# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| none (docs-only, `skip_specs: true`) | none | n/a | n/a: no spec scenarios; README prose is checked against the cited code in task 1.2 and by `openspec validate`, since tests never read README | n/a |

## 1. README area switcher

- [ ] 1.1 Rewrite the "What Targrid does" intro in `README.md` (line 13): areas Map, Scanner and Quests; Targrid opens on Map; switch areas in the left rail or with 1, 2 and 4. Fix the UI row of the source-layout table (line 178) to three areas that all stay mounted. Verify: `grep -n "top of the window\|two areas\|Both areas" README.md` prints nothing.
- [ ] 1.2 Check each sentence against the code cited in design.md Context, run ce-noslop `mode:edit` on the changed lines, and run `openspec validate readme-area-switcher --strict` and `mise run release-notes -- --check openspec/changes/readme-area-switcher/proposal.md`; both exit 0.

## Workflow follow-up

- Pre-ship review via OMP (`--route omp`), then specwright-pr ship and watch.
- After CI is green, archive on the PR branch (archive-only commit, `openspec validate` only).
