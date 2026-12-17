---
name: Targrid
description: "Targrid on Ember, the system it shares with Mythspine: a dark-first desktop companion for raid-time keep/sell decisions and the map, with layered near-black surfaces, hairline dividers and one warm accent. The answer comes first and is readable at a glance."
colors:
  accent: "#e9a14b"
  accent-text: "#eeab5c"
  accent-ink: "#1a1206"
  accent-soft: "rgba(233,161,75,.13)"
  accent-line: "rgba(233,161,75,.42)"
  focus: "#e9a14b"
  canvas: "#0c0c0e"
  panel: "#121215"
  raised: "#18181c"
  hover: "#1f1f24"
  press: "#26262c"
  hairline: "rgba(255,255,255,.07)"
  hairline-strong: "rgba(255,255,255,.12)"
  ink: "#e8e6e1"
  ink-secondary: "#aaa69f"
  ink-tertiary: "#87837c"
  prose: "#dcd9d2"
  ok: "#6fcf8e"
  warn-bg: "rgba(232,128,92,.08)"
  warn-line: "rgba(232,128,92,.28)"
  warn-ink: "#f0b49a"
  warn-strong: "#f7d0bd"
  err-bg: "rgba(240,96,96,.08)"
  err-line: "rgba(240,96,96,.3)"
  err-ink: "#f3a3a0"
  light-accent: "#d98a2b"
  light-accent-text: "#8a4c05"
  light-accent-ink: "#1d1206"
  light-accent-soft: "rgba(217,138,43,.14)"
  light-accent-line: "rgba(186,108,18,.5)"
  light-focus: "#8a4c05"
  light-canvas: "#f7f6f3"
  light-panel: "#efede9"
  light-raised: "#ffffff"
  light-hover: "#e6e3de"
  light-press: "#dcd8d1"
  light-hairline: "rgba(30,24,16,.09)"
  light-hairline-strong: "rgba(30,24,16,.15)"
  light-ink: "#1d1b18"
  light-ink-secondary: "#565149"
  light-ink-tertiary: "#6c675e"
  light-prose: "#2a2722"
  light-ok: "#2f9a57"
  light-warn-bg: "#fbeee6"
  light-warn-line: "#efc6b0"
  light-warn-ink: "#8a3d1c"
  light-warn-strong: "#6e2d10"
  light-err-bg: "#fbeaea"
  light-err-line: "#efbcbc"
  light-err-ink: "#9b2420"
  map-ground: "#0c0c0e"
  light-map-ground: "#0c0c0e"
  ok-fill: "#6fcf8e"
  ok-on-fill: "#0c0c0e"
  ok-bg: "rgba(111,207,142,.10)"
  ok-line: "rgba(111,207,142,.32)"
  ok-ink: "#a6e3ba"
  ok-strong: "#cdeed8"
  light-ok-fill: "#1f6b3b"
  light-ok-on-fill: "#ffffff"
  light-ok-bg: "#e8f5ec"
  light-ok-line: "#b5dcc2"
  light-ok-ink: "#1f6b3b"
  light-ok-strong: "#154d2a"
typography:
  display:
    fontFamily: "Literata, Georgia, serif"
    fontSize: "30px"
    fontWeight: 500
    lineHeight: 1.2
    letterSpacing: "-0.015em"
  headline:
    fontFamily: "Literata, Georgia, serif"
    fontSize: "22px"
    fontWeight: 500
    lineHeight: 1.25
    letterSpacing: "-0.01em"
  title:
    fontFamily: "Literata, Georgia, serif"
    fontSize: "19px"
    fontWeight: 500
    lineHeight: 1.2
    letterSpacing: "-0.01em"
  prose:
    fontFamily: "Literata, Georgia, serif"
    fontSize: "17px"
    fontWeight: 400
    lineHeight: 1.75
  prose-small:
    fontFamily: "Literata, Georgia, serif"
    fontSize: "14px"
    fontWeight: 400
    lineHeight: 1.6
  body:
    fontFamily: "Geist, system-ui, sans-serif"
    fontSize: "13px"
    fontWeight: 400
    lineHeight: 1.45
    fontFeature: "\"tnum\" 1"
  ui-heading:
    fontFamily: "Geist, system-ui, sans-serif"
    fontSize: "13px"
    fontWeight: 600
    lineHeight: 1.45
  control:
    fontFamily: "Geist, system-ui, sans-serif"
    fontSize: "12.5px"
    fontWeight: 500
    lineHeight: 1.45
  label:
    fontFamily: "Geist, system-ui, sans-serif"
    fontSize: "11.5px"
    fontWeight: 500
    lineHeight: 1.45
  verdict:
    fontFamily: "Geist, system-ui, sans-serif"
    fontSize: "22px"
    fontWeight: 600
    lineHeight: 1.2
  mono:
    fontFamily: "ui-monospace, Cascadia Mono, Consolas, monospace"
    fontSize: "14px"
    fontWeight: 400
    lineHeight: 1.7
rounded:
  s: "6px"
  m: "8px"
  l: "12px"
  pill: "999px"
spacing:
  xs: "4px"
  sm: "8px"
  md: "12px"
  lg: "16px"
  xl: "24px"
  2xl: "32px"
components:
  top-bar:
    backgroundColor: "{colors.canvas}"
    textColor: "{colors.ink}"
    height: "44px"
  rail:
    backgroundColor: "{colors.canvas}"
    textColor: "{colors.ink-secondary}"
    width: "52px"
  rail-item-active:
    backgroundColor: "{colors.accent-soft}"
    textColor: "{colors.accent-text}"
  sidebar:
    backgroundColor: "{colors.panel}"
    textColor: "{colors.ink-secondary}"
    width: "268px"
  inspector:
    backgroundColor: "{colors.panel}"
    textColor: "{colors.ink}"
    width: "352px"
  status-bar:
    backgroundColor: "{colors.canvas}"
    textColor: "{colors.ink-tertiary}"
    typography: "{typography.label}"
    height: "28px"
  button:
    textColor: "{colors.ink}"
    typography: "{typography.control}"
    rounded: "{rounded.pill}"
    padding: "0 12px"
    height: "28px"
  button-primary:
    backgroundColor: "{colors.accent}"
    textColor: "{colors.accent-ink}"
    typography: "{typography.control}"
    rounded: "{rounded.pill}"
    padding: "0 12px"
    height: "28px"
  button-quiet:
    textColor: "{colors.ink-secondary}"
    rounded: "{rounded.pill}"
    padding: "0 12px"
    height: "28px"
  icon-button:
    textColor: "{colors.ink-secondary}"
    rounded: "{rounded.m}"
    size: "28px"
  segmented:
    backgroundColor: "{colors.raised}"
    rounded: "{rounded.pill}"
    padding: "2px"
  segmented-option-selected:
    backgroundColor: "{colors.press}"
    textColor: "{colors.ink}"
  chip:
    textColor: "{colors.ink-secondary}"
    typography: "{typography.label}"
    rounded: "{rounded.pill}"
    padding: "0 10px"
    height: "24px"
  chip-selected:
    backgroundColor: "{colors.accent-soft}"
    textColor: "{colors.accent-text}"
  input:
    backgroundColor: "{colors.raised}"
    textColor: "{colors.ink}"
    rounded: "{rounded.m}"
    padding: "7px 10px"
  panel:
    backgroundColor: "{colors.panel}"
    rounded: "{rounded.l}"
    padding: "18px"
  card:
    backgroundColor: "{colors.raised}"
    textColor: "{colors.ink}"
    rounded: "{rounded.m}"
    padding: "10px 12px"
  row:
    textColor: "{colors.ink-secondary}"
    rounded: "{rounded.m}"
    height: "30px"
  menu:
    backgroundColor: "{colors.raised}"
    textColor: "{colors.ink}"
    rounded: "{rounded.l}"
    padding: "6px"
  toast:
    backgroundColor: "{colors.raised}"
    textColor: "{colors.ink}"
    rounded: "{rounded.pill}"
    padding: "8px 14px"
  monogram:
    backgroundColor: "{colors.raised}"
    textColor: "{colors.accent-text}"
    rounded: "{rounded.l}"
    size: "48px"
  verdict-keep:
    backgroundColor: "{colors.ok-fill}"
    textColor: "{colors.ok-on-fill}"
    typography: "{typography.verdict}"
    rounded: "{rounded.m}"
    height: "44px"
    padding: "0 16px"
  verdict-keep-later:
    backgroundColor: "{colors.ok-bg}"
    textColor: "{colors.ok-strong}"
    typography: "{typography.verdict}"
    rounded: "{rounded.m}"
    height: "44px"
    padding: "0 16px"
  verdict-check:
    backgroundColor: "{colors.warn-bg}"
    textColor: "{colors.warn-strong}"
    typography: "{typography.verdict}"
    rounded: "{rounded.m}"
    height: "44px"
    padding: "0 16px"
  verdict-sell:
    backgroundColor: "{colors.raised}"
    textColor: "{colors.ink-secondary}"
    typography: "{typography.verdict}"
    rounded: "{rounded.m}"
    height: "44px"
    padding: "0 16px"
  verdict-unavailable:
    textColor: "{colors.ink-tertiary}"
    typography: "{typography.verdict}"
    rounded: "{rounded.m}"
    height: "44px"
    padding: "0 16px"
  row-dense:
    textColor: "{colors.ink-secondary}"
    typography: "{typography.body}"
    rounded: "{rounded.s}"
    height: "24px"
    padding: "0 8px"
  freshness-tag:
    textColor: "{colors.ink-tertiary}"
    typography: "{typography.label}"
    rounded: "{rounded.s}"
    height: "20px"
    padding: "0 6px"
  freshness-tag-stale:
    backgroundColor: "{colors.warn-bg}"
    textColor: "{colors.warn-ink}"
  item-frame:
    backgroundColor: "{colors.raised}"
    rounded: "{rounded.l}"
    size: "96px"
  map-viewport:
    backgroundColor: "{colors.map-ground}"
  answer-strip:
    backgroundColor: "{colors.panel}"
    textColor: "{colors.ink}"
    typography: "{typography.body}"
    height: "76px"
    padding: "0 16px"
  toggle-switch:
    backgroundColor: "{colors.hairline-strong}"
    textColor: "{colors.ink-tertiary}"
    rounded: "{rounded.pill}"
    width: "28px"
    height: "16px"
  toggle-switch-on:
    backgroundColor: "{colors.ink-secondary}"
    textColor: "{colors.canvas}"
  history-row:
    textColor: "{colors.ink-secondary}"
    typography: "{typography.body}"
    rounded: "{rounded.m}"
    height: "38px"
    padding: "0 8px"
  rail-labelled:
    backgroundColor: "{colors.canvas}"
    textColor: "{colors.ink-secondary}"
    typography: "{typography.label}"
    width: "64px"
    padding: "8px 0"
  rail-item-labelled:
    textColor: "{colors.ink-secondary}"
    typography: "{typography.label}"
    rounded: "{rounded.m}"
    width: "56px"
    padding: "7px 0 5px"
  answer-card:
    backgroundColor: "{colors.raised}"
    textColor: "{colors.ink}"
    rounded: "{rounded.l}"
    padding: "8px 10px 8px 8px"
  verdict-compact:
    rounded: "{rounded.s}"
    height: "26px"
    padding: "0 8px"
  guide-card:
    backgroundColor: "{colors.raised}"
    textColor: "{colors.ink}"
    rounded: "{rounded.l}"
    width: "340px"
  raid-clock:
    backgroundColor: "{colors.panel}"
    textColor: "{colors.ink}"
    rounded: "{rounded.pill}"
    height: "30px"
    padding: "0 4px 0 10px"
  data-table-row:
    textColor: "{colors.ink-secondary}"
    typography: "{typography.body}"
    height: "34px"
    padding: "0 8px"
  data-table-header:
    textColor: "{colors.ink-tertiary}"
    typography: "{typography.label}"
    padding: "10px 8px 8px"
  palette:
    backgroundColor: "{colors.raised}"
    textColor: "{colors.ink}"
    rounded: "{rounded.l}"
    width: "640px"
  palette-row:
    textColor: "{colors.ink-secondary}"
    typography: "{typography.body}"
    rounded: "{rounded.m}"
    height: "38px"
  kbd:
    backgroundColor: "{colors.panel}"
    textColor: "{colors.ink-tertiary}"
    rounded: "4px"
    padding: "3px 5px"
  empty-state:
    textColor: "{colors.ink-tertiary}"
    padding: "24px"
---

# Design System: Targrid

<!-- Started on 2026-11-06 from brand/BRAND.md (Ember), the system Targrid shares with Mythspine. Everything above "Targrid extensions" is the shared Ember system, unchanged apart from this file's name, description and the Mythspine paragraph in the Overview. Targrid's additions are listed with their reasons under "Targrid extensions". The owner approved some widenings of shared rules for Targrid on 2026-11-06 (see "Owner decisions"). They are recorded only here, as approved family extensions; the shared kit in `brand/` and in Mythspine is not changed. Any further change to a shared token or rule goes to the owner first. -->

## Overview

**Creative North Star: "The Lamplit Workbench"**

A dark room, one warm lamp, and the work in the middle of the bench. Ember is for tools people stay inside for long sessions (editors, knowledge tools, planners, consoles), not for marketing pages. The user's material sits in the centre; navigation is compact, quiet and always within one keystroke. Surfaces are layered near-blacks separated by hairlines. The only warm light in the room is the accent, Ember, and it is spent on whatever the user is touching: the current selection, linked references, the caret, keyboard focus and the one primary action.

The chrome uses compact Geist at 13px with tabular figures for lists, counts and metadata. The shared kit has a separate Literata role for long-form text: 17px with a 1.75 line height. Controls use monochrome one-stroke icons, pills and soft 8–12px corners.

Targrid uses Literata for standalone titles, such as the name of the item, quest or map on screen (Q4). It uses Geist for controls and the rest of the interface. A pin label uses Geist in the editor and in a list; what the player writes does not change the font of a control.

**Key Characteristics:**
- Dark-first; a warm paper-light theme mirrors the same structure under the same token names.
- One accent, Ember, reserved for selection, links, caret, focus and primary actions.
- Layered near-black surfaces divided by hairlines; shadows only on floating layers.
- Two type voices: compact Geist for the tool, Literata for the user's own words.
- Pills for controls, soft 8–12px corners for containers.
- One motion family: panels slide, stretch and collapse in 200ms with an exponential ease-out. Nothing else animates.

## Colors

A near-monochrome stack of warm-neutral greys with a single ember-amber accent; the light theme is the same structure on warm paper. Every role has a dark and a light value under one name (`tokens.json`).

### Accent
- **Ember** (`accent`): fills only. Used for the primary button, the selected-card edge, active drop indicators and badges.
- **Ember Text** (`accent-text`): the accent as text or icon. In light it drops to a deep #8a4c05 so small text stays readable on paper.
- **Ember Ink** (`accent-ink`): text on an Ember fill.
- **Ember Glow** (`accent-soft`): translucent fill for selected chips, active rail items, the current row and the focus halo.
- **Ember Thread** (`accent-line`): semi-opaque accent for selected borders and link underlines.
- **Focus** (`focus`): the 2px keyboard outline. Equal to Ember in dark; in light it matches Ember Text.

### Neutral
- **Night Desk** (`canvas`): the page itself: top bar, rail, main column, status bar.
- **Shelf** (`panel`): docked side panels and in-page panels, one step lighter than the desk.
- **Lifted Card** (`raised`): anything that sits on top: inputs, cards, menus, toasts, tooltips, monograms.
- **Hover** (`hover`) and **Press** (`press`): row and button hover; Press is the selected segment in dark (white in light, `segment-on`).
- **Hairline** (`hairline`) and **Strong Hairline** (`hairline-strong`): 7% and 12% white (warm black in light). Hairline divides regions; Strong Hairline outlines controls, chips and floating layers.
- **Ink**, **Ink Secondary**, **Ink Tertiary**: the three text levels: content, controls and secondary text, meta and labels and counts.
- **Prose** (`prose`): a half-step softer than Ink, only for long-form serif text, to cut glare.

### Status
- **Saved Green** (`ok`): the saved-state dot, completed progress bars and highest-rank loyalty pips (X15), and Targrid's Available and Done trader badge rings (X24).
- **Warm Warning** (`warn-bg`, `warn-line`, `warn-ink`, `warn-strong`): conflicts and things that need a look.
- **Soft Error** (`err-bg`, `err-line`, `err-ink`): failed saves, unreadable records, validation errors.

### Named Rules
**The One Lamp Rule.** Ember is the only hue in the chrome. It marks what the user is touching and nothing decorative. If two Ember fills compete on one screen, one of them is wrong.

**The Readable Ember Rule.** Ember as a fill and Ember as text are different tokens. Small text and focus rings use Ember Text / Focus; never set small text in the raw fill colour on paper.

**The Same Room Rule.** Light and dark share every token name, every structure and the same accent. A component may not branch on theme except through tokens (the scrim is the one documented exception, and it is a token too).

## Typography

**Display Font:** Literata (with Georgia, serif)
**Body Font:** Geist (with system-ui, sans-serif)
**Mono:** ui-monospace / Cascadia Mono / Consolas, for source or code views only

**Character:** A crisp, compact grotesk runs the machinery while a warm, bookish screen serif carries everything the user wrote. The split is semantic: if the words belong to the user's material, they are Literata; if they belong to the tool, they are Geist.

### Hierarchy
- **Display** (Literata 500, 30px, 1.2, -0.015em): the title of the thing being worked on. Balanced wrapping.
- **Headline** (Literata 500, 22px, 1.25, -0.01em): empty-state headings, title fields in forms.
- **Title** (Literata 500, 19px, 1.2, -0.01em): the name of a record in a side panel.
- **Prose** (Literata 400, 17px, 1.75; 16px on narrow screens): long-form content in a 66ch column.
- **Prose Small** (Literata 400, 14px, 1.6): summaries, notes, description textareas.
- **Body** (Geist 400, 13px, 1.45, tabular figures): the whole UI default.
- **UI Heading** (Geist 600, 13px): panel and sidebar titles. Chrome never goes larger than body size; hierarchy in the chrome comes from weight and colour.
- **Control** (Geist 500, 12.5px): buttons, segments, toasts.
- **Label** (Geist 500, 11.5px): section labels, counts, chips, status bar. Sentence case, never uppercase.

### Named Rules
**The Two Voices Rule.** User content is Literata; tool content is Geist. Never set a control in the serif or a long paragraph of user content in the sans.

**The Flat Chrome Scale Rule.** Chrome text lives between 11px and 13px. Anything bigger is a serif title belonging to the subject on screen.

**Targrid typography (M13 change 4).** The shared Ember roles above keep their sizes, but in Targrid Literata is only for standalone titles, including subject headers and dialog or sheet headings. Geist is the interface font. All input text and hints, including title and description fields, picker triggers and options, and list rows use Geist. Use tabular figures for prices, counts, times, durations and percentages, including in the Label role. Group displayed prices and counts with commas (`₽38,277`, `1,234`); leave timers, identifiers, names and editable values in their existing formats.

## Layout

The reference shell is a fixed desktop frame: four columns (icon rail 52px, contextual sidebar 268px, main `minmax(0, 1fr)`, inspector 352px) and three rows (top bar 44px, content, status bar 28px). Top and status bars span the full width. Products without a rail or inspector drop those columns; the proportions of what remains stay the same.

Spacing is a compact 4px rhythm with frequent 6/10/14px half-steps: 4–8px inside controls, 8–12px between rows and chips, 14–18px panel padding, 24–28px between page sections. Pages scroll inside the main column with 44px top and 32px side padding; long-form text caps at 66ch.

**Responsive.** At ≤1080px the inspector leaves the grid and becomes an overlay sheet from the right (with Float and a scrim). At ≤760px the rail and sidebar become one slide-in drawer behind a scrim, and prose drops to 16px. Inside the main column, components respond to the column's own width (container queries; `LayoutBuilder` in Flutter), not the window's.

### Named Rules
**The Centre Holds Rule.** Opening, stretching or closing a side panel never replaces the central subject. Whatever the user is working on, including an unsaved draft, stays mounted underneath.

## Elevation & Depth

Depth is tonal, not shadowed. At rest every region is flat: desk, shelves and lifted cards are separated by one luminance step and a hairline. Shadows exist only on things that float and must read as temporary: menus, the command palette, toasts, tooltips and overlay sheets. A scrim (`scrim`) sits behind modal layers.

### Shadow Vocabulary
- **Float** (`shadow.float`): menus, palette, toasts, tooltips, overlay sheets, a dragged item.
- **Seated** (`shadow.seated`): the selected option in a segmented control.
- **Focus Halo** (`0 0 0 3px` Ember Glow): text inputs while focused, with an Ember border.

### Named Rules
**The Flat Desk Rule.** Docked surfaces never cast shadows. If it is part of the shell, it is separated by tone and a hairline; if it floats, it gets Float.

## Shapes

Use Targrid's own line glyphs for app chrome and controls: 24-unit view box, no fill, 1.6-unit stroke, round caps and joins. The glyph takes the control's ink and does not repeat its accessible label. Map marker glyphs are a separate set. Geist body, control, label and UI heading use zero letter spacing.

Soft, small curves; nothing sharp, nothing bubbly. 8px (`rounded.m`) for rows, inputs, cards and icon buttons; 12px (`rounded.l`) for panels, banners, menus and monograms; 6px (`rounded.s`) for tooltips, tags and the focus outline. Anything you press to change mode or state is a full pill: buttons, segmented controls and their options, chips, toasts. Borders are always 1px; a dashed border means a fixed, read-only value or a broken link. Icons are 24-unit, one-stroke (1.6px, round caps and joins), monochrome, drawn at 16px (12–14px inside small controls).

### Named Rules
**The Pill Means Press Rule.** Pills are for controls; containers get soft corners. A pill-shaped container (except a toast or a graph node) or a square button is off-system.

## Components

Every component below is in `components.css` (class prefix `em-`) and on `specimen.html`. State is expressed with ARIA attributes (`aria-pressed`, `aria-selected`, `aria-current`, `aria-invalid`) so the styling and the semantics cannot drift apart.

### Buttons (`.em-btn`, `.em-ib`)
- **Shape:** full pill, 28px tall, 12px padding; large variant 34px / 16px (`data-size="large"`).
- **Default:** transparent with a Strong Hairline border, Ink text, Control type, 14px icon with a 6px gap.
- **Primary** (`data-variant="primary"`): Ember fill, Ember Ink text. One per view.
- **Quiet** (`data-variant="quiet"`): borderless, Ink Secondary.
- **Hover / Focus / Disabled:** Hover fill (primary brightens 7%); 2px Focus outline at 2px offset; 45% opacity with a not-allowed cursor, ideally with a hint saying why. No transitions.
- **Icon buttons:** 28px square, 8px radius, Ink Secondary; Hover fill and Ink on hover or when `aria-pressed`.

### Segmented controls (`.em-seg`)
30px pill track (Lifted Card, Hairline border, 2px inset inside the border) of 24px pill options in Ink Secondary; the selected option takes `segment-on`, Ink and the Seated shadow. For mutually exclusive views and tabs. Control heights here are at normal text scale; labels stay usable when enlarged.

### Chips (`.em-chip`)
24px pill, Strong Hairline border, Ink Secondary, Label type. Pressed or current: Ember Glow fill, Ember Thread border, Ember Text, without a tick. Filters and read-only tags; a removable chip carries an 18px round ✕. A filter can also open a popup.
 
### Pill select
28px Lifted Card pill, Strong Hairline border, Geist Control type and a down chevron. Open the Ember popup menu with the pointer or keyboard; Escape closes it without changing the choice.

### Fields (`.em-field`, `.em-input`, `.em-textarea`)
Lifted Card fill, Strong Hairline border, 8px radius, 7/10px padding; label above in 12px/500 Ink Secondary. Targrid uses Geist Body for field text, including titles and descriptions. Focus: Ember border plus the Focus Halo. `aria-invalid` turns the border Soft Error with the message below in 12px Error ink, and the value is not saved until fixed. Fixed values render as a 34px dashed row with a lock icon (`.em-fixed`).

### Containers (`.em-panel`, `.em-card`, `.em-row`)
- **Panel:** Shelf, Hairline, 12px radius, 18px padding, 14px gap. No shadow.
- **Card:** Lifted Card, Hairline (Strong on hover), 8px radius. The current card (`aria-current`) takes an Ember Thread border and a 3px inset Ember edge.
- **Row:** 30px minimum, 8px radius, Ink Secondary; Hover fill and Ink on hover or when current; trailing meta in Ink Tertiary.

### Banners (`.em-banner`)
Inline, never modal; they say what happened and what was kept. Info (Lifted Card, Strong Hairline), Warning (`data-tone="warn"`) and Error (`data-tone="error"`) triplets; 12px radius, 10/12px padding, 12.5px text, a leading 16px icon, a medium-weight first line, and 24px pill actions outlined in `currentColor`.

### Menus and toasts (`.em-menu`, `.em-toast`)
Menus are 220px+ Lifted Card panels, 12px radius, Float, 6px padding, with 8px-radius items carrying optional small descriptions or a key cap; an item with descriptions shows its name on its own line, the descriptions below in Label type and Ink Tertiary, and 8px of space above and below, without separator lines; arrow keys move (skipping disabled items), Escape returns focus to the opener. Toasts are Lifted Card pills with Float, bottom-centre, no motion: plain messages go after about 2.6s; a toast with an action (Undo) shows it as an Ember Text link and stays 8s. At most two stack.

### Save state (`.em-save`)
A 6px dot plus words: green Saved, Ember busy (Saving…, Unsaved changes), Error ink for not saved or conflict. Never claim a save that did not happen.

### Monogram (`.em-monogram`)
48px (24px small) Lifted Card tile with serif initials in Ember Text. Any record without a picture is complete with its monogram; a picture, when present, sits in the same frame and adds no chrome.

### Linked reference (`.em-ref`) (signature)
An inline link inside long-form text: Ink text with a 1.5px Ember Thread underline offset 4px; on hover or while its record is open, an Ember Glow background and a full-Ember underline. A broken reference has a dashed Ink Secondary underline. Opening it shows the record beside the text, never instead of it.

### Docked inspector (signature)
A 352px Shelf panel at the right with a tabbed segmented header, stretch and close. Stretching animates its width over the main column (rail and sidebar stay visible) and back; while stretched, the main column is inert and Escape collapses it. Closing returns focus to whatever opened it.

## Motion

**The One Motion Rule.** Only the panel family moves: sidebar collapse, inspector open/stretch/collapse, overlay sheets and drawers, all at 200ms on `cubic-bezier(.16, 1, .3, 1)`. Hovers, tabs, menus, the palette, toasts and banners change instantly. Reduced-motion users get effectively instant panels (1ms). Direct manipulation (dragging, panning, zooming) follows the pointer and lands instantly; that is not animation.

## Do's and Don'ts

### Do:
- **Do** spend Ember only on what the user is touching, and keep one primary button per view.
- **Do** separate docked regions with tone and a hairline; save shadows for things that float.
- **Do** set the user's own words in Literata and everything the tool says in Geist.
- **Do** show state in words as well as colour (Saved, Not saved, Changed elsewhere) and say what was kept when something fails.
- **Do** give every drag a keyboard and menu equivalent, and pair every spatial view with a non-spatial one.
- **Do** design both rooms at once: every new token gets a dark and a light value.

### Don't:
- **Don't** add a second accent hue, gradients, glows or decorative illustration to the chrome.
- **Don't** use uppercase labels, letter-spaced small caps or chrome text larger than 13px.
- **Don't** put shadows on docked panels or cards at rest.
- **Don't** animate hovers, tabs, menus or toasts.
- **Don't** make square buttons or pill-shaped containers.
- **Don't** imply something saved, synced or exported when it did not.


## Targrid extensions

Each extension builds on Ember and changes none of its existing token values. New tokens carry a dark and a light value. Where an extension widens a shared rule (X1, X6, X9), the owner approved it for Targrid only (see "Owner decisions"). Each entry says what Targrid needs that the shared system does not cover, and why.

### X1. Verdict plates (`verdict-keep`, `verdict-keep-later`, `verdict-check`, `verdict-sell`, `verdict-unavailable`)
**Need.** The verdict (Keep, Keep for later, Check / May Need, Flea, Trader, Price unavailable) is the answer the product exists to give. Today all six look the same (`.impeccable/review/current/10-scanner-history-item.png`). A player glancing away from the game has to tell them apart before reading the word.

**In Ember's idiom.** A verdict is a 44px plate with 8px corners (`rounded.m`). It is a container, not a pill, because it states a fact rather than offering a press. The verdict word is set in the Verdict type role (Geist 600, 22px), an approved exception to the Flat Chrome Scale Rule (Q1). Flea and Trader add the price in the same role. The reason sits on the line below the plate in Body and is never clipped. Tone, ordered by how strongly the answer protects the player:
- **Keep** is a solid green plate: `ok-fill` with `ok-on-fill` text (dark 10.2:1; light `#1f6b3b` with white, 6.5:1). It is the strongest plate on any screen (Q2).
- **Keep for later** uses the green triplet: `ok-bg` fill, `ok-line` border, `ok-strong` text (dark 12.6:1; light 8.8:1).
- **Check / May Need** uses the Warm Warning triplet: `warn-bg` fill, `warn-line` border, `warn-strong` text. That triplet already means "things that need a look".
- **Flea** and **Trader** are a Lifted Card plate with Ink Secondary text and the price in Ink.
- **Price unavailable** has a dashed Ink Tertiary border and no fill. In Ember a dashed border already means a missing or broken value.

No verdict uses Ember: Ember stays on what the player is touching (the One Lamp Rule). Hue carries the meaning first, but fill strength and border style still differ, so Keep (solid), Flea and Trader (neutral) and Price unavailable (dashed) can be told apart without colour. Keep for later and Check share a structure and differ by word and hue.

### X2. Dense data rows (`row-dense`)
**Need.** Requirement lists, price breakdowns, marker lists and raid stats are tables of short facts. Ember's 30px row fits about two thirds as many per glance.

**In Ember's idiom.** A 24px row (`spacing.xs` vertical rhythm, 8px side padding, 6px corners, Body type with tabular figures). Numbers are right-aligned in their own column, and trailing meta is Ink Tertiary. Hover and current states are the same as Ember's Row. Use it only for tabular data. Navigation and pickable lists keep the 30px Row.

### X3. Freshness tag (`freshness-tag`, `freshness-tag-stale`)
**Need.** Targrid's advice depends on how old its inputs are ("Prices: 11:08", "price time unknown", "Tracker up to date"). Stale data is the most common reason for Check, and it has to sit next to the number it qualifies, not in a separate panel.

**In Ember's idiom.** A 20px read-only tag with 6px corners (Ember's tag radius) in Label type and Ink Tertiary, with no border. Once a value is older than its freshness limit (one hour for prices), it takes `warn-bg` and `warn-ink` and says so in words ("price 3 h old").

### X4. Live-scan state
**Need.** Live scan watches the player's clicks and the scan key, and the player must always know whether it is listening.

**In Ember's idiom.** It reuses the Save state pattern: a 6px dot plus words. Off, Starting and Stopping have an Ink Tertiary dot with their own words; Listening ("Live scan on · F9 or click", with the player's key) has an Ink dot; Unavailable has an Error Ink dot and the reason. The word and the dot's strength tell the states apart. Listening used an Ember dot until the 2026-12-01 owner decisions kept amber for the selection and the one primary action. It lives in the status bar, and clicking it turns live scan on or off (X11). When the status bar is short of room, the reason shortens to 24 characters; the on and off words never shorten. The key and the other live-scan options are in Settings (X12). No new token is needed.

### X5. Item frame (`item-frame`)
**Need.** The game's item picture is the fastest recognition cue, and it needs more room than a 48px monogram.

**In Ember's idiom.** The Monogram frame (Lifted Card, `rounded.l`, no chrome) at 96px. An item without a picture shows its short name as a monogram in the same frame. The picture keeps its own pixels: no tint and no border.

### X6. Map ground (`map-ground`, `map-viewport`)
**Need.** The map viewport shows third-party artwork and project marker glyphs drawn for a dark ground. Marker role colours are checked for at least 3:1 contrast against a dark badge background (ADR-0023).

**In Ember's idiom.** One token with the same value in both rooms (`#0c0c0e`, Night Desk's dark value). Following the Same Room Rule, the map branches on theme only through this token, as the scrim does. Everything around the map follows the room. The map canvas is subject content, but selection on it follows the family (Q3): the selected marker, extract or pin is drawn in Ember, not in ADR-0023's cyan band, and it wins over that highlight. Hue 25° to 60° is reserved, so the only amber on the map means "selected". ADR-0039 records the chosen values: quest `#c5e063` (lime), loot `#7ed9c6` (teal), and the Scav extract label `#f59ab8` (rose) in the extract label palette (`lib/domain/map_zone_style.dart`: PMC `#7be495`, shared `#8cb4ff`, transit `#d29bf2`). The other role colours, the badge background and the at-least-3:1 contrast check stay. The fallback badge is the neutral `#c9cdbf`. Markers keep the project's own glyphs from ADR-0023 on the map and in every marker list (X13).

### X7. The Answer First Rule (Targrid's layout rule)
**Need.** At narrow widths today, settings panels come before the verdict (`.impeccable/review/current/16-scanner-narrow-960.png`).

**In Ember's idiom.** It adds to the Centre Holds Rule.

**The Answer First Rule.** At every width, the current item's verdict and its reason are the first thing in the main column, above the fold. Settings, evidence and history may collapse, move into the inspector, or drop below; they never go above the answer.

**In the app frame** (X10). The rule binds the Scanner: its answer block is first in the main column at every width. On the Map the answer is the answer card (X18), shown only while there is a current item.

### X8. Theme switch (System, Dark, Light)
**Need.** Ember designs both rooms, but Targrid has shipped only the dark one. The owner chose to ship both (Q6).

**In Ember's idiom.** A three-option segmented control in Settings: System (the default, following Windows), Dark and Light. The switch changes rooms instantly, with no animation (the One Motion Rule). Both rooms use the same token names; only `map-ground` keeps its dark value in the light room (X6).

### X9. Brand lockup exemption
**Need.** The header's "TARGRID" wordmark and "TRACK. PLAN. SURVIVE." tagline are set in tracked capitals, which Ember forbids in the chrome.

**In Ember's idiom.** The hex logo, wordmark and tagline form one brand asset. It is exempt from the no-uppercase rule and the Flat Chrome Scale Rule (Q5). The exemption covers only that lockup, in the top bar and on the startup screen. In the top bar the wordmark uses 0.16 em tracking. Every other label stays in sentence case.

### X10. Where the answer shows
**Need.** Players glance at Targrid for a few seconds at a time. The answer has to be where they look, without taking room from areas that have nothing to answer.

**In Ember's idiom.** The answer shows on the Scanner and the Map only (owner answer, 2026-12-08). Quests, and later Market, Hideout, Stats and Settings, never show it.
- **Scanner.** The answer block is first in the Scanner's main column at every width (X7). In M13 it keeps every state of the answer strip, the no-item states included: "Opening saved item data…", "Find an item" with the search hint, "Scan needs review" with the correction offers, "Item data unavailable", the earlier-mode scan line, and "Back to latest scan". Found in raid (Unknown, Yes, No) stays beside the plate, because it belongs to this item and can change its verdict. `add-empty-and-error-states` rewords the states under X23, and M15's `redesign-scanner-workspace` redraws the block; until then `answer-strip` is the Scanner's answer block.
- **Map.** A floating answer card (X18) while there is a current item with a decision, and a separate Scan needs review notice (X18) while a correction offer is pending, under the card when an earlier item is still current. With no current item and no offer, no card, notice or placeholder takes space on the Map.

Direction B's answer strip (approved 2026-11-06), one full-width strip under the top bar in every area, is replaced. Its owner table stays below as history.

### X11. Top bar, inspector and status bar
**Need.** The frame (X16) moves the areas into the rail. The top bar keeps what belongs to the area in front of the player and what is read as often as the verdict: the area's views, search, the raid clock, the game mode and the inspector toggle. The status bar says whether Targrid can see the game's files.

**In Ember's idiom.**
- **Top bar**, 44px on Canvas with a Hairline bottom edge, 10px right padding, 10px gaps. Left to right:
  - the hex logo in the 64px cell over the rail;
  - the "TARGRID" wordmark (X9);
  - the area's context: its views as an Ember segmented control (24px options, a 12px icon and label per tab, `segment-on` for the current tab), or, for an area with one view, its name in UI Heading;
  - the Search button, styled like an Ember input, 30px tall, at most 480px and at least 160px wide, with a 14px search icon and a "Ctrl K" key cap (`kbd`, X22). It reads "Search items, quests, maps and commands" when that fits, then "Search"; the icon-only button keeps the same action and shortcut;
  - free space;
  - the raid clock slot (X20);
  - the game mode chip: a 24px pill with a Strong Hairline border, a 6px state dot and the mode in Label type, opening the mode menu;
  - the inspector toggle, an Ember default button 28px tall with a panel icon and the word "Inspector", Hover fill and `aria-pressed` while open, tooltip "Inspector (I)". It keeps its word at every width where it is shown. Quests Progress has no inspector toggle. While Settings is open it is disabled, with the reason in its tooltip.
- **When the top bar is short of room**, it gives way in this order: the wordmark hides; the search shrinks from 480 to 160px; the clock chip compacts (X20). Nothing else shrinks; at 960px every other part keeps its size. That 960px fits on one line is a sum of widths (about 880px), not yet a measurement: `redesign-app-shell`'s layout tests at 960px settle it. The final fallback is in X16.
- Map, Scanner and Quests leave the top bar for the rail, and so do Stats, Import and Settings.
- **Search.** The top-bar button and Ctrl K open the same palette (X22). Ctrl F stays the Quests search (X15).
- **Inspector**, 352px on Panel with a Hairline left edge. Its header holds the area's inspector tabs as a segmented control, a tab's count in Ink Tertiary after its name, 10px vertical and 14px horizontal padding, and a Hairline bottom edge. The body scrolls on its own, with 14px padding and 14px between sections. Each area keeps its own current tab for the session. The current card in an inspector is Ember's current card (Lifted Card, Ember Thread border, 3px inset Ember edge). Map opens on Raid, followed by Plan, Markers and Pins. Raid shows matched extracts above the started-quest objectives on the current map. Plan stays empty until M16. Pins shows the selected map's saved-pin count when it is not zero.
- **Status bar**, 28px on Canvas with a Hairline top edge and 10px side padding. Items are quiet, 22px tall, 6px radius, Label type in Ink Tertiary, each with an optional 6px state dot: Ink (on, listening), Ink Tertiary (off, starting, stopping), `warn-ink` or `err-ink`. `ok` stays Ember's saved-state dot and is not used here. Hover is the Hover fill with Ink Secondary; an item in error uses Error Ink text.
  - Left group: screenshots, the game logs, and live scan (X4) until M15 retires it.
  - Right group, after free space: item data status, map data, progress. Item data status comes from the catalog's own status and its last successful download, never from a price's time: "Item data 14 min old" from the download time, "Item data out of date" from the status.
  - Live scan keeps its click to turn it on or off; every other item opens its Settings section. The game mode is in the top bar, not here.
- **Screenshot words**, by the watcher's status:

| Status | Words | Dot |
|---|---|---|
| `disabled` | "Not watching screenshots" | Ink Tertiary |
| `missing` | "Screenshot folder not found" | warning |
| `empty` | "Watching screenshots · none yet" | Ink |
| `watching` | "Watching screenshots" before any screenshot is read; "Screenshots · last 12 s ago" after one | Ink |
| `reading` | "Reading screenshot" | Ink |
| `unavailable` | "Latest screenshot not ready", in Ink Tertiary, since it clears on the next read; a file still being written stays here | Ink Tertiary |
| `error`, folder can't be opened | "Can't open the screenshot folder", in Error Ink | error |
| `error`, file couldn't be read | "Last screenshot couldn't be read" | warning |
| `error`, file too large | "Last screenshot too large to read" | warning |
| `error`, checking files failed | "Couldn't check the screenshot folder" | warning |

  `redesign-app-shell` passes the cause of an `error` with the status. Separately, the watcher (its sole writer) reports a polling-only flag for the current folder: set when the watch cannot be set up or its stream fails, cleared when a watch is set up again for that folder or the folder changes. A failed stream is not a folder or file status: the watcher sets the flag and keeps its current status instead of reporting `error`, so a readable folder reads "Watching screenshots · polling". `error` stays for an inaccessible folder and a file that cannot be read or checked. `redesign-app-shell` tests a failed stream with a readable folder apart from a missing and an inaccessible folder. The flag never hides a status: `missing` and `error` keep their own words, and while it is set the other statuses gain "· polling" ("Watching screenshots · polling") with a warning dot. Tooltips say what to do next; paths and raw errors stay in Diagnostics.
- **When the status bar is short of room**: logs, map data and progress shorten with an ellipsis first, in that order; then live scan's reason shortens to 24 characters. Screenshots, item data age and live scan's on and off words never shorten. Each item's full text is its tooltip and its accessible label, so a keyboard user hears it on focus; live scan stays one toggle.

### X12. Settings page

The current sidebar section has a Segment On fill, an 8px radius and Ink text. The highlight follows links, sidebar clicks and content scroll, and is exposed as selected to assistive technology. A selected section near the bottom stays highlighted when the page cannot scroll far enough to place its heading at the top.

**Need.** The Map and Scanner rails (X7) need one place for settings. A dialog that held them all would scroll inside a scroll.

**In Ember's idiom.** Settings opens in place of the answer strip, the work area and the inspector; the top bar and status bar stay. A Panel sidebar lists the sections. Its quiet Back button reads "Back to Map", "Back to Scanner" or "Back to Quests" according to where Settings opened. The page on the right is one scrolling column, at most 720px wide, with the page title in Literata Display and each section title in Literata Title. A setting has its name in Ink, a one-line explanation in Ink Tertiary and its control at the right. Changes save as they are made, with no Save button except for the Tracker token. Stats and Import stay dialogs.

| Section | Settings |
|---|---|
| General | Theme (System, Dark, Light; X8), game mode (PvP, PvE, Seasonal; also in the top bar), the full installed Version, and Check for updates (off by default) |
| Live scan | Live scan on/off (also in the status bar), scan key, record scan frames. A click scans whenever live scan is on, as today; there is no separate setting for it |
| Item and map data | Refresh item data, with its freshness |
| Local progress | As the `settings-page` spec describes |
| Game files | Game log folder, screenshot folder, follow logs |
| Raid timers | Show raid timers; time in raid, run-through and scav cooldown each on or off; run-through length (m:ss); Fence reputation per game mode |
| Alerts | As the `settings-page` spec describes |
| Maps | Save marker filters; download map artwork from tarkov.dev and GitHub, with each map's progress and what is available to use |
| Shortcuts | One Geist key dropdown per Map action: Jump to player, Fit map, Floor up, Floor down, Toggle Auto floor and Focus floor rail. Live scan keeps its own key picker. |
| Diagnostics | A collapsed section at the end, closed each time Settings opens: the log, screenshot and raid-panel status lines, the folders in use, and the saved screenshot's source and age (Map inputs); the latest scan's evidence, its stage timings and the 10 recent scans (Scans); and the data source URL, UTC times, record counts, cooldown end and age limits (Data sources). It holds the debug detail the Map and Scanner do not show |

**Rows and section list.** The Settings sidebar is 220px wide in the desktop layout. Its rows are at least 32px tall, with 14px line icons and 10px between icon and label. A small warning dot marks a current problem, not an empty folder, a check in progress or an unknown mode. Separate settings with a hairline and 12px vertical padding. Keep a setting's extra controls, status and save error on its side of the hairline, with 8px between the row and its extra content and 12px before the hairline. Put field labels above their boxes. Speed and Volume sliders use Ink Secondary and Hairline Strong, not amber. Game files, Item and map data, Shortcuts and Alerts introduce their controls with one muted sentence.

**Game files.** Show the effective path when known. Change opens the Windows folder chooser; Type a path opens the text-field fallback; Use automatic clears a custom choice. Show “Checking…” only without a previous result for the current folder and retain the result during a recheck. Show “Folder not found” on a completed missing check, even when automatic discovery has no path to show, or “Could not read folder” when the check fails. These two states earn the sidebar dot. Show “Found · no logs yet” or “Found · no screenshots yet” for an empty folder; otherwise show the elapsed age after “Found · newest log” or “Found · newest screenshot”. Checks read metadata only and never look outside the paths used by intake.

**Item and map data.** Below the introduction, align four columns inside the 720px Settings column: data and its state, age, source, and the refresh action aligned right. Show only datasets with recorded freshness; an absent timestamp is an en dash. Keep failure guidance and the existing rules for which refreshes are available.

Two controls stay on the work screens because they belong to what is in front of the player: Found in raid sits with the verdict on the Scanner (X10), and the marker switches and filters sit in the Map inspector (X13).

**In the app frame** (X11, X16). Settings opens from the rail's Settings item; its Back button and page layout stay. The game mode is also in the top bar, not the status bar. The section table follows the `settings-page` spec's sections and order.

### X13. Map controls and the marker list
**Need.** The player has to switch maps by hand, pick a floor, and turn each marker type on or off. They also search markers and quests. Direction B's first mock-up dropped all of these, and its colour dots lost the marker icons (owner feedback 2026-11-06).

**In Ember's idiom.**
- **Map picker.** The current map is a button at the top left of the map. The button and every map option in its Ember Menu use Geist Control; a check marks the current map. Following the logs picks the map when a raid starts; choosing a map by hand turns following off until it is turned back on in Settings, as today. The menu says so in a footnote. Below the footnote, a "Read latest screenshot" item keeps today's Read Latest action: it applies the newest saved screenshot to the selected map as assumed evidence. This is the only way to use a screenshot when the detected map differs from the selected one, or when the screenshot was saved before Targrid started watching. It is disabled while no screenshot folder is set and reads "Reading latest…" while it works.
- **Picker rows and map actions.** Each map option is 32px tall, with the current check at the left and a right-aligned, tabular count of the quests to work on. Use the same current plan as Next raid (X15), an en dash when unknown and no progress bar. Map help is last, after Read latest screenshot. Zoom in, Zoom out, Fit map and Center on player are four 28px buttons in a 36px-wide stack, 14px from the bottom and right edges. Browse markers is in Markers; Add pin is in Pins and uses the same visible center as N and the palette, or the artwork center before layout. The keyboard bindings do not move.
- **Raid and credit.** Keep the Open extracts heading above its rows or left-aligned empty message. Put the trader portrait beside the quest name and a muted trader and Started line. Give each objective a 16px check in a 28px target, with an 8px gap before the description. Keep the stepper at the right on short objective rows (30–36px); place it below the description when less than 156 scaled pixels are available after the check. Let long descriptions and additional controls wrap. The one-line 11px map credit takes the dark overlay's Ink Tertiary on Raised, with a 6px radius, 4px side padding and 2px vertical padding, so it remains readable over light and dark artwork.
- **Floor deck rail.** A dark floating card under the map picker, clear of credit and pin actions. The header shows the floor count, adjacent-floor arrows, and Collapse; the compact line shows the current floor, the arrows, an Auto tag when on, and Expand. List floors from top to bottom. Use a check for every visible floor and a neutral Segment On fill, semibold ink and a leading ink edge for the current one. Icebreaker has one checked deck; additive maps keep the checked `base` in position, with a dashed Below ground divider beneath it when needed. Clipped list edges fade and show how many more floors are above or below. Focused rail controls take priority over an overlapping marker bubble; otherwise the bubble is on top.
- If the map pane cannot fit the header, one row and the overflow cues, show the stepper until there is room. Keep the player's collapse choice unchanged.
- If scrolling would hide the focused floor, move focus to a row still in view without selecting it. When an explicitly collapsed rail grows tall enough to enable Expand, move focus from the stepper to Expand.
- **Floor following.** Where height data exists, use the ink switch below the header with a status of Following you, Waiting for a position, or Off. Mark the resolved player floor `You` whether Auto is on or off. Page Up / Page Down step to one adjacent floor, A toggles Auto, and F focuses the current row or Expand. The list has one Tab stop; Up / Down and Home / End select on Icebreaker and move focus on additive maps, where Enter or Space activates the row. Escape returns focus to the map before it clears a map selection.
- **Marker group chips.** In Markers, the read-only marker summary stays first if the selected marker has no room for a bubble. Next comes "One click per group. Detail filters are below." and a wrapping chip for each group with a detail row, in the same order as the rows. A chip counts the group's markers on the current map across all floors, whether they are visible or match the search. Yours counts saved pins. Use tabular Geist and grouped digits in Ink Tertiary for the count. A chip is pressed when every category in its group is on; a press turns them all off. If any category is off, pressing the chip turns them all on. The pressed label uses Ember Text. The chip announces its name, count, pressed and enabled state. One save changes only the group's categories on this map. During a save, the Markers switches and chips stay editable and show the latest choice for each setting. Show all and Hide all also stay enabled. The canvas uses the saved filters. Leaving and reopening Markers shows the saved choices without canceling edits. A failed edit falls back to the last saved value if there is no newer choice for that setting.
- **Detail filters.** Below the chips, "Find markers" (comma means OR; markers that do not match are dimmed, not hidden), "Quest name contains", and one quest trader chip per trader (X24), plus a text-only All. Below them, "Show all" and "Hide all", then every marker type by group (Extracts, Quests, Danger, Bosses, Spawns, Loot, Utility, Yours). Each row is 30px: the type's badge (ADR-0023's glyph in its role colour on the badge background, the same drawing as on the map), its name, its count on this map, and a `toggle-switch` on the right. A type that is off dims its badge and name.
- **Toggle switch** (`toggle-switch`, `toggle-switch-on`). A 28 × 16px pill track with a 12px knob. Off is a Hairline Strong track with an Ink Tertiary knob; on is an Ink Secondary track with a Canvas knob. The switch uses ink, not Ember. The whole row is the press target. Settings rows use the same switch.

### X14. History rows with pictures
**Need.** The player recognises a recent item by its picture before its name (owner feedback 2026-11-06).

**In Ember's idiom.** A `history-row` is 38px: a 30px item frame (X5, `rounded.s`) with the item's picture, the name in Ink Secondary (ellipsis when long), a verdict dot, and how long ago in Ink Tertiary. A row has one line and no source subtitle. A row recorded in another game mode than the current one shows that mode ("PvE") as a Label-type tag between the name and the dot, and a row from an imported scan shows an "Imported scan" tag in the same place; rows of the current mode from a live scan or a manual pick show no tag. The dot repeats the plate's language at 8px: solid green for Keep, a green ring for Keep for later, warning ink for Check, Ink Tertiary for Flea and Trader, and a dashed ring for Price unavailable. Current and hover rows follow Ember's Row.

### X15. Quests area

**Need.** A player can see which quests they can take or work on, and where. List comes first, Tree traces unlocks and finds quest rewards, and Progress shows goals and loyalty. Recorded state stays separate from availability. A quest is Available now only when the current local progress confirms every entry gate.

**In Ember's idiom.**

- **List.** All traders, known traders and Other share a 210px sidebar or a picker when the pane is narrow. Show recorded loyalty and the confirmed available count; an unreadable value is Unknown, not zero. Available now is the first status, followed by Active, Locked and Done. Keep one row per quest, with an X24 trader badge and a written state and first lock reason. Kappa only keeps quests known to be required. By map starts on; use the filtered map, then the quest's primary map or its sole known objective map. Use Multiple maps or Map not known when no single destination can be chosen. A Map action opens the map without selecting a marker.
- **List row geometry.** Quest rows and their loading placeholders are 44px at default text size; grow both together for larger text. Give rows one name line, one Ink Tertiary detail line and a bottom hairline. Selection uses Ember Glow and a 3px Ember edge. Align the 112px map-tag, 116px progress and 68px Map action columns at default scale. Drop the map tag first when the row has less than 500px of inner width. Give known required Kappa membership a star with a spoken label and tooltip.
- **Trader roster.** Rows are one line, 38px high with a 2px gap at default text size. The selected row has a rounded Hover fill and Ink text. The heading says “Available now, per trader” so the right-hand counts need no repeated label. Write LL3 or LL ?; a tooltip and spoken label give the full level or say it is unknown.
- **Empty filters.** When ready data has no matching rows, name the active filters. Offer the first single removal that restores rows: Kappa only, then map, then trader. If no single removal works but clearing all three does, offer Clear filters. Keep status and By map either way. If the selected status has no quests without filters, name that status and offer no button. Preserve the existing loading and missing-input messages.
- **Objective progress.** Use a 48 × 4px bar in List rows for recorded completions out of all listed objectives. Show a recorded zero, but omit the meter and count when no objective progress is recorded. Confirmed available quests without a meter can show Ready to start.
- **Next raid.** Count distinct Active and confirmed Available quests with required work not recorded complete on each known objective map. Prefer more quests, then more Active quests, then pack order. Use a 58px row at default text size with a short summary, Active work and pickups separately, a Map action and Other ideas when there are more maps. Other ideas opens an Ember Menu with the map name on its own line and the same summary below it. Grow the roster and suggestion rows for larger text. Filters do not change the suggestion. Hide the row when data is ready and there is no suggestion. Use one status line while an input is missing, and do not repeat a List banner's recovery.
- **Tree toolbar.** A trader picker shows the current trader and quest count, with an X24 badge where known. Next to it, a segmented control switches between Around selected, Whole trader (the default) and Kappa path. These change the scope inside Tree, not the top-bar tabs. "Find quest or reward item" sits at the end at 280px wide and moves below the controls at 960px. Ctrl F opens Tree and focuses the field only in Quests, with Settings closed. A reward pick puts a neutral box-and-× chip above the pane and shows the match counts for the selected trader and every picker option. A narrowed graph also counts its shown matches.
- **Tree scope.** Around selected shows the known prerequisite chain and immediate unlocks. An unlock can also require quests outside the drawing. Kappa path shows quests marked for Kappa and their known prerequisites, including Done quests. The inspector distinguishes quests not themselves marked for Kappa from quests with unknown flags. Narrowed nodes name their trader and can jump to that trader's Whole trader graph.
- **Pane.** The Panel header names the trader or narrowed graph in Literata Title and shows counts and a legend. Chains go left to right, largest first, without empty rows above them. Unlinked quests wrap in the Standalone grid. The graph scrolls in both directions over a faint 22px dotted viewport grid. Zoom in, Zoom out and Fit sit at its lower right. They stay the same size as the graph's nodes, text and hit targets scale together. Fit shows the full drawing. At a pane width of 1,080px or more, a read-only 168 × 92px minimap sits under the controls in a strip to the right and outlines what is visible.
- **Nodes.** Nodes are at least 196 × 50px with an 8px radius. The first line holds the quest name in Geist and the optional reward badge. The X24 trader badge pairs with the written state on the second line. Saving… or Not saved comes first, then the state, the trader name for external prerequisites, and the first lock reason or recorded objective count. Preserve the full text in the tooltip. Done recedes. Only Locked uses a dashed border. Failed has an error × and border.
- **Selection and focus.** Only the selected node uses Ember Glow fill and a 3px inset Ember edge. A path node uses a 1px Ember Thread border, still dashed when Locked; Failed retains its error border and mark. The 2px focus outline at a 2px offset stays separate and appears for keyboard focus, not pointer selection. The path dims other node surfaces, borders and links without fading their text as a group. Off-path surfaces blend at 55% over Canvas; use Ink Tertiary for their title and detail, keeping at least 4.5:1 contrast in both rooms. Without a selection, a reward filter dims nodes that do not match and edges that do not join two matches. Rewards stay badged when a path is selected.
- **Links.** Normal links are 1.5px Strong Hairline with a filled 6px arrowhead. Prerequisite links on the selected path use 2px Ember. Curves stay inside 26px column gutters; horizontal segments cross only empty slots. With 196px nodes the columns repeat every 222px. Known accepted states that exclude Finished produce a dashed link when it fits the drawing limit. Other links use solid strokes, as do dashes that would exceed the limit. The inspector still explains required states.
- **Menu and inspector.** Right-click, the Menu key or Shift F10 opens an Ember Menu: Lifted Card, at least 220px wide, a 12px radius and a Float shadow. Its state controls, owning-trader jump and Show details stay in place. The inspector shows the selected quest from List or Tree, or Tree reward matches. Open in List brings the quest into its actual status group and focuses its row, keeping any filter that still shows it. Only the inspector shows quest pictures, in a 2:1 frame. Objectives use 30px rows at default text size, with a struck-through name and filled check for completed work. Put counts and Optional tags at the right. Reveal the full objective text in its tooltip on hover or keyboard activation without changing row height. When readable progress has no record for an objective, draw an empty dashed mark and give the total once above the rows. Unreadable progress is not evidence that records are absent. Put the navigation actions together below the objectives and show rewards as tags by phase. The title's detail line names the trader, resolved map and required level when known; show the extra loyalty line only when loyalty locks the quest. Show required Kappa membership as a star and the word Kappa beside the trader metadata, with one spoken label, “Needed for Kappa”, including on Kappa path. Use tags for required Lightkeeper membership and unchecked flags, and show non-applicable tags only on Kappa path. The inspector lists all lock reasons, state and source, path and unlocks. A closed overlay returns focus to its opening quest, or to List when that row is no longer shown.
- **Missing data and progress.** The pane explains whether it needs a mode, is loading or has no task data. No data or duplicate quest IDs offer a jump to Item and map data in Settings. If only the graph cannot be drawn, List still shows the quests and the inspector says the path and unlocks cannot be drawn. An unreadable progress file leaves the catalog visible, shows Locked with a reason and no ring on nodes, keeps the recorded state Unknown in details, and disables state edits. Larger graphs with more than 2,000 gutter crossings draw one "All quests" grid without links; the inspector still shows the unlock path.

- **Progress.** Show the recorded player level beside the heading, or Unknown if it is not recorded. Kappa and Lightkeeper use 12px Panel cards on Canvas, with 16px insets and a 13px heading next to a 14px line icon. Stack the cards below 1,000px of available content width; side by side they share the taller height, including when Collector is open. Put the grey “of N” beside a recorded count, keep the full count in its spoken label, and put the count explanation on the info icon; it can be opened by mouse or keyboard. Omit a zero unchecked count. Keep Kappa's finished count separate from open quests: Available now, Active and the first lock reason from List and Tree. Lightkeeper's compact access checkbox stays flush with the card content, even when its requirements are unavailable. Trader loyalty uses a separate Panel with a title, an explanation of unchecked standing and a read-only X17 table with X24 badges. Put the level column close to the trader name, left-align its value and pips, and preserve the printed level if pips cannot fit. A known met player-level requirement uses a green check and green ink. Standing uses a dashed Unchecked tag and never gets a check.
- **Collector.** A neutral button in the Kappa card shows the found count or None marked yet. It opens an inline checklist in one column at 960px or two where the card has room. A row is 44–48px when its name fits on one line and there is no hand-in record or error to show. Names wrap and share a checkbox action with the picture. A tick records a find for this mode and wipe, not a hand-in. Under the button, the open list says “Hand-ins are unknown unless you recorded them. The game logs don't include them.” Show hand-in text only for records, including “Hand-in: Unknown” for a record Targrid cannot attribute to Collector. Accessible row names include the hand-in state even when unrecorded.
- **Collector controls.** Open Collector only when current progress can supply its order: unmarked items first, alphabetically within each group. While a closed list cannot open, the button looks unavailable and the reason is visible and announced. If an open list becomes unreadable, keep its order and show indeterminate, non-editable found checkboxes named “Found: Unknown.” Only the last row changed since opening has an Undo or Redo icon button, with a tooltip and accessible name. Reserve its space on every row so changing a mark or compensating never moves rows or rewraps their names; an error can add a line. When Collector is finished, say so without claiming which items the player checked.
- **Progress bar and pips.** A compact bar is 4px high and a headline bar is 8px. Use Press for the track and Ink Secondary for progress. Use Saved Green for a complete count only if no goal flags are unchecked. A full quest bar shows how many listed or required quests are finished, not whether the goal is unlocked. Leave the bar out when the count or total is unknown or there is no positive total. Pair the bar with a written count or state. Loyalty pips use a Press track and Ink Secondary fill through the recorded rank, with Saved Green at the highest listed rank. Each pip is 14 × 6px with 2px corners and a 3px gap.

### X16. The app frame and the labelled rail (`rail-labelled`, `rail-item-labelled`)

Quests and Map meet the work column edges, with hairlines between panes and no surrounding card. Scanner keeps its current inset until M15. In Tree, the full-width toolbar has 12px vertical and 16px side padding and a bottom hairline. Reward and notice lines use the same side padding; the graph meets the edges below.
**Need.** Every area needs a place that does not move when the next area ships. A switch in the top bar has room for three areas; M14 to M18 add Market, Hideout and Loadout. ADR-0066 records the frame; this entry holds its values.

**In Ember's idiom.**
- **Frame grid.** Columns: the labelled rail 64px, the main column `minmax(0, 1fr)`, the inspector 352px. Rows: the top bar 44px, the content, the status bar 28px. The top and status bars span the full width; the rail starts below the top bar, and the top bar's first 64px hold the hex logo centred over the rail. Ember's 268px sidebar column is not part of the frame: an area that needs a list on its left (Settings sections, later Market categories) draws it inside its main column, and its own entry says how wide it is and what it does at 1,080px and below.
- **Inspector.** Above 1,080px it is docked. At 1,080px and below it is the overlay sheet it is today: 352px (never more than 86% of the main area), under the top bar and above the status bar, with Float shadow, over a scrim that covers the main column. Clicking the scrim closes it. Opening moves focus into the sheet, closing returns focus to the opener, and while it is open the covered area is out of the keyboard order. The areas stay mounted under it. An open inspector that becomes an overlay takes focus, as today; one that becomes docked leaves focus where it is. Only the inspector sheet moves (200ms, none with reduced motion); the palette, sheet, menus, popovers and map cards appear and go without motion. Quests Progress shows no inspector, retaining its open state and selection for ordinary returns to List or Tree. Ctrl F and Find in Quests from Progress close only an overlay that would cover Tree search, then focus the field. They do not close a docked inspector.
- **Widths.** The rail stays docked and labelled at every width; Ember's 760px drawer rule does not apply. Layouts are specified and tested at three sizes: 960 × 720 (the smallest, the M13 exit criterion), 1,081 × 720 (the first docked width, where the main column is narrowest: 1,081 − 64 − 352 = 665px) and 1,920 × 1,080. 960px is a test point, not a minimum window size; below it the same rules apply and nothing is tested.
- **Focus layers**, top first: the palette or shortcuts sheet (modal); an open menu or popover; the overlay inspector; the area. Escape goes to the top layer only.
- **Restoring focus.** One rule for every case (a layer closes, Settings opens or closes, the palette runs a row or closes on Escape, the area changes, the opener is gone), considering only controls that are visible, focusable and not under a scrim:
  1. a destination that names its own focus takes it (a Settings section, which the `settings-page` spec focuses; a dialog's first focus);
  2. else the opener;
  3. else the top remaining layer's default, the overlay inspector's current tab;
  4. else the area's main region (Map canvas, Scanner answer block, or the visible Quests view).

  So at 960px with the inspector open: Settings' Back returns focus to the rail's Settings item; a palette item confirmed on Map, with the palette opened from inside the inspector, returns to that control; the palette's failed-source row opens Item and map data with focus on that section. Tests at 960 × 720 with the inspector open cover Settings' Back, Escape from Settings, a palette item confirmed on Map, and the failed-source row.
- **Final fallback.** When even the compacted top bar (X11) does not fit, as in a window narrower than the test points or with enlarged text:
  1. The search field becomes a 30px icon button ("Search (Ctrl K)") that opens the same search. The status bar items that never shorten drop their words only when they show a state dot, keeping the dot with the full text as tooltip and accessible label; an item without a dot (item data age) keeps its words. The mode chip, the Inspector toggle and every status action stay reachable by pointer and keyboard.
  2. The area's view tabs collapse into one menu button with the current view's name.
  3. The clock chip shows only its icon (values in its tooltip, accessible label and, from M16, its popover).
  4. The status bar's groups scroll sideways, each item still a Tab stop.
  5. The top bar becomes two 44px rows: the first keeps the logo, the area's view control, the search icon and the Inspector toggle; the second holds the clock chip and the mode chip, right-aligned. The content starts below both.
  6. When the first row still does not fit, its items wrap onto further 44px rows in the same order, each row starting at the left, so every control keeps its size and stays reachable. Nothing clips or overlaps.

  The labelled rail and the Inspector toggle with its word never collapse. Bar heights are minimums: the top bar, the status bar and their items grow with the text scale instead of clipping. A test at 1,081 × 720 with 150% text checks that every top bar and status bar action is reachable, a test at 640 × 720 checks the same, and a test at 320 × 720 with 150% text, where the measured compact controls exceed the width, asserts that the two-row top bar is active, that its first row has wrapped and that every top bar control is still hit-testable and in the keyboard order.
- **Rail.** `rail-labelled` is a Targrid component beside Ember's 52px `rail`, whose value does not change. It is 64px wide on Canvas with a Hairline right edge and 8px top and bottom padding.
- **Rail items.** Each item is 56px wide with an 8px radius, 7px top and 5px bottom padding: an 18px one-stroke icon, a 3px gap and a one-line label in the Label role, sentence case, never wrapped or truncated. Items sit 2px apart. States: rest Ink Secondary; hover the Hover fill with Ink; current (`aria-current`) Ember Glow fill with Ember Text icon and label; dimmed at 45% opacity.
- **Order.** Top group: Map, Scanner, Market, Quests, Hideout, Loadout; a 28 × 1px Hairline divider with 6px above and below; Stats and Import. Bottom group, pinned to the bottom: What's New (label "New", tooltip "What's new") and Settings. If the window is too short for every item, the top group scrolls and the bottom group stays pinned.
- **Areas still to come.** In M13, Market, Hideout and Loadout are dimmed (owner answer, 2026-12-08). They keep their label and stay reachable by keyboard so their tooltip can say "Market, coming later"; pressing them or their number key does nothing.
- **What the items open.** Stats, Import and What's New open dialogs and never take the current state. Settings is current while its page is open. Every item has a tooltip naming the area and its key ("Map (1)").
- **What's New.** New opens a standard Ember dialog titled “What's new in <version>”, without the build number. The bundled notes are scrollable and format the changelog's section labels, bullets, bold and code; inline link labels stay plain. Keep Close at the right and All release notes at the left. With checks on and a verified newer stable release, show “Version X is available” and Open release page separately from the installed notes. The two links open their own fixed or verified destination only on activation. Opening the dialog makes no request. New has no shortcut or palette command.
- **Count and unread dot.** A count, when an area's entry asks for one, is a 15px read-only tag with 4px corners at the item's top right, on Press with Ink text, Geist 600 at 11px; no area asks for one in M13. New shows a 6px Ink dot for unread installed notes, not for an available release. Neither is amber.
- **Keys.** 1 to 5 open Map, Scanner, Market, Quests and Hideout, and "," opens Settings; 6 is Loadout's key, reserved now so no binding can take it, and opens Loadout when it ships. They act only while Targrid's window has focus and no text field has it.
- **Keyboard.** The rail is one Tab stop. Up and Down move focus, Home and End jump, Enter or Space activates. Paint the 2px Focus outline at a 2px offset above neighboring items, inside the 64px column without adding row height or clipping it at the scrolling group edges.

### X17. Data table (`data-table-row`, `data-table-header`)
**Need.** Market, Ammo, Crafts, quest Progress and similar lists hold many comparable rows with pictures, plates and two-line cells. X2's 24px row is for short fact lists.

**In Ember's idiom.**
- **Rows.** Single-line rows are 34px; two-line rows are 46px (the name in Body at 13px × 1.45, the second line in Label type at 11.5px × 1.45, Ink Tertiary, 4px top and bottom padding). Both heights include the 1px Hairline rule at the bottom of each row. A table uses one row height throughout. Cells have 8px side padding, 16px for the first and last cell. Text cells are Ink Secondary and the row's name Ink. Number cells are Ink with tabular figures, right-aligned, with thousands separators and the unit next to the value.
- **Header.** Label type in Ink Tertiary, 10px top and 8px bottom padding, a Hairline bottom edge, sticky, on the surface it sits on.
- **Sorting.** A sortable header is a button. The sorted column's header is Ink with a 12px direction arrow. One column sorts at a time; activating the sorted header flips the direction. Sorting keeps the selected row selected and the keyboard row on its record. After a sort or a resize one row scrolls into view: the keyboard row while the body has focus, else the selected row. If the sorted column hides, the table sorts by its default column. If the focused header hides, for any reason, focus moves to the nearest visible sortable header, or to the body when none is left.
- **Row states.** Hover is the Hover fill. The keyboard row is separate from the selected row. The keyboard row shows the 2px Focus outline inset by 2px (rows touch). The selected row (`aria-selected`, at most one) has Ember Glow with a 3px inset Ember edge on the first cell and is what the inspector shows.
- **Keyboard.** Interactive tables have two Tab stops: the header row and the body. In the header, Left and Right move between sortable headers and Enter sorts. In the body, Up and Down move the keyboard row without changing the selection, Home and End jump, and Enter or a click selects the row and opens it in the inspector.
- **Read-only rows.** Quest Progress has no sort buttons, table Tab stops, keyboard row or selected row. A trader name can wrap to two Body lines with the outer leading trimmed. Keep its full text available in a tooltip and to a screen reader. Grow all rows together when text is enlarged. Reserve one more line for the requirements when the pane is narrow for its text scale.
- **Width.** No horizontal scrolling. Each table lists its columns by priority and measures its own width (smaller with a docked inspector or an area sidebar); the lowest-priority columns hide first, never the name or the table's main number. At 1,081px with the inspector docked, every table shows at least its name and main number.
- Empty and loading states follow X23. X2's 24px rows stay for short fact lists in panels and inspectors.

### X18. Answer card and Scan needs review notice (`answer-card`, `verdict-compact`)
**Need.** On the Map the answer is read over the map, only while there is something to answer (X10).

**In Ember's idiom.**
- **Card.** It uses the map float tokens in both rooms (X6): Lifted Card, Strong Hairline border, 12px radius, Float shadow, 8px padding (10px on the right), 12px gaps. Content:
  - the 48px item frame (X5 at 48px, 8px radius);
  - the item name in Literata 500 at 15px over the provenance line in Label type, Ink Tertiary;
  - the compact verdict plate;
  - the shown price in Geist 600 at 14px, tabular, over its source in Label type ("Flea" with the quote's X3 freshness label, or the trader's name);
  - an "Open in Scanner" default button, 28px;
  - a 28px Dismiss icon button.
- **Shown price.** For Flea and Trader it is the plate's own price. For Keep, Keep for later and Check it is the Flea price when the item can be sold on the Flea (`fleaEligible` not false) and has a quote; else the trader price with the trader's name and no age, since trader offers carry no time ("Therapist", with "Not on the Flea" when that is why); else "No price" in Ink Tertiary. A Flea price's age is the freshness tag for its quote: fresh, stale in the warning tone after an hour, "price time unknown" for a missing or future time. An item not sold on the Flea shows no Flea age. The verdict always comes from the decision; a missing price never changes the plate.
- **No Found in raid, no corrections** (owner answer, 2026-12-08). The card has no Found in raid control and no correction offers. Its plate shows the verdict for the item's current Found in raid setting, and "Open in Scanner" is the way to change it.
- **Compact verdict plate** (`verdict-compact`, used here and in X22). 26px tall, 6px radius, 0 8px padding, the verdict word in Geist 600 at 12.5px, with X1's tones, fills, borders and dashes unchanged. It never carries the price.
- **Layout on the map**, from measured rectangles: the left column (picker, and the floor deck 6px under it), the fixed bottom-right action stack (X13), the bottom-left stack (X19), the toast and the marker bubble.
  - The card lives in the top band, from 12px right of the left column's widest part to the pane's 12px right inset. It is centred in the band and at most 600px wide.
  - It is one row when its own width (the band, capped at 600px) is at least its measured one-row width: the 48px frame, the full provenance line or 120px of name (whichever is wider), the plate, the price block and both buttons, with their gaps and padding.
  - Otherwise it is two rows (frame, name and Dismiss; then plate, price and Open in Scanner), as wide as the band.
  - When even the two-row form does not fit (it needs about 300px), the card takes the top row across the map, and the picker and floor deck lay out below it. The floor deck's height shrinks as it does today. The actions stay at the bottom right.
  - When the top row is narrower than the two-row form, the card stacks into three rows: frame, name and Dismiss; then plate and price; then Open in Scanner across the row. The notice keeps its icon, words and Dismiss on the first row, its words wrapping to a second line, and puts Open in Scanner on its own row.
  - Only the name and the source line take an ellipsis; the plate, price and both buttons never do.
  - The card or notice and the no-marker note (X23) form one top-band stack. The note is not an answer and never holds the answer's place: with no card or notice it is alone in the top band, and otherwise it sits 8px under the card or notice, with the same width rules. In the top-row fallback the picker and floor deck lay out below the whole stack.
- **Marker bubble.** The reserved rectangles are the left column, the actual bottom-right action stack, the top-band stack and the bottom-left stack. The bubble keeps its rule (above the badge, then below, clamped, tethered, long content scrolls) inside the free region: the map pane minus the reserved rectangles, with 8px gaps.
  - It may use only a free part that holds its compact minimum in both width and height (the Close control and title line with padding). Among those it takes the one nearest the badge, and its content scrolls.
  - When no free part qualifies, the bubble may also use the top-band stack's and the bottom-left stack's space, never the left column or the action stack. It draws above those floats, which leave the pointer and keyboard order while it is open and return when it closes (Close or Escape).
  - So the bubble never overlaps the floor rail, X13's rail priority rule stays as it is, and no control is ever covered while operable.
  - When even that space cannot hold the compact minimum, no bubble is drawn. The marker stays selected without a bubble, as for an offscreen anchor; its details show in the inspector's Markers tab; Escape on the canvas or a click on empty map clears it, as today.
- **Overlay inspector.** While it is open the card stays under the scrim with the rest of the map.
- **Layout tests** at 960 × 720 (inspector closed), 1,081 × 720 (docked) and 1,920 × 1,080 cover the card with the note, floor deck, map actions and bottom stack: once with a marker bubble open, once with a selected pin's action bar (selecting a marker clears the selected pin), and, in change 6 (`add-empty-and-error-states`), once with the no-marker note (which never shows with a bubble); plus a narrow case where the fallback applies, and X16's 320 × 720 case with the stacked card and, separately, the wrapped notice, where every card and notice control is hit-testable and in the keyboard order. They assert more than that nothing overflows. Outside the fallback, every control is hit-testable and in the keyboard order. In the fallback, the bubble's Close works by pointer and keyboard, the displaced controls are out of the pointer and keyboard order while it is open, and they return when it closes. In a pane too small for the fallback, no bubble draws, and Escape and an empty-map click clear the selection.
- **Lifetime** (owner answer, 2026-12-08). The card stays until the player dismisses it (the button, or Escape) or a new inspection starts: a manual pick, an accepted scan, showing a scan, a correction or opening a history row, even for the same item. A Found in raid edit, a catalog refresh, an import or a mode change keeps the dismissal. The card has no timer. "Open in Scanner" only switches the area to the Scanner: it does not select the item again, so Found in raid and provenance stay as they are.
- **Focus.** The card never takes focus when it appears. In the Tab order it comes after the floor deck.
- **Scan needs review notice** (owner answer, 2026-12-08). While a scan needs review (a correction offer is pending), the Map shows a compact notice, separate from the item card. With no current item it takes the card's slot. When an earlier item A is still current, A stays current and its card is unchanged: the notice sits 8px under A's card in the top-band stack, above the no-marker note, or alone in the slot when A's card is dismissed. The correction controls stay on the Scanner. It uses the same float tokens, one row, 8px 10px padding and 10px gaps: a 16px warning icon in `warn-ink`, "Scan needs review" in UI Heading, an "Open in Scanner" default button (28px) and a 28px Dismiss icon button. It has no item frame, name, plate or price. Its dismissal is keyed to the offer's `reportId` and kept by the Map: a new offer from another scan shows it again, a re-query of the same offer does not, and an offer resolved to an item removes it, that item's card showing as a new inspection. `redesign-app-shell` tests a pending offer while A is current, once with A's card shown and once with it dismissed. It follows the card's slot, focus and Escape rules.

### X19. Guide card (`guide-card`)
**Need.** While guiding to a target, the player reads distance, turn and height with the map, not in a side panel.

**In Ember's idiom.**
- **Placement.** A map float (X6 tokens in both rooms), 340px wide (300px when the map is narrower than 700px), in the bottom-left stack. The credit line stays lowest, the guide card sits 8px above it, and the pin action bar sits 8px above the guide card. The floor deck's height shrinks to fit above the stack, as it does above the pin bar today. The toast keeps the bottom centre; when it would overlap the stack, it rises above the stack's top.
- **Header row**, Hairline below, padding 10px 8px 8px 12px: the target's glyph at 14px in its role colour; "Guiding to stop 1" (or "Guiding to <target>") in UI Heading; the target's name in Label type, Ink Tertiary, with an ellipsis; and a 28px close button, "Stop guiding".
- **Values.** Three values in a grid (1 : 1.25 : 1), 10px 12px padding: Distance, Turn and Height. Each has a Label-type name in Ink Tertiary over its value in Geist 600 at 22px, tabular, with the unit in Geist 500 at 12px, Ink Secondary. Turn shows a 14px turn icon and a word: "Right 35°", "Left 80°", "Ahead" within 10°, "Turn around" within 10° of 180°. Height shows a sign: "+4 m", "−3 m", "±0 m".
- **Footer**, Label type in Ink Tertiary with a 12px camera icon: which reading it used and how old ("From your screenshot 12 s ago · facing north-east"). When the reading is older than the limit `add-guide-to-target` sets, the footer takes `warn-ink` and says so ("Position 4 min old"), and the values stay.
- **Missing readings.** With a position but no facing, Distance and Height show and Turn reads "–" ("No facing in this screenshot"). With no height, Height reads "–". With no position, all three read "–" and the footer says what is missing.
- **Guide line.** A dashed line from the player to the target (2.2px, 7 on 6 off), Ember while the target is the selection. Selecting another marker keeps guiding to the old target; the line then turns Ink Secondary until the player stops guiding or starts guiding to the new one. Guidance ends by itself when its target no longer exists on the active map (a deleted pin, another map chosen).

### X20. Raid clock (`raid-clock`)
**Need.** Raid time, the end time, Tarkov time and the scav cooldown are read as often as the verdict, and a sentence of timers is hard to read at a glance.

**In Ember's idiom.**
- **Chip.** In the top bar's clock slot (X11): a 30px pill on Panel with a Strong Hairline border, 10px left and 4px right padding, 10px between parts, with the Hover fill on hover and while its popover is open. Parts: a 14px clock icon; values in Geist 600 at 13px, Ink, tabular, each followed by a Label-type word in Ink Tertiary; a phase tag at the end (a 20px tag with 6px corners on Press, Label type: "In raid", "Menu").
- **From `add-raid-clock` (M16).** In a raid: time left ("31:42 left"), end time ("21:37 ends") and the player's side's Tarkov time with a sun or moon icon. Between raids: both sides' Tarkov time and the scav cooldown ("Scav ready").
- **Compaction**, in order, as the top bar runs short (X11): drop Tarkov time in a raid; then drop the end time and the scav cooldown. Time left and the phase tag never drop. The tooltip and accessible label read every value.
- **Popover.** An Ember menu float, 330px wide, its right edge under the chip's. In a raid it starts with time left, end time and time in raid in a three-column grid (Geist 600 at 13px over Label words). Then 28px rows (14px icon, name in Ink Secondary, value right-aligned in tabular Ink) under Label-type headers in Ink Tertiary: run-through (`warn-ink` while it counts), Tarkov time for both sides, this map's bosses with their chance, raid length, the armored train (shown only once a schedule source exists, as M16 says), the scav cooldown, the last raid. An unknown value reads "–" with a word saying why. Enter or a click opens it, and so does its single key once `add-command-palette` lists one (X22). Escape or a click outside closes it, and focus returns to the chip.
- **In M13, until `add-raid-clock`** (owner answer, 2026-12-08), the chip holds today's enabled timers, at most three, with the same values, labels and settings:
  - time in raid ("In raid 12:34" or "Last raid 41:02");
  - run-through ("Run-through done" or its countdown, `warn-ink` while it counts);
  - scav cooldown ("Scav ready" or its countdown).

  Values are m:ss, and h:mm:ss from an hour. Unknown values read as today: "–" for time in raid and run-through, "Scav unknown" with its reason for the cooldown. There is no phase tag and no popover; clicking the chip opens Raid timers in Settings. With no timer enabled the slot is empty and takes no width. Compaction never drops an entry or a value: labels take their short forms, run-through first ("Run"), then time in raid ("Raid", "Last"); "Scav" is already short. The chip's tooltip and accessible label always read every entry in full, with the reason for an unknown value. Tests cover a lone Last raid entry, an unknown scav cooldown, and all three entries at 960px. That all three fit at 960px is a sum of widths until `redesign-app-shell`'s layout tests at 960px settle it.

### X21. Quest spot styles and the player marker
**Need.** A quest objective can be an exact spot, an area, or one of several possible spots. One glyph style for all three hides whether a spot is exact.

**In Ember's idiom.**
- **Styles**, in the quest role colour (`#c5e063`, ADR-0039):
  - **Exact** is the objective's X6 badge, drawn as today: a 24px circle with a 2px ring, 30px when selected or highlighted.
  - **Area** is a dashed outline (1.6px, 6 on 4 off) with a 9% fill of the role colour.
  - **One of several** is a 14px dashed ring (1.6px, 3 on 2.5 off) on the badge background with a 2.2px centre dot, plus a "one of N" label in Geist 600 at 11px in the role colour with a 3px halo of the map ground.
- **States**, following ADR-0039's precedence (selected beats highlighted beats rest):
  - **Selected:** the exact badge's ring and glyph, the area's outline (2.2px), and the ring, dot and "one of N" label take the selection colour (`#E9A14B`), and the area's fill becomes 12% of it.
  - **Highlighted** (linked, or this raid): the same parts take the cyan highlight, and the area's fill becomes 12% cyan.
  - **Dimmed** (a visible marker that does not match the marker search, or a spot not on the plan): the whole spot, label included, at 22% opacity on top of any state, as badges today.
  - **Hidden** (its group switched off): nothing is drawn, label included.
- The hover hint says "Possible spot · 1 of 3" for one of several. The Markers tab shows the three styles as a legend. New objective glyphs wait for M16's planned ADR-0023 amendment.
- **Player marker.** Ink (`#e8e6e1`, the dark room's Ink, because the map is always the dark room) with a 2px map-ground stroke, inside a 22px Ink halo at 10% and a 14px Ink ring at 45%, 1.5px, drawn above every other marker and label. Geometry: a 12px dot (today's 6px radius); with a facing, today's triangle along it, from 8 to 22px out with a 12px base, both in Ink with the stroke. It is never Ember (owner decision, 2026-12-01).

### X22. Command palette and shortcuts sheet (`palette`, `palette-row`, `kbd`)
**Need.** Items, quests, maps and commands each need a way in from the keyboard, and the keys need one list the player can read and change.

**In Ember's idiom.** `add-command-palette` builds both.
- **Local floats and focus.** Both floats stay inside Targrid's own window. When one closes, the frame restores focus only to a visible, eligible control under X16's rule, including when a result names its destination.
- **Palette.** Ctrl K opens it in Targrid's focused window, including from text fields and the overlay inspector. Ctrl K and "?" do not open over menus or separate dialogs; the open layer keeps its keys. The palette is a modal float over a Scrim: Lifted Card, Strong Hairline, 12px radius, Float shadow, no padding; `min(640px, window − 32px)` wide, centred, its top 72px below the window's top. It does not animate.
- **Input row**, 48px tall, 14px side padding, Hairline below: a 16px search icon, the query in Body type, and an "Esc" key cap at the end. Use plain text with a 1.5px Ember caret and no inner focus box or fill; the caret shows where the query has focus.
- **Results** scroll inside at most `min(470px, window height − 72 − 48 − footer − 32)`, so the footer always shows, with 4px 6px 6px padding. They are grouped under Label-type headers in Ink Tertiary (10px 10px 6px padding) in this order: Items, Quests, Maps, Commands; later milestones add Ammo after Items.
  - Each group shows at most 8 rows and ends with a "Show all N" row when it has more. It is a row like the others, reached with Up and Down. Enter expands that group in place to at most 200 rows ("Refine the search to see more" after that) and keeps the palette open, with the keyboard row on the first newly shown row. Changing the query collapses it again.
  - When results refresh (the query changes or a source finishes loading), the keyboard row stays on the same result if it is still listed, else it goes to the first row.
- **Commands.** List Map, Scanner, Quests, Settings and Inspector when available. Stats and Import show the current area in place of a key cap. In Quests include Find in Quests when available. On Map include enabled Fit, Jump to player, zoom, Browse markers, Add a pin and floor actions with their current keys. Leave out future screens, the Live scan key and All shortcuts; All shortcuts stays in the footer.
- **Rows** (`palette-row`), 38px, 8px radius, 10px gaps: a 30px item frame (cached or generic icon), an initials-only trader badge for a named trader (X24), or a 14px icon. The palette never requests pictures. The name is in Ink Secondary with the matched letters in Ink, weight 600, and the kind or trader uses Label type in Ink Tertiary. Put the kind or trader 8px after the name and reserve the right edge for the price and verdict, known map, or key cap; truncate long names before squeezing those details. Compute an item's shown price (X18) in tabular Ink and its compact verdict as for a manual pick (Found in raid reset), so Enter shows the same verdict. The keyboard row is the Hover fill. Matches are never amber.
- **Footer**, Hairline above, 8px 14px, Label type in Ink Tertiary: the “↑ ↓”, “Enter” and “Tab” key caps sit 5px before “move”, “open” and “next group”. The groups are 14px apart and wrap if needed. All shortcuts stays a text button at the right.
- **Focus.** Focus is trapped in the palette. It stays in the input while Up and Down move the keyboard row (wrapping) and Tab and Shift Tab jump between groups. Tab from the last group, or from the input when no row can be run, moves focus to "All shortcuts"; Tab from there returns to the input.
- **Running a row.** Enter on "Show all N" acts in place. Enter on any other row runs it and closes the palette (owner answer, 2026-12-08):
  - an item becomes current: if Map is visible the player stays and the answer card shows it; otherwise Scanner opens with it, including from Settings over Map;
  - a quest opens Quests with it selected;
  - a map opens the Map with it chosen;
  - a command runs.

  After a row that closes the palette, and after Escape, focus follows X16's restoring rule.
- **Palette states.** With an empty query only Commands show. With no match the list shows one line, "Nothing matches “<query>”". A source still loading shows one line under its header ("Quests are loading"). A source that failed shows a "Quests could not be loaded · open Item and map data" row, reached and run like any row, that opens that Settings section.
- **Shortcuts sheet.** "?" opens it when no text field has focus; "All shortcuts" opens it from the palette, closing the palette, and the sheet takes over the palette's own opener as its opener. It is a modal dialog float whose first focus is its list: Lifted Card, 12px radius, Float shadow, 20px 22px padding, "Shortcuts" in Literata Headline, an "Esc" cap, a two-column list of 28px rows (the name in Control type, Ink Secondary; its key cap on the right) and one help line: "Single keys work when no text field has focus. Change them in Settings." Escape closes it, and focus follows X16's restoring rule.
- **Key cap** (`kbd`). Geist 500 at 11px, Ink Tertiary, Strong Hairline border, 4px radius, 3px 5px padding, on Panel.
- **Key inventory**, with scopes:
  - Ctrl K: Targrid's focused window, text fields included, unless a menu or separate dialog is open.
  - Frame keys (Targrid's focused window, no text field): 1, 2, 4, ",", I and "?". "?" does not open over a menu or separate dialog.
  - Map canvas keys (focus on the map): arrows, + and −, Enter, Delete, Escape, N (add pin), C (jump to player) and Home (fit map).
  - Floor rail keys: Page Up, Page Down, A and F (X13).
  - T for the raid clock, once M16 builds its popover. It is a frame key.
- **Rebinding.** Change Jump to player (C), Fit map (Home) and the four floor keys in Settings → Shortcuts, after Maps and before Diagnostics. Each uses the same Geist dropdown treatment as Scan key. T stays reserved for the raid clock until M16, and 6 stays reserved for Loadout. Settings names the action already using a key instead of saving it twice. This also applies across Live scan and Shortcuts: neither can take the other's key. Help and keyboard handling switch to the new key only after the save succeeds.
- **The scan key.** The scan key (X4, F9 by default) is not part of this dispatcher. It stays a system hotkey on its existing rebind path (ADR-0019) and is the one key that acts outside Targrid's focus, until M15 retires it. Every other key acts only while Targrid's window has focus and, for single keys, while no text field has it. That guard covers the shortcuts above only. The focused control's and the top layer's own keys are not shortcuts and always act: in the palette's input, Up, Down, Tab, Shift Tab, Enter and Escape work as **Focus** and **Running a row** describe.

### X23. Empty, loading, error and offline states (`empty-state`)
**Need.** Every empty or failed view has its own reason and next step; one generic "Nothing here" says neither.

**In Ember's idiom.**
- **Empty**, centred in the region it fills, 24px padding, 8px gaps: a 44px circle on Lifted Card holding a 16px icon in Ink Secondary; a title in UI Heading in Ink; one sentence in Ink Tertiary at 12.5px, at most 300px wide, saying what to do; at most one action, a default button unless it is the view's one primary action. In an inspector or panel narrower than 400px, the compact form drops the circle and aligns left.
- **Loading.** Static skeletons use the view's standard loaded row height. Rows with a picture show a picture block and three Lifted Card bars. A refresh keeps usable rows instead of replacing them.
- **Error and offline.** An Ember banner inline above what it affects, never a modal: what happened, what was kept, and at most one action. The 16px line icon matches the tone; a connection failure uses Wi-Fi off. Use 12.5px text and a 24px pill action outlined in the banner ink. Warning and Error tones use their triplets; offline uses the neutral banner.
  - Item data with a cached snapshot: "Item data out of date" over the catalog's own error message (for example "Item data could not be downloaded: no connection to tarkov.dev. The last item data is still in use.") and "Refresh".
  - Without one: "No item data yet" over its message, and "Refresh".
  - The banner never rewrites the cause and never promises an automatic retry: a failed automatic refresh is not retried.
- **Wording.** The player's words; no "published", "pipeline", ids or error codes outside Diagnostics; every state names the next step.
- **Map without markers.** The compact note sits below any other Map floats in the top band (X18). It names the switched-off groups when those hide all markers ("Quests and Loot are off"), uses "No markers on this floor" when there are none on the visible floors, and uses "Filters hide every marker" when the quest filters remove the remaining markers. A marker search still dims nonmatches without hiding them (X13). When nothing matches and no bubble is open, the note says "No markers match your search". Both filter notes offer "Show filters" and open the inspector's Markers tab.

### X24. Trader badge (`trader-badge`)

The badge is a 28px circle in Lifted Card (`raised`) with a 1px Strong Hairline edge. It shrinks to 18px inside Map trader chips and the compact List trader picker, and 20px inside the Tree trader picker. Initials use Literata 500 at 11px in Ink Secondary and scale with the badge. A loaded portrait replaces the initials without resizing or tinting the picture. This is separate from the shared kit's rounded Monogram tile. The palette only shows initials and never requests a portrait.

A known quest state can add a 12px indicator at the lower right, 3px past the badge edges, with a 2px Canvas gap in both rooms. The quest details also show the state as a word. A trader by itself has no quest state.

| Word | Indicator |
|---|---|
| Available | Hollow dashed `ok` ring |
| Active | Ink outline, half filled with Ink |
| Done | Solid `ok` dot |
| Locked | Ink Tertiary outline on Press |
| Failed | Solid Error Ink dot |

List, Tree nodes, the quest inspector and the node menu use these words. A ring does not replace the written label. An unrecorded state can have known availability; unreadable progress has no ring. The Map checklist keeps Started.

## Owner decisions (2026-11-06)

The owner answered the questions raised when this file was started. Q1, Q2, Q3 and Q5 widen shared Ember rules. They apply to Targrid only, as approved family extensions; the shared kit in `brand/` and the Mythspine repository are not changed.

| # | Question | Decision |
|---|---|---|
| Q1 | Verdict size against the 13px Flat Chrome Scale | A Verdict type role, Geist 600 at 22px, for the verdict word and price only (X1) |
| Q2 | Green for Keep | Yes. A green set (`ok-fill`, `ok-on-fill`, `ok-bg`, `ok-line`, `ok-ink`, `ok-strong`) in both rooms, on Saved Green's hue (X1) |
| Q3 | Map selection against Ember | Selection on the map is Ember; the quest and loot roles move off the amber band. A new ADR superseding parts of ADR-0023 is written when the map is restyled (X6) |
| Q4 | Item and map names in Literata | Yes, in the serif title roles |
| Q5 | Wordmark and tagline in capitals | Exempt as a brand asset (X9) |
| Q6 | Ship the light room | Yes, with a System/Dark/Light switch (X8) |
| — | Redesign direction | B, "Answer strip" (X10) |

**Direction B, round 2 (2026-11-06).** The owner reviewed the first B mock-up and asked for seven fixes, then chose four layouts. The owner approved the result as settled.

| # | Owner feedback or question | Decision |
|---|---|---|
| R1 | Markers need their icons, on the map and in the list, and must be switchable | ADR-0023 glyphs everywhere; per-type switches in the Map inspector (X13) |
| R2 | The map must still be switchable by hand | Map picker on the map (X13) |
| R3 | The scav and run-through timers are missing | All three raid timers in the top bar (X11) |
| R4 | History entries need pictures | History rows with item pictures (X14) |
| R5 | Settings are hard to find | Labelled Settings, Stats and Import buttons (X11) |
| R6 | Settings removed from the rails need a home | The Settings page with every setting (X12) |
| R7 | The marker, quest and trader search is missing | Filters at the top of the marker list (X13) |
| C1 | Where the raid timers go | Top bar (not the status bar) |
| C2 | Quick marker buttons on the map | No; switches only in the inspector, the map stays clean |
| C3 | Marker and quest search | Its own filters in the Map inspector; the top search stays for items |
| C4 | What Settings opens as | A full page with a section list (not a larger dialog) |

## Owner decisions (2026-12-01)

The owner approved the UI pass for the app frame (M13). Where its mockups and these decisions differ, the decisions win. ADR-0066 records the frame.

| # | Decision |
|---|---|
| F1 | The answer strip becomes a card that appears only when there is a current item, and the answer stays first on the Scanner (X10, X18) |
| F2 | A labelled side rail for every area (X16) |
| F3 | The area's views are tabs in the top bar (X11) |
| F4 | A right-hand inspector with tabs (X11) |
| F5 | Marker group chips and detail switches stay in the inspector (2026-11-06 decision C2) |
| F6 | Market is its own area (X16) |
| F7 | Areas still to come show dimmed in the rail (X16) |
| F8 | The player marker is drawn in ink (X21) |
| F9 | Amber marks only the selection and the one primary action. Unread dots, counts, progress, values, search matches, the live scan dot (X4) and the player marker are not amber; the focus ring and the text caret keep their Ember roles |
| F10 | Ember stays: its shared token values do not change, and the wider rail is a Targrid component (X16) |

**Sizes outside Ember's roles.** They come from the approved pass and apply to Targrid only, like Q1.

| # | Where | Style | Why it is allowed |
|---|---|---|---|
| S1 | Answer card item name (X18) | Literata 500 at 15px | A title treatment in the subject's serif, within the Flat Chrome Scale Rule's serif allowance |
| S2 | Answer card price (X18) | Geist 600 at 14px, tabular | A widening of Q1's price |
| S3 | Guide card values (X19) | Geist 600 at 22px, tabular | The second use of the Verdict role's size, a separate exception from Q1, for three map readings |
| S4 | Compact verdict plate (X18, X22) | 26px plate, word in Geist 600 at 12.5px | The verdict plate (X1) at map and palette scale |
| S5 | Rail count tag (X16) and key cap (X22) | 11px | At the Flat Chrome Scale's floor |
| S6 | "One of N" spot label (X21) | Geist 600 at 11px in the quest role colour | Map content, drawn with the spot |

## Owner answers (2026-12-08)

The owner answered six questions raised while the frame's entries were written, and one from their design review.

| # | Question | Answer |
|---|---|---|
| A1 | How long the Map answer card stays | Until dismissed (× or Escape) or replaced by a new inspection. No timer (X18) |
| A2 | Which areas show the answer | The Scanner and the Map only. Other areas never show it (X10) |
| A3 | What Enter on an item in Ctrl K does | It makes the item current. On the Map the player stays and the card shows it; anywhere else the Scanner opens with it (X22) |
| A4 | Found in raid on the Map card | No switch. The card shows the verdict for the current setting, plus an Open in Scanner button (X18) |
| A5 | Raid timers before `add-raid-clock` | The three raid timers move into one chip in the clock slot now, with the same values and settings (X20) |
| A6 | Rail entries for areas still to come | Market, Hideout and Loadout show at 45% with their label and a "coming later" tooltip, and do nothing when pressed (X16) |
| A7 | A scan that needs review, on the Map | A compact Scan needs review notice with an Open in Scanner button, dismissed per scan and separate from the item card; no item, plate or price (X18) |

## Adopting the kit in Targrid

- The Flutter token and theme files stay in `brand/flutter/` until the first M8.5 implementation change. They have never been compiled; the first implementation change moves them into `lib/` and runs `mise run analyze`.
- Flutter needs Geist and Literata as `.ttf` font assets (from the google/fonts repository, OFL). The `.woff2` files in `brand/fonts/` are for the web only. Bundling them adds their OFL texts to `THIRD_PARTY_NOTICES.md`.
- Token values come from `brand/tokens.json`. Regenerate with `node brand/tools/build.mjs` and keep this file's frontmatter in step. Targrid's extensions (X1–X24) stay here, outside the shared kit.
