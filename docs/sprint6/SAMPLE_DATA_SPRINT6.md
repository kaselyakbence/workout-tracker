# Sprint 6 sample data (appendix for `docs/WIREFRAME_SAMPLE_DATA.md`)

In phase W0, append this to `docs/WIREFRAME_SAMPLE_DATA.md` as the sprint 6 appendix. The fixed Clock is **Mon 12 Oct 2026, 17:00**, week start **Monday**. Existing profiles stay as they are.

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
