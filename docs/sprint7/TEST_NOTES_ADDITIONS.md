# Test notes additions for sprint 7

Append these to `docs/TEST_NOTES.md` in phase X0, in the same format as the earlier items and with these numbers. Item 40 is still parked. Never delete items. New findings continue from **#58**.

These come from the owner's closed test and use of the app. Each item: the note, the rule that fixes it, the phase that does it, and the status.

| # | Owner's note (summarised) | Rule | Phase | Status |
|---|---|---|---|---|
| 40 | Swipes feel clumsy sometimes. Low priority. The owner rechecks it. | FIX-40 | X7 | parked |
| 50 | Make ads display by default. The ads were off (Remove ads on) at launch. Flip it around. | FIX-50, ADS-18 | X1 | open |
| 51 | Remove the stripe above the ad in general. Keep a separator line only on screens with an action button at the bottom: the exercise and cardio pages, the running routine page and the weight entry page, plus the other bottom-action screens agreed (Add to routine, new and edit forms, the unfinished exercise screen, Import / Export). | FIX-51, ADS-19 | X1 | open |
| 52 | When a rest timer is already running and I add a new set in the same exercise, it must not reset the clock and start again. | FIX-52, TIMER-1 | X1 | open |
| 53 | In a running routine, if I click Finish exercise by accident, there should be a way back to that exercise. The owner's idea: change the skip button to an edit one. Decided: a pencil on done exercises that reopens the exercise as a draft. | FIX-53, RUN-13 to RUN-17 | X3 | open |
| 54 | The app icons still use the dark-mode colours. They should be the light-mode primaries. | FIX-54, ICON-9, ICON-10 | X2 | open |
| 55 | The theme and mode picker in Settings takes too much space. Use the compact picker. | FIX-55, THEME-13 | X1 | open |
| 56 | Add the original neon look as a fourth theme. | FIX-56, THEME-14 to THEME-16 | X2 | open |
| 57 | Check that Plank is gone from the Bodyweight preset pack. | FIX-57, PRE-17 | X1 | open |

## Work that is not a test note

Sprint 7 also builds two features: personal records (PR-1 to PR-14) and streak reminders (REM-1 to REM-12). Their acceptance is in `SPRINT7_PLAN.md`.
