# Sprint 8 sample data (appendix for `docs/WIREFRAME_SAMPLE_DATA.md`)

In phase Y0, append this to `docs/WIREFRAME_SAMPLE_DATA.md` as the sprint 8 appendix. The fixed Clock for the seeder stays **Mon 12 Oct 2026, 17:00**, week start **Monday**, except where a profile below says otherwise. Existing profiles stay as they are. The boards use sample values in kg and in the Cobalt dark palette.

## 1. Home bug (screens 1, 36, 53; FIX-58, HOME-1 to HOME-5)

This is also the data for the Y1 investigation and the Y2 test.

- **Clock:** Tue 1 Dec 2026, 12:00 (so Home says "Yesterday").
- **Routine "Pull"** with the exercises: Pectoral Fly Deltoid, Kettlebell Halo, Biceps Cable Curl, Low Row, Scott Curler, Lat Pulldown, Incline walking (cardio).
- **One routine run on Mon 30 Nov 2026** with six strength entries between about 14:00 and 15:30 (Pectoral Fly Deltoid 14:38, Kettlebell Halo 14:58, the other four between), **24 sets** in total. One more entry, **Incline walking** (20:00, 4.8 km/h, 15 %), was started from the same run, left as a **draft** and **saved from the draft at 19:28**.
- **Expected after the fix:** Home shows "Routine Pull", **7 exercises, 24 sets**, all seven entries in the order of History, the stats row counts all of them, and the Calendar and History agree. **Observed before the fix:** 1 exercise, 0 sets, only Incline walking.
- A second profile with **no routine**: three standalone entries on one day, to prove HOME-5 (unchanged).
- A third: an entry saved late **without** a draft (a back-dated save hours later), to answer the Y1 question 7.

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

## 4. Typed-time pop-up (screens 137, 151 to 154; POP-1 to POP-5)

- **Bench Press** with a rest time of 1:45: typing 0:45 sets this exercise's rest time. With the timer **running** at 1:12, typing 0:45 sets the time left and the exercise's rest time. Typing 0:00 means no rest.
- **Treadmill** duration typed as 25:00 and as 100 minutes (over an hour).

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
