# Sprint 6 screens

Continues the numbering of `docs/wireframes/README.md` (screens 1 to 86). The wireframe files are in `docs/wireframes/` (copy the contents of `wireframes-sprint6.zip` there). Each board is a `.dc.html` file. Read the file for exact values (colours, sizes, radii, copy). Several boards are thin wrappers that import another file with a flag, and the table says which. The boards for Home in the six palettes are copies of `Main` with the colours replaced, so only the colour values are meant to be read from them, and `PALETTES.md` wins over any value in a board.

**Both looks.** The existing boards are the no-ads look and the base. Boards 75, 76, 79, 80, 81 and 85 show the with-ads look. Every screen works with and without ads in every palette (THEME-11).

**Sprint 7 designs.** Board 82 (the Remove ads purchase sheet) and the purchase rows of the Settings SUPPORT card belong to sprint 7. Do not build them.

## 1. New screens (87 to 99)

| # | File | Screen | Rules |
|---|---|---|---|
| 87 | `FirstRunLookCobalt` | First run, step 2 of 4: Pick your look. Cobalt is selected (the default), Mode is System | RUN-9, RUN-10 |
| 88 | `FirstRunLookBlush` | The same step after tapping Blush: the whole screen recolours at once (dark mode) | RUN-11 |
| 89 | `HomeColorPinkBeige` | Home in Blush, light mode. A copy of `Main` with the Blush light palette | THEME-1, THEME-4 |
| 90 | `HomeColorPinkGreige` | Home in Blush, dark mode | THEME-1, THEME-4 |
| 91 | `HomeColorStoneGreen` | Home in Forest, light mode | THEME-1, THEME-4 |
| 92 | `HomeColorForestDark` | Home in Forest, dark mode | THEME-1, THEME-4 |
| 93 | `HomeColorFogCobalt` | Home in Cobalt, light mode | THEME-1, THEME-4 |
| 94 | `HomeColorCobaltDark` | Home in Cobalt, dark mode (the default theme) | THEME-1, THEME-4 |
| 95 | `AppIconsByTheme` | The app icon per theme: the dark-mode primary tile with the dark glyph. The glyph is a placeholder | ICON-1, ICON-2 |
| 96 | `MotionRules` | Reference, not an app screen: durations, easing and the reduced-motion rule | ANIM-10 |
| 97 | `AnimFinishExercise` | Storyboard, not an app screen: the finish exercise streak, four frames | ANIM-1 |
| 98 | `AnimFinishRoutine` | Storyboard, not an app screen: the bigger routine finish, five frames | ANIM-2 |
| 99 | `AnimPerfectStreak` | Storyboard, not an app screen: the perfect streak twinkle and drift, three frames | ANIM-3, ANIM-4 |

Screens 96 to 99 are references and storyboards (some are wider than a phone). Do not build them as app screens.

## 2. Changed screens

| # | File | What changed |
|---|---|---|
| 2 | `Drawer` | Order: navigation items, Remove ads, the line, Settings at the bottom. The banner is hidden while it is open and it uses the full height (boards 85, 86). |
| 75, 76 | `LogBanner`, `LogBannerRoutine` | The 24 dp gap above the ad holds a plain line with no text. The corner badge reads "Sample ad". |
| 77 | `BannerPlacement` | Reference: the gap rule, and that the banner is hidden while the menu is open. |
| 78 | `AdsDecisions` | Reference: the Remove ads row position. |
| 79, 80, 81 | `HomeAds`, `ExercisesAds`, `SettingsAds` | No line and no text above the ad, just the empty 24 dp gap. The corner badge reads "Sample ad". |
| 13 | `Settings` | No Help card (Replay tutorial is debug only). The new Appearance card (Theme and Mode) is not drawn. |
| 54 | `PagerSwipe` | Unchanged since sprint 5. |

## 3. Not wireframed (build minimally, in the style of the neighbouring screens, and log it)

- **Settings, Appearance card (THEME-7):** Theme (the three cards as in screen 87) and Mode (the Light, Dark, System switch), reusing the first-run components, at the top of Settings.
- **The icon-change notice** (ICON-6) and what the app shows while the icon switches.
- **The step progress bars** in Welcome, Units and Start, which now have four segments.
- **The perfect streak sheet in all six palettes**, and the finish animations in all six palettes.
- **Every screen not drawn in the six palettes** (THEME-9): Log, Statistics and charts, dialogs and sheets, the first-run steps. They follow the tokens.
- **The cross-fade** when the theme changes (ANIM-5), and the other animations in ANIM-6 to ANIM-9 (only the finish and the streak have storyboards).
- **The sheet and dialog states** for the new Mode and Theme choices, and the System mode following the phone.
- **The ad strip in the six palettes** (the creative is not themed, but the gap and the line are).

## 4. Known differences between the boards and the app

- Home in Blush light (board 89) used a muted text colour with 4.1 to 1 contrast in its first version. It was corrected to the value in `PALETTES.md`, and the board was updated.
- The streak sheet and several other screens are only drawn in the Cobalt dark palette. The other palettes are by tokens.
- Board 39 (Statistics) still draws the y-axis labels in the old position. The app puts them on the grid lines.
- Dates use the phone's format, so "21 Sept 2026" can read differently from the board.

## 5. Wireframe README

In phase W0, add screens 87 to 99 and the changed-screen notes above to `docs/wireframes/README.md`, and keep the file map in the same format.
