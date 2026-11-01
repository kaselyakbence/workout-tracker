# Test notes additions for sprint 6

Append these to `docs/TEST_NOTES.md` in phase W0, in the same format as the earlier items and with these numbers. Items 35 to 39 were handled in sprint 5. Item 40 is still parked. Never delete items. New findings continue from **#50**.

These come from the owner's Google Play closed test and a tester's report. Each item: the note, the rule that fixes it, the phase that does it, and the status.

| # | Owner's note (summarised) | Rule | Phase | Status |
|---|---|---|---|---|
| 40 | Swipes feel clumsy sometimes. Low priority. The owner rechecks it. | FIX-40 | W8 | parked |
| 41 | Remove the extra line above the ad from most of the app. Keep it for the exercise and cardio logging screens (when you add one), without the text. | FIX-41 | W1 | open |
| 42 | In the perfect streak, the little stars just stand there. They should move: twinkle and slowly drift, only while the sheet is open. | FIX-42 | W7 | open |
| 43 | Move the privacy policy to GitHub Pages. | FIX-43, PRIV-5, PRIV-6 | W1 | open |
| 44 | When I finish an exercise there should be a small animation: a streak running around the edge of the screen. Finishing a routine gets a bigger version. | FIX-44 | W6 | open |
| 45 | The Remove ads button should sit right on top of the line above Settings (Settings, line, Remove ads, reading from the bottom up). | FIX-45, RM-6 | W1 | open |
| 46 | The ad banner should not display over the side menu. | FIX-46, ADS-14 | W1 | open |
| 47 | Remove Replay tutorial from Settings for now. | FIX-47 | W1 | open |
| 48 | More animations for a smoother feel: theme fade, a new set sliding in, switches and buttons, a smoother title change, rows collapsing (not the streak pill bump). | FIX-48 | W7 | open |
| 49 | A tester saw the mock banner ad grow in size, now and then, after closing and reopening the app. It could not be reproduced. The agent should check. Screenshots: about 85 dp tall on Home and about 47 dp on Cardio, a minute apart. | FIX-49, ADS-15 to ADS-17 | W1 | open |

## Decisions that are not test notes

Sprint 6 also contains work that is not a test note: the three themes with light and dark palettes and Mode, the first-run theme step, one app icon per theme, and the privacy policy move. Their acceptance is in `SPRINT6_PLAN.md`.
