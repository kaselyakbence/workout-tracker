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

**Cardio exercise** *(not seeded until cardio arrives in the next sprint, D45)*: Stairmaster, type Cardio, category Legs (so Legs now has 5 visible exercises), tracked fields **Level** and **Calories**. Entries (durations as `MM:SS`):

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
