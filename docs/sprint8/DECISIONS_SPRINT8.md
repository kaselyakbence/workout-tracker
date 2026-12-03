# Sprint 8 decisions, assumptions and open questions

IDs are sprint-local (`S8-D1`, ...). In phase Y0, merge them into `docs/DECISIONS.md` with the next free `D` numbers and keep this file as the source. The sprint scope is owner decision **S8-D1**.

## 1. Decisions

| ID | Decision | Reason |
|---|---|---|
| S8-D1 | Sprint 8 is features and fixes only: unusual-value warnings, timed exercises, the typed-time pop-up, cardio intervals, supersets, and the Home bug. Real ads and the purchase wait for a later sprint. `GO_LIVE.md` says "a later sprint". | The owner's choice. The legal side of real revenue is still open, and the features are what he uses now. |
| S8-D2 | The unusual-value warning is **always on, inline, and has no setting**. It never blocks: the button becomes "Add anyway", "Finish anyway" or "Save anyway", and is outlined. | A typo guard that can be switched off, or that opens a dialog, would be skipped or annoying. |
| S8-D3 | The warning colour is a muted **coral**, the same in every theme (dark `#D9847C`, light `#B03A32`). | Chosen from three samples. Amber and orange read as a theme colour or as a hint, not as "check this". |
| S8-D4 | The reference is the median of the heaviest set of the last 5 finished sessions, at least 3 sessions. Too high above about 2 times the highest recent value, too low below about 0.2 times the median. Duration: 2.5 times the longest, 0.2 times the median. | Accepted from my proposal. A median ignores one old outlier, and 3 sessions avoids guessing on new exercises. |
| S8-D5 | Cardio is checked **once, on the total duration**, at Finish session. The warning sits in the totals sheet, or on the Log if there is no sheet. | A single interval is allowed to be short or long. The total is the typo. |
| S8-D6 | An exercise has **Count (Reps or Time, fixed when created)** and **Use weight (free anytime)**. Four kinds: Reps and weight, Reps only, Time only, Time and weight. | A hold that sometimes carries a weight needs both choices, and changing Count would break the old sets. Weight only changes what is shown. |
| S8-D7 | The stopwatch is a **full-screen overlay**, started by a small outlined play button on the Time card. The hold is shown as a ring, with one Stop button. No banner ad, and the screen stays awake. | You cannot watch a small timer while holding a plank. A big ring can be read from a distance. |
| S8-D8 | At the goal the sound and the notification come **at once**, with the rest timer's channel, sound and vibration. The clock keeps counting in overtime. | The owner wants to know right away, and to be free to hold longer. |
| S8-D9 | After Stop, the result view offers **Add goal** and **Add held**, with one filled. The goal is filled when the overtime is within 2 s (goal under 30 s), 3 s (30 to 60 s) or 5 s (over 60 s). There is **no silent rounding**. Stopped early: only "Add" the held time. | The owner's rule. Rounding to the goal when you were a second over is fair, rounding when you were 20 s over would hide a real number. The threshold follows the goal's size ("typical time"). |
| S8-D10 | Starting a hold **cancels a running rest timer**. After Add, the rest timer starts as after any set. | A hold and a rest can't happen together. |
| S8-D11 | Plank and Dead Hang (Time only) return to the **Bodyweight pack** (7 exercises become 9). This reverses sprint 7's PRE-17 and sprint 5's S5-D16. Loading again adds the 2 missing. | Plank was removed when the app could only count reps. A real timer makes it a proper exercise. |
| S8-D12 | One **shared typed-time pop-up** (min and sec, Cancel outlined, Save filled, both 54 dp, radius 16) is used for the Time goal, the rest timer number, the cardio Duration and the Edit exercise Rest time. | The app's dialogs already look like this, so it stays consistent. Tapping a number to type it is faster than many taps on +. |
| S8-D13 | A cardio session is a **list of intervals**, with an Add interval button, like an exercise's sets. Finish with an empty list saves the card values as one interval. With a list, unadded card values are ignored (the owner's option 2A). | The owner's Stairmaster use case: 1 minute at 6, 2 at 8, 10 at 10. Three sessions was the only way before. |
| S8-D14 | Field scopes: **Distance, Calories and Heart rate (session average) are whole session. Duration, Speed, Incline and Level are per interval.** Custom fields choose, default per interval. A **Whole session** sheet after Finish asks for the whole-session values, optional. | Speed and time change per interval, calories and distance are read once at the end. |
| S8-D15 | History shows one card per session with totals and a **duration-weighted average** ("avg") for Speed, Incline and Level, and an Intervals row to open the list. No Intervals row for old and one-interval sessions. | Totals and averages keep the card short, and the detail is one tap away. |
| S8-D16 | Cardio has **no rest timer**. | The owner's answer. |
| S8-D17 | **Supersets** exist in routines only: groups of 2 to 4 neighbours, linked by an icon between exercises, cardio excluded. The routine in progress shows the group as one block, the Log is combined with an exercise switcher, auto-advance and "Round N". | The owner's request ("pair up 2 or more exercises"). The app calls it a Superset for every size. |
| S8-D18 | In a superset the **rest timer starts after the last exercise of a round**, with the longest rest among the members. "Finish superset" finishes all members. Uneven rounds are allowed. Timed exercises can be members. | Resting between paired sets defeats the idea of a superset. The longest rest is the safe choice. |
| S8-D19 | History, Graph, records and the Calendar are unchanged by supersets. A History card shows a small "Superset with ..." tag, derived from a shared key. | Members stay normal exercises with their own sessions. |
| S8-D20 | The unlinked link icon is **very quiet**, the linked one filled blue. | The owner asked for it to be definitely less visible when nothing is linked. |
| S8-D21 | The Home bug is handled in two steps: **investigate and report first, fix after approval.** The target behaviour is HOME-1 to HOME-5: a late-saved exercise belongs to its routine, Home shows the whole workout, and a late save changes nothing else. | The owner's request. The cause is not known yet, and the fix may change how drafts are tied to routine runs. |
| S8-D22 | The Sprint 6 and Sprint 7 documents are **not edited**. Where this sprint changes a rule (PRE-17, TIMER, the rest timer display), the sprint 8 rule wins and `docs/DECISIONS.md` records it. | The owner's instruction. |

## 2. Assumptions (written by me, not stated by the owner)

| ID | Assumption | If wrong |
|---|---|---|
| A1 | Body weight warnings use 30% above or below the median of the last 5 entries, at least 3 entries (WARN-6, PROPOSED). | Change the number in one place. |
| A2 | A new timed exercise starts at a goal of 1:00, and the Bodyweight pack's Plank is 1:00 and Dead Hang 0:30 (TIME-4, PRE-18, PROPOSED). | Edit the preset data. |
| A3 | The Stop action in the hold notification opens the app on the result view (TIME-12, PROPOSED). | The action could stop and save nothing. |
| A4 | A hold in progress survives the app being killed, using a stored start timestamp (TIME-13, PROPOSED). | Without it, a killed app loses the hold. |
| A5 | A History card of a timed exercise shows the total time next to the set count (TIME-14, PROPOSED). | Remove the total. |
| A6 | The largest typed time is 59:59 for a goal or a rest, and 999 minutes for a cardio duration (POP-2, PROPOSED). | Change the limits. |
| A7 | The pencil on a finished superset reopens all its members as drafts (SSET-9, PROPOSED). | Reopen one member only. |
| A8 | The warning coral may be adjusted slightly if the contrast test fails (WARN-3). | Say so in the report. |

## 3. Open questions for the owner

| ID | Question | Needed for |
|---|---|---|
| S8-Q1 | After the Y1 report: do you approve the fix? Y2 does not start without your answer. | Y2 |
| S8-Q2 | The build number of the last upload. | Y3 (REL-16, REL-17) |
| S8-Q3 | The schema plan from Y0: do you agree to a migration? | Y4, Y6, Y7 |
| S8-Q4 | Is a foreground service or another permission acceptable for the stopwatch notification, if the code check says it needs one? | Y5 (PRIV-8) |
| S8-Q5 | Earlier open items: a release to production before the real ads, the last build on the testers' phones, the Sprint 7 device findings, FIX-40 swipe details, the real icon file, the GitHub repository name for the privacy page. | Y8 and later |

## 4. Parked (not in sprint 8)

- Real ads, the one-time purchase, Play billing, and the legal and tax steps (`GO_LIVE.md`).
- Supersets outside routines, and a Calendar tag for them (SSET-10).
- Attaching an existing standalone exercise to a routine afterwards (HOME-5).
- A "New best" cue on the stopwatch result view, and warnings on it (WARN-9).
- Weekly-schedule reminders, milestone badges, the Undo message after Finish, store graphics, translated presets.
