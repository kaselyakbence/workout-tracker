# Sprint 9 spec changes (behaviour contract)

Wins over `PRODUCT_SPEC.md` and the sprint 3 to 8 spec files where they conflict. Rule IDs continue the earlier scheme, and new families start at 1. `TEST_NOTES` 59 to 62 map to `FIX-59` to `FIX-62`. Sizes are dp at 390 dp wide, read from the wireframe markup. Screen numbers are in `SCREENS_SPRINT9.md`. Colours are roles from the sprint 7 `PALETTES.md` (plus the sprint 8 coral), which win over any board.

Marks: **decided** is the default. **CHECK** means the answer depends on the code (phase Z0). **PROPOSED** means a suggestion the owner has not agreed to in words: build it as written and list it in the report.

**Scope.** Sprint 9 is improvements and fixes:
- rate a finished routine, and a Finished Routine page,
- several routines, and routines plus loose exercises, on one day (Calendar and Home),
- a routine in progress that follows the order you really train in,
- running items on top of the Exercises, Cardio and Routines lists,
- a 3 second lead-in before the stopwatch,
- weight measurements as cards, and a new Weight graph,
- two small Statistics fixes.

The ads stay mock. **Out of scope:** real ads, the one-time purchase, Play billing, the legal and tax steps. The streak reminders (sprint 7) are **not touched**. Also not built: an effort question, a "Do later" button or dragging in a running routine, a setting for the lead-in, rating statistics. Log requests in the parked list in `docs/DECISIONS.md`.

New rule families: `RATE` (the rating and the Finished Routine page) and `LIVE` (running items in lists). The rest continue: `CAL-6`, `HOME-14`, `ROUT-18`, `TIME-15`, `BODY-8`, `REL-18`, `BKP-8`, `LOOK-8`, `LIGHT-6`.

## A. Fixes

### FIX-59 The Exercises and Categories switch in Statistics
- **FIX-59.** In the Most trained card the selected option fills its **whole half** of the switch box. Today the filled part is only as big as the word plus a small margin, with empty space around it. The switch keeps its place beside "Most trained": a box 36 dp high with 3 dp padding, two equal halves, the selected one filled with `primary`. The touch target of each half stays 44 dp high. The ranking rows and bars do not change. Board 193. decided

### FIX-60 Chart dots sit too low
- **FIX-60.** In the lollipop charts the **centre** of the dot marks the value. Today its top edge does, so 5 workouts looks like 4.7. It applies to every use of the shared chart: Statistics, the exercise graph and the cardio graph. The stem runs from the centre to the baseline. Low values are no longer pushed up to keep the dot above the baseline. Nothing is cut off at the top (a value on the highest line, also when the chart scrolls) and a dot at or near 0 does not touch the date labels: add room rather than move the dot. The wireframes 9, 20, 29 and 39 drew the old position; this rule wins. Board 193. decided

### FIX-61 A skipped-over exercise only comes back at the end
- **FIX-61.** In a running routine, doing the second exercise first sends you on to the third, and the first one only comes up after all the others. Fixed by ROUT-18 to ROUT-21. decided

### FIX-62 Measurements must be added again on every weight entry
- **FIX-62.** On a new weight entry only Weight and Body fat are there, and everything else has to be added each time. Body fat also starts at the last value and is saved with every entry, measured or not. Fixed by BODY-8 to BODY-14. decided

### FIX-40 Swipes feel clumsy sometimes (still parked)
- **FIX-40.** The owner rechecks it during Z8. Do not change gesture thresholds.

## B. Rate a finished routine (RATE)

- **RATE-1. When the page appears.** After **Finish workout** (and its dialog, if it shows one) the app opens the **rating page** instead of going to Home. Only when that finish recorded a completion. decided
  - The order around it does not change: the routine animation (ANIM-2) plays when the last exercise is finished, the new-record sheet follows it (PR-5), and Finish workout is tapped after that. The rating page never appears over either of them.
  - **Not shown:** after "Finish it and start" (ROUT-4), after a run that expired by itself (ROUT-10), after Discard workout, for a routine deleted during its run (no completion is recorded), and for exercises done without a routine. An expired run can still be rated on its Finished Routine page.
- **RATE-2. What it shows.** The label ROUTINE FINISHED, the routine's name, date and duration ("Mon, 12 Oct 2026 · 42 min"), "HOW WAS IT?" with **five stars**, the field "Add a note (optional)", and the exercises with their sets, newest first, with RECORD marks as on Home (PR-7). **No** stat cards and **no** effort question. Boards 170, 171. decided
- **RATE-3. The stars.** Always five. Empty ones are outlined, and tapping the fourth fills four. Whole stars only. Tapping another star changes the score. Tapping the star that is already the score clears it (**PROPOSED**). Each star has a 48 dp touch target. The drawn size is in the board. decided
- **RATE-4. Skip and Save.** With nothing entered the only button is **Skip**. Once there is a score **or** a note, **Save** (filled) appears with a quiet **Skip** under it. Both go to Home. Skip stores nothing. A note without a score is allowed. The system back button and the edge swipe act as Skip. If something was entered they ask "Discard changes?" first, with the existing dialog (**PROPOSED**). decided
- **RATE-5. What is stored.** The score (1 to 5, or none) and the note (or none) belong to **that finished run** (`DATA_MODEL_V9.md`), not to the routine: every time the routine is done it has its own. An unrated run is "none", never 0. The note uses the same field and limit as the session note (**CHECK** the limit). decided
- **RATE-6. Asked once.** A run is never asked for a rating twice. Saving a leftover draft later adds the exercise to the run (HOME-1 (sprint 8)), but asks nothing and keeps the rating (HOME-4 (sprint 8)). decided

### The Finished Routine page
- **RATE-7. What it is.** A page for one finished run. It opens from a routine card in the Calendar (CAL-9) and from a routine line on Home (HOME-17). Back returns to where it was opened. It is a detail page: a back arrow, and the edge swipe goes back. decided
- **RATE-8. Content.** Boards 172, 173. decided
  - Header: the routine's name as it was when it was finished.
  - "Mon, 12 Oct 2026 · 17:05 to 17:47 · 42 min": the date, start and finish of the run and its length. An exercise saved late does not change these times.
  - The rating card: YOUR RATING, the stars, "4 / 5", the note, and a **pencil** (44 dp, no text).
  - Four stat cards: exercises, sets, reps, kg lifted, counted as on Home (HOME-3, PR-17).
  - EXERCISES: every finished session of the run, newest first, in the same cards as on Home, with RECORD marks. Cardio and timed exercises show as they do on Home.
- **RATE-9. Not rated yet.** The card shows five empty stars, "Tap a star to rate this workout." and "Add a note", without a pencil. Tapping a star opens the edit state with that score already chosen. "Add a note" opens it with the note field focused (**PROPOSED**). Board 173. decided
- **RATE-10. Editing.** The pencil turns the rating card into an editor: the big stars, **Clear rating**, the note field, and **Cancel** and **Save** at the bottom. The header shows an X in place of the back arrow. Clear rating empties the stars and keeps the note. Leaving with changes asks "Discard changes?" (DISC-1, DISC-2). Saving with no score and no note makes the run unrated again. Board 174. decided
- **RATE-11. Tapping an exercise** on the page opens that exercise's **History** tab (for cardio, the activity's History). decided
- **RATE-12. Which sessions belong to it.** The finished sessions that carry the run's link (HOME-1 (sprint 8)). For an older completion **without** a link, the sessions finished between its start and finish. The sprint 8 migration already linked most old runs, so this is the exception. Drafts never count. Deleted sessions disappear from the page. When the last one is deleted, the run has no card and no line any more, so the page can't be opened. If that happens while the page is open below, going back skips it (**PROPOSED**). decided

### Where the stars show
- **RATE-13. Small stars** (14 dp, five, filled by the score) stand at the right end of the routine's line on Home and on its Calendar card. **An unrated run shows no stars there.** The **note** never shows on Home or in the Calendar. Accessibility label: "Rated 4 out of 5". Boards 175, 176. decided

## C. Several workouts on one day (CAL, HOME)

- **CAL-6. The date is a heading.** Below the legend the selected day's date is a heading, shown once. The day's cards stand under each other below it, 10 dp apart, and the page scrolls when they don't fit. This replaces the single day card of CAL-4 and CAL-4'. Board 175. decided
- **CAL-7. One card per routine run.** Each finished run with at least one session on that day has its own card: the arrow glyph, "Routine", the name, the stars (RATE-13), the exercise names, and "3 exercises · 15 sets". It counts only that run's sessions on that day. Cardio done inside a routine stays in the routine's card. The same routine done twice gives two cards. Cards stand in the order they were started, **earliest first**. The start time follows the name ("Core day · 17:05") **only when the day has two or more routine cards**. Boards 177, 178. decided
- **CAL-8. Loose exercises are one card.** All sessions without a routine, cardio included, share **one** card, always last. Next to routine cards it is called **Other exercises**. When the day has no routine it is called **Exercises**. It has the same small arrow glyph as the routine cards, and no stars. Boards 177, 179. decided
- **CAL-9. Taps.** A routine card opens its Finished Routine page. Other exercises, or Exercises, opens History on that day, as the card does today. decided
- **CAL-10. Empty days and runs without a completion.** A day with nothing logged keeps the date and a "No workouts" card without navigation. Sessions whose run has **no completion** (the routine is still in progress, or it was deleted during its run) count as loose exercises. They move into the routine's card once the routine is finished (**PROPOSED**). The same goes for Home. decided
- **HOME-14. What Home covers does not change.** Home still shows the **latest workout**: sessions less than 4 hours apart, or linked by the same run. It is not the whole calendar day, so a morning routine and an evening routine more than 4 hours apart show as one workout on Home and two cards in the Calendar. The stat cards count the whole workout. decided
- **HOME-15. One block per routine.** Inside the workout every routine run has its own line (the arrow glyph, "Routine", the name, the stars), followed by its exercises. The newest routine is on top, and the exercises inside a block are newest first, as today. The start time follows the name only when the workout has two or more routines. Board 180. **PROPOSED:** newest first (asked, not answered).
- **HOME-16. Other exercises.** Exercises without a routine come last, under the line **Other exercises** (same glyph, not tappable). A workout with **no** routine shows no such line: Home stays exactly as it is today, with DETAILS (HOME-13). decided
- **HOME-17. The routine line is tappable** (44 dp) and opens that run's Finished Routine page. There is **no chevron** beside the stars. Boards 176, 180. decided
- **HOME-18. Home and the Calendar agree** on which run a session belongs to: one shared pure function in `domain/`, used by Home, the Calendar and the Finished Routine page. History does not change. decided

## D. The order in a running routine (ROUT)

- **ROUT-18. Next is always the first one still to do.** Finish exercise (and Finish superset) opens the **first exercise still to do, counted from the top**: the same one that is marked NEXT UP. This replaces "the next one after the finished exercise" (D44, ROUT-5). An exercise with unfinished sets is still to do. When nothing is left, the routine page opens, as today. decided
- **ROUT-19. Order on the routine page.** Boards 194, 195. decided
  1. **Done** exercises, in the order they were finished (the first one finished on top).
  2. **To do**, in the routine's order. The first is NEXT UP. Exercises added for today come after the routine's own.
  3. **Skipped**, in the routine's order, with Undo. Undo puts the exercise back in its normal place among the ones to do.

  The progress bar follows the same order. The position in the Log header ("Push day · 3 of 7") counts in this order too.
- **ROUT-20. Reopening and swapping.** A done exercise reopened with the pencil (RUN-14) goes back to its normal place among the ones to do, and joins the done ones again when it is finished, by its new finish time. A swapped exercise takes the place of the original. decided
- **ROUT-21. Only for today.** This is display order. The run's stored positions and the saved routine do not change, "Finish and update routine" writes the routine's own order (ROUT-9), and a different order is **not** a difference that makes the Finish dialog appear. decided
- **ROUT-22. Supersets move as one block.** The block goes to the done group when **every** member is done or skipped and at least one is done. Until then it stays in its normal place. Its members keep their order inside the block. If Finish superset leaves a member unlogged (A138), that member is still to do, so ROUT-18 can open it next. decided

## E. Running items on top (LIVE)

- **LIVE-1. What counts as running.** An exercise with **unfinished sets** (a draft), a cardio activity with an **unfinished session**, an exercise with a **stopwatch running** before its first set, and the routine with the **active run**. Also when it was started yesterday. Only opening an exercise does not count. decided
- **LIVE-2. On top.** Running items come first in **Exercises**, **Cardio** and **Routines**. Several at once: the most recently started first. The rest keep today's order. After finishing or discarding, the item returns to its normal place. The list updates live. Boards 184, 185, 186. decided
- **LIVE-3. How it looks.** The border of the active routine card (1.5 dp, primary; ROUT-2). The text under the name is **"In progress · 2 sets"** in primary, **in place of the category and the last date**. Cardio: "In progress · 12:30" (the time so far). A stopwatch before its first set: "In progress". If it was not started today, the day follows: "In progress · 3 sets · yesterday". The routine card looks as it does today. decided
- **LIVE-4. The right side** still shows the top set (cardio: the duration) of the last **finished** session. decided
- **LIVE-5. Search and the category filter still apply.** A running item that does not match is not shown, and matching ones come first. Hidden exercises stay hidden (EX-5). decided
- **LIVE-6. Only these three lists.** Home, the pickers, the swap sheet, Hidden items and the statistics do not change. Exercises started in a routine move up one by one as they are started, never the whole routine. This is an exception to DRAFT-3 for the order and the text of these lists only. decided

## F. The stopwatch lead-in (TIME)

- **TIME-15. Three seconds to get ready.** Tapping the play button on the Time card opens the stopwatch with a **3 second countdown**, and then the hold starts at 0:00. Fixed: **no setting**. For every timed exercise, with a weight, without a goal and inside a superset. **Not** for the rest timer or cardio. decided
- **TIME-16. The screen.** Boards 181, 182. The big number 3, 2, 1 inside the ring, "Get ready" under it, the ring in **muted** draining clockwise over the 3 seconds, then "of 1:00" (or "No target") and "Last set 0:50". A quiet link **Start now** starts at once. The bottom button is an outlined **Cancel**. No banner, and the screen stays awake (TIME-6). With reduced motion the ring steps once per second. decided
- **TIME-17. Sounds.** One short beep on 3, 2 and 1 (the existing beep), and a **longer beep** when the hold starts. The longer one needs a new bundled sound, self-made like the others (**CHECK** the audio licence note). They follow the phone's silent and vibrate modes as the goal beeps do. decided
- **TIME-18. Cancel** closes the stopwatch, saves nothing and shows no result view. The rest timer was already cancelled by the play button (TIME-11) and does not come back. The system back button minimizes, as during a hold (**CHECK** today's behaviour and keep it). decided
- **TIME-19. Minimized.** The Time card shows the countdown number and "Starting in 3… · of 1:00", and its corner button is a cancel cross in place of the stop square. Board 183. decided
- **TIME-20. The real start counts.** The hold's start timestamp is the **end of the countdown**, so the held time, the goal, the goal sound and the notification all count from there. The ongoing notification appears at the real start, not before. The countdown is derived from timestamps through the Clock (TIME-13): it goes on when the app is in the background or was closed. decided

## G. Weight: measurements as cards (BODY)

- **BODY-8. Every measurement is a card** like Weight and Body fat: label, value, − and +, tap the value to type. It replaces the text field rows under ADD MEASUREMENT. Steps and parsing are those of Body fat (steps of 1, up to 2 decimals). Percentages stay within 0 to 100. Boards 187, 188. decided
- **BODY-9. Only Weight is compulsory.** Every other card, **Body fat included**, has a small × in its corner (44 dp target, accessibility label "Remove Muscle mass"). It removes the card from this entry only. A removed measurement returns to the chips. decided
- **BODY-10. Two columns.** Cards stand in rows of two. When the number of cards, Weight included, is **odd**, Weight takes the full row. When it is even, all are half width. decided
- **BODY-11. Which cards a new entry opens with.** Weight, and every measurement saved in **any of the last 3 entries**, custom ones included. The rest are chips. The very first entry shows only Weight, full width, with everything else as chips, Body fat too. The order never changes: Weight, Body fat, Muscle mass, Water, Waist, Chest, then custom ones by name. Boards 187, 192. decided
- **BODY-12. Starting values.** Weight starts at the last saved weight, as today. Every other card starts at **"–"** with **"Last 42.1"** under it. Tapping "Last 42.1" fills that value in, and − or + starts from it. A measurement that was never saved has no "Last" line, + starts at 1 and − is off. **A card left at "–" is not saved.** Nothing is estimated. "Last" is the most recent entry that has the measurement. For a value that is filled in, the line stays, in muted text. This replaces the Body fat prefill of BODY-2. decided
- **BODY-13. Custom.** "+ Custom" opens a pop-up with **Name** (required) and **Unit** (optional), Cancel and Add, and then the card appears, labelled "Biceps (cm)". A name and unit that already has a card shows "Already added." (**PROPOSED** copy). Board 189. decided
- **BODY-14. Edit entry** uses the same cards. It opens with the measurements saved in that entry, and removing a card and saving deletes that value. "Last" is taken from the entry before it. An untouched value keeps its exact stored number (UNIT-6). The body weight warning (WARN-6) does not change, and no other card warns. decided

## H. Weight: the graph (BODY)

- **BODY-15. A line on a real time axis.** The Weight page's graph is a **line chart**: the distance between two points follows the dates. It **always fits the width**, with no sideways scrolling. It replaces the lollipop chart for every measurement of the Weight page. The exercise and cardio graphs and Statistics keep theirs (with FIX-60). Boards 190, 191. This revises BODY-5. decided
- **BODY-16. Ranges.** 1M, 3M, 6M, 1Y and All, in one row at the top of the chart card. It opens on **3M**. The range ends today and starts the same day 1, 3, 6 or 12 months earlier. The choice is kept while you switch measurement or tab. When the first entry is later than the start of the range, the axis starts at the first entry. decided
- **BODY-17. 1M and 3M:** the line is the **7-day average** (for each entry, the mean of the entries of the 7 days ending that day, including days before the range) and the entries are faint dots behind it. The legend reads "7-day average" and "Entries". decided
- **BODY-18. 6M and longer:** one point per **week** (the mean of that week's entries, weeks as in the week start setting), no entry dots, and the legend reads "Weekly average". **All** switches to one point per **month** when it covers more than 2 years ("Monthly average"). A period without entries has no point, and the line runs straight across it. decided
- **BODY-19. Scale.** The y axis fits the values **in the shown range** (dots and line), with 5 rounded labels, as GRAPH-2. Date labels are whole and never cut off: month starts ("1 Oct") up to 3M, month names ("Mar") from 6M, years when needed. decided
- **BODY-20. Exact values.** A tap on the chart shows the nearest point: a thin vertical line, a dot, and a label with "Sat, 14 Nov · 74.2 kg" (6M and longer: "Week of 9 Nov · 74.8 kg", by month: "Nov 2026 · 74.8 kg", **PROPOSED** copy). A tap elsewhere moves it, and a tap outside the chart or a new range clears it. Dragging is not used, so the tab swipe keeps working. decided
- **BODY-21. The two boxes.** **Latest** is the newest entry of that measurement. The second is the change between the **first and last entry in the range**, not between the ends of the average line: "Last month", "Last 3 months", "Last 6 months", "Last year". For All, or when the data starts later than the range, it reads "Since 24 Feb" (with the year when it is not this year). With fewer than two entries in the range it shows "–". decided
- **BODY-22. Little data.** Fewer than two entries of a measurement overall: "A trend needs at least two entries.", as today. None in the range: the empty chart with "No entries in this range." (**PROPOSED** copy). One in the range: its dot, no line. decided
- **BODY-23. Accessibility.** The chart's label says the measurement, the range, the latest value and the change. The range options are a group with a selected state, and each has a 44 dp target. decided

## I. Release and data

- **REL-18. Version.** **0.9.0**. The build number must be higher than the last upload (the owner states it).
- **REL-19. Uploads.** Separate builds to the closed test after Z3 (the rating, the Finished Routine page, Calendar and Home), after Z5 (the routine order, running items, the lead-in and Statistics) and after Z8 (Weight and the last fixes).
- **BKP-8. Backup.** The rating and the note are exported with the routine completion. Older files still import, and their runs are unrated. decided

## J. Both looks and light mode

- **LOOK-8.** Every new and changed screen works with and without ads and in all eight palettes. Boards without a banner are drawn without ads: the banner slot is the same as everywhere. The stopwatch has none (TIME-6).
- **LIGHT-6.** Filled stars, the running border and text, the graph line and its dots are marks: `primary` where it has 3:1 on its background, otherwise `primaryText` (THEME-15). Empty stars must have 3:1 where they can be tapped (RATE-3, RATE-9). The contrast test covers them in all eight palettes.
