# 0066 - One app frame

- Status: accepted
- Date: 2026-12-08
- Change: `design-ui-pass-foundation` (M13)
- Keeps: [ADR-0037](0037-interface-colours-come-from-the-ember-theme.md), [ADR-0039](0039-amber-on-the-map-means-selected.md), [ADR-0031](0031-raid-timers-are-projections-of-log-times.md), [ADR-0019](0019-scan-hotkey-on-the-capture-input-thread.md) and [ADR-0064](0064-one-settings-writer.md).

## Context

Today one top bar holds a three-segment Map, Scanner and Quests switch, and one answer strip sits above every area. M13 gives the whole app one frame, following the UI pass the owner approved on 2026-12-01 (`openspec/roadmap.md:17-19`), and M14 to M18 add Market, Hideout, Loadout and more areas that must fit the same frame. DESIGN.md changes with each restyle. The frame binds the layout of every later area, so it needs a record that does not change when DESIGN.md is restyled.

DESIGN.md holds the components and their values: X16 labelled rail, X17 data table, X18 answer card, X19 guide card, X20 raid clock, X21 quest spot styles, X22 command palette and X23 empty states, with X4, X10 and X11 amended and pointers in X7 and X12. This ADR records the structure they sit in and the rules the later changes must keep.

## Decision

**The frame.** Columns: a labelled rail 64 px wide, the main column, and a 352 px inspector. Rows: a 44 px top bar, the content, and a 28 px status bar. Above 1,080 px the inspector is docked; at 1,080 px and below it is an overlay sheet over a scrim that closes it. Areas stay mounted under Settings and under the overlay inspector. Layouts are specified and tested at 960 × 720, 1,081 × 720 and 1,920 × 1,080. 960 px is a test point, not a minimum window size. Bar heights are minimums: the bars and their items grow with the text scale instead of clipping.

**Areas and views.** Every area, present or still to come, is a labelled rail item. An area's views are tabs in the top bar, and the inspector holds the area's tabs. Areas that are still to come appear dimmed, keep their label and tooltip, and do nothing when pressed. Marker group chips and detail switches stay in the Map inspector (DESIGN.md owner decision C2).

**The answer.** The answer comes first on the Scanner at every width. On the Map it is a floating card, shown only while there is a current item with a decision. No other area shows the answer.

**Colour.** Ember stays. Amber marks only the selection and the one primary action.

**Focus.** Focus layers, top first: the palette or shortcuts sheet, an open menu or popover, the overlay inspector, the area. Escape acts on the top layer only. One rule restores focus in every case.

**Spec deltas.** This ADR changes no spec. Each requirement the frame changes is written by the change that builds it:

| Change | Requirements |
|---|---|
| `redesign-app-shell` (M13 change 5) | `workspace-shell` "Answer precedes the workspace", "Selection semantics survive the new layout", "Top bar keeps navigation and timers reachable", "Inspector preserves the workspace" (tabs) and "Status actions lead to their controls"; `map-controls` "The map takes the main column" and "The rail exposes floors outside its viewport" (its "A marker popup overlaps the rail" scenario becomes "a marker bubble never overlaps the rail"); `scan-correction` "The offer appears with the answer strip on Scanner and Map" and "The offer fits in the answer strip without its own scroll bar"; `latest-accepted-scan` "The answer strip can return to the latest scan" and "Map shows scans in its one answer strip"; `map-marker-popups` "Bubble tracks the badge within the viewport" and "Marker selection opens one bubble" (a selected marker without a bubble when not even the fallback fits); `local-stats` "The Stats dialog shows the current mode's stats" (the Stats button moves to the rail); `item-icons` "Icons download only for shown items", "One download per item at a time" and "The answer strip shows the item's icon" (the Scanner block and the Map card show the icon); `verdict-presentation` "One plate per verdict" and "Price on the Flea and Trader plates" (the Map card's 26 px compact plate, its price beside it); `scan-decisions` "An accepted scan becomes the current selection" (the Scanner block and the Map card, not one strip); `settings-page` "General, Live scan and Map sections" (Game mode shows in the top bar); `scanner-workspace` "Scanner main column sections" (the answer block first); `verdict-presentation` "One-line verdict reason" (no reason on the Map card's compact plate) and "Price freshness tag" (the tag on the Scanner block and the card's Flea price); the remaining "answer strip" wording in other requirements, renamed where the behaviour is unchanged; `raid-timers` "Timers show in a strip in Blackgrid's window only" (the interim chip); `settings-page` "Settings opens as a page" |
| `add-empty-and-error-states` (change 6) | Empty and error wording |
| `redesign-map-inspector` (change 7) | `workspace-shell` "Inspector preserves the workspace" (Map tabs); `map-controls` "This raid lists the matched extracts" |
| `add-command-palette` (change 8) | `workspace-shell` item search becoming the palette; `settings-page` "Settings sections and their order" (a Shortcuts section); `map-controls` "Map shortcuts step floors and reach the rail"; `map-help` "Help lists the map controls". Item rows show a cached icon or the generic icon and never request one, so `item-icons` keeps its text; `verdict-presentation` "One plate per verdict", "Price on the Flea and Trader plates" and "One-line verdict reason" (the rows' compact plate, price beside it, no reason line) |
| `add-update-check-and-whats-new` (change 9) | "New" in the rail becoming active |
| `add-raid-clock` (M16) | `raid-timers` "Timers show in a strip in Blackgrid's window only" again, for the clock and its popover |

"Marker selection is cleared consistently", "The rail supports keyboard and screen reader navigation" and X13's rail priority sentence keep their text.

### Rules later changes keep

- **C1:** Every area, present or still to come, is a labelled rail item; an area's views are top-bar tabs; marker group chips and detail switches stay in the Map inspector.
- **C2:** Amber (Ember) marks only the selection and the one primary action; the focus ring and the text caret keep their Ember roles. Unread dots, counts, progress, values, search matches, the live scan dot and the player marker are not amber.
- **C3:** The answer is first on the Scanner at every width, with its recovery states. On the Map the item card shows only while there is a current item with a decision, and the separate Scan needs review notice only while a correction offer is pending (under the card when an earlier item is still current), its dismissal keyed to the offer's `reportId`. Nothing else takes that slot and no placeholder holds it. The no-marker note shares the top-band stack with it (DESIGN.md X18, X23) and is not an answer. No other area shows the answer.
- **C4:** Frame and map keys act only while Targrid's window has focus, and single keys only when no text field has it (Ctrl K works in text fields too). The focused control's and the top layer's own keys, such as the palette's Up, Down, Tab, Enter and Escape in its input, are not shortcuts and always act. The legacy scan key is the one exception until M15 retires it.
- **C5:** Ember's shared token values do not change for the frame; a wider rail is a Targrid component.
- **C6:** Each spec requirement the frame changes is written in the change the table above names for it, not before.
- **C7:** The Map card has no timer and no Found in raid or correction controls. Its dismissal belongs to one inspection, and "Open in Scanner" never selects the item again.
- **C8:** Until change 8, the top-bar search and Ctrl K stay today's item search.
- **C9:** Until `add-raid-clock`, the clock slot shows today's timers with today's settings and the log-time projection of ADR-0031, and nothing else.
- **C10:** Every float, sheet and palette of the frame is inside Targrid's own window: nothing is drawn over the game, and no screen uses a webview.
- **C11:** Areas stay mounted under Settings and under the overlay inspector. The overlay has a scrim that closes it and keeps the covered area out of the keyboard order. Whenever a layer opens or closes or a command moves the player, focus follows one rule over visible, unscrimmed controls: the destination's own focus target, else the opener, else the overlay inspector's current tab, else the area's main region.

## Alternatives

- **Record the frame only in DESIGN.md.** Rejected: DESIGN.md changes with each restyle, and the frame binds the layout of every later area.
- **Ember's four-column grid with a shared 268 px sidebar column.** Rejected: only some areas have a sidebar, and a shared column would sit empty on Map and Scanner. An area that needs a list draws it inside its main column.
- **Widen Ember's `rail` token to 64 px.** Rejected: shared token values do not change. The labelled rail is a Targrid component beside Ember's `rail`.
- **Keep the answer strip in every area.** Rejected by the owner on 2026-12-01.
- **Write the spec deltas now.** Rejected: specs would describe a frame no build satisfies.

## Consequences

- Change 5 (`redesign-app-shell`) builds the frame and its layout tests at the three test sizes. Those tests settle whether the 960 px top bar fits on one line, which is a sum of widths until then.
- Every later area must add a labelled rail item and put its views in the top bar. It cannot add its own top bar or its own copy of the answer.
- Key bindings stay in Settings and are saved through the one Settings writer (ADR-0064). The scan key keeps its own rebind path (ADR-0019) until M15.
- The 2026-11-06 Direction B answer strip stays in DESIGN.md's history. X10's text is replaced.
