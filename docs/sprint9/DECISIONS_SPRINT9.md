# Sprint 9 decisions, assumptions and open questions

IDs are sprint-local (`S9-D1`, ...). In phase Z0, merge them into `docs/DECISIONS.md` with the next free `D` numbers and keep this file as the source. The sprint scope is owner decision **S9-D1**.

## 1. Decisions

| ID | Decision | Reason |
|---|---|---|
| S9-D1 | Sprint 9 is improvements and fixes: the routine rating and its page, several workouts on one day, the order in a running routine, running items on top, the stopwatch lead-in, the Weight page, and two Statistics fixes. Real ads still wait. | The owner's list, December 2026. |
| S9-D2 | The streak reminders of sprint 7 stay as they are. | The owner asked for a reminder that already exists: "If it's already in there, don't touch it." |
| S9-D3 | A finished routine is rated with 1 to 5 stars and an optional note. **No effort question.** Skip is always possible. | The owner's idea. One tap is enough, and more questions would be skipped. |
| S9-D4 | The rating belongs to the finished run, not to the routine. | The same routine goes well one day and badly another. |
| S9-D5 | Five stars are always drawn, empty ones outlined. An unrated run shows no stars on Home and in the Calendar. | The owner's choice for the five stars. Empty stars on a card would look like a bad score. |
| S9-D6 | Home and the Calendar show the stars, never the note. The stars stand on the routine's line. No chevron beside them on Home. | The owner's corrections to the first boards. |
| S9-D7 | The rating page has no stat cards. The Finished Routine page has them. | The owner removed them from board 170. |
| S9-D8 | A routine card opens the **Finished Routine page**. Loose exercises still open History on that day. | The owner's request. |
| S9-D9 | One Calendar card per routine run, one card for all loose exercises, always last. The start time shows only with two or more routines. | The owner's request. The time tells two runs of the same routine apart. |
| S9-D10 | The loose card is called "Other exercises" next to a routine and "Exercises" alone. It has the routine cards' small arrow, not the dumbbell. Home shows no line without a routine. | The owner's corrections. "Other" makes no sense when there is nothing else. |
| S9-D11 | Home keeps showing the latest **workout** (the 4 hour rule and the run link), not the whole day. | Shown to the owner twice as the default, not objected to. It is the smaller change and keeps the sprint 8 fix. |
| S9-D12 | The lead-in is fixed at 3 seconds, with no setting. | The owner's answer. A setting of 3, 5 or 10 seconds was offered. |
| S9-D13 | Running items go on top of Exercises, Cardio and Routines, marked with the active routine's border and "In progress". | The owner's request, reusing a look the app already has. |
| S9-D14 | On a running card "In progress" replaces the category too. | With the category the line wraps on a normal phone. |
| S9-D15 | Weight measurements are cards, and Weight takes the full row when the number of cards is odd. | The owner's request. |
| S9-D16 | Only Weight is compulsory. Cards come back when they were used in any of the last 3 entries. **Values are never estimated:** a card starts at "–" with "Last 42.1", which one tap fills in. | The owner wanted the usual ones to come from earlier entries. An estimated number would look like a real measurement in History and the graph. |
| S9-D17 | The Weight graph is a line on a real time axis with ranges, a 7-day average up to 3 months, and weekly or monthly points beyond. | The owner wants longer periods to be readable. The old chart showed about 17 entries and scrolled. |
| S9-D18 | The Statistics switch keeps its place, and the selected half is filled completely. | The owner's drawing. A full-width switch was offered and not wanted. |
| S9-D19 | Chart dots are centred on their value in every lollipop chart. | 5 workouts looked like 4.7. Put on the list with "tell me if you don't want it". |
| S9-D20 | Finish exercise opens the first exercise still to do, and finished ones go on top of the routine page for today. **No "Do later" button and no dragging.** | The owner chose this part of the proposal. He was told that a busy machine keeps coming up until it is done or skipped. |
| S9-D21 | Skipped exercises go to the bottom, and a reopened one returns to its normal place. | Accepted defaults. |
| S9-D22 | The sprint 6, 7 and 8 documents are not edited. Where this sprint changes a rule, the sprint 9 rule wins and `docs/DECISIONS.md` records it: D44, CAL-4 and CAL-4', the Body fat prefill (BODY-2), the Weight graph (BODY-5), and the dot position. | As in sprint 8. |

## 2. Assumptions (written by me, not stated by the owner)

| ID | Assumption | If wrong |
|---|---|---|
| A1 | On Home the newest routine comes first (HOME-15). The owner was asked three times and did not answer. | Reverse the order of the blocks. |
| A2 | The rating page comes after **Finish workout**, not straight after the animation, because the animation plays when the last exercise is finished and the run is still open then (RATE-1). | It would need finishing the workout automatically. |
| A3 | Tapping the current star again clears it. Back acts as Skip and asks only when something was entered (RATE-3, RATE-4). | Small changes in one screen. |
| A4 | Tapping a star on an unrated page opens the edit state instead of saving at once (RATE-9). | Save directly. |
| A5 | Exercises of a routine still in progress count as loose until it is finished (CAL-10). | Show the running routine's name. |
| A6 | A superset goes to the done group only as a whole (ROUT-22). | Split the block. |
| A7 | A custom measurement can't be added twice with the same name and unit (BODY-13). | Allow it. |
| A8 | The wording in the graph's tap label and for an empty range (BODY-20, BODY-22). | Change the strings. |
| A9 | The version is 0.9.0 (REL-18). | Change the number. |

## 3. Open questions for the owner

| ID | Question | Needed for |
|---|---|---|
| S9-Q1 | Has 0.8.0 been uploaded, and with which build number? | Before Z1, REL-18, REL-19 |
| S9-Q2 | The schema plan from Z0: do you agree to the two new columns and backup version 8? | Z1 |
| S9-Q3 | Home with two routines: newest first (A1)? | Z3 |
| S9-Q4 | Earlier open items: a production release before the real ads, the sprint 7 and 8 device findings, the swipe details for FIX-40. | Z8 and later |

## 4. Parked (not in sprint 9)

- Real ads, the one-time purchase, Play billing, and the legal and tax steps.
- "Do later" on the Log, and dragging in a running routine.
- A setting for the lead-in.
- Statistics about ratings (an average per routine, a trend).
- Rating exercises done without a routine, and an effort question.
- Ranges and the line chart for the exercise and cardio graphs.
- Showing the whole day on Home.
- Cleaning up Body fat values that were saved without being measured.
