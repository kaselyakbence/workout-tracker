# Wireframe sources

These are the exact files of the wireframe canvas (390 x 844 artboards). They are **HTML with inline styles**, so you can read every colour, size, radius, spacing, font size and string directly from them. Use them to build the "exact values" list required by the visual fidelity protocol.

They are reference material, not code to port. They use a small templating runtime (`<sc-for>`, `{{ ... }}`, a `<script type="text/x-dc">` block) that is not available here, so they will not render by themselves. Read them as source. If screenshots exist in `docs/wireframes/screenshots/` (one PNG per artboard, named like `01-home.png`), use those for the visual comparison.

Conventions inside the files:

- Colours are literal hex values; they match `DESIGN_TOKENS.md`. The accent is the `{{accent}}` hole (default `#C8F25C`). *(Sprint 6: the lime look is gone. Colours come from the six palettes in `../DESIGN_TOKENS.md` (`../sprint6/PALETTES.md`), which win over any hex in a board; the `HomeColor*` boards (89 to 94) are `Main` with the colours replaced.)* *(Sprint 7: eight palettes, Neon added, `../sprint7/PALETTES.md`.)*
- Sizes are CSS pixels at a 390-wide artboard. Treat 1 px as 1 dp.
- Sample text and numbers are placeholders (see `../WIREFRAME_SAMPLE_DATA.md`).
- Interactive behaviour (drawer toggle, tab switching, dialogs, chips, switches) is implemented in the small script block at the bottom of a file; use it to see states, but the rules come from `PRODUCT_SPEC.md`.
- **Thin wrappers** only pass a flag to another file; read the imported file for the markup. They are marked "wrapper" below.

**Superseded (not in this folder, do not build):** the Categories list (5), its empty state (17) and the Edit category sheet (27). The sprint 4 handoff zip still contains their files (`Categories`, `CategoriesEmpty`, `CategoryEdit`) and three rejected header options (`HomeAltA` to `HomeAltC`, not on the canvas); they were not copied here (phase U0). The sprint 5 zip still contains the three Categories files; they were not copied either (phase V0), nor in phase X0 (sprint 7 zip).

**Sprint 6 references and storyboards, do not build as screens:** `MotionRules` (96) is a reference; `AnimFinishExercise` (97), `AnimFinishRoutine` (98) and `AnimPerfectStreak` (99) are storyboards (some are wider than a phone). `RemoveAdsSheet` (82) and the purchase rows of the Settings SUPPORT card are now **sprint 7** designs.

**Sprint 7 references and sprint 8 designs, do not build:** `IdeaRemindersNotifications` (113) is a reference, not an app screen; the other `Idea*` boards (104 to 112) **are** app screens. `RoutineRunBanner` (102) and `WeightBanner` (103) are copies of older screens and `IdeaHomeRecords` (107) and `IdeaToolsRecords` (108) copies of `Main` and `Tools`: read only their layout and copy, never their colours. `RemoveAdsSheet` (82) and the purchase rows of the SUPPORT card are now **sprint 8** designs.

**Sprint 5 references and sprint 6 designs, do not build:** `BannerPlacement` (77) and `AdsDecisions` (78) are references, not app screens. `RemoveAdsSheet` (82) and the purchase rows of the Settings SUPPORT card (`ads="purchase"`) are sprint 6 and go-live designs. The `hint="noads"` state of `Main` (a Home card "Try the app without ads") is the dropped Home card (RM-4). The six `AdBanner*` explorations (old header) are no longer on the sprint 5 canvas and were removed in phase V0; the chosen edge strip is boards 75 to 80 and 85 (D91).

## File to screen map

| File | Artboard # and title |
|---|---|
| `Main.dc.html` | 1 Home (sprint 4: header with the "N week streak" pill and the page bar; the `sheet` prop gives the streak sheet, the `hint` prop the Home hints; sprint 5: the 52 dp centred flame block, the backup reminder copy, `ads` gives the banner slot, `perfect="b"` the perfect streak; sprint 6: no separator line or label above the ad, the corner badge reads "Sample ad"; sprint 7: no gap and no line above the ad, boards 79 and 85) |
| `Drawer.dc.html` | 2 Menu (open) (sprint 5: header "Workout Tracker"; `ads="on"` and `ads="off"` add the Remove ads row; sprint 6: Remove ads sits right above the line over Settings, and the banner is hidden while the menu is open, RM-6, ADS-14) |
| `Exercises.dc.html` | 3 Exercises (with the category filter pill; sprint 4: pill and page bar; sprint 5: search and the category pill on one row, `ads` gives the banner slot and moves the + up; sprint 6: the empty 24 dp gap, no line above the ad; sprint 7: the ad directly under the content, the + 28 dp above it (84 dp with a 56 dp banner)) |
| `NewExercise.dc.html` | 4 New exercise (category chips with Rename; sprint 4: preselected category via the `category` prop, 44 dp "+ New") |
| `Tools.dc.html` | 6 Tools (sprint 4: new tile order, "Last exported", pill and page bar) |
| `Settings.dc.html` | 13 Settings (sprint 4: Load presets row, Help card with Replay tutorial; sprint 5: back arrow, ABOUT card after Help, SUPPORT card at the top with ads on; the `ads`, `focus` and `sheet` props drive the variants; sprint 6: no Help card, Replay tutorial is debug only; the Appearance card is not drawn; sprint 7: the compact Appearance card (board 100) and the REMINDERS card (board 110)) |
| `ExerciseLog.dc.html` | 7 Log sets (sprint 4: pencil per set, `edit-set`, `hint` and `set-count` props; sprint 5: note icon on the THIS SESSION row; with `routine`, the routine subtitle in the header and no previous/next strip) |
| `ExerciseHistory.dc.html` | 8 Exercise history |
| `ExerciseGraph.dc.html` | 9 Exercise graph |
| `Calendar.dc.html` | 10 Calendar |
| `HistoryAll.dc.html` | 11 History (all) |
| `Weight.dc.html` | 12 Weight (Log / History / Graph tabs, switched by state) |
| `Draft.dc.html` | 14 Unfinished exercise |
| `ImportExport.dc.html` | 24 Import / Export (modal; idle and preview steps; sprint 4: "Last exported" row) |
| `SessionEdit.dc.html` | 25 Edit session (with delete confirmation) |
| `ExerciseEdit.dc.html` | 26 Edit exercise (with hide confirmation; `kind="cardio"` gives the cardio variant; sprint 4: Type row for strength only, 44 dp chips) |
| `HiddenItems.dc.html` | 28 Hidden items (exercises only) |
| `HomeEmpty.dc.html` | 15 Home (first run) |
| `ExercisesEmpty.dc.html` | 16 Exercises (empty) |
| `ExerciseLogEmpty.dc.html` | 18 New exercise, no sets |
| `ExerciseHistoryEmpty.dc.html` | 19 Exercise history (empty) |
| `ExerciseGraphEmpty.dc.html` | 20 Exercise graph (no data) |
| `HistoryAllEmpty.dc.html` | 21 History (empty) |
| `CalendarEmpty.dc.html` | 22 Calendar (empty) |
| `WeightEmpty.dc.html` | 23 Weight (empty; History and Graph tabs) |
| `CardioLog.dc.html` | 29 Cardio activity (Log / History / Graph tabs, switched by state; sprint 4: "Finish session") |
| `ExerciseEditCardio.dc.html` | 30 Edit cardio activity (wrapper: imports `ExerciseEdit.dc.html` with `kind="cardio"`) |
| `Routines.dc.html` | 31 Routines |
| `RoutinesEmpty.dc.html` | 32 Routines (empty) |
| `RoutineEdit.dc.html` | 33 Edit routine (with delete confirmation) |
| `RoutineRun.dc.html` | 34 Routine in progress (skip, swap, add, Finish dialog; sprint 7: a done exercise shows a pencil (44 dp) in place of the chevron, RUN-13) |
| `RoutineSwap.dc.html` | 35 Swap exercise |
| `HomeRoutine.dc.html` | 36 Home with a routine in progress (wrapper: imports `Main.dc.html` with `routine=true`) |
| `RoutineDetail.dc.html` | 37 Routine (not started) |
| `ExerciseLogRoutine.dc.html` | 38 Log sets from a routine (wrapper: imports `ExerciseLog.dc.html` with `routine=true`) |
| `Statistics.dc.html` | 39 Statistics (sprint 4: no streak card) |
| `HomeStreak.dc.html` | 40 Home with the streak details sheet (sprint 4; wrapper: imports `Main.dc.html` with `sheet`). Sprint 3 drew the floating streak banner here (removed, STREAK-16) |
| `DateTimeModal.dc.html` | 41 Date and time modal (sprint 4: `resumed` gives "Reset to start") |
| `ExerciseLogDateChanged.dc.html` | 42 Log sets after the date was changed (wrapper: imports `ExerciseLog.dc.html` with `custom-time`) |
| `RoutineRunFresh.dc.html` | 43 Routine in progress, nothing done (wrapper: imports `RoutineRun.dc.html` with `fresh`) |
| `CustomFieldSheet.dc.html` | 44 Custom cardio field sheet |
| `Cardio.dc.html` | 45 Cardio (list) (sprint 5: search line under the page bar) |
| `CardioEmpty.dc.html` | 46 Cardio (empty) |
| `NewCardio.dc.html` | 47 New cardio activity (sprint 4: 44 dp chips) |
| `ExercisesChest.dc.html` | 48 Exercises with a category filter on (wrapper: imports `Exercises.dc.html` with `category="Chest"`) |
| `CategoryFilterSheet.dc.html` | 49 Category filter sheet |
| `NewCategoryDialog.dc.html` | 50 New category dialog |
| `RenameCategoryDialog.dc.html` | 51 Rename category dialog |
| `SettingsCategories.dc.html` | 52 Settings: Categories (show or hide each) |
| `HomeNoRoutine.dc.html` | 53 Home with no routine (wrapper: imports `Main.dc.html` with `plain=true`) |
| `PagerSwipe.dc.html` | 54 Swiping: static header, page bar and + (mid-swipe from Exercises to Cardio; sprint 5: one lit segment, Cardio at 64 percent, the new search lines) |
| `RoutinePickerCardio.dc.html` | 55 Add exercises to a routine, Cardio chip selected |
| `RoutinePickerAll.dc.html` | 56 Add exercises to a routine, All, with EXERCISES and CARDIO groups |
| `ExerciseLogEditSet.dc.html` | 57 Log sets while editing set 3 (wrapper: imports `ExerciseLog.dc.html` with `edit-set="3"`) |
| `NewExerciseFromFilter.dc.html` | 58 New exercise opened from the Abs filter (wrapper: imports `NewExercise.dc.html` with `category="Abs"`) |
| `FirstRunWelcome.dc.html` | 59 First run, step 1: Welcome (sprint 5: "Workout Tracker", "Your workouts stay on this phone...") |
| `FirstRunUnits.dc.html` | 60 First run, step 2: Units (sprint 5: week start Monday and Sunday only) |
| `FirstRunStart.dc.html` | 61 First run, step 3: Start |
| `PresetPacksFirstRun.dc.html` | 62 Preset packs in the first-run flow (sprint 5: Bodyweight "7 exercises", Reps only) |
| `PresetPacksSettings.dc.html` | 63 Load presets, from Settings or an empty page (sprint 5: Bodyweight "7 new") |
| `PresetPreviewDialog.dc.html` | 64 Load presets preview dialog, drawn over 63 |
| `ExerciseLogHint.dc.html` | 65 Hint H1 on Log (wrapper: imports `ExerciseLog.dc.html` with `hint` and `set-count="1"`) |
| `HomeHintSwipe.dc.html` | 66 Hint H4 on Home (wrapper: imports `Main.dc.html` with `hint="swipe"`) |
| `HomeHintStreak.dc.html` | 67 Hint H5 on Home (wrapper: imports `Main.dc.html` with `hint="streak"`) |
| `ExerciseLogDateHint.dc.html` | 68 Hint H2 on Log (wrapper: imports `ExerciseLog.dc.html` with `hint="date"` and `set-count="1"`) |
| `HomeHintUnfinished.dc.html` | 69 Hint H3 on Home (wrapper: imports `Main.dc.html` with `hint="unfinished"`) |
| `HomeHintBackup.dc.html` | 70 Hint H6, first version (wrapper: imports `Main.dc.html` with `hint="backup"`) |
| `HomeHintBackupOld.dc.html` | 71 Hint H6, repeat version (wrapper: imports `Main.dc.html` with `hint="backup-old"`) |
| `DateTimeModalResumed.dc.html` | 72 Date and time dialog on a resumed exercise, "Reset to start" (wrapper: imports `DateTimeModal.dc.html` with `resumed`) |
| `PresetContentsExercises.dc.html` | 73 Preset contents: exercises (draft data reference, **not an app screen**; sprint 5: Bodyweight is 7 Reps only exercises, no Plank) |
| `PresetContentsCardioRoutines.dc.html` | 74 Preset contents: cardio and routines (draft data reference, **not an app screen**) |
| `LogBanner.dc.html` | 75 Log sets with the banner: Finish panel with no bottom padding, separator row (SAMPLE AD), sample ad, note icon (sprint 5; sprint 6: a plain line in the gap, no text, badge "Sample ad") |
| `LogBannerRoutine.dc.html` | 76 Log sets in a routine run with the banner: routine subtitle in the header, note icon (sprint 5; sprint 6: a plain line in the gap, no text, badge "Sample ad") |
| `BannerPlacement.dc.html` | 77 Banner placement: where the banner shows and the slot rules (reference, **not an app screen**; sprint 6: the gap rule, the banner hidden while the menu is open; sprint 7: no gap and no line except on the bottom-action screens, listed) |
| `AdsDecisions.dc.html` | 78 Ad decisions in one place (reference, **not an app screen**; sprint 6: the Remove ads row position; sprint 7: ads on by default, tester builds always fill) |
| `HomeAds.dc.html` | 79 Home with the banner slot (wrapper: imports `Main.dc.html` with `ads`) |
| `ExercisesAds.dc.html` | 80 Exercises with the banner; the + above the separator row (wrapper: imports `Exercises.dc.html` with `ads`) |
| `SettingsAds.dc.html` | 81 Settings with the SUPPORT card and the banner (wrapper: imports `Settings.dc.html` with `ads`; build only the "Support the developer" row) |
| `RemoveAdsSheet.dc.html` | 82 Remove ads purchase sheet over Settings (wrapper: imports `Settings.dc.html` with `ads="purchase"` and `sheet="remove"`). **Sprint 8, do not build** (sprint 7 note: moved to sprint 8) |
| `HomeStreakPerfect.dc.html` | 83 Streak sheet, perfect 12 of 12, option B (wrapper: imports `Main.dc.html` with `sheet` and `perfect="b"`) |
| `SettingsAbout.dc.html` | 84 Settings, ABOUT card: Privacy policy and version (wrapper: imports `Settings.dc.html` with `focus="about"`) |
| `MenuAdsOn.dc.html` | 85 Menu with the Remove ads row, switch off, ending above the banner (wrapper: imports `Drawer.dc.html` with `ads="on"`) |
| `MenuAdsOff.dc.html` | 86 Menu with ads removed: "Ads are off", switch on, full height (wrapper: imports `Drawer.dc.html` with `ads="off"`) |
| `FirstRunLookCobalt.dc.html` | 87 First run, step 2 of 4: Pick your look, Cobalt selected (default), Mode System (sprint 6; sprint 7: four cards, Neon last) |
| `FirstRunLookBlush.dc.html` | 88 The same step after tapping Blush: the whole screen recolours, dark mode (sprint 6; sprint 7: four cards, Neon last) |
| `HomeColorPinkBeige.dc.html` | 89 Home in Blush, light mode (a copy of `Main` with the palette; read colours only) |
| `HomeColorPinkGreige.dc.html` | 90 Home in Blush, dark mode (colours only) |
| `HomeColorStoneGreen.dc.html` | 91 Home in Forest, light mode (colours only) |
| `HomeColorForestDark.dc.html` | 92 Home in Forest, dark mode (colours only) |
| `HomeColorFogCobalt.dc.html` | 93 Home in Cobalt, light mode (colours only) |
| `HomeColorCobaltDark.dc.html` | 94 Home in Cobalt, dark mode, the default theme (colours only) |
| `AppIconsByTheme.dc.html` | 95 The app icon per theme: dark-mode primary tile, dark glyph (the glyph is a placeholder; sprint 7: four icons, the light-mode primaries with a white glyph for Cobalt, Blush and Forest, and Neon's original lime tile with a dark glyph, ICON-9, ICON-10) |
| `MotionRules.dc.html` | 96 Motion: durations, easing, reduced motion (reference, **not an app screen**) |
| `AnimFinishExercise.dc.html` | 97 Finish exercise streak, four frames (storyboard, **not an app screen**) |
| `AnimFinishRoutine.dc.html` | 98 Finish routine, five frames (storyboard, **not an app screen**) |
| `AnimPerfectStreak.dc.html` | 99 Perfect streak twinkle and drift, three frames (storyboard, **not an app screen**) |
| `FixSettingsAppearance.dc.html` | 100 Settings, the compact Appearance card: four theme tiles and the Mode switch (Cobalt, dark, System) (sprint 7) |
| `FixSettingsAppearanceNeon.dc.html` | 101 The same with Neon selected in light mode: lime as a fill, marks in `primaryText` (sprint 7) |
| `RoutineRunBanner.dc.html` | 102 Routine in progress with the banner: a plain line, the pencil on done exercises (sprint 7; a copy of an older screen, read layout and copy only) |
| `WeightBanner.dc.html` | 103 Weight entry with the banner: Save entry above a plain line (sprint 7; a copy of an older screen, read layout and copy only) |
| `IdeaRecordSheet.dc.html` | 104 New record sheet after Finish, no buttons (sprint 7, **an app screen** despite the `Idea` name) |
| `IdeaRecordsHistory.dc.html` | 105 Exercise History tab with the compact Records strip and the RECORD mark (sprint 7, app screen) |
| `IdeaRecordsList.dc.html` | 106 Records screen (from Tools); rows open the details sheet (sprint 7, app screen) |
| `IdeaHomeRecords.dc.html` | 107 Home with RECORD marks on the set rows (sprint 7, app screen; a Cobalt dark copy of `Main`, read only what changed) |
| `IdeaToolsRecords.dc.html` | 108 Tools with the sixth tile, Records (sprint 7, app screen; a Cobalt dark copy of `Tools`, read only what changed) |
| `IdeaRecordDetails.dc.html` | 109 Record details sheet over the Records screen, no buttons (sprint 7, app screen) |
| `IdeaRemindersOn.dc.html` | 110 Settings, the Reminders card with the Streak saver on (sprint 7, app screen) |
| `IdeaRemindersDialog.dc.html` | 111 Reminders: the permission question over Settings (sprint 7, app screen) |
| `IdeaRemindersDenied.dc.html` | 112 Reminders: notifications refused, the switch disabled, the explanation and the button (sprint 7, app screen) |
| `IdeaRemindersNotifications.dc.html` | 113 Reminders: the week with the two reminder days and the two notifications (reference, **not an app screen**) |
| `canvas.json` | layout of the canvas (positions and titles) |

## Where each sprint changed things

- **Sprint 2:** routines, cardio draft (superseded), per-exercise unit and rest time, Settings rows. See `../sprint2/SCREENS_SPRINT2.md`.
- **Sprint 3:** see `../sprint3/SCREENS_SPRINT3.md` (Home, Menu, Exercises and the category filter, New/Edit exercise, Tools and Statistics, Log screen, Calendar, Settings, Hidden items, the Finish dialog, the redesigned cardio area, the removed Categories page).
- **Sprint 4:** see `../sprint4/SCREENS_SPRINT4.md` and `../SCREENS.md` ("Sprint 4 screens"): the static header with the streak pill and page bar on Home, Exercises, Cardio, Routines and Tools and their empty states; the streak sheet (40); New exercise from a filter; edit a set on Log; the Cardio chip in the routine picker; the first-run flow and preset packs; the hints; "Last exported" on Tools and Import / Export; 44 dp chips; no Type row on Edit cardio activity.
- **Sprint 5:** see `../sprint5/SCREENS_SPRINT5.md` and `../SCREENS.md` ("Sprint 5 screens"): the with-ads look (the banner slot on Log, Home, Exercises and Settings, and the menu with the Remove ads row), the note icon and the routine subtitle on Log, the bigger centred flame and the perfect streak, search on Cardio and one search row on Exercises, one lit page-bar segment, the ABOUT and SUPPORT cards in Settings, the new name and copy, and the 7-exercise Bodyweight pack. The existing boards are the no-ads look (LOOK-1).
- **Sprint 6:** see `../sprint6/SCREENS_SPRINT6.md` and `../SCREENS.md` ("Sprint 6 screens"): the Pick your look step (87, 88), Home in the six palettes (89 to 94), the app icon per theme (95), the motion reference and storyboards (96 to 99, not app screens), the menu with Remove ads above the line and no banner while open, the gap above the ad (a plain line only on the two logging screens, the "Sample ad" corner badge), and Settings without the Help card.
- **Sprint 7:** see `../sprint7/SCREENS_SPRINT7.md` and `../SCREENS.md` ("Sprint 7 screens"): the compact Appearance card (100, 101), the line only on bottom-action screens (102, 103; 79 to 81 have the ad directly under the content), personal records (104 to 109: the new-record sheet, the History strip and mark, the Records screen, Home marks, the Tools tile, the details sheet), streak reminders (110 to 112; 113 is a reference), the pencil on the routine in progress (34), four theme cards in Pick your look (87, 88) and the four icons (95). Board 82 is sprint 8.
