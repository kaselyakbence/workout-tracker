# Sprint 4 sample data (appendix for `docs/WIREFRAME_SAMPLE_DATA.md`)

In phase U0, append this to `docs/WIREFRAME_SAMPLE_DATA.md` as the sprint 4 appendix. These are the debug seeder profiles needed to reproduce the sprint 4 wireframes. The fixed Clock is **Mon 12 Oct 2026, 17:00**, week start **Monday** unless a profile says otherwise. Existing sprint 2 and 3 profiles stay as they are.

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
