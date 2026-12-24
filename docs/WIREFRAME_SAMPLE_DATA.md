# Wireframe sample data (debug seeder spec)

Purpose: a **debug-only seeder** that reproduces the data visible in the wireframes, so every screen can be screenshotted and compared element by element (see the visual fidelity protocol in `CLAUDE.md`). Put it in `lib/debug/` and make sure it is **not reachable from release builds** (assert on `kDebugMode`, and keep it out of the release bundle where practical). Production code never imports it.

Build it in Phase 1 (after the repositories exist) and extend it as screens appear. It is also a convenient base for the performance seed tool.

The wireframe data is not fully self-consistent across screens (for example, the Bench Press graph needs entries in Jul to Oct 2026, but the Exercises list says Bench Press was last done 10 months ago). So the seeder has **profiles**. Seed the profile a screen needs; compare layout, not data semantics.

## Fixed context (all profiles)

- **Clock:** Mon **12 Oct 2026, 17:00** device local time (use UTC+02:00, e.g. `Europe/Berlin`). Inject a fixed `Clock` in debug runs.
- **Locale for screenshots:** `en_GB` (gives `dd/MM/yyyy` chips and headers like "Fri, 21 Nov 2025").
- **Settings:** theme dark, weight unit **lb**, rest timer 01:45, unfinished sets 3 days, week starts Monday.
- **Enter weights in lb as displayed** and store `kg = lb x 0.45359237`.
- Device: 390 x 844 dp window (see `CLAUDE.md`).

## Profile `base` (default)

### Categories and exercises

Visible categories with their visible exercises (counts shown in the Categories grid):

| Category | Count | Exercises |
|---|---|---|
| Abs | 4 | Ab Machine, Landmine 180, Crunch, Plank |
| Back | 6 | Batwing Row, Lat Pulldown, Seated Row, Face Pull, Deadlift, Pull-up |
| Biceps | 3 | Biceps Cable Curl, Hammer Curl, Preacher Curl |
| Chest | 5 | Bench Press, Incline Press, Cable Fly, Pec Deck, Dips |
| Legs | 4 (5 in the sprint 2 profiles, with Stairmaster) | Squat, Leg Press, Leg Curl, Calf Raise |
| Shoulders | 3 | Kettlebell Halo, Shoulder Press, Lateral Raise |
| Triceps | 2 | Rope Pushdown, Skull Crusher |

All exercises are type "Reps & weight". Exercises with no entries listed below stay never-logged (they sort to the bottom of the Exercises list).

**Hidden category:** Forearm, containing two non-hidden exercises (Wrist Curl, Reverse Curl). It appears on the Hidden items screen as "2 exercises".

**Hidden exercises:** Decline Pushup (Chest; one entry on 14 Mar 2023, 3 sets of 12 reps at 0 lb) and Triceps Arm Extension (Triceps; one entry on 2 Feb 2022, 3 sets of 10 at 30 lb). Meta lines on Hidden items: "Chest · last logged 14 Mar 2023", "Triceps · last logged 02 Feb 2022".

### Finished entries

**Today, Mon 12 Oct 2026** (one workout; expected Home totals: **3 exercises, 15 sets, 140 reps, 9,304 lb lifted**):

| Time | Exercise | Sets (reps x lb) |
|---|---|---|
| 09:56 | Ab Machine | 12x115, 12x115, 12x115, 12x125, 12x125, 12x125 |
| 10:12 | Kettlebell Halo | 8x18, 8x18, 8x18, 8x18 |
| 10:22 | Landmine 180 | 6x0, 6x0, 8x0, 8x0, 8x11 |

**Bench Press history** (shown on Exercise history and Edit session):

| Date, time | Sets |
|---|---|
| Fri 21 Nov 2025, 11:56 | 8x88, 8x88, 6x88, 6x88, 6x88 |
| Mon 30 Jun 2025, 19:26 | 10x99, 10x99, 8x99, 8x99, 10x88, 10x88 |
| Wed 28 May 2025, 15:14 | 10x99, 10x99, 10x99, 8x99, 10x88, 10x88 |

**Other entries** (give the Exercises list its "last completed" values):

- Biceps Cable Curl: 8 Sep 2026, 18:10, 3 sets of 10 x 40 lb (shows "1 month ago", top set 10 x 40 lb).
- Batwing Row: 2 Oct 2023, 17:30, 3 sets of 10 x 60 lb (shows "3 years ago", top set 10 x 60 lb).

**Calendar marker days:** add one Ab Machine entry (3 sets of 12 x 115 lb at 18:00) on each of: **28, 29, 30 Sep 2026** and **2, 3, 5, 6, 7, 10, 11 Oct 2026**. (Together with 12 Oct these give the dumbbell markers in the Calendar wireframe. They use Ab Machine so the Exercises list order is unaffected.)

### Draft

Bench Press, created **Sun 11 Oct 2026, 17:00**, 3 sets: 8x88, 8x88, 6x88. (Home banner: "Unfinished: Bench Press", "3 sets · expires in 2 days"; the sheet says it goes on Wed, 14 Oct.)

### Body measurements (enter in lb as displayed)

| Date, time | Weight | Body fat |
|---|---|---|
| Tue 24 Feb 2026, 19:06 | 65.5 | 12 % |
| Wed 11 Mar 2026, 12:27 | 64.2 | 13 % |
| Wed 25 Mar 2026, 16:45 | 63.5 | 11 % |

Expected: deltas -0.7 / -1.3 (weight) and -2 / +1 (body fat); graph latest 63.5 lb, change -2.0 lb since 24 Feb; body fat latest 11 %, change -1 pt.

## Profile `log` (screen 7, Log sets)

`base`, but Bench Press's draft is created **Mon 12 Oct 2026, 17:00** so the date/time chips read `12/10/2026` and `17:00`. Open Bench Press > Log: sets 8x88, 8x88, 6x88 are in "This session"; stepper values 6 and 88 (from the draft's last set, LOG-3 / D21).

## Profile `graph` (screen 9, Exercise graph)

`base`, plus Bench Press entries (3 sets of 10 reps at the stated max weight; no draft needed): 20 Jul 2026 at **88 lb**, 3 Aug **99**, 24 Aug **99**, 14 Sep **88**, 5 Oct **99**. Open Bench Press > Graph with "Max weight" and range 14/07/2026 to 12/10/2026: five points (low, high, high, low, high), Best 99 lb, Sessions 5.

## Profile `empty` (screens 15 to 23)

Empty database, same fixed Clock and settings. For screen 18 create an exercise "Incline Dumbbell Press" (Reps & weight, no category) in the app and open it.

## Profile `import` (screen 24, preview step)

Use a small fixture backup file but force the preview to display these counts, or temporarily stub the preview model: Exercises 104, Categories 8, Logged exercises 2,545, Sets 11,294, Body measurements 3. Compare layout only.

## Screen to profile map

| Screens | Profile |
|---|---|
| 1 Home, 2 Menu, 3 Exercises, 4 New exercise, 5 Categories, 6 Tools, 8 Exercise history, 10 Calendar, 11 History (all), 12 Weight, 13 Settings, 14 Unfinished sheet, 25 Edit session, 26 Edit exercise, 27 Edit category, 28 Hidden items | `base` |
| 7 Log sets | `log` |
| 9 Exercise graph | `graph` |
| 15 to 23 empty states | `empty` |
| 24 Import / Export | `base` (idle step) and `import` (preview step) |

## Notes for comparison

- **Calendar pills:** the wireframe shows Sep, **Oct (selected)**, Nov, Dec. In the app the month list scrolls; on first open scroll so that the previous month is the first visible pill.
- **Home and long lists** are clipped at the bottom in the wireframe, which implies scrolling. Compare the visible portion, then scroll to check the rest.
- **Charts:** compare structure (tick labels, dashed grid, stems and dots, x labels, stat tiles), not exact pixel positions of points.
- **Placeholders:** where the wireframe shows `Hidden items` counts, "N exercises" and similar, use the values above.


---

# Sprint 2 appendix

Sprint 2 adds profiles and data on top of the sprint 1 ones. Same fixed context (Clock Mon 12 Oct 2026, 17:00; theme dark; **weight unit lb**; rest timer 01:45; unfinished sets 3 days; week starts Monday). New settings in the sample: distance and speed `km`; "Start timer after each set" on.

## Additions to profile `base`

**Cardio exercise** *(sprint 2 draft, never seeded; superseded by the sprint 3 appendix below)*: Stairmaster, type Cardio, category Legs (so Legs now has 5 visible exercises), tracked fields **Level** and **Calories**. Entries (durations as `MM:SS`):

| Date, time | Intervals | Session totals |
|---|---|---|
| Sun 11 Oct 2026, 18:05 | 20:00 level 6 210 kcal; 05:00 level 8 70 kcal | 25:00, max level 8, 280 kcal |
| Wed 7 Oct 2026, 07:40 | 30:00 level 5 260 kcal | 30:00, level 5, 260 kcal |
| Fri 2 Oct 2026, 07:40 | 30:00 level 6 280 kcal | 30:00, level 6, 280 kcal |
| Mon 28 Sep 2026, 07:40 | 30:00 level 5 260 kcal | 30:00, level 5, 260 kcal |
| Mon 21 Sep 2026, 07:40 | 25:00 level 5 230 kcal | 25:00, level 5, 230 kcal |

(The days 2 Oct, 7 Oct, 11 Oct and 28 Sep already carry Calendar markers from the sprint 1 data, so the Calendar wireframe is unaffected.) Expected: Exercises list shows Stairmaster as "Legs · yesterday" with `25:00` and the caption "last session", between Ab Machine (today) and Biceps Cable Curl; the cardio Graph (Duration chip) plots 25, 30, 30, 30, 25 minutes for the dates 21/09, 28/09, 02/10, 07/10, 11/10 with Best `30 min` and Sessions 5; the Level chip plots 5, 5, 6, 5, 8 (Best 8); Calories plots 230, 260, 280, 260, 280 (Best 280 kcal).

**Per-exercise settings on Bench Press:** custom rest time **02:00** (Edit exercise shows "This exercise 02:00" and the "Use default rest time" button); weight unit follows Settings (selected option "Settings (lb)").

**Routines:**

| Routine | Exercises in order |
|---|---|
| Push day | Bench Press, Incline Press, Cable Fly, Rope Pushdown, Skull Crusher |
| Pull day | Batwing Row, Lat Pulldown, Face Pull, Biceps Cable Curl |
| Leg day | Squat, Leg Press, Leg Curl, Calf Raise |

## Profile `routine-run` (screens 31, 34, 35, 36)

*(In the app's debug seeder: `routineRun`; the screen 38 profile below is `routineLog`.)*

`base` plus an active run of **Push day**, started Mon 12 Oct 2026, 17:00 (offset +02:00), with these run items in order:

| # | Exercise | State | Notes |
|---|---|---|---|
| 1 | Bench Press | Done | finished entry today with 5 sets, top 8 x 88 lb |
| 2 | Incline Press | Done | finished entry today with 4 sets, top 10 x 75 lb |
| 3 | Cable Fly | Skipped | last done 12 x 30 lb |
| 4 | Rope Pushdown | To do (NEXT UP) | last done 12 x 50 lb |
| 5 | Dips | To do | added in place of Skull Crusher ("Instead of Skull Crusher"), last done 10 x 0 lb |

Expected: progress text "2 of 5 done · 1 skipped"; Home card "Routine in progress / Push day · 2 of 5 done" (screen 36); Routines list shows Push day outlined with "In progress · 2 of 5 done" and a Resume button.
(For this profile the two Done entries must be finished entries at or after 17:00; the wireframe ignores the clock, so for the screenshot comparison it is enough that the derived states match the table.)

## Profiles for screens 37 and 38

- **Screen 37 (Routine, not started):** profile `base`; open Pull day. Rows: Batwing Row (`Back · last completed 3 years ago`), Lat Pulldown and Face Pull (`never logged`), Biceps Cable Curl (`last completed 1 month ago`). No run is active for Pull day (a run for Push day, if present, is separate).
- **Screen 38 (Log sets from a routine):** profile `log` plus an active run of Push day started 17:00 whose items are all To do (Bench Press is item 1 of 5; next is Incline Press). The strip shows `Push day · 1 of 5` and `Next: Incline Press`; ‹ is disabled.

## Profile `empty` additions

Routines empty state (32): empty database. Cardio has no separate empty variant.

## Screen to profile map (sprint 2)

| Screens | Profile |
|---|---|
| 4 New exercise, 13 Settings, 26 Edit exercise, 29 Cardio exercise, 30 Edit exercise (cardio), 33 Edit routine | `base` |
| 3 Exercises (with Stairmaster row), 1 Home (no "+") | `base` |
| 31 Routines, 34 Routine in progress, 35 Swap exercise, 36 Home (routine in progress) | `routine-run` |
| 37 Routine (not started) | `base` |
| 38 Log sets (from a routine) | `log` plus an all-To-do Push day run (see above) |
| 32 Routines (empty) | `empty` |

## Notes for comparison (sprint 2)

- The wireframe controls are interactive (tabs, chips, switches, dialogs). Compare each state they can show: New exercise with each of the three types and with Distance/other chips toggled; the cardio exercise's three tabs and metric chips; the Settings switch on and off; the routine run with Skip then Undo and with the Finish dialog open.
- Sample numbers in the routine run (top sets) are placeholders; compare layout.
- The ongoing rest notification is system UI and has no wireframe.


---

# Sprint 3 appendix

Same fixed context (Clock Mon 12 Oct 2026, 17:00; theme dark; weight unit lb; distance and speed km; rest timer 01:45; unfinished sets 3 days; week starts Monday). **This appendix supersedes the sprint 2 cardio data and the category data** (cardio is now its own area with one set of values per session; the Categories page is gone).

## Changes to profile `base`

**Categories (8, all visible):** Abs 4, Back 6, Biceps 3, Chest 5, Forearm 2, Legs 4, Shoulders 3, Triceps 2 (29 exercises). Forearm is **not hidden** any more (Wrist Curl and Reverse Curl). The category filter sheet shows "All exercises 29" and these eight alphabetically. Cardio activities have no category.

**Exercises list (screen 3):** shows only exercises, no cardio: Landmine 180, Kettlebell Halo, Ab Machine (all today), Biceps Cable Curl (1 month ago), Bench Press (10 months ago, top set 8 x 88 lb), Batwing Row (3 years ago), then never-logged ones by name (Cable Fly, Dips, Incline Press, Pec Deck, ...). With the Chest filter (screen 48): Bench Press first, then the never-logged Chest exercises.

**Hidden items (screen 28):** hidden **exercises only**: Decline Pushup (Chest; last logged 14 Mar 2023) and Triceps Arm Extension (Triceps; last logged 2 Feb 2022).

**Cardio area (screens 45, 29):** three cardio activities, none with a category:
- **Stairmaster:** fields in this order: **Level** (preset), **Calories** (preset), **Floors** (custom: unit `floors`, step 1). Sessions, each a single set of values:

  | Date, time | Duration | Level | Calories | Floors |
  |---|---|---|---|---|
  | Mon 21 Sep 2026, 07:40 | 25:00 | 5 | 230 | 42 |
  | Mon 28 Sep 2026, 07:40 | 30:00 | 5 | 260 | 50 |
  | Fri 2 Oct 2026, 07:40 | 30:00 | 6 | 280 | 55 |
  | Wed 7 Oct 2026, 07:40 | 30:00 | 5 | 260 | 48 |
  | Sun 11 Oct 2026, 18:05 | 25:00 | 8 | 280 | 52 |
- **Treadmill:** fields Speed and Incline; one session on Sat 3 Oct 2026 07:30, 40:00, 8.5 km/h, 2 % (shows "9 days ago", `40:00`).
- **Rowing machine:** field Distance; never logged ("No sessions yet").

Expected: the Cardio list shows Stairmaster "Yesterday / 25:00 / last session", Treadmill "9 days ago / 40:00", Rowing machine "No sessions yet"; the Stairmaster History shows the 11 Oct card with rows Duration 25:00, Level 8, Calories 280 kcal, Floors 52 floors, then the 7 Oct card (30:00, 5, 260 kcal, 48 floors); its Graph plots 25, 30, 30, 30, 25 minutes (Best 30 min), Level 5, 5, 6, 5, 8 (Best 8), Calories 230, 260, 280, 260, 280 (Best 280 kcal), Floors 42, 50, 55, 48, 52 (Best 55 floors) for 21/09, 28/09, 02/10, 07/10, 11/10; the Log screen opens with the last session's values (25:00, 8, 280, 52). The dates 28 Sep, 2 Oct, 7 Oct, 11 Oct and 3 Oct already carry Calendar markers (3 Oct from the sprint 1 data), so the Calendar wireframe is unaffected.

**Routine completion:** a completion named **Core day** (its routine has since been deleted, so no routine id), started Mon 12 Oct 2026 09:50 (+02:00), finished 10:40. Today's three entries (09:56 to 10:22) fall inside its window. Expected: Home shows the text line "Routine  Core day" in place of the "DETAILS" label; the Calendar card for 12 Oct shows the same text line.

**Streak:** with the base data every week from the one starting 21 Sep to the current one has at least one workout (21 Sep Stairmaster, 28 Sep to 4 Oct, 5 to 11 Oct, 12 Oct), so the current streak is **4 weeks**. The Statistics card shows "Best 9 weeks" as a placeholder.

## Profile `plain-home` (screen 53)

*(Debug profile `plainHome`.)*

`base` without the Core day completion. Expected: no routine line; the "DETAILS" label on the left above the cards.

## Profile `streak` (screen 40)

`base`, plus the "streak banner pending" state for the week starting 12 Oct (the seeder sets `streakBannerWeek` to a value other than that week and marks the first qualifying exercise as just finished). Expected: the floating card "4-week streak / You've trained at least once a week for 4 weeks." 28 dp above the bottom edge; it disappears by itself after 5 seconds; tapping dismisses it.

## Profile `stats` (screen 39)

The Statistics wireframe shows **placeholder numbers**. Compare layout, typography and states (each range chip, Exercises | Categories). For realistic data use the 3,000-entry performance seed. The later button is disabled (current window); the earlier button is disabled for All time.

## Profile `log` additions (screens 7, 41, 42)

- **Screen 7:** the Weight card shows `88` with the **lb** side of the switch selected; Reps card `8`.
- **Screen 42 (date changed):** *(debug profile `logChanged`)* the Bench Press draft has `performedAt` Sat 10 Oct 2026 09:00 and `createdAt` Mon 12 Oct 2026 17:00 (so the dot and `THIS SESSION · 10/10 09:00` appear).
- **Screen 41 (modal):** opened from that draft, the fields show `10/10/2026` and `09:00` with "Reset to now"; after Reset: `12/10/2026` and `17:00` and the button disappears.

## Profile `routine-fresh` (screen 43)

*(Debug profile `routineFresh`; it keeps wireframe 43's swap of Skull Crusher for Dips.)*

`base` **without the Bench Press draft** and with an active run of **Push day** started Mon 12 Oct 2026 17:00 where every exercise is To do (no finished entry since the start, no draft on any run exercise). Expected: "0 of 5 done", first card NEXT UP, bottom button **Discard workout** with its note and confirmation dialog.

## Profile `empty` additions

Cardio (screen 46) and Routines (screen 32) empty states: empty database. The category filter with no categories is not wireframed.

## Screen to profile map (sprint 3)

| Screens | Profile |
|---|---|
| 1 Home, 6 Tools, 10 Calendar, 2 Menu | `base` |
| 3 Exercises, 49 Category filter sheet, 4 New exercise, 26 Edit exercise, 50 New category, 51 Rename category, 52 Settings: Categories, 28 Hidden items, 13 Settings | `base` |
| 48 Exercises (filter on) | `base` with the Chest filter applied |
| 45 Cardio list, 29 Cardio activity, 30 Edit cardio activity, 47 New cardio activity, 44 Custom field sheet | `base` |
| 7 Log sets, 41 Date and time modal, 42 Log sets (date changed) | `log` |
| 34 Routine in progress (new Finish dialog) | `routine-run` |
| 43 Routine in progress (nothing done) | `routine-fresh` |
| 39 Statistics | `stats` |
| 40 Home (streak banner) | `streak` |
| 53 Home (no routine) | `plain-home` |
| 46 Cardio (empty) | `empty` |

---

# Sprint 4 appendix

Merged from `docs/sprint4/SAMPLE_DATA_SPRINT4.md` in phase U0. These are the debug seeder profiles needed to reproduce the sprint 4 wireframes. The fixed Clock is **Mon 12 Oct 2026, 17:00**, week start **Monday** unless a profile says otherwise. Existing sprint 2 and 3 profiles stay as they are.

*(U0 note: the sprint 3 `streak` profile drew the floating banner, which sprint 4 removes (STREAK-16); the streak profile below replaces it for screen 40. The sprint 3 `base` profile already has a 4-week current streak, but its "Best 9 weeks" was only a placeholder; here the 9-week run is seeded for real. Debug profile names are chosen when the seeder is extended and recorded in `DECISIONS.md`.)*

## 1. Streak profile (screens 1 to 6 with the pill, 40)

- Streak **4 weeks**, best streak **9 weeks**.
- Weeks are Monday to Sunday. The 12-week window, oldest to newest (this week is the week of 12 Oct):

| Week of | 27 Jul | 3 Aug | 10 Aug | 17 Aug | 24 Aug | 31 Aug | 7 Sep | 14 Sep | 21 Sep | 28 Sep | 5 Oct | 12 Oct |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Finished workout | yes | no | yes | yes | no | yes | no | yes | yes | yes | yes | no (this week, still open) |

- That gives the counter **"8 of 12"** and the last dot an outline.
- The best streak of 9 weeks lies before the window: seed a 9-week run (the weeks of 18 May to 13 Jul), then no workout in the week of 20 Jul. Any equivalent placement older than the window is fine.
- A finished workout in a trained week can be a single finished exercise on a Tuesday.

## 2. First-run profile (screens 59 to 62, 15, 16, 32, 46)

- Fresh install: empty database, `firstRunDone = false`, no hints seen, no export, no pill (streak 0).
- Settings defaults: kg, km, week starts Monday.

## 3. Presets from Settings (screens 63, 64)

- Existing exercises: **Bench Press** (Chest) and **Back Squat** (Legs), so Gym basics shows "22 new" and "2 already exist".
- Existing categories: Chest, Back, Biceps, Legs, Abs, so **2 categories are new** (Shoulders, Triceps).
- No cardio activities and no routines exist.
- Preview with Gym basics, Cardio machines and Routines ticked: Exercises 22, Cardio activities 6, Routines 4, Categories 2, Skipped 2.

## 4. Hint profiles

| Screen | Profile |
|---|---|
| 65 Log (H1) | Exercise Bench Press with **1 unfinished set** (8 reps x 88 lb), first set added now. No hints seen. |
| 68 Log (H2) | Same, with H1 already marked seen. |
| 69 Home (H3) | An unfinished exercise on Home: "Unfinished: Bench Press · 3 sets", expires in 2 days. The unfinished banner not yet seen. |
| 66 Home (H4) | One finished exercise, nothing else, H1 to H3 seen, H4 not seen. |
| 67 Home (H5) | The first week of a streak just completed (streak 1), pill appearing for the first time, H5 not seen. |
| 70 Home (H6, first) | Never exported, 10 finished exercises, or `firstLaunchAt` 14 days before the Clock. H1 to H5 seen. |
| 71 Home (H6, repeat) | `lastExportAt` = **6 Jul 2026** (98 days, 14 weeks, before the Clock). H1 to H5 seen. |

## 5. Backup profiles (screens 6, 24)

- **Tools and Import / Export (default):** `lastExportAt` = **21 Sep 2026**, which reads "3 weeks ago".
- **Never exported:** `lastExportAt` null (not wireframed, build to the same style, "Never exported" and "Never").

## 6. Resumed exercise (screens 41, 72)

- Bench Press with 2 unfinished sets, the first added on **11 Oct 2026 at 18:30**. The date and time were changed to **10 Oct 2026, 09:00**, so Reset appears and reads "Reset to start". Pressing it goes back to 11 Oct 2026, 18:30.
- Without sets, a new exercise changed to 10 Oct 2026, 09:00: Reset reads "Reset to now" and goes to 12 Oct 2026, 17:00.

---

# Sprint 5 appendix

Merged from `docs/sprint5/SAMPLE_DATA_SPRINT5.md` in phase V0. These are the debug seeder profiles needed to reproduce the sprint 5 wireframes. The fixed Clock is **Mon 12 Oct 2026, 17:00**, week start **Monday**. Existing profiles stay as they are.

*(V0 note: debug profile names are chosen when the seeder is extended and recorded in `DECISIONS.md`. Section 4's "next Incline Press" no longer shows on Log: the previous/next strip is gone in a routine run, LOG-2 (sprint 5). Section 5's ad scenarios are the mock's debug scenarios (`adsDebugScenario`, ADS-4), not seeded data.)*

## 1. Perfect streak (screen 83)

- A finished workout in every one of the 12 weeks of the window, **including this week** (the week of 12 Oct). The streak is at least 12 weeks.
- The sheet shows "12 weeks", Best "12 weeks", the counter "12 of 12", all dots filled.
- Variant for the negative case: the same, but no workout yet this week. The sheet shows the normal state ("11 of 12" with an outline dot), not the perfect one.

## 2. Cardio search (screen 45)

- At least 5 cardio activities with different names: Stairmaster, Rowing machine, Treadmill, Exercise bike, Elliptical, Outdoor run. Typing "ro" shows only Rowing machine.
- An install with no cardio activities shows the empty state with no search line.

## 3. Exercises, one-line search (screen 3)

- Exercises across at least 4 categories (Abs, Back, Biceps, Chest). One run with no category chosen (pill reads "All"), one with Abs chosen (pill filled, reads "Abs"), and one with a long category name, to check truncation.

## 4. Log: notes and routine run (screens 7, 38, 75, 76)

- Bench Press with 3 sets (8 × 88 lb, 8 × 88 lb, 6 × 88 lb) and **no** note, and the same with a note ("Felt strong").
- A routine run "Push day", exercise 1 of 5 (Bench Press), next "Incline Press".
- A normal exercise (no routine), for the unchanged header.

## 5. Mock ads (screens 75 to 81, 85, 86)

- `adsRemoved` off (the banner shows) and on (the app looks as before; the menu row reads "Ads are off").
- Debug scenarios for the mock: banner heights 50, 56 and 90 dp, a slow load (2 s), a no-fill, and a banner that never loads (no slot).
- The rewarded counter at 0, at 2, and at 3 for today (the cap), and at 3 for yesterday (so today it is 0).

## 6. About (screen 84)

- Version string "0.5.0 (1)". The Legal notice flag off.

## 7. Presets (screens 62, 63, 73)

- A fresh install: the Bodyweight row reads "7 exercises" and the description "Reps only: push-up, pull-up, dip, sit-up and more.".
- An install that already has the old 8-exercise pack, including Plank: loading again adds nothing and does not remove Plank.

# Sprint 6 appendix

Merged from `docs/sprint6/SAMPLE_DATA_SPRINT6.md` (phase W0). The fixed Clock is **Mon 12 Oct 2026, 17:00**, week start **Monday**. Existing profiles stay as they are.

## 1. Themes and modes (screens 87 to 94)

- Six profiles, one per theme and mode: Cobalt, Blush and Forest, each Light and Dark. Each uses the same Home data as screen 1 (a streak of 4 weeks, an unfinished exercise, a last workout).
- `modeSetting = system` with the phone in light and in dark, to see System resolve.
- An upgrade profile: the old dark/light setting present, no `themeId`. It must come up as Cobalt in the stored mode.
- A fresh install with the first run not yet done, to see the "Pick your look" step (screens 87, 88).

## 2. Closed-test findings

- **Banner height (FIX-49):** the mock in a fixed 56 dp scenario, and debug scenarios forcing 50 and 90 dp. A script that changes page ten times and simulates a resume, and checks the height never changes.
- **Menu (RM-6, ADS-14):** the menu open with ads on (switch off) and with ads removed (switch on). The banner must not show behind or over it.
- **Logging screens (FIX-41):** the exercise Log and the cardio Log with the banner, to see the plain line, and the Exercises, Cardio and Routines lists, Home and Settings with the empty gap and no line.
- **Settings (FIX-47):** a release-like profile with no Replay tutorial, and a debug profile with it.

## 3. Animations (screens 96 to 99)

- **Finish exercise (ANIM-1):** Bench Press with 3 sets, ready to finish.
- **Finish routine (ANIM-2):** a routine "Push day" on its last exercise, ready to finish.
- **Perfect streak (ANIM-3, ANIM-4):** a finished workout in all 12 weeks including this one (as in the sprint 5 profile), and a long open time to watch the loop.
- **Reduced motion:** run each of the above with the system "remove animations" setting on.

## 4. App icon (screen 95)

- A profile per theme, and a recorded launcher and phone for the switch test. Record whether the app closed, how long the icon took, and whether a home screen icon survived.

# Sprint 7 appendix

Merged from `docs/sprint7/SAMPLE_DATA_SPRINT7.md` (phase X0). The fixed Clock is **Mon 12 Oct 2026, 17:00**, week start **Monday**. Existing profiles stay as they are. *(X0: the record dates in section 1 (19 Oct to 3 Nov 2026) fall after the fixed Clock. Proposal: the seeder shifts them into the past, keeping their order and gaps (Q75).)*

## 1. Records (screens 104 to 109)

- **Bench Press** (Reps and weight, kg): sessions on 20 Oct 2026 (8 × 60, 8 × 60, 7 × 60, 7 × 57.5) and 3 Nov 2026 (8 × 62.5, 8 × 62.5, 6 × 62.5, 6 × 60). The 3 Nov first set holds the heaviest weight (62.5 kg × 8) and the best set volume (500 kg). The previous values are 60 kg × 8 and 480 kg. The estimated one-rep max is about 78 kg (previous about 75 kg).
- **Squat** (100 kg × 5, 29 Oct), **Pull-Up** (Reps only, most reps 12, 21 Oct), **Triceps Press** (59 kg × 12, 19 Oct), **Pectoral Fly Rear** (45 kg × 12, 5 Oct), for the Records screen.
- A profile where a session is about to be finished with a **new record** (a set heavier than every earlier one), and one where it is **not** a record (a tie, and a first-ever session).
- A **back-dated** session that would be a record, and a **deleted** record session, to see the records move.
- A profile with **no records yet** (the empty state) and a **hidden** exercise with records.
- A record from 3 days ago (NEW tag) and one from 3 weeks ago (no tag).

## 2. Reopen in a routine (screens 34, 102)

- A routine "Push day" in progress with two exercises done, one skipped and two to do. Reopen a done exercise, add a set and finish it again.
- The same run where the **last** exercise is done and the run page shows the pencil on it.

## 3. Ads (screens 79 to 81, 102, 103)

- A fresh install with the first run just completed (the banner must appear).
- A profile with `adsRemoved` set on, and the one-time reset case.
- The 12 screens with a bottom action, to see the gap and the line, and Home, Exercises, Settings and Cardio to see the ad directly under the content.

## 4. Rest timer (TIMER-1)

- A timer running at 01:12 and a new set logged (the timer stays at 01:12 and keeps counting).
- A timer paused at 00:40, a timer at 00:00, and no timer.

## 5. Themes, Neon and icons (screens 87, 88, 95, 100, 101)

- Eight profiles, one per theme and mode. Neon light and Neon dark use the palettes in `PALETTES.md`.
- The four launcher icons, with a recorded phone and launcher for the switch test.

## 6. Reminders (screens 110 to 113)

- A streak of 12 weeks with **no workout this week**, on Wednesday, Thursday, Friday and Saturday, to see which notifications are due.
- The same with a workout on Tuesday (nothing is sent), and a streak of 1 week (nothing is sent).
- A week that starts on Sunday (the days shift to Wednesday and Friday).
- Notification permission granted, refused, and not yet asked. Time zone and daylight saving changes.

# Sprint 8 appendix

Merged from `docs/sprint8/SAMPLE_DATA_SPRINT8.md` (phase Y0), as written. The fixed Clock for the seeder stays **Mon 12 Oct 2026, 17:00**, week start **Monday**, except where a profile below says otherwise. Existing profiles stay as they are. The boards use sample values in kg and in the Cobalt dark palette. *(Y0: several profiles are dated after the fixed Clock (the Home bug on 30 Nov and 1 Dec, intervals on 3 Dec, the superset History on 3 Dec and 23 Nov, the Edit session of 21 Nov). Sections 1 and 5 name their own Clock; for the others the seeder uses a Clock of its own or shifts the dates into the past, as sprint 7 did (Q75). Logged in `DECISIONS.md`, Y0.)*

## 1. Home bug (screens 1, 36, 53; FIX-58, HOME-1 to HOME-5)

This is also the data for the Y1 investigation and the Y2 test.

- **Clock:** Tue 1 Dec 2026, 12:00 (so Home says "Yesterday").
- **Routine "Pull"** with the exercises: Pectoral Fly Deltoid, Kettlebell Halo, Biceps Cable Curl, Low Row, Scott Curler, Lat Pulldown, Incline walking (cardio).
- **One routine run on Mon 30 Nov 2026** with six strength entries between about 14:00 and 15:30 (Pectoral Fly Deltoid 14:38, Kettlebell Halo 14:58, the other four between), **24 sets** in total. One more entry, **Incline walking** (20:00, 4.8 km/h, 15 %), was started from the same run, left as a **draft** and **saved from the draft at 19:28**.
- **Expected after the fix:** Home shows "Routine Pull", **7 exercises, 24 sets**, all seven entries in the order of History, the stats row counts all of them, and the Calendar and History agree. **Observed before the fix:** 1 exercise, 0 sets, only Incline walking.
- A second profile with **no routine**: three standalone entries on one day, to prove HOME-5 (unchanged).
- A third: an entry saved late **without** a draft (a back-dated save hours later), to answer the Y1 question 7.
- **Seeder (Y2):** the profile `homeLateSave` (capture `home after N58`) is this data moved to **Sun 11 Oct 2026** (yesterday for the fixed Clock, Mon 12 Oct 17:00, as Q75 moves other profiles), kg and km: Biceps Cable Curl 14:08, Low Row 14:18, Scott Curler 14:28, Pectoral Fly Deltoid 14:38, Lat Pulldown 14:48, Kettlebell Halo 14:58 (4 sets each), the run finished at 19:30. The second and third profiles are tests only (`test/data/home_last_workout_test.dart`).

## 2. Unusual values (screens 114 to 127; WARN-1 to WARN-10)

- **Bench Press** (kg): 5 finished sessions with a heaviest set of 60 kg (60, 57.5, 60, 62.5, 60). Typing **620** warns "far above"; typing **6** warns "far below". 100 does not warn (below 2 times 62.5).
- **Push-Up** (Reps only): 5 sessions with a best set of 12 reps (12, 10, 12, 14, 12). **80** warns "far above".
- **Treadmill**: 5 sessions with a total duration of about 30 minutes. **180:00** warns on Finish ("Finish anyway", no whole-session fields in this sample).
- **Weight** (body): last entries 72, 72.5, 71.8, 72.3, 72. **715** warns. 80 does not (inside 30%).
- **New exercise** with **2 finished sessions**: nothing is ever warned (fewer than 3).
- **Edit session** of Bench Press on 21 Nov 2026 with a set changed from 60 to 600: "Set 3 is far above your usual 60 kg."
- A profile where **lb** is the unit: the sentence shows the value in lb and the same history does not warn wrongly.

## 3. Timed exercises (screens 133 to 150; TIME-1 to TIME-14, PR-15 to PR-17)

- **Plank** (Time only, goal 1:00): a session today with 0:45, 0:50, 0:40 (total 2:15).
- **Weighted Plank** (Time and weight, goal 1:00, kg): sets 0:45 × 10 kg, 0:40 × 10 kg, 0:30 × 12.5 kg.
- **Dead Hang** (Time only, no target, 0:00): sets 0:45, 0:50, 0:40.
- **Push-Up** (Reps only) with weight just turned on: earlier sets read as "12 reps" in History and as 0 kg in the Graph. Records: none of those sets is a weight record.
- **Stopwatch cases** (screens 139 to 144), all with a Plank goal of 1:00 unless stated: stopped at **1:02** (goal button filled), at **1:07** (held button filled), at **0:28** (only "Add 0:28"), and **Dead Hang with no goal** stopped at 0:41 (only "Add 0:41").
- The **Bodyweight pack** has 9 exercises (with Plank and Dead Hang). A profile with the **old pack of 7** loaded: loading again adds the 2.
- **Seeder (Y4):** the profile `timed` (captures `timed log ...`, `new exercise count`, `edit exercise ...`), kg and km, categories Chest, Back, Shoulders, Legs, Abs: Plank (goal 1:00) with finished sessions on 7 Oct (0:40, 0:45, 0:35) and 9 Oct (0:50, 0:55, 0:45) and today's draft; Weighted Plank and Dead Hang (goal 0:00) as above, as drafts; Bench Press (Reps and weight) and Push-Up (Reps only, sets of 12 to 14 reps) with sessions on 5, 7 and 9 Oct. The Push-Up "weight just turned on" state is the capture turning the switch on (board 149) and saving.

## 4. Typed-time pop-up (screens 137, 151 to 154; POP-1 to POP-5)

- **Bench Press** with a rest time of 1:45: typing 0:45 sets this exercise's rest time. With the timer **running** at 1:12, typing 0:45 sets the time left and the exercise's rest time. Typing 0:00 means no rest.
- **Treadmill** duration typed as 25:00 and as 100 minutes (over an hour).
- **Seeder (Y2):** the pop-up captures (`typed time ...`) use the `base` profile with Bench Press set to 1:45 (the base sample has 2:00).

## 5. Cardio intervals (screens 155 to 163; INT-1 to INT-12)

- **Stairmaster** (Level per interval, Calories and Floors whole session): intervals **01:00 · Level 6**, **02:00 · Level 8**, **10:00 · Level 10**, total **13:00**, average level about **9.4**, Calories **142 kcal**, Floors **38**. Date Thu 3 Dec 2026, 19:40 (a Clock for this profile).
- An **old Stairmaster session** (Sun 11 Oct 2026, 18:05): 25:00, Calories 280 kcal, Floors 52. It reads as **one interval** and shows no Intervals row.
- **Totals warning** (screen 159): the same session with the last interval **100:00**: "The total is far above your usual 13 min. Check the intervals."
- A **custom field "Floors"** with "Per interval" and then "Whole session".
- An **empty list** profile (155) and a **one-interval** profile (156).

## 6. Supersets (screens 164 to 169; SSET-1 to SSET-10)

- **Routine "Upper day"**: Bench Press, Pull-Up, Overhead Press, Lateral Raise. A superset of **Bench Press + Pull-Up**, and one profile with **nothing linked** (screen 169).
- **A run in progress**: Round 1 done on Bench Press (8 × 60 kg) with Pull-Up next, and a second state in Round 2 with the rest timer at 01:12 after Round 1 of both. Pull-Up is Reps only.
- **History** of Bench Press on Thu 3 Dec 2026, 19:40: "3 sets · 24 reps" with the tag "Superset with Pull-Up", and an earlier ordinary session on Mon 23 Nov 2026.
- A group of **4** (the link to a fifth is disabled) and a **cardio** neighbour (no link).
- A superset with a **timed member** (Plank) to check a finished hold counts as a set.

# Sprint 9 appendix

Merged from `docs/sprint9/SAMPLE_DATA_SPRINT9.md` (phase Z0), as written. `weight_sample.csv` is in `docs/sprint9/`. *(Z0: the profiles name their own Clock; they go through `profileNow(profile)`, like the sprint 8 ones.)*

In phase Z0, append this to `docs/WIREFRAME_SAMPLE_DATA.md` as the sprint 9 appendix. Existing seeder profiles stay as they are. Week start Monday, weights in kg. The boards are drawn in Cobalt dark.

## 1. A rated routine (screens 170 to 176)

- **Clock:** Mon 12 Oct 2026, 17:50.
- **Routine "Core day"**, one run from **17:05 to 17:47** (42 min), three sessions:

| Session | Time | Sets |
|---|---|---|
| Ab Machine | 17:19 | 5 × 15 reps × 35 kg |
| Kettlebell Halo | 17:31 | 5 × 10 reps × 12 kg |
| Landmine 180 | 17:46 | 3 × 12 × 20 kg, 10 × 20 kg, 10 × 22.5 kg (RECORD) |

- **Totals:** 3 exercises, 15 sets, 181 reps, 4,370 kg.
- **Rating** 4, **note** "Landmine felt strong. Halo was a bit heavy, but I kept the form."
- Profiles: rated, unrated, a note only, and the rating page itself (empty and filled). *(Seeder, Z1: `coreRated`, `coreUnrated`, `coreNoteOnly`; the page is `/finished/@Core day/rate`.)*
- An older completion **without** a run link, to test the time window (RATE-12).

## 2. Several workouts on one day (screens 177 to 180)

- **Clock:** Mon 12 Oct 2026, 20:15. "Core day" as above, plus:

| Session | Time | Belongs to | Sets |
|---|---|---|---|
| Biceps Curl | 18:08 | no routine | 3 × 12 reps × 12 kg |
| Pull-Up | 18:20 | no routine | 8, 8, 6 reps |
| Bench Press | 19:38 | "Push day" | 4 × 8 reps × 60 kg |
| Overhead Press | 19:52 | "Push day" | 3 × 10 reps × 30 kg |

- **"Push day":** a run from 19:10 to 20:05, unrated.
- **Calendar:** Core day · 17:05 (4 stars), Push day · 19:10 (no stars), Other exercises (2 exercises · 6 sets).
- **Home:** one workout with **7 exercises, 28 sets, 301 reps, 7,622 kg**. From the top: Push day · 19:10, Core day · 17:05, Other exercises.
- Variants: without Push day (177, no start time); only the loose exercises (179, "Exercises"); a run at 07:00 and one at 18:00 (two cards in the Calendar, only the evening one on Home); the same routine twice; a cardio session inside a routine and one alone. *(Seeder, Z3, Clock `dayNow`: `dayTwoRoutines`, `dayRoutineOther`, `dayOtherOnly`, `dayFarApart`, `daySameTwice`, `dayCardio`.)*

## 3. The stopwatch lead-in (screens 181 to 183)

- **Plank**, goal 1:00, set 4, last set 0:50. **Weighted Plank** with 10 kg for the minimized state.
- States at 3 and at 1, one with no goal, and one with a goal of 0:20 for the device check. *(Seeder, Z5: the sprint 8 profile `timed`; tap play. Dead Hang has no goal; set its Time card to 0:20 for the device check.)*

## 4. Running items (screens 184 to 186)

- **Clock:** Wed 23 Dec 2026, 18:30. **"Pull day"** in progress, 2 of 4 done (Batwing Row and Lat Pulldown finished today). It is second in the routine list: Push day, Pull day, Leg day.
- **Face Pull:** a draft from today with 2 sets. **Bench Press:** a draft from yesterday with 3 sets.
- **Treadmill:** an unfinished session of 12:30, last session 40:00. Stairmaster yesterday 25:00. Rowing machine never.
- One profile with a stopwatch running and no set yet ("In progress").

## 5. The Weight page (screens 187 to 192)

- **Clock:** Wed 23 Dec 2026, 20:20.
- **`weight_sample.csv`** (in this folder) has 145 body weight entries from 24 Feb to 23 Dec 2026, 65.5 kg to 76.6 kg, with a gap from 4 to 20 August. The data is made up.
- **Expected:** Latest 76.6 kg. 3M: first entry 23 Sep, 73.4 kg, so **+3.2 kg**. 1Y and All: "Since 24 Feb", **+11.1 kg**. The entry of Sat 14 Nov is 74.2 kg.
- **Cards:** the entry before the new one has Body fat 20.8 and Muscle mass 42.1. The one before it has Waist 84. So a new entry opens with Weight, Body fat, Muscle mass and Waist (188), and with Waist removed it looks like 187.
- Profiles: no entry at all (192), one entry, custom "Biceps (cm)", and more than 2 years of data for the monthly points. *(Seeder, Z6, Clock `weightNow`: `weightCards` (188; × on Waist gives 187), `weightCustom` (with Biceps (cm): five cards), `weightFirst` (192). They hold the last four weights of the csv. Z7: `weightGraph` (190, 191) holds the whole csv, from `lib/debug/weight_sample.dart`, which a test keeps equal to it; `weightYears` has more than 2 years of data.)*

## 6. Statistics (screen 193)

- **Range** 28 Sep to 27 Dec 2026, workouts per week: 5, 5, 5, 7, 1, 4, 5, 5, 6, 5, 6, 6, 1 (61 in total). The axis goes from 0 to 8, and each dot's centre is on its value.
- Most trained: Scott Curler 19, Ab Machine 18, Rope Pushdown 18, Lat Pulldown 17, Leg Press 15. *(Seeder, Z5: `statisticsSwitch`, Clock `runningNow`. The sums above the chart are not reproduced.)*

## 7. The order in a running routine (screens 194, 195)

- **Routine "Legs + Core":** Ab Machine, Horizontal Seated Leg Press, Landmine 180, Booty Booster, Leg Extension, Leg Curl, Standing Calf Raise. Started at 21:02.
- **State 1:** Horizontal Seated Leg Press finished first. NEXT UP is Ab Machine, and Finish exercise opened it.
- **State 2:** finished in the order Leg Press, Ab Machine, Leg Extension. Booty Booster skipped. NEXT UP is Landmine 180.
- A superset variant: Leg Extension + Leg Curl linked, with only one of them finished.
