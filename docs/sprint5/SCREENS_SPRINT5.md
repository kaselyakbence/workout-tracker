# Sprint 5 screens

Continues the numbering of `docs/wireframes/README.md` (screens 1 to 74). The wireframe files are in `docs/wireframes/` (copy the contents of `wireframes-sprint5.zip` there). Each board is a `.dc.html` file. Read the file for exact values (colours, sizes, radii, copy). Several boards are thin wrappers that import another file with a flag: the table says which.

**Both looks.** The existing boards are the no-ads look and the base. The with-ads boards (75, 76, 79, 80, 81, 85) add the mock banner slot. Every other screen follows the same slot rule without its own board (LOOK-1, LOOK-3). The menu switch (85, 86) flips between the looks.

**Sprint 6 designs.** Board 82 (the Remove ads sheet) and the purchase rows of the Settings SUPPORT card are sprint 6 and go-live designs. Do not build them in sprint 5.

## 1. New screens (75 to 86)

| # | File | Screen | Rules |
|---|---|---|---|
| 75 | `LogBanner` | Log with the banner: Finish panel with no bottom padding, separator row (SAMPLE AD), ad, notes icon | ADS-6, ADS-8, LOG-1 |
| 76 | `LogBannerRoutine` | Log in a routine run with the banner: routine subtitle in the header, notes icon | LOG-1, LOG-2, ADS-6 |
| 77 | `BannerPlacement` | Reference, not an app screen: where the banner shows, where it never does, and the slot rules | ADS-6, ADS-12 |
| 78 | `AdsDecisions` | Reference, not an app screen: the ad decisions in one place | ADS-1 to ADS-13, RM-1 to RM-5, SUP-1 to SUP-6 |
| 79 | `HomeAds` | Home with the banner slot. Wrapper: imports `Main` with `ads` | ADS-6 |
| 80 | `ExercisesAds` | Exercises with the banner; the + sits above the separator row. Wrapper: imports `Exercises` with `ads` | ADS-6, ADS-9 |
| 81 | `SettingsAds` | Settings with the SUPPORT card (Support the developer) and the banner. Wrapper: imports `Settings` with `ads` | SUP-1 |
| 82 | `RemoveAdsSheet` | **Sprint 6.** The Remove ads purchase sheet over Settings. Wrapper: imports `Settings` with `ads="purchase"` and `sheet="remove"` | sprint 6 |
| 83 | `HomeStreakPerfect` | Streak sheet, perfect 12 of 12, option B. Wrapper: imports `Main` with `sheet` and `perfect="b"` | FIX-39 |
| 84 | `SettingsAbout` | Settings, ABOUT card: Privacy policy and version. Wrapper: imports `Settings` with `focus="about"` | PRIV-1 |
| 85 | `MenuAdsOn` | The menu with the Remove ads row at the bottom, switch off, ending above the banner. Wrapper: imports `Drawer` with `ads="on"` | RM-1, ADS-10 |
| 86 | `MenuAdsOff` | The menu with ads removed: "Ads are off", switch on, full height. Wrapper: imports `Drawer` with `ads="off"` | RM-2 |

Screens 77 and 78 are data references. Do not build them as app screens.

## 2. Changed screens

| # | File | What changed |
|---|---|---|
| 3 | `Exercises` | Search and the category pill share one row. The pill shows a filter icon, the category name ("All" by default) and a chevron. The `ads` prop shows the banner slot and moves the + up. |
| 7, 38 | `ExerciseLog` | The notes field is a note icon on the THIS SESSION row. In a routine run the previous/next strip is gone from the panel and the header has the routine subtitle. |
| 13 | `Settings` | Back arrow (not the menu button). New ABOUT card after Help. In the with-ads look, a SUPPORT card at the top. The `ads`, `focus` and `sheet` props drive the board variants. |
| 40 | `HomeStreak` | The streak sheet: a 52 dp flame block with a bigger, centred flame. The perfect state is board 83. |
| 45 | `Cardio` | A search line under the page bar, like Exercises. |
| 54 | `PagerSwipe` | One lit segment, the page most on screen. The mid-swipe frame is now Cardio at 64 percent. Cardio and Exercises show their new search lines. |
| 59 | `FirstRunWelcome` | Name "Workout Tracker". Fact: "Your workouts stay on this phone. No account, no cloud." |
| 60 | `FirstRunUnits` | Week start offers Monday and Sunday only (Saturday was cut in sprint 4). |
| 62, 63 | `PresetPacksFirstRun`, `PresetPacksSettings` | Bodyweight row: "7 exercises" ("7 new" from Settings), "Reps only: push-up, pull-up, dip, sit-up and more." |
| 70, 71 | `Main` (hint states) | The backup reminder body reads "Your workouts stay private on this phone...". |
| 73 | `PresetContentsExercises` | Bodyweight is 7 exercises, Reps only. Plank is gone. |
| 2 | `Drawer` | The header reads "Workout Tracker". With the `ads` prop it gets the Remove ads row and ends above the banner slot (boards 85, 86). |

Header changes apply to the five swipe pages and their empty states only. Every other screen keeps its header.

## 3. Not wireframed (build minimally, in the style of the neighbouring screens, and log it)

- The note editor (LOG-1, proposed: a small bottom sheet with Save and Cancel).
- The sample ad flow: the intro dialog, the full-screen sample ad with its countdown and Close control, the thank-you dialog, and the states "No sample ad this time" and "Daily limit reached" (SUP-2 to SUP-5, copy in the spec).
- The slot on every screen that has no board, and on sheets and dialogs (ADS-10).
- The Legal notice row and page (PRIV-3, off).
- Light mode for every new or changed screen (LIGHT-2).
- The pill with the recentred flame (FIX-38c).
- The animation of the perfect state (FIX-39c) and the page bar during a fast swipe.
- The slot at 360 dp, at font scale 1.3 and with the 90 dp banner.
- The mock banner appearing late (a layout shift once per session) and a banner that never loads.

## 4. Known differences between the boards and the app

- Board 39 (Statistics) still draws the y-axis labels in their old position. The app puts them on the grid lines (STAT-10).
- The title fades out and then in during a swipe, rather than cross-fading (sprint 4 decision).
- Dates use the phone's format, so "21 Sept 2026" can read differently from the board.
- "Last exported 3 weeks ago" can wrap to two lines on the Tools tile.

## 5. Wireframe README

In phase V0, add screens 75 to 86 and the changed-screen notes above to `docs/wireframes/README.md`, and keep the file map in the same format.
