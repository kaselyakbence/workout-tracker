# Sprint 7 screens

Continues the numbering of `docs/wireframes/README.md` (screens 1 to 99). The wireframe files are in `docs/wireframes/` (copy the contents of `wireframes-sprint7.zip` there). Each board is a `.dc.html` file. Read the file for exact values (sizes, radii, copy). Colours come from `PALETTES.md`, which wins over any board. The new boards for records and reminders are drawn in the Cobalt dark palette, and the boards that were copied from older screens (102, 103) are in the older palette: only layout and copy are meant to be read from them.

**Both looks.** Every screen works with and without ads, in all eight palettes. The sheets of this sprint sit above the banner.

**Sprint 8 designs.** Board 82 (the Remove ads purchase sheet) and the purchase rows of the Settings SUPPORT card belong to sprint 8. Do not build them.

## 1. New screens (100 to 113)

| # | File | Screen | Rules |
|---|---|---|---|
| 100 | `FixSettingsAppearance` | Settings, the compact Appearance card (Cobalt, dark, System) | THEME-13 |
| 101 | `FixSettingsAppearanceNeon` | The same with Neon selected in light mode (the fill and mark rule) | THEME-13, THEME-15 |
| 102 | `RoutineRunBanner` | The routine in progress with the banner: a plain line, and the pencil on done exercises | ADS-19, RUN-13 |
| 103 | `WeightBanner` | The weight entry with the banner: Save entry above a plain line | ADS-19 |
| 104 | `IdeaRecordSheet` | The new-record sheet after Finish, no buttons | PR-5, ANIM-11 |
| 105 | `IdeaRecordsHistory` | The exercise History tab with the compact Records strip and the RECORD mark | PR-6 |
| 106 | `IdeaRecordsList` | The Records screen (from Tools). Rows open the details sheet | PR-8 |
| 107 | `IdeaHomeRecords` | Home with RECORD marks on the set rows (a copy of `Main` in Cobalt dark) | PR-7 |
| 108 | `IdeaToolsRecords` | Tools with the sixth tile, Records (a copy of `Tools` in Cobalt dark) | PR-10 |
| 109 | `IdeaRecordDetails` | The record details sheet over the Records screen, no buttons | PR-9 |
| 110 | `IdeaRemindersOn` | Settings, the Reminders card with the Streak saver on | REM-2 |
| 111 | `IdeaRemindersDialog` | The permission question over Settings | REM-7 |
| 112 | `IdeaRemindersDenied` | Settings when notifications are refused: the switch is disabled, the explanation and the button | REM-7 |
| 113 | `IdeaRemindersNotifications` | Reference, not an app screen: the week with the two reminder days, and the two notifications | REM-3, REM-5 |

Screen 113 is a reference. Do not build it as an app screen.

## 2. Changed screens

| # | File | What changed |
|---|---|---|
| 34 | `RoutineRun` | Done exercises show a pencil (44 dp) in place of the chevron. To-do exercises keep Swap and Skip. |
| 87, 88 | `FirstRunLookCobalt`, `FirstRunLookBlush` | Four theme cards now: Cobalt (DEFAULT), Blush, Forest and Neon. |
| 95 | `AppIconsByTheme` | Four icons: the light-mode primaries with a white glyph for Cobalt, Blush and Forest, and Neon with the original lime icon and a dark glyph. The built icons need this fix. |
| 77 | `BannerPlacement` | Reference: no gap and no line, except on the bottom-action screens (listed). |
| 78 | `AdsDecisions` | Reference: ads on by default, tester builds always fill. |
| 79, 80, 81 | `HomeAds`, `ExercisesAds`, `SettingsAds` | The ad sits directly under the content. The + sits 28 dp above the ad. |
| 75, 76 | `LogBanner`, `LogBannerRoutine` | Unchanged: the plain line and the gap, as the Log is a bottom-action screen. |
| 13 | `Settings` | The Appearance card is the compact one (board 100). A REMINDERS card is added (board 110). |

## 3. Not wireframed (build minimally, in the style of the neighbouring screens, and log it)

- **Home in Neon and the other screens in Neon light:** they follow the tokens.
- **The Records screen empty state** and the **NEW tag** (copy is in PR-8).
- **The History jump:** scrolling to an old session and highlighting the set for a moment (PR-9).
- **The first-run step with four cards** at 360 dp, at font scale 1.3 and with a tall banner.
- **The new-record sheet and the details sheet** in all eight palettes, in light mode, and over the banner.
- **The reminders card** when the switch is on but notifications were later refused in Android.
- **The pencil's reopened state:** the exercise's Log looks like any unfinished draft.
- **The ad strip and the bottom-action screens** at 360 dp and with the 90 dp banner (a debug scenario).
- **Bottom sheets** with 24 dp of bottom padding above the banner.
- **Reduced motion** for the record sheet.

## 4. Known differences between the boards and the app

- Boards 102 and 103 are copies of older screens, so their colours are the older palette.
- Board 107 is a Cobalt dark copy of Home with placeholder pound values. Records are shown in the exercise's own unit.
- Board 39 (Statistics) still draws the y-axis labels in the old position. The app puts them on the grid lines.
- Dates use the phone's format, so "21 Sept 2026" can read differently from the board.

## 5. Wireframe README

In phase X0, add screens 100 to 113 and the changed-screen notes above to `docs/wireframes/README.md`, and keep the file map in the same format.
