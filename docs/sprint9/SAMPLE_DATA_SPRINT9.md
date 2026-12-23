# Sprint 9 sample data (appendix for `docs/WIREFRAME_SAMPLE_DATA.md`)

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
- Profiles: rated, unrated, a note only, and the rating page itself (empty and filled).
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
- Variants: without Push day (177, no start time); only the loose exercises (179, "Exercises"); a run at 07:00 and one at 18:00 (two cards in the Calendar, only the evening one on Home); the same routine twice; a cardio session inside a routine and one alone.

## 3. The stopwatch lead-in (screens 181 to 183)

- **Plank**, goal 1:00, set 4, last set 0:50. **Weighted Plank** with 10 kg for the minimized state.
- States at 3 and at 1, one with no goal, and one with a goal of 0:20 for the device check.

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
- Profiles: no entry at all (192), one entry, custom "Biceps (cm)", and more than 2 years of data for the monthly points.

## 6. Statistics (screen 193)

- **Range** 28 Sep to 27 Dec 2026, workouts per week: 5, 5, 5, 7, 1, 4, 5, 5, 6, 5, 6, 6, 1 (61 in total). The axis goes from 0 to 8, and each dot's centre is on its value.
- Most trained: Scott Curler 19, Ab Machine 18, Rope Pushdown 18, Lat Pulldown 17, Leg Press 15.

## 7. The order in a running routine (screens 194, 195)

- **Routine "Legs + Core":** Ab Machine, Horizontal Seated Leg Press, Landmine 180, Booty Booster, Leg Extension, Leg Curl, Standing Calf Raise. Started at 21:02.
- **State 1:** Horizontal Seated Leg Press finished first. NEXT UP is Ab Machine, and Finish exercise opened it.
- **State 2:** finished in the order Leg Press, Ab Machine, Leg Extension. Booty Booster skipped. NEXT UP is Landmine 180.
- A superset variant: Leg Extension + Leg Curl linked, with only one of them finished.
