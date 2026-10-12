# Phase 2 exact values (from `docs/wireframes/*.dc.html`)

Sizes are dp at a 390-wide artboard. Colours are token names (hex in `DESIGN_TOKENS.md`). "w" means font weight. Line height is the font's natural metric (CSS `normal`) unless noted.

## Shared

| Element | Values |
|---|---|
| App bar | height 64, padding 0 12, gap 8; leading 44×44 radius 12 `surface`; title 24/w700, letter-spacing −0.01em (detail screens 22/w700) |
| Leading icons | menu: 22, stroke 2 (`M4 7h16M4 12h16M4 17h10`); back: 22, stroke 2 (`M15 5l-7 7 7 7`); close: 20, stroke 2.2 |
| Section label | 12/w700, letter-spacing 0.08em, `muted`, margin 6/20 top, 8 bottom, 4 left |
| Card (settings) | padding 16, `surface`, 1 px `line`, radius 18 |
| Row card (lists) | min-height 72, padding 0 16 (hidden items 0 12 0 16), radius 16, 1 px `line`; title 16/w600; meta 13 `muted`, 3 below |
| Segmented (screen) | track `raised`, padding 4, gap 4, radius 14, no border; segment height 44, radius 10, 14 (selected w700 `onAccent` on `accent`; else w500 `text`) |
| Segmented (sheet) | as above but track `bg` with 1 px `line` |
| Segmented (compact) | segment 64×40 (Week starts on) |
| Chip (filter) | min-height 44, padding 0 18, radius 22, 14; unselected transparent + 1 px `line`, w500; selected `accent` fill, `onAccent`, w700 |
| Chip (sheet) | min-height 44, padding 0 16, radius 22, 14; unselected 1 px `lineStrong`, w400; selected 1 px `accent`, text accent (light: `accentText`), w700; "+ New" 1 px dashed `lineDashed` |
| Text field | label 12/w600 `muted`, 6 below; input height 52, padding 0 14, radius 14, 1 px `lineStrong`, 16; fill `bg` in sheets, `surface` on screens; hint 12 `muted`, 6 above |
| Search field | height 48, padding 0 14, radius 14, `surface`, 1 px `line`; search icon 18 stroke 2 `muted`; gap 10; 15; placeholder "Search exercises" |
| Primary button | height 54, radius 16, `accent`, 16/w700 `onAccent` |
| Secondary button | height 54, radius 16, 1 px `lineStrong`, 16/w600 |
| Compact secondary | height 52, radius 16, 1 px `lineStrong`, 15/w600 (Hide exercise, Hide category, dialog buttons) |
| Bottom sheet | `surface`, 1 px `line` top border, radius 24 top, padding 14 20 28 20; handle 40×4 radius 2 `lineStrong`, 18 below; title 22/w700, 20 below (Edit category: 18); scrim rgba(0,0,0,0.66) |
| Dialog | inset 20 left/right, padding 20, `surface`, 1 px `line`, radius 24; title 20/w700; body 14, line-height 1.5, `muted`, 8 above; buttons gap 10, 18 above, height 52, 15; scrim 0.7 |
| Bottom action bar | `surfaceDeep`, 1 px `line` top, radius 22 top, padding 14 20 22 20 |
| FAB | 60×60, radius 20, `accent`; plus 26, stroke 2.4, `onAccent`; right 20, bottom 28 |
| Empty state | centred; padding 0 36 80 36; icon box 96×96, radius 30, `surface`, 1 px `line`, icon 44 stroke 1.6 `muted`; title 22/w700, 24 above; text 15, line-height 1.5, `muted`, 8 above; button height 56, radius 16, 24 above, full width, plus 20 stroke 2.4, gap 8, 16/w700 |

## Drawer (2)

Scrim rgba(0,0,0,0.62). Panel 304 wide, `surfaceDeep`, 1 px `line` right border, padding 28 16 24 16. Header: padding 0 8 24 8, gap 12; logo 44×44 radius 14 `accent` with barbell icon 26 stroke 2.2 `onAccent`; name 18/w700; tagline 12 `muted`, 2 above. Items: min-height 52, padding 0 14, radius 14, gap 14, 16, w500 (active w700 on `raised`), 4 between; icons 22 stroke 1.9. "LATER": margin 20 14 8 14, 11/w700, 0.08em, `muted`. Routines: min-height 48, 15, `muted`, icon `muted`; "Soon" tag 11, 1 px `line`, radius 8, padding 3 8. Divider 1 px `line`, margin 0 8 12 8, above Settings.

## Exercises (3) and empty (16)

Search: padding 4 20 0 20. Chips row: padding 14 20 6 20, gap 8, horizontally scrollable. List: padding 6 20 0 20, gap 10. Row: name 16/w600; meta "Category · relative" 13 `muted`; right column top set mono 14 (`8 × 11 lb`), caption "top set" 11 `muted`, 3 above. FAB → New exercise sheet. Empty: barbell icon; "No exercises yet"; "Create the exercises you do, then log your sets against them."; "Add exercise".

## New exercise sheet (4)

Title "New exercise". Name placeholder "e.g. Incline Dumbbell Press". "Type" label 18 above; segmented sheet variant "Reps & weight" | "Reps only"; hint "Time and distance types can come later." "Category (optional)" 18 above; chips wrap, gap 8, with dashed "+ New". Cancel / Save row, gap 12, 28 above.

## Categories (5) and empty (17)

Content padding 8 20 0 20. Two-column grid, gap 12. Tile: height 112, padding 16, radius 18, content at the bottom; name 18/w700; "N exercises" 13 `muted`, 2 above; edit button 44×44 at (right 4, top 4) with horizontal dots 20 (filled `muted`). New tile: 1.5 px dashed `lineDashed`, radius 18, plus 24 stroke 2.2 accent, "New category" 15/w600, gap 6. Footnote 20 below grid, 13, line-height 1.5, `muted`: "Hiding a category keeps its exercises; they show as “No category”. Restore it in Settings under Hidden items." Empty: grid icon; "No categories yet"; "Categories are optional. They let you filter your exercises, for example by muscle group."; "New category".

## Edit category sheet (27)

Title "Edit category" (18 below). Name field. Hint "N exercises use this category." Cancel / Save, 22 above. Divider 1 px `line`, margin 22 0 16 0. "Hide category" compact secondary. Note 12, line-height 1.45, `muted`, 8 above: "Its exercises keep working and show as “No category”. You can restore it in Settings under Hidden items."

## Edit exercise (26)

Close X ("Close without saving"), title 22. Content padding 8 20 0 20. Name field on `surface`; hint "Renaming also updates it everywhere in your history." "Type" 20 above: read-only box height 52, padding 0 14, radius 14, 1 px `line`, `surfaceDeep`, 16 `muted`, lock icon 18 stroke 2 `muted`; hint "The type can't change once an exercise exists, because its logged sets depend on it." "Category (optional)" 20 above; chips "None", categories, "+ New". Bottom bar: "Save changes" primary; "Hide exercise" compact secondary, 10 above. Dialog: "Hide {name}?", "It disappears from your exercise list and pickers. Its history stays in History, Calendar and Home. You can bring it back in Settings under Hidden items.", Cancel (secondary) / Hide (primary).

## Settings (13)

Content padding 4 20 0 20. APPEARANCE: "Theme" 16/w600, note 13 `muted` (2 above, 12 below), segmented Dark | Light | System. UNITS: "Weight", "Used for lifts and body weight. Saved entries keep their values; only the display changes.", segmented "Pounds (lb)" | "Kilograms (kg)". TRAINING card padding 4 16: rows min-height 64 separated by 1 px `line`; "Rest timer" / "Default length", stepper buttons 44×44 radius 12 1 px `line` transparent, icons 18 stroke 2.2, gap 4, value mono 18 in 64 wide (`01:45`); "Unfinished sets" / "Auto-removed after", value mono 15 in 72 wide (`3 days`, `1 day`); "Week starts on" / "Calendar layout", compact segmented Mon | Sun. DATA card padding 0 16: rows min-height 60, 16/w600, chevron 20 (20-grid `M7 4l6 6-6 6`) stroke 1.8; "Import / Export", "Hidden items".

## Hidden items (28)

Back, title 22. Content padding 0 20. Intro 14, line-height 1.5, `muted`: "Hidden items don't show up in lists or pickers. Their history is kept." Sections "EXERCISES" (20 above) and "CATEGORIES" (24 above); rows gap 10, gap 12 inside. Meta: "Chest · last logged 14 Mar 2023", "2 exercises". Restore pill: min-height 44, padding 0 16, radius 22, 14/w700, `accent` fill + border, `onAccent`; after tapping: "Restored", transparent, 1 px `line`, `muted`, and the meta reads "Restored".
