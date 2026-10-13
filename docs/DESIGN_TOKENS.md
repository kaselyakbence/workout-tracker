# Design tokens

Extracted from the wireframes. Implement these as a `ThemeExtension` (a `AppTokens` class with `dark` and `light` instances) plus a `ThemeData` per mode. Feature code reads tokens from the theme; it never hard-codes colours.

The wireframes show only the **dark** theme everywhere, and a **light** preview on the Settings screen. The light values marked *(derived)* were not drawn; derive them with the same contrast discipline and check contrast ratios (text 4.5:1, large text 3:1).

## Colour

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
| `StepperCard` | label, large mono value (tap to type), minus/plus outlined buttons |
| `SetRow` | 24 px round badge with set number + mono text; optional X; hairline divider between rows |
| `StatTile` | caption + mono value |
| `EmptyState` | 96 px rounded icon square, title, text, primary button |
| `AppBottomSheet` | drag handle, rounded top 24, `surface` |
| `ConfirmDialog` | title, message, Cancel + (primary or danger) action |
| `LolliChart` | `CustomPainter`: left tick labels, dashed grid, bottom axis, stems with dots; scrolls horizontally when crowded |
| `CalendarGrid` | 7 columns, 56 px cells, today outline, dumbbell marker |
| `RestTimerBar` | reset, minus, time, plus, play/pause |

## Motion

Keep it minimal and quick: drawer slide, sheet slide, standard route transitions. No decorative animation. Honour the "reduce motion" system setting.

## Light theme task

The agent must (1) build both token sets, (2) verify every screen in both modes, and (3) fix any place where the derived values hurt legibility. Do not leave a screen that only looks right in dark mode.
