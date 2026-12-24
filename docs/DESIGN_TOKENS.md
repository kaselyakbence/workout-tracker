# Design tokens

Extracted from the wireframes. Implement these as a `ThemeExtension` (a `AppTokens` class with `dark` and `light` instances) plus a `ThemeData` per mode. Feature code reads tokens from the theme; it never hard-codes colours.

The wireframes show only the **dark** theme everywhere, and a **light** preview on the Settings screen. The light values marked *(derived)* were not drawn; derive them with the same contrast discipline and check contrast ratios (text 4.5:1, large text 3:1).

**Sprint 6 (phase W0):** the lime token set is **replaced** by six palettes: three themes (Cobalt, the default, Blush and Forest), each in light and dark (THEME-1 to THEME-12, PRODUCT_SPEC section 30). The source is `docs/sprint6/PALETTES.md` and `docs/sprint6/palettes.json`; they win over any hex in a board (THEME-4). The sprint 1 to 5 table is kept below as history. **Phase W2** renamed the code's tokens to the roles (`AppTokens`, values unchanged): `line` → `border`, `lineStrong` → `border2`, `hairline` → `divider`, `raised` → `track`, `hintSurface` → `tint`, `accent` → `primary`, `onAccent` → `onPrimary`, `accentText` → `primaryText`; `surfaceDeep`, `barControl`, `lineDashed`, `mutedDim`, `dangerText`, `dangerLine` and `scrim` stay as extras outside the roles (Q63).

## Colour (sprints 6 to 8: palettes and roles)

**Roles.** `bg` page background. `surface` cards, sheets, the menu. `border`, `border2`, `divider`: lines at three strengths. `track`: inactive tracks and badges (page bar, chart gridlines, set number discs). `text` and `muted`: body and secondary text. `tint`: the accent-tinted card behind hints. `primary`: fills, marks, lines. `onPrimary`: text and icons on a primary fill. `primaryText`: primary used as **small text or a link** on `bg` or `tint` *(sprint 7: and as lines and marks where `primary` has under 3:1, THEME-15)*; it equals `primary` when `primary` already has the contrast.

Use `primary` for fills and marks (3:1 is enough), `primaryText` for text (4.5:1), and never raw hex in feature code (THEME-3). This generalises D26, LIGHT-1 and LIGHT-2 (THEME-12): every palette defines `primary`, `onPrimary` and `primaryText`, and screens use the right role.

**Sprint 7 (THEME-14 to THEME-16, `docs/sprint7/PALETTES.md` and `palettes.json`):** eight palettes, the sprint 6 six plus **Neon**, the original lime look, as the fourth theme (order Cobalt, Blush, Forest, Neon). **Rule (THEME-15):** marks and lines use `primary` when it has 3:1 on the background, and `primaryText` otherwise. In practice only **Neon light** needs `primaryText` for marks: lime is only a fill there. These values win over any board.

| Role | Cobalt light | Cobalt dark | Blush light | Blush dark | Forest light | Forest dark | Neon light | Neon dark |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `text` | `#12161C` | `#E8EDF5` | `#2A2320` | `#F3EEEA` | `#141914` | `#E9EDE7` | `#16181A` | `#ECEDEF` |
| `muted` | `#5C6676` | `#8F9BB0` | `#74695E` | `#AEA6A4` | `#5F6A5E` | `#98A397` | `#5C636B` | `#9BA1AA` |
| `bg` | `#E9EDF2` | `#0F1319` | `#F3EBDD` | `#201E1F` | `#E7EAE6` | `#121512` | `#F4F5F2` | `#0E0F11` |
| `surface` | `#F7F9FB` | `#171C25` | `#FBF7EE` | `#2A2728` | `#F5F7F4` | `#1B1F1B` | `#FFFFFF` | `#17191C` |
| `border` | `#CFD6DF` | `#263040` | `#DDCFB6` | `#403C3D` | `#CBD1C9` | `#2D342D` | `#D9DCD6` | `#2A2F36` |
| `border2` | `#B9C2CE` | `#36435A` | `#CDBDA1` | `#514C4E` | `#B6BDB3` | `#3D463D` | `#C3C8C0` | `#3A4048` |
| `divider` | `#DAE0E8` | `#1D2530` | `#E6DAC5` | `#332F30` | `#D8DDD5` | `#222822` | `#E5E8E2` | `#1F2328` |
| `track` | `#D3DAE3` | `#222B38` | `#E4D7BF` | `#383435` | `#D1D7CE` | `#272E27` | `#E3E6DF` | `#222629` |
| `tint` | `#DCE6FA` | `#121D3A` | `#F9E2EA` | `#2E2127` | `#D8EBDF` | `#19261F` | `#EEF7D2` | `#14180B` |
| `primary` | `#2457E6` | `#6C8CFF` | `#D6336C` | `#E87FA5` | `#1B6B47` | `#6CAC8C` | `#C8F25C` | `#C8F25C` |
| `onPrimary` | `#FFFFFF` | `#0F1319` | `#FFFFFF` | `#201E1F` | `#FFFFFF` | `#0F1511` | `#0E0F11` | `#0E0F11` |
| `primaryText` | `#2457E6` | `#6C8CFF` | `#C3275E` | `#E87FA5` | `#1B6B47` | `#6CAC8C` | `#59780A` | `#C8F25C` |

**Contrast targets (THEME-5),** checked by an automated test over all six palettes *(sprint 7: all eight, plus the mark rule, THEME-15)*: text on `bg` and `surface` 4.5:1, `muted` on `bg` and `surface` 4.5:1, `primary` on `bg` and `surface` (marks) 3:1, `onPrimary` on `primary` 4.5:1, `primaryText` on `bg` and `tint` 4.5:1. Every pair passes with the values above (the computed ratios are in `PALETTES.md`), except `primary` as a mark in Neon light, which is by design (marks there use `primaryText`).

**Contrast check (computed, sprint 7).** WCAG ratios. Targets: text 4.5, marks 3.0.

| Pair | Target | Cobalt light | Cobalt dark | Blush light | Blush dark | Forest light | Forest dark | Neon light | Neon dark |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| text on bg | 4.5 | 15.4 | 15.8 | 13.0 | 14.4 | 14.7 | 15.5 | 16.3 | 16.4 |
| text on surface | 4.5 | 17.2 | 14.5 | 14.4 | 12.8 | 16.5 | 14.1 | 17.8 | 15.0 |
| muted on bg | 4.5 | 4.9 | 6.6 | 4.5 | 6.9 | 4.7 | 7.0 | 5.6 | 7.4 |
| muted on surface | 4.5 | 5.5 | 6.1 | 5.0 | 6.2 | 5.3 | 6.4 | 6.1 | 6.8 |
| primary as mark on bg | 3.0 | 5.0 | 6.1 | 3.9 | 6.3 | 5.3 | 6.9 | 1.2 (by design) | 14.9 |
| onPrimary on primary | 4.5 | 5.9 | 6.1 | 4.6 | 6.3 | 6.5 | 7.0 | 14.9 | 14.9 |
| primaryText on bg | 4.5 | 5.0 | 6.1 | 4.7 | 6.3 | 5.3 | 6.9 | 4.7 | 14.9 |
| primaryText on surface | 4.5 | 5.6 | 5.6 | 5.2 | 5.6 | 6.0 | 6.3 | 5.1 | 13.7 |
| primaryText on tint | 4.5 | 4.7 | 5.4 | 4.5 | 5.9 | 5.2 | 5.9 | 4.6 | 14.0 |

Notes:
- **Blush light:** `muted` is `#74695E` (not the first board value `#7B6F63`, which had only 4.1 to 1) and `primaryText` is `#C3275E`. Board 89 was updated to the corrected `muted`.
- ~~**App icon:** one per theme, using each theme's **dark** `primary` with its dark `onPrimary` glyph: Cobalt `#6C8CFF`, Blush `#E87FA5`, Forest `#6CAC8C` (ICON-2).~~ *(Replaced in sprint 7.)*
- **App icons (sprint 7, ICON-9, ICON-10):** Cobalt `#2457E6`, Blush `#D6336C` and Forest `#1B6B47` with a white glyph (the light-mode primaries), and Neon keeps the original lime tile `#C8F25C` with a dark glyph.
- **Neon dark** is the original palette, unchanged: lime `#C8F25C` on `#0E0F11`. **Neon light** is the old light palette with the same lime: lime `#C8F25C` as a fill with `#0E0F11` text on it (14.9 to 1); marks, lines and small text use `#59780A` (4.7 to 1 on `bg`).
- **Not themed:** the mock ad creative (a neutral placeholder) and its corner badge (THEME-9).
- **Mode System** picks Light or Dark from the phone. The default theme is Cobalt (THEME-1). The Mode is Light, Dark or System (THEME-2).
- The palettes define no role for danger text and lines, the scrim, the disabled text (`mutedDim`), the dashed "add" outline, the raised and deep surfaces, or the hint surface of the old set. Their mapping is decided in phase W2 (see `DECISIONS.md`, W0, Q63).
- Colour is never the only carrier of meaning (selected states also change weight or fill; deltas carry a sign).
- Text-field **placeholders** use `muted` (owner decision D30).

### Warning coral (sprint 8, WARN-3, D146)

Two new roles, `warning` and `warningTint`, for the unusual-value warning (WARN-1 to WARN-10, PRODUCT_SPEC section 35). The coral is a warning colour, separate from the theme `primary`, and **the same in every theme**: dark mode `#D9847C`, light mode `#B03A32`. The tint is the page background mixed 12% with the coral in dark mode, and the surface mixed 10% with the coral in light mode. Boards 120 to 127 show it in all eight palettes (these values match the boards exactly).

| Role | Cobalt light | Cobalt dark | Blush light | Blush dark | Forest light | Forest dark | Neon light | Neon dark |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `warning` | `#B03A32` | `#D9847C` | `#B03A32` | `#D9847C` | `#B03A32` | `#D9847C` | `#B03A32` | `#D9847C` |
| `warningTint` | `#F0E6E7` | `#272125` | `#F4E4DB` | `#362A2A` | `#EEE4E1` | `#2A221F` | `#F7EBEA` | `#261D1E` |

Use (boards 114 to 119, 159): the warned field card gets a 2 dp `warning` outline (its padding drops by 1 dp to keep the size) and its value in `warning`; the warning line (a 20 dp alert icon and 14 sp, weight 600 text, line height 1.45) is `warning` text; the outlined button has a 1.5 dp `warning` border, `warning` text and a `warningTint` fill. *(WARN-2 says the line sits "on the coral tint"; the boards put the tint behind the button and the line on the page. Q91.)*

**Contrast (computed, phase Y0).** Targets (WARN-3): line text 4.5:1 on the page background and on the tint, outline 3:1. Every pair passes, so the coral is not adjusted (A101).

| Pair | Target | Cobalt light | Cobalt dark | Blush light | Blush dark | Forest light | Forest dark | Neon light | Neon dark |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| warning on bg | 4.5 | 5.11 | 6.69 | 5.07 | 5.95 | 4.95 | 6.61 | 5.49 | 6.89 |
| warning on surface | 4.5 | 5.69 | 6.14 | 5.62 | 5.31 | 5.57 | 5.99 | 6.00 | 6.33 |
| warning on warningTint | 4.5 | 4.91 | 5.67 | 4.85 | 4.96 | 4.81 | 5.60 | 5.15 | 5.91 |

WARN-3 gives "about `#231719`" as the Cobalt dark tint; mixing its own formula gives `#272125`, the value on board 120 (logged in `DECISIONS.md`, Y0). The contrast test gains these pairs for all eight palettes (Y3).

### Sprint 1 to 5 tokens (history, replaced in sprint 6)


| Token | Dark | Light | Used for |
|---|---|---|---|
| `bg` | `#0E0F11` | `#F4F5F2` | screen background |
| `surface` | `#17191C` | `#FFFFFF` | cards, tiles, inputs, icon buttons |
| `surfaceDeep` | `#14161A` | `#ECEEE9` *(derived)* | drawer, bottom bars, sheets behind content |
| `raised` | `#222629` | `#ECEEE9` | set number badges, segmented-control track, selected drawer item |
| `line` | `#2A2F36` | `#D9DCD6` | card borders, dividers |
| `lineStrong` | `#3A4048` | `#C4C8C1` *(derived)* | input borders, outlined buttons |
| `lineDashed` | `#5A626C` | `#9AA09A` *(derived)* | dashed "add" chips, empty-state boxes |
| `text` | `#ECEDEF` | `#16181A` | primary text |
| `muted` | `#9BA1AA` | `#5C636B` | secondary text, labels |
| `mutedDim` | `#7B828C` | `#7A8089` *(derived)* | disabled text, days of adjacent months |
| `accent` | `#C8F25C` | `#C8F25C` | primary buttons, selected tabs/chips, stats, chart points |
| `onAccent` | `#0E0F11` | `#0E0F11` | text/icons on accent fills |
| `accentText` | `#C8F25C` | `#4D6B00` *(derived)* | accent-coloured text and numbers; in light mode also chart marks and accent outlines |
| `dangerText` | `#FF9A8F` | `#B3261E` *(derived)* | Delete / Discard labels |
| `dangerLine` | `#5A3B3B` | `#E2B5B0` *(derived)* | Delete / Discard outlines |
| `scrim` | `rgba(0,0,0,0.62..0.70)` | `rgba(0,0,0,0.40)` *(derived)* | behind drawer, sheets, dialogs |

Notes:
- The accent is a fixed lime for the MVP. The wireframes expose a few alternative accents only as a design tweak; they are not a feature.
- Colour is never the only carrier of meaning (selected states also change weight or fill; deltas carry a sign).
- Accent as a **text colour** on light backgrounds fails contrast. In light mode use accent only as a fill (with `onAccent` text) and outline, and use `text` for accent-coloured numbers (e.g. Home stat values) or a darker accent shade chosen for 4.5:1.
- Text-field **placeholders** use `muted`, not `mutedDim`: `mutedDim` on light `surface` is 3.98:1, under 4.5:1 (owner decision D30).
- **`accentText`** is that darker shade (`#4D6B00`, 5.3:1 or better on light surfaces). In dark mode it equals `accent`. Use it for accent-coloured text and numbers, and, in light mode, for **chart marks** (graph dots and stems) and **accent outlines** (the dashed draft banner), where lime on white (about 1.2:1) would vanish. Accent **fills** stay lime in both modes (owner decision D26).

## Typography

- **UI:** Manrope (400, 500, 600, 700). **Numbers:** JetBrains Mono (500) for stepper values, set text, timers, dates in chips, stat values and chart labels.
- Bundle the font files as assets.

| Style | Size / weight | Where |
|---|---|---|
| Screen title | 24 / 700 (22 on detail screens), letter-spacing -0.01em | app bars |
| Display (Home day) | 34 / 700, letter-spacing -0.02em | "Today" |
| Section label | 12 / 700, letter-spacing 0.08em, uppercase, `muted` | "DETAILS", "THIS SESSION" |
| Card title | 16-17 / 600-700 | exercise name, date header |
| Body | 14-16 / 400-500 | descriptions, inputs |
| Secondary | 13 / 400, `muted` | meta lines |
| Caption | 11-12 / 500-600 | chip hints, stat captions |
| Stepper value | 44 mono (40 in Weight) | Log, Weight |
| Stat value | 20 mono | Home tiles |
| Timer | 30 mono | rest timer |

Respect the system font scale; layouts must not clip at 1.3x.

## Shape, spacing, size

- Screen horizontal padding: **20**. App bar height: **64**; icon buttons **44 x 44**, radius 12, `surface` fill.
- Gaps: 4 (inside segmented), 8 (chips, button pairs), 10 (card lists), 12 (grid, steppers), 16 (card padding), 20-24 (sections).
- Radii: pill chips **22**; buttons **16**; inputs **12-14**; cards **16-18**; tiles **18-20**; stat tiles **16**; sheets top **24**; dialogs **24**; FAB **20** (a 60 x 60 rounded square, not a circle).
- Minimum touch target **44 x 44**. Primary buttons 52-56 high.
- Borders: 1 px `line` on cards; 1 px `lineStrong` on inputs and outlined buttons; **dashed** 1.5 px `lineDashed` for "add" affordances and empty-state boxes.
- Icons: outline style, 1.6-2.4 px stroke, 18-24 px.

## Component inventory

Build these once in `shared/widgets` and reuse:

| Component | Notes |
|---|---|
| `AppScaffold` | safe areas, optional bottom slot (future ad banner), consistent app bar |
| `AppBarTitle` + `IconSquareButton` | hamburger, back, close, share, pencil |
| `AppDrawer` | 304 wide left panel, active item highlighted, "Soon" tag on disabled items |
| `SegmentedTabs` | pill track (`surface` + border) with an accent-filled selected segment; used for Log/History/Graph, theme, unit, type |
| `PillChip` | outlined; selected = accent fill with `onAccent` text (or accent outline variant in edit sheets); dashed variant for "+ New" |
| `AppCard` | `surface`, 1 px `line`, radius 16-18 |
| `StepperCard` | label, large mono value (tap to type), minus/plus outlined buttons. *Sprint 9 (boards 187, 188, 192):* a measurement card has a 16 dp × (`muted`, 44 dp target, 2 from the right edge) and a "Last 42.1" line (12 px, 16 high, 10 above the buttons; `primaryText` w600 while the value is "–", then `muted` w400); "–" and a fresh 0 are `muted`, a − that is off is drawn at 35 % |
| `SetRow` | 24 px round badge with set number + mono text; optional X; hairline divider between rows |
| `StatTile` | caption + mono value. *Sprint 9:* `compact` is the Weight graph's box ("The line chart" below); a value that doesn't fit is drawn smaller |
| `EmptyState` | 96 px rounded icon square, title, text, primary button |
| `AppBottomSheet` | drag handle, rounded top 24, `surface` |
| `ConfirmDialog` | title, message, Cancel + (primary or danger) action |
| `LolliChart` | `CustomPainter`: left tick labels, dashed grid, bottom axis, stems with dots; scrolls horizontally when crowded *(sprint 9: the centre of the dot marks the value, FIX-60)* |
| `CalendarGrid` | 7 columns, 56 px cells, today outline, dumbbell marker |
| `RestTimerBar` | reset, minus, time, plus, play/pause |
| `RatingStars` *(sprint 9, name suggested)* | five stars, whole only; three sizes, see "Stars" below |
| `LineChart` *(sprint 9, Z7)* | the Weight graph, a `CustomPainter`; see "The line chart" below. Shares its grid, labels and empty message with `LolliChart` (`chart_grid.dart`) |

## Stars and the line chart (sprint 9, RATE-3, RATE-13, BODY-15 to BODY-23)

Read from boards 170 to 193 (Cobalt dark: roles, not hex). dp at 390 dp wide.

### Stars

The path is `M12 2.6l2.9 6.1 6.7.9-4.9 4.6 1.2 6.6L12 17.4l-5.9 3.4 1.2-6.6-4.9-4.6 6.7-.9z` in a 24 box, round joins. Filled: fill and 1.6 stroke in the mark colour (`primary`, or `primaryText` where THEME-15 says so, LIGHT-6). Empty: no fill, 1.8 stroke.

| Where | Drawn size | Touch target |
|---|---|---|
| The rating page and the edit state (170, 171, 174) | 34 | 48 x 48 |
| The rating card of the Finished Routine page (172, 173) | 28 | 48 x 48 when unrated (RATE-9); not tappable when rated |
| The routine line on Home and the Calendar card (175 to 180) | 14 | none of its own (the line or the card is the target) |

The empty stroke is `#5D6B85` on the large stars and `#4D5A72` on the small ones: neither is a palette role. Which role it becomes is Q101 (LIGHT-6 asks 3:1 where a star can be tapped).

### The line chart

| Element | Value |
|---|---|
| Plot | 316 x 250 inside the card; the left axis at x 30, five grid lines 53 apart (y 10 to 222), dates at y 244 |
| Grid | 1 dp, dashed 3 3 in `border`; the lowest line solid in `border2` |
| Labels | 11 mono, `muted`; y labels right-aligned at x 22 |
| Line | 2.5 dp, round caps and joins, mark colour |
| Entry dots (1M, 3M) | radius 2.8, mark colour at 42% |
| Tap label | 28 high, radius 9, `track` fill, 1 dp `border2`, 12 / 600, the value in mono |
| Legend | 12, `muted`; the line sample 16 x 3, the dot 6 |
| Ranges | five equal options 44 high, the drawn part 34 high, radius 10, 13 / 600 in `muted`; selected: `track` fill, 13 / 700 in the primary text colour *(Z7: the derived `onTrack`: `primaryText` where it has 4.5:1 on `track`, else `text`, which is the light palettes; A188)* |
| Stat boxes | padding 12 14, radius 16, caption 12 `muted`, value 20 mono |

The lollipop chart keeps its look: a dot of radius 6 centred on its value and a 2 dp stem at 55% from the centre to the baseline (board 193, FIX-60).

The Statistics switch: a 36 high box, 3 padding, radius 12, `bg` fill, 1 dp `border`; two equal halves, radius 9, 12 sp; the selected one `primary` with `onPrimary` 700 (board 193, FIX-59).

## Motion

~~Keep it minimal and quick: drawer slide, sheet slide, standard route transitions. No decorative animation. Honour the "reduce motion" system setting.~~ *(Replaced in sprint 6.)*

**Sprint 6 (ANIM-10, screen 96):** three standard durations, **150, 220 and 300 ms** (the celebrations are longer: the finish streak 800 ms, the routine finish 1,400 ms). Ease-out for things entering, ease-in-out for loops and the streak. All timings are defined once, in a motion constants file. One shared check for reduced motion (the system "remove animations" setting): no motion, or a simple fade. **Nothing animates in the ad strip.** Loops run only while visible. Animations never block input. Use GPU-friendly properties (transform and opacity). The animations themselves are ANIM-1 to ANIM-9 (PRODUCT_SPEC section 32).

*Built (W6):* the constants file is `lib/core/motion.dart` (`AppMotion`, curves as `MotionCurve`), the check is `reducedMotion(context)` in `lib/app/motion.dart`; the finish celebrations' remaining numbers are A83. *Built (W7):* the perfect streak loop (`lib/domain/sparkle_motion.dart`), `AnimatedRows`, `PressScale`, the sliding switch and segment highlight and the title cross-fade; the extra numbers are A84.

## Light theme task

The agent must (1) build both token sets, (2) verify every screen in both modes, and (3) fix any place where the derived values hurt legibility. Do not leave a screen that only looks right in dark mode.

*Sprint 6:* the same task for **six palettes** *(sprint 7: eight, LOOK-6, LIGHT-4)*: every screen, sheet, dialog, the menu, charts, the streak sheet, the hints, the page bar and the pill follow the roles in every palette (THEME-9), with ads on and off (THEME-11).
