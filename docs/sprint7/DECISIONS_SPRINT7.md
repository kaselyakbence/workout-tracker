# Sprint 7 decisions, assumptions and open questions

IDs are sprint-local (`S7-D1`, ...). In phase X0, merge them into `docs/DECISIONS.md` with the next free `D` numbers and keep this file as the source. The sprint scope is owner decision **S7-D1**.

## 1. Decisions

| ID | Decision | Reason |
|---|---|---|
| S7-D1 | Sprint 7 contains the fixes 50 to 57, personal records, streak reminders, a compact theme picker and Neon. Nothing is cut: the owner has time for all of it. Real ads and the purchase move to sprint 8. | The owner's choice. The legal side of real revenue is not settled. |
| S7-D2 | Ads show by default. The first banner is requested when the first run ends, and tester builds always fill. | A new tester saw no ads, and the one-in-five no-fill looked like ads were off. |
| S7-D3 | No stripe above the ad. The ad sits directly under the content. Screens with a bottom action keep a 24 dp gap and a plain line. | The stripe looked like a mistake where there is nothing to tap. The gap is still needed where a button sits next to the ad. |
| S7-D4 | A per-screen flag, "has bottom action", decides. Twelve screens are flagged. Bottom sheets get 24 dp of bottom padding. | One place decides, and a new screen is a one-line choice. |
| S7-D5 | A new set never restarts a running or paused rest timer. | The owner's finding. A new set in the same exercise reset the clock. |
| S7-D6 | A done exercise in a running routine gets a pencil that reopens it as an unfinished draft. Skip stays on exercises still to do. No Undo message after Finish. | The owner's idea, refined: the pencil replaces the chevron on done cards, not Skip. The owner declined the Undo message. |
| S7-D7 | The app icons use the light-mode primaries with a white glyph, and Neon keeps the original lime icon with a dark glyph. | The owner's decision. The built icons used the dark-mode colours by mistake. |
| S7-D8 | Settings > Appearance is one compact card: four theme tiles in a row and the Mode switch. | The first version took about 410 dp. The compact one takes about 245 dp and still fits more themes. |
| S7-D9 | Neon, the original look, is the fourth theme, after Forest. In Neon light, lime is only a fill, and marks use a deeper olive. | The owner's wish. Lime has only 1.2 to 1 contrast on a light background. |
| S7-D10 | Personal records are derived from history, with no schema change. The types are heaviest weight, best set volume and most reps for Reps only exercises. The estimated one-rep max appears only in the details sheet. | The owner dropped the one-rep max from the strip and the sheet, and wanted it in the details. Derived values stay correct after edits and imports. |
| S7-D11 | The new-record sheet and the details sheet have no buttons. Rows are the links. They close by swipe, tap outside or back. | The owner's decision. |
| S7-D12 | Records show on the exercise History tab (a compact strip and a RECORD mark), on a Records screen under Tools, and as RECORD marks on Home. No records card on Home. | The owner liked the idea, found the first strip too large, and did not want a Home card. |
| S7-D13 | Reminders are only the streak saver: at 18:00, 3 days and 1 day before the last day of the week, only with no workout that week and a streak of 2 weeks or more. No weekly schedule, no time setting. | The owner's choice. A schedule needs user input, which is left for later. |
| S7-D14 | Reminders are off by default. Turning them on asks the permission question first. | The permission is only needed when the user wants reminders. |
| S7-D15 | No exact-alarm permission is used. | A delay of a few minutes does not matter, and the permission would be a new burden. |
| S7-D16 | Milestone badges are left for later. | The owner's choice. |
| S7-D17 | Builds are uploaded after X1, X5 and X7. | A regression is easy to place. |
| S7-D18 | Version 0.7.0, with a build number higher than the last upload. | Play needs an increasing build number. |

## 2. Assumptions (log any you change)

- **A1.** The last uploaded build is 0.6.0 (2), according to the implemented-features document. The owner states the real number before X1.
- **A2.** The "Bright and bold" mood line for Neon is my wording.
- **A3.** The copy for the reminders, the permission question and the Records empty state is proposed.
- **A4.** There is no setting to switch the new-record celebration off.
- **A5.** Hidden exercises are not listed on the Records screen.
- **A6.** The Reminders card sits after Units and training.
- **A7.** The first-run order is Cobalt, Blush, Forest, Neon, and the picker's order in Settings is the same.
- **A8.** The one-time reset of `adsRemoved` is used only if a default and a user choice cannot be told apart.
- **A9.** The "was" value on the new-record sheet is the previous best at that moment.

## 3. Open questions for the owner

| ID | Question | Status |
|---|---|---|
| S7-Q1 | The last build number uploaded to the closed test. | Open. Needed for X1. |
| S7-Q2 | What differed in the first-run theme choice from the board, besides the space the Settings card took? The compact picker was chosen, but the exact difference was not described. | Open. Ask again if the agent finds a difference. |
| S7-Q3 | The real icon file (a vector or adaptive layers) to recolour. | Open. The placeholder glyph is used on the boards. |
| S7-Q4 | The legal situation for real ad revenue. It gates sprint 8. | Open. See `GO_LIVE.md`. |
| S7-Q5 | The swipe problem (FIX-40): which page, which direction, what the finger did. | Open. |
| S7-Q6 | The GitHub repository name for the privacy policy page, and updating the hosted text after PRIV-7. | Open. |

## 4. Parked (not this sprint)

Real ads and consent, the one-time purchase, the Remove ads sheet and Restore purchase, Play billing, a Remove ads row in Settings, weekly-schedule reminders, a reminder time setting, milestone badges, the Undo message after Finish, a setting to switch off the record celebration, a records card on Home, the swipe tuning (FIX-40), tappable streak dots, store graphics and listing.
