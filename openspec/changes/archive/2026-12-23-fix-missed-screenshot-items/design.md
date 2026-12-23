# Design

## Triage

| Trigger | Applies? | Reason |
|---|---|---|
| T1 Components | Yes | The screenshot reader calls the application adapter, which calls the domain matcher. |
| T2 State | Yes | The per-snapshot match index gains name references. |
| T3 Concurrency | Yes | Matching runs off the caller's isolate. |
| T4 Boundaries | Yes | Screenshot matching consumes the title pixels as well as text. |
| T5 Volume | Yes | Catalog size determines the number of comparisons. |
| T6 Risk | Yes | Local pictures can contain personal details. A wrong ID can change advice. |

TIER: FULL

## Context

### Requirements, in order

1. Name an item only from one clear inspect window in a full screenshot. Preserve previous successes and refusal reasons. Keep shared display names ambiguous, even if a slug wins. A right refusal beats a wrong ID.
2. Recover a supported model digit and a supported base weapon under an added name. Never infer a loadout. Keep the original OCR, picture evidence and found-in-raid reading together.
3. Compare every case privately. Require no lost correct answer and no new wrong acceptance. Do not treat provisional names as confirmed. Complete the labelled comparison before M15 change 5.

Who we defend against: nobody hostile. The real cases are identical and near-identical names, added preset names and ordinary OCR slips.

Not building: the screenshot switch, live wiring, changes to the hook, hotkey, window capture, trader standing, raid panels or exit lists, any UI or wording change, or support for half-covered titles. The item must be in clear view. Stop for a UI decision rather than changing the correction offer. See proposal S1.

### Where the decision happens

`lib/application/scan_input.dart:430-456` sets the screenshot policy, returns job refusals directly and sends recognised evidence to the shared matcher. The worker checks the strip and returns one intact title (`lib/data/vision/inspection_recognition.dart:277-303`). The preview contains the thresholded OCR input unless downscaled (`lib/data/vision/inspection_evidence.dart:130-149`). The adapter ranks off-isolate and reports `matcherFailed` on error (`lib/application/recognition_matcher.dart:77-102`).

The index scores slugs but groups by display name (`lib/domain/title_matching.dart:536-560`). The last number can restrict the field before ranking (`lib/domain/title_matching.dart:686-705`). Confirmation below .05 is not enough below .03 without quantity agreement (`lib/domain/title_matching.dart:483-501`). Shared names can veto an otherwise clear winner (`lib/domain/title_matching.dart:734-747,761-785`). ADR-0021 records the wrong Weapon case that this prevents (`docs/adr/0021-shared-display-names-are-ambiguous.md:10-18`).

### Offline measurements

A1 covers the private inputs. On base `2583cb6`, a temporary headless probe decoded isolated copies at native size, ran `InspectionRecognitionJob` with screenshot policy and the existing verified Release vision runtime, then called `matchTitle` on the 5,462-item PvP snapshot. These are measurements, not owner labels. Each returned one header. Widths below are the bounded binary crop, not the original region.

| Sample | Scale, marker, crop | Best / next | Cause and expected result |
|---|---|---|---|
| 317 Weapon case | 4/3, .965, 182x33 | 1 / .90909 | Exact text. Shared display name veto, not margin. Keep ambiguous. |
| 338 Medicine case | 1, .907, 192x34 | 1 / .92308 | Same veto despite exact text. Keep ambiguous. |
| 320 SJ1 | 4/3, .965, 502x33 | 1 / .97297 | SJ12 trails by .02703. Confirmation is 1 but the last number is 1, below 10. D2 should name SJ1. |
| 312 AK-545 | 4/3, .965, 544x33 | .66667 / .66667 | Base and Default tie. Confirmation prefers Default. The added name leaves 545 as the last number, not 39. D3 should name the base. |

At 3440x1440 the four December singles tested at that size, including accepted control 311, used x=1223 and a 666x22 region at different heights. At 1920x1080 both 338 and accepted control 337 used x=587 and 500x17. Ink reached the bottom row in accepted 311 and exact 320. The 317 binary crop was byte-identical to October 0013 at the same position. That compares rendered type and layout, not the installed font or a UI scale setting. There is no measured reason to change detection, scale, crop or OCR.

Both Weapon case IDs have the same title, short name and 5x2 footprint. One permits flea sale, one does not. A verified no-flea banner belonging to this item could separate them. Absence is not proof. Both Medicine cases are 3x3 and no-flea. Even that banner cannot separate them. In the source snapshot only one of each pair has the marked-only classification. It is not evidence that the pictured item came from there. Neither title gives variant provenance. Keep both candidates. Do not read another panel or pick by price, ID order or slug.

October inventory reported five ties among 57, three Weapon cases. The separate confirmed subset includes two Weapon cases and two other misses (`docs/qualification/m4/EVIDENCE.md:39-48`). Replayed copies 0013, 0007 and 0051 against the December snapshot: same Weapon case veto, exact M1 versus M2 at 1 / .97368, and two ammo packs at .89286 with a misread quantity of 188. Recover M1 under D2. The ammo tie has no such proof.

## Decisions

### D1: Keep the exception inside screenshot matching

- **Choice:** Give `processScreenshotFrame` a screenshot-specific default matcher with the existing callback signature. Reuse the off-isolate adapter and its error handling. Pass the original undownscaled crop and dimensions to a pure domain helper only for a single read screenshot title. Live calls keep the existing default. Do not infer the source from `fullClient` or a missing targeted result.
- **Rejected:** Changing shared score thresholds affects both live passes. Neither an OCR setting nor a new fuzzy matching library can decide which catalog variants share an identity. Use the existing scorer, string comparisons and binary crop.
- **Reversal cost:** low
- **Important:** no, internal to offline matching.
- **Chosen by:** agent

Inside the existing ranking call, allow the screenshot entry to opt into the two checks below. Keep the mode, empty, chrome, length, similarity and shared-name guards. Run checks only on `ambiguous`, never on a prior acceptance, a missing or downscaled crop, or an earlier failure. Use the same snapshot. Keep name and nullable short-name references by position in `TitleMatchIndex`, not another catalog or lookup service (`lib/domain/catalog.dart:52-69`). Use the full score field before the five-candidate display limit. Return the original rejection and candidate order on any failed check. No second isolate, job, OCR call or live setting.

### D2: Check the printed digit when both matchers agree exactly

- **Choice:** Substitute direct evidence for missing quantity only under the corroborated model digit requirement. Require exact trimmed raw text including punctuation and case, both scores 1 for the same ID, no shared display name and a positive margin below .03. Require exactly one differing space-delimited model token of ASCII capitals followed by `1`. Every other item within .03 of the best must match the rest exactly and have the same letters followed by a different single digit or by `1` and a different digit. Reject equal scores, another differing position, a repeated `11` competitor or any other close family. Do not reinterpret a quantity.
- **Rejected:** Text alone cannot distinguish a dropped digit. A second OCR read of the isolated first word changed its answer when the right edge moved by one pixel in 320. Use a small check on pixels already sent to matching rather than another native read or a font recogniser.
- **Reversal cost:** low
- **Important:** no, a local check on the measured cases. No general threshold changes.
- **Chosen by:** agent

Use the existing normalised binary crop, black ink on white. Split at runs of at least eight all-white columns. Require as many ink spans as whitespace words and match by ordinal. In the differing word require preceding letter ink and a separate final contiguous run of ink-bearing columns before a word break. The final glyph must be at least twice as tall as wide, at least four columns wide, have two adjacent solid columns from top to bottom and a foot across all but at most one column in one of the bottom three rows. Require ink on both sides of the stem in the foot. A missing break, another trailing glyph that does not fit, or uncertain alignment refuses. This checks a printed 1, not all digits. Keep original scores, confirmation and margin.

In 320 the first word spans columns [2,42), then nine blank columns. Its final glyph is 9x21 with three full columns and a nine-pixel foot. October 0007 has seven spans, the third ends with a 10x21 glyph, two full columns, a nine-pixel foot and ten blank columns. The final 5 in the first model of 312 was 14x21 without a full column. The same check passed both 1s and failed that 5. No saved pixel template.

### D3: Recover a complete base, not the closest prefix

- **Choice:** Only consider a zero-margin tie of exactly two highest IDs whose raw names are a base and that base plus ` Default`, in either order. Require unique display names and no other catalog name starting with the base plus a space. The base short name must be one whole model word containing letters and digits, present once in the base. Require the complete raw base followed by a space, that exact short name, a space and one alphabetic custom word other than Default. Allow only one `S` for `5` in the base model, or no slip. Keep punctuation and all other words exact. Match the original base portion once without recovery. Require normal acceptance of that same base, confirmation and margin at least .05. Use its match and the untouched full evidence.
- **Rejected:** Blind suffix removal would truncate named catalog variants. One measured family even repeats its own short name in a catalog variant. Correcting `S` alone in 312 left both scores at .70. Removing only the added name gave .95238 versus .77419 with confirmation .96154. Correcting both gave 1 versus .80769. The source catalog distinguishes a gun from a default preset. The suffix repeats the model, not the preset. The two printed model words were each 93 pixels wide.
- **Reversal cost:** low
- **Important:** no, bounded offline recovery, not a rule for every preset.
- **Chosen by:** agent

### D4: Keep qualification independent and local

- **Choice:** Follow `test-map.md` for the two comparisons. Freeze full-frame outcomes on unchanged main before implementation. Missing prerequisites are unverified, never a pass or permission for change 5. Use copies, not the owner's folder. Never commit or send a picture, path to a private picture, full OCR, crop, nickname, private manifest or report. Commit invented inputs only.
- **Rejected:** The shape check counts single-window matches without checking accepted IDs (`test/qualification/inspection_corpus_test.dart:468-484,523-534`). The historical report used a different scan path. Neither can prove absence of new errors. The current report mapping also counts all match rejections as nonfailures (`test/qualification/support/inspection_corpus.dart:797-809`). Treat `matcherFailed` as a failed case.
- **Reversal cost:** high for disclosure
- **Important:** yes, privacy and the cutover gate.
- **Chosen by:** user

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Scope | Offline only | General relaxation | low | yes | user |
| D1 | Entry | Explicit screenshot path | Shared gate change | low | no | agent |
| D2 | Digit | Exact text plus ink | OCR alone | low | no | agent |
| D3 | Suffix | Repeated model and clear base | Prefix match | low | no | agent |
| D4 | Evidence | Private per-case comparison | Totals | high | yes | user |

## Assumptions

- A1. The private measurements above are local observations that a reviewer cannot inspect. The owner has not confirmed the December identities or the meaning of the added name. Tasks 1.1 and 1.4 must reproduce D2 and D3 with independent readings. Stop for disagreement. Do not claim a general patch regression.
- A2. The labelled directory and catalog will still be available at build time. They are outside version control. Recheck before D4. No comparison has run in this plan.

## Carried constraints

- C1. Screenshot evidence must never silently change live matching. Kind: invariant. Destination: spec: specs/screenshot-scan-input/spec.md → Requirement: Single inspect window
- C2. Never resolve a shared display name by slug. Kind: invariant. Destination: spec: specs/item-title-matching/spec.md → Requirement: Corroborated model digit
- C3. Keep the original evidence when scoring a shorter base. Kind: invariant. Destination: spec: specs/item-title-matching/spec.md → Requirement: Added name after a repeated model
- C4. Require the private and confirmed comparisons before switching inputs. Kind: deliberate gap. Destination: spec: specs/screenshot-scan-input/spec.md → Requirement: Independent offline comparison

## Diagrams (FULL)

```mermaid
flowchart LR
  Reader --> Adapter --> Matcher
  Qualification --> Reader
```

```mermaid
stateDiagram-v2
  [*] --> Indexed: build from snapshot
  Indexed --> [*]: discard with snapshot
```

```mermaid
sequenceDiagram
  Reader->>Vision: full screenshot
  Vision-->>Reader: one intact inspection
  Reader->>Matcher: evidence and snapshot index
  Matcher-->>Reader: one outcome
```

```mermaid
flowchart LR
  Evidence --> Ordinary
  Ordinary -->|ambiguous only| Proof
  Ordinary -->|otherwise| Result
  Proof --> Result
```

## State & Ownership (FULL)

| State | Owner and authority | Lifetime and invalidation |
|---|---|---|
| Names | Immutable index from one snapshot | Rebuild with snapshot, never patch |
| Crop and scores | Vision evidence and matcher locals | One outcome, no retained new copy |
| Labels and baseline | Local operator, separate from results | Freeze before edits, discard scratch copies after comparison |

## Failure & Visibility (FULL)

| Failure | Result and observer | Recovery |
|---|---|---|
| No proof or ambiguous ID | Original refusal to offline caller | No automatic retry |
| Worker or matcher fails | Failed case, visible to operator | Investigate failure, not a rejection |
| Interrupted qualification | No comparison claim | Restart with same frozen inputs |

## Resource Bounds (FULL)

No new queue, timer, cache or native call. Two references per catalog item, linear like the index, no copy of item objects. Check at most one preview, capped at 256 KiB (`lib/data/vision/inspection_evidence.dart:15-16`). Walk columns without copying pixels. One additional normal match at most, only on the supported tie. With 10 or 100 times the items, index transfer and scoring passes grow proportionally for fixed titles. No new timeout. Feed private cases serially, never stage decoded frames together.

## Flow & State Gaps (FULL)

Each comparison freezes mode, snapshot and labels. Do not mix frames or borrow prior evidence. A mode mismatch stays a rejection. An interrupted or incomplete set cannot qualify. No recovery state survives restart.

## Mechanism Ledger (FULL)

| Mechanism | Build? | Reason and reconsideration |
|---|---|---|
| Digit and repeated-model checks | Yes | Both observed failures survive correct full text. Remove if the catalog distinguishes them directly. |
| Banner reader or icon lookup | No | The two Medicine cases even share flea status. Reconsider only with distinct labelled evidence. |
| New OCR engine, retry, persistent examples | No | No missing header or general OCR failure measured. Reconsider only on new reproducible misses. |

## Risks / Trade-offs

Other fonts, spacing, model numbers or nicknames may still refuse. Keep the rules narrow. The comparisons bound the evidence, not the error rate on future pictures. Report remaining misses by item name only.

## ADRs

Keep ADR-0012's separate worker and pure matcher, ADR-0013's live flow, ADR-0021's shared-name refusal and ADR-0040's per-inspection evidence. No new architectural boundary or ADR. The switch stays in M15 change 5.

## Review scope

Ask first: "What would an experienced operator set up here?" A simpler standard solution meeting every requirement blocks. Check existing settings, standard tools and maintained libraries before custom code. Answer "what can we delete?" and list unrequested work.

Block only a concrete failure of this brief or the spec, harm by a named in-scope actor in today's install, or a regression from main. Name the category and steps. List other notes once. Do not fix or repeat them. No new table, job, process, lock, retry scheme, cache or flag to settle a finding. Stop and ask about cutting the cause or accepting risk. Prefer library settings. Independent model families only. At most two design and three code rounds. After round one check only fixes and their effects. Escalate open blockers together at the cap. Apply proposal size limits and ask before any split.
