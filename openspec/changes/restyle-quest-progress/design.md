# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | Add a shared Ember progress bar and replace the current Progress pane's text-only loyalty list (`lib/ui/quests/quest_progress_view.dart:155-174,318-336`). |
| T2 State | No | The view already reads the current projection and access-action state. The restyle adds no persistent state or state machine (`lib/ui/quests/quest_progress_view.dart:112-116,233-242`). |
| T3 Concurrency | Yes | The pinned table header can cover a badge. Portrait leases update after composition and can finish asynchronously (`lib/ui/trader_badge.dart:33-44,194-246`). |
| T4 Boundaries | Yes | The bar will be a shared Dart widget. The current view's count labels are private to the pane (`lib/ui/quests/quest_progress_view.dart:189-218`). |
| T5 Volume | Yes | The current list builds rows from the effective mode's catalog (`lib/ui/quests/quest_progress_view.dart:103-104,117,126-131,164-176`). |
| T6 Risk | No | The existing fenced access writer and its undo action do not change (`lib/ui/quests/quest_progress_view.dart:239-242,265-285`). |

TIER: FULL

## Context

See [proposal.md](proposal.md) for scope. The owner approved the manual branch gate for this dispatched checkout. `sw version --json` reported 0.39.1/interface 3. `sw vcs state` reported clean `feat/restyle-quest-progress` at `8d8c19fab559f07299aade77860ecb2ce59a03b8`. After fetching `origin/main`, `git rev-list --left-right --count origin/main...HEAD` returned `0 0`. Neither main ref had an archive by this name, and the code and planning roots resolved to this checkout.

- The shell mounts `QuestProgressView` with the existing controller and picture cache (`lib/ui/quests/quests_screen.dart:61-73`). Progress reads the effective catalog before reading current winners. Its missing-catalog pane and progress-read notices are separate from Tree's graph status (`lib/ui/quests/quest_progress_view.dart:103-118,136-142`).
- Goal counts use affirmative catalog flags and recorded finishes. Null flags only raise the unchecked count (`packages/targrid_progress/lib/src/quest_catalog_queries.dart:85-123`). The view handles absent Lightkeeper coverage independently of the manual access control (`lib/ui/quests/quest_progress_view.dart:149-154,232-244`).
- The loyalty query does not guess an unset or invalid rank. The next target uses the next listed rank and exposes its player-level and standing thresholds, not a measured standing value (`packages/targrid_progress/lib/src/quest_catalog_queries.dart:127-168`). Task log records write task states; the ledger rejects other progress fields on that path (`lib/domain/task_log_events.dart:51-62`, `lib/data/database_progress.dart:564-570`).
- The existing trader row instantiates `TraderBadge` without a quest-state ring (`lib/ui/quests/quest_progress_view.dart:318-328`). Its viewport tracks composition once and an individual badge tests its render ancestor clips before acquiring a lease (`lib/ui/trader_badge.dart:29-51,192-231`).
- X17 defines row height, cell padding, sticky headers, typography and which columns can disappear (`DESIGN.md:748-761`). X24 defines the trader badge (`DESIGN.md:881-897`). The existing fixture test loads the bundled fonts and enters Progress through the shell (`test/ui/quests/quest_progress_layout_test.dart:13-40`).

## Decisions

### D1: Keep the bar shared and the goal cards local

- **Choice:** Add `lib/ui/ember/progress_bar.dart` with `EmberProgressBar({super.key, required int? done, required int? total, required String label, bool headline = false, bool allowComplete = true})`. The widget paints the track and proportional fill for known counts and a positive total. It uses Press for the track, Ink Secondary for partial fill, and Ok for a full bar when `allowComplete` is true. The default bar is 4 px and the headline bar is 8 px. It exposes the label and formatted count equivalent through semantics. Missing counts or a nonpositive total produce no painted meter or reserved layout height. The caller supplies any visible explanation for the missing value. The Progress cards keep their written counts and exclude the adjacent decorative bars from semantics so readers hear each count once. Progress uses `allowComplete: false` when a goal has unchecked flags.
- **Rejected:** Make a goal-specific widget in Quests. The List needs the same meter at 4 px without goal or trader dependencies. Also reject adding a progress notifier or theme API; the widget can read Ember's existing colors at build time.
- **Reversal cost:** Low before a second caller; the arguments bind the List's caller once it adopts the bar.
- **Important:** yes, because the List will use this interface.
- **Chosen by:** agent (Ormy). The owner had already approved the bar sizes and the design's non-color cues.

### D2: Make the loyalty table a single read-only scroll region

- **Choice:** Keep goal cards and the trader section introduction above a pinned heading and lazy trader rows in one vertical `CustomScrollView`. Put the `PinnedHeaderSliver` and the body sliver directly in the viewport, with no shared sliver group or decoration. Use outside padding for the viewport's insets. The existing badge ancestor-clip check needs to see each body sliver's overlap. The header paints an opaque fill in the table's surface color. Keep the existing missing-level and no-multiple-level messages (`lib/ui/quests/quest_progress_view.dart:157-160`), and show no column headers when there are no rows.
- Keep the table local to Progress. Share column widths between the headings and rows. Use X17's 46 px two-line row and 4 px vertical text padding at the default scale. In a wrapping trader name, drop the extra line-height leading at the outer edges of the paragraph so two Body lines fit. Increase the shared extent with the text scale instead of clipping. Give the full name to assistive technology and a tooltip when a name still ellipsizes.
- Use X17's header, row rules, hover and alignment. The read-only table has no sorting, selection or inert Tab stops. Preserve the viewport's usual keyboard scrolling. Keep Trader, Level and Next level needs visible. Hide Standing when the pane is too narrow. In that case the Next level needs cell prints the standing threshold, including zero or Unknown, and says it is unchecked.
- The level cell prints the recorded rank in tabular Geist. Pips follow the actual rank list; omit them for an unknown rank or if the whole list would not fit. Keep each badge's existing trader ID and cache binding. Stack the cards at 960 px and put them side by side when their pane is wide enough. Keep the same Lightkeeper access control mounted when the cards change direction, so a resize does not replace the focused control.
- **Rejected:** A general table with sorting, focus cursors and inspector selection would establish interactions Progress has no use for. Nested scroll positions would give the goals and rows separate scroll state and a more complex keyboard and hit-test path.
- **Reversal cost:** Low. A later interactive table can extract the parts it actually shares.
- **Important:** no; choice of widget structure and scroll ownership. Visible layout follows X17 and the approved Progress design.
- **Chosen by:** agent.

### D3: Do not add a commerce column or a standing check

- **Choice:** Keep the existing loyalty requirement and ADR-0058. Show no Spent column or reference to spending. Show unchecked standing on rows with a next target, plus one note that the game logs do not record standing. Use the same target, including an unknown or zero standing threshold when applicable. Do not compare it with other app facts.
- **Rejected:** A column made up of unchecked spending statuses would imply a requirement the season removed. Using another observation to mark standing met would change progression rules.
- **Reversal cost:** Low for the note and column layout; a new standing source needs its own change.
- **Important:** yes, because it changes how the player reads the approved layout.
- **Chosen by:** agent. Ormy chose this interpretation of ADR-0058 before the design was written; this is not a new owner decision.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|
| S1 | Scope | Restyle current Progress facts and actions | New facts and availability rules | Low | yes | user |
| D1 | Shared meter | Ember widget with two sizes; local goal cards | Goal-only meter or progress controller | Low | yes | agent (Ormy) |
| D2 | Table and layout | Local read-only table with one vertical viewport | Interactive table framework or nested scroll | Low | no | agent |
| D3 | Standing and commerce | Unchecked standing, no commerce display | Unchecked spending column or inferred standing | Low | yes | agent (Ormy) |

## Assumptions

None.

## Carried constraints

- **C1:** Do not derive a visual fraction from missing progress. The shared meter describes its written counts to assistive technology and makes no decision about goal eligibility. Kind: invariant. Destination: doc comment: `lib/ui/ember/progress_bar.dart` `EmberProgressBar`.
- **C2:** A full bar describes the goal's listed or required quests, not the unlock, and never uses the completion color when goal flags remain unchecked. Kind: invariant. Destination: spec: specs/quest-tree/spec.md → Requirement: Progress cards show known quest counts.
- **C3:** The trader table has no commerce fields or standing verification. Kind: deliberate gap. Destination: ADR 0058.
- **C4:** Badges acquire only when shown, including while the table heading is pinned. Kind: invariant. Destination: spec: specs/quest-tree/spec.md → Requirement: Progress compares loyalty in a read-only data table.
- **C5:** The table does not add selection, sorting or a new way to edit loyalty. Kind: deliberate gap. Destination: spec: specs/quest-tree/spec.md → Requirement: Progress compares loyalty in a read-only data table.

## Diagrams (FULL)

```mermaid
flowchart LR
    Controller[Existing progress and quest controllers] --> Pane[Progress pane]
    Pane --> Cards[Goal cards]
    Cards --> Meter[Shared Ember bar]
    Pane --> Table[Read-only trader table]
    Table --> Badge[Existing trader badge]
```

```mermaid
sequenceDiagram
    participant View as Progress viewport
    participant Badge as Trader badge
    participant Cache as Existing PictureCache
    View->>Badge: Compose a visible row
    Badge->>Cache: Acquire the matching catalog portrait
    alt Row still visible and identity matches
        Cache-->>Badge: Show portrait in the existing circle
    else Row leaves or header covers the badge
        View->>Badge: Reconcile visibility after composition
        Badge->>Cache: Release lease
    end
```

```mermaid
flowchart LR
    Query[Existing goal query] -->|finished, total| Card[Progress card]
    Card -->|counts, label, size, completion permission| Bar[EmberProgressBar]
    Bar --> Graphic[Painted ratio]
    Bar --> Semantics[Count equivalent]
```

## State & Ownership (FULL)

| State | Owner | Lifetime | Invalidation / rebuild | Authoritative copy |
|---|---|---|---|---|
| Effective catalog and current winners | Existing progress reader | Matching mode and wipe | Existing mode, wipe and revision notifications | Existing catalog and ledger |
| Lightkeeper access and write feedback | Existing manual progress controller | Current projection and pending action | Existing fenced save and reread | Existing ledger and action feedback |
| Scroll offset and hover | Progress viewport and visible row | Mounted Progress pane or row | Scroll, resize, pointer exit, unmount | Flutter scroll and pointer state |
| Portrait lease | Existing trader badge and cache | Same visible row, catalog identity and link | Scroll, layout, mode change or removal | Existing cache lease |

## Failure & Visibility (FULL)

| Component | Failure | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| Catalog or progress read | No catalog pane, or catalog counts with unknown recorded progress | Existing catalog settings or progress reread | Existing flow | Player sees the existing message |
| Goal count display | Cannot calculate a fraction | Show the existing written state | No retry needed | Player sees why the bar is absent |
| Access save or undo | Controller reports failure and keeps the previous value | Existing access control | Existing fence and pending rules | Player sees the existing failure reason |
| Portrait | Pending, refused, unavailable, or stale lease | Badge leaves initials in place | Existing picture policy | Player sees the name and initials |

## Resource Bounds (FULL)

| Resource | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Counts and goal widgets | One existing pass over the mode's quests and two cards | No widget per quest and no copied list | None | Same linear query, fixed-size result |
| Trader rows and pips | Lazy rows; draw pips only when the entire rank list fits the allocated cell | Extra rows remain scrollable. Level text stays when pips do not fit. | None | Layout and portrait work scale with mounted rows, not trader count |
| Picture requests and storage | Existing ADR-0069 cache limits | Use existing queue, admission, and fallback | Existing cache deadline | No new downloads for rows outside the visible clip |

## Flow & State Gaps (FULL)

A mode or wipe change must not leave the old fill, rank or access on screen. Progress still renders only current winners; a valid catalog can remain visible during a local read failure. Lightkeeper can still be recorded when the catalog has no requirement chain. A portrait that finishes during a scroll or resize is still tied to the existing badge lease. The table header must not cause a covered badge to count as shown. Prove the sticky-header and portrait behavior with a fixture and no new cache path.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why | Evidence that would change the call |
|---|---|---|---|
| Shared count-based meter | Yes | Both Quests views need the two approved heights and the same missing-value behavior | A later indicator that is not count-based |
| Read-only table bound to one viewport | Yes | Width and header geometry need to agree across the headings and rows | The first second use with matching table behavior |
| Table sorting, selection and separate portrait gate | No | Progress does not open traders; existing clip-aware visibility should handle a pinned header without a second gate | Fixture evidence that the actual header obscures a badge while leaving its lease active |
| Season, Collector and Lightkeeper path projections | No | Progress does not have those summaries and the restyle does not add rules | An approved change that owns those facts |

## Risks / Trade-offs

- A wide row with an unusually long name can use both lines and still ellipsize. Keep the full label and check row separation at both sizes.
- Do not use the example player level, season counts, “met” classifications, Collector item count, Lightkeeper step or path/XP as facts. Progress keeps its existing inputs. M14 exit tests use shipped fonts, temporary profiles and fixture catalogs.

## ADRs

- **In force:** ADR-0053 for independent goal counts; ADR-0058 for loyalty facts; ADR-0059 for Lightkeeper coverage and manual access; ADR-0066 for the app frame and Ember color roles; ADR-0068 for read ownership; ADR-0069 for picture admission and limits.
- **To record during apply:** No ADR. Add a Progress entry to X15 in `DESIGN.md` for the bar and pip styles. Add completed progress bars to the Saved Green uses. Note in X17 that Progress is read-only and has no sort buttons, keyboard row, selected row or table Tab stops.
