# Test notes additions for sprint 9

Append these to `docs/TEST_NOTES.md` in phase Z0, in the same format as the earlier items and with these numbers. Item 40 is still parked. Never delete items. New findings continue from **#63**.

Items 59, 61 and 62 come from the owner's use of the app in December 2026. Item 60 was seen in the owner's Statistics screenshot while planning. The severity of each is not stated by the owner: assume "annoying" for 61 and 62 and "cosmetic" for 59 and 60.

| # | Note (summarised) | Rule | Phase | Status |
|---|---|---|---|---|
| 40 | Swipes feel clumsy sometimes. Low priority. The owner rechecks it. | FIX-40 | Z8 | parked |
| 59 | Statistics, Most trained: the selected option of the Exercises and Categories switch looks silly, because the blue does not fill the area around it. It should fill it. | FIX-59 | Z5 | open |
| 60 | Statistics, Workouts per week: the dots sit under their value. 5 workouts looks like 4.7 and 1 looks like 0.7. The exercise and cardio graphs use the same chart. | FIX-60 | Z5 | open |
| 61 | Routine in progress: when a machine is taken I do the second exercise first. Then the app jumps to the third, and the first one never comes up naturally. It should come next, and finished exercises should go on top for today. | FIX-61, ROUT-18 to ROUT-22 | Z4 | open |
| 62 | Weight: only Weight and Body fat are always there. I have to add the rest every time. Only Weight should be compulsory, and the usual ones should come from my previous entries. | FIX-62, BODY-8 to BODY-14 | Z6 | open |

## Work that is not a test note

Sprint 9 also builds improvements, not findings: the rating and the Finished Routine page (RATE-1 to RATE-13), several workouts on one day (CAL-6 to CAL-10, HOME-14 to HOME-18), running items on top (LIVE-1 to LIVE-6), the stopwatch lead-in (TIME-15 to TIME-20) and the Weight graph (BODY-15 to BODY-23). Their acceptance is in `SPRINT9_PLAN.md`. Do not add test notes for them. A bug found in one of them while testing becomes a new test note from #63.
