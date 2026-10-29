# Sprint 5 sample data (appendix for `docs/WIREFRAME_SAMPLE_DATA.md`)

In phase V0, append this to `docs/WIREFRAME_SAMPLE_DATA.md` as the sprint 5 appendix. These are the debug seeder profiles needed to reproduce the sprint 5 wireframes. The fixed Clock is **Mon 12 Oct 2026, 17:00**, week start **Monday**. Existing profiles stay as they are.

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
