# Sprint 8 spec changes (behaviour contract)

Wins over `PRODUCT_SPEC.md` and the sprint 3 to 7 spec files where they conflict. Rule IDs continue the earlier scheme, and new families start at 1. `TEST_NOTES` 58 maps to `FIX-58`. Sizes are dp at 390 dp wide, read from the wireframe markup. Screen numbers are in `SCREENS_SPRINT8.md`. Colour values are in the sprint 7 `PALETTES.md` and `palettes.json` (they still apply and win over any board). The one new colour, the warning coral, is in WARN-3.

Marks: **decided** is the default. **CHECK** means the answer depends on the code (phase Y0). **PROPOSED** means a suggestion that is not yet agreed: build it as written and list it in the design notes.

**Scope.** Sprint 8 is **features and fixes only**:
- a warning for unusual values (typo guard),
- timed exercises (Plank, Dead Hang) with a stopwatch,
- a shared typed-time pop-up,
- cardio with intervals,
- supersets in routines,
- the Home "last workout" bug.

The ads stay mock. **Out of scope (a later sprint, see `GO_LIVE.md`):** real ads, the one-time purchase, Play billing, the legal and tax steps. Also not built: weekly-schedule reminders, milestone badges, the Undo message after Finish, store graphics, translated presets. Log requests in the parked list in `docs/DECISIONS.md`.

New rule families in this sprint: `WARN` (unusual values), `TIME` (timed exercises and the stopwatch), `POP` (the typed-time pop-up), `INT` (cardio intervals), `SSET` (supersets), `HOME` (the Home bug). `SUP-` already belongs to Support the developer, so supersets use `SSET-`. `PR-15` to `PR-17` continue the records, `PRE-18` and `PRE-19` the presets.

## A. Fixes

### FIX-58 Home shows only part of a routine workout
- **FIX-58.** An exercise saved late from a draft makes Home's "last workout" show only that exercise, while the Calendar and History show the whole routine workout. **Investigate first, fix after the owner approves.** The investigation is phase Y1 and its instruction block and report format are in `HOME_LAST_WORKOUT_INVESTIGATION.md`. The agent reports and **stops**: no fix, no production code change, no merge. The fix is phase Y2 and follows HOME-1 to HOME-5. The cause is **CHECK**.

### FIX-40 Swipes feel clumsy sometimes (still parked)
- **FIX-40.** The owner rechecks it during Y8. Do not change gesture thresholds.

## B. The Home "last workout" (HOME)

- **HOME-1. Membership comes from the routine link, never from time.** An exercise started from a routine belongs to that routine's workout. Saving it later (from a draft, hours or days later) does not change that. decided
- **HOME-2. Home shows the whole workout.** When the most recent workout belongs to a routine, Home's "last workout" shows **all** the entries of that routine workout, in the same order as History, and the stats row (exercises, sets, reps, kg lifted) counts all of them. In the sample (`SAMPLE_DATA_SPRINT8.md`) that is 7 exercises and 24 sets. decided
- **HOME-3. Home, Calendar and History agree** on which entries make up a workout. If they use different rules today, the Y1 report names each rule, and Y2 makes them use one. decided
- **HOME-4. A late save does not reopen anything.** Adding the entry later must not reopen a finished routine workout, start a second one, ask a question, or change the streak. decided
- **HOME-5. Entries with no routine** keep working as they do today until the Y1 report says what that rule is. Do not change it. Attaching an existing standalone entry to a routine afterwards is **not built**. decided

## C. Unusual values (WARN)

The app warns when a value looks like a typo (620 kg instead of 62.0, a 180-minute walk). The warning is a hint, never a block. Boards 114 to 127.

- **WARN-1. Always on, inline, no setting.** There is no switch. The check runs for: the weight and the reps on the exercise Log (reps only for Reps only exercises, see WARN-5), the set time of a timed exercise, the total duration of a cardio session, the body weight entry, and the same fields in Edit session and Edit cardio session. It does **not** check other body measurements (body fat, muscle mass, water, waist, chest, custom). decided
- **WARN-2. How the warning looks.** The warned field card gets a coral outline and coral value. A warning line sits **above** the button, in coral on the coral tint, with the copy below. The button keeps working and its label changes: **Add anyway** (set), **Finish anyway** (cardio Log without a sheet), **Save anyway** (body weight, Edit session, the totals sheet). While warned, the button is **outlined** in coral, not filled. When the value changes back to a normal one, the line disappears and the normal filled button returns. There is no dialog and nothing is blocked. decided
 - Weight too high: "That’s far above your usual 60 kg. Check the weight." (board 114)
 - Weight too low: "That’s far below your usual 60 kg. Check the weight." (board 116)
 - Reps too high (Reps only): "That’s far above your usual 12 reps. Check the reps." (board 115)
 - Cardio duration: "That’s far above your usual 30 min. Check the duration." (board 117)
 - Body weight: "That’s far above your usual 72 kg. Check the weight." (board 118)
 - Edit session: "Set 3 is far above your usual 60 kg. Check the weight." (board 119)
 - Cardio totals: "The total is far above your usual 13 min. Check the intervals." (board 159)
 - "Far below" is used in the same sentence shape for low values. The number is the reference value (WARN-4) in the exercise's unit, rounded for reading.
- **WARN-3. Colour.** A muted coral that is **the same in all four themes**: dark mode `#D9847C`, light mode `#B03A32`. The tint behind the warning line is the page background mixed 12% with the coral in dark mode, and the surface mixed 10% with the coral in light mode (dark tint about `#231719` on Cobalt dark). The coral is a warning colour, separate from the theme `primary`. Boards 120 to 127 show it in all eight palettes. Add `warning` and `warningTint` roles to the tokens, with a contrast test: the coral on the page background and on the tint must have at least 4.5 to 1 for the line text and 3 to 1 for the outline. If a pair fails, change the coral value slightly and say so. decided
- **WARN-4. The reference.** For an exercise, the reference is the **median of the heaviest set** (for Reps only: the set with the most reps; for a timed exercise: the longest hold) of the **last 5 finished sessions**. At least **3 finished sessions** are needed: with fewer, nothing is checked. Drafts, hidden sessions and the session being edited are ignored. Compare in kg for weights. For cardio, the reference is the median **total duration** of the last 5 finished sessions of that activity, again with at least 3. For body weight, see WARN-6. decided
- **WARN-5. The thresholds.** All "about" values are fixed in code, in one place, and covered by unit tests. decided
 - **Too high:** the entered value is above about **2 times the highest** value among those last 5 sessions.
 - **Too low:** the entered value is below about **0.2 times the median** (a fifth).
 - **Cardio duration and time-set duration:** too high above **2.5 times the longest** of the last 5; too low below **0.2 times the median**.
 - Weighted exercises check the **weight**; Reps only exercises check the **reps**; Reps and weight exercises do not check reps. A timed exercise with a weight checks the time and the weight separately; each one that is unusual shows its own line (the time first).
 - A new exercise, or an exercise with fewer than 3 finished sessions, is never warned.
- **WARN-6. Body weight.** Reference: the median of the last 5 entries, at least 3 entries. **PROPOSED:** warn when the entry is more than **30% above or below** that median (72 kg: above 93.6 kg or below 50.4 kg). The owner did not give numbers for this one; build it as written and list it.
- **WARN-7. Cardio is checked once.** Cardio sessions are checked **once, on the total duration, when the user taps Finish session** (not on each interval). If the activity has whole-session fields, the **totals sheet** (INT-5) opens, and the warning line and **Save anyway** sit in the sheet (board 159). If it has none and the sheet is skipped, the warning line and **Finish anyway** sit on the Log, above the button (board 117). An unusual single interval is not warned. decided
- **WARN-8. Edit screens warn too.** Edit session (board 119) and Edit cardio session (board 162) run the same checks on the edited values, with the warning line above the button and **Save anyway**. Several rows can be unusual: show one line for the **first** unusual row and name the set ("Set 3 is far above ...", WARN-2). decided
- **WARN-9. What is not built.** No setting to turn it off or tune it. No check on the stopwatch result view (the Add buttons there save a time the user just held). No check on other measurements. No sound or haptic for the warning. decided
- **WARN-10. Units.** Weights are compared in kg after conversion, so the unit switch (kg, lb) and a per-exercise unit never produce a false warning. The sentence shows the value in the unit the user sees. decided

## D. The typed-time pop-up (POP)

One shared pop-up for typing a time, used wherever a time is entered with a number. Boards 137, 151 to 154.

- **POP-1. Look and size.** A dialog with a title, one line of explanation, two number fields (**min** and **sec**, number keyboard, each with its label), then **Cancel** and **Save** side by side, each **full half width, 54 dp tall, radius 16**. **Cancel is outlined, Save is filled**, so it matches the app's other dialogs. It sits above the keyboard and above the banner, and closes by Cancel, tap outside or back. It is one shared component. decided
- **POP-2. Fields.** Minutes and seconds are whole numbers. An empty field counts as 0. Seconds above 59 carry into the minutes when saved. **PROPOSED:** the largest value is 59:59 for a Time goal and for a rest time, and 999 minutes for a cardio duration (see POP-5).
- **POP-3. Time goal (timed exercises).** Tapping the value on the Time card opens it (TIME-4). Title "Time", note "Used as the stopwatch target. 0:00 means no target." decided
- **POP-4. Rest timer.** The number on the rest timer (Log and routine run) is tappable, with a **44 dp** tap area. Title "Rest time". Typing sets **this exercise's own rest time**, exactly as the −/+ buttons do. When the timer is **running**, it also sets the time left now ("The timer is running: this sets the time left, and this exercise's rest time."). **0:00 means no rest.** The Edit exercise page's Rest time row opens the same pop-up (board 154), with the note "This exercise’s rest time. Use default rest time resets it." The existing "Use default rest time" reset stays. This changes the rest timer's display from read-only to tappable. decided
- **POP-5. Cardio Duration.** The Duration card on the cardio Log (board 153) opens it, titled "Duration", with the note "Minutes can go above 59." decided

## E. Timed exercises (TIME)

A timed exercise counts how long you hold (plank, dead hang, wall sit). Boards 133 to 150.

- **TIME-1. Two choices, not three types.** An exercise has **Count** (**Reps** or **Time**) and a **Use weight** switch. Together they give four kinds: Reps and weight, Reps only, Time only, Time and weight. Cardio is separate. **Count is fixed when the exercise is created.** On Edit exercise it shows with a **lock icon** and the line "Fixed once the exercise exists, because its sets depend on it. To count differently, create a new exercise." **Use weight can be changed at any time.** On New exercise the defaults are **Count = Reps and Use weight on**. Boards 145 to 150. decided
- **TIME-2. Existing exercises.** Every exercise that exists now becomes **Count = Reps**. Those with a weight keep **Use weight on**, bodyweight (Reps only) ones get **Use weight off**. Nothing is rewritten. **CHECK** how Bodyweight is stored today (a flag, or a missing weight) and map it to Use weight.
- **TIME-3. Switching weight on or off.** decided
 - Turning weight **off** only **hides** the weight field and the weights in the lists. Saved weights are kept, and turning it on again shows them ("Turning it off hides the weight. Weights you saved are kept.").
 - Turning weight **on** for an exercise with older sets without a weight: those sets are read as **0** in the exercise's unit when weight is on. History keeps showing them as "8 reps" (no "× 0 kg"). The **Graph** shows those early sessions at 0 and then rises. The Edit exercise hint says: "Earlier sets count as 0 kg. They still read as reps only in History, and the Graph starts at 0 kg."
 - Old sets are **never rewritten**.
 - The weight unit rows (Settings, kg, lb) show when weight is on.
- **TIME-4. The Time card.** A timed exercise's Log has a **Time** card in the place of the Reps card, with the same look: the value as m:ss, **−/+ in 5 second steps**, and tapping the value opens the typed-time pop-up (POP-3). **The value is the goal.** 0:00 means **no goal**, and the card shows "No target". For Time and weight, the **Time** and **Weight** cards sit side by side (board 134), the Weight card as for any weighted exercise. **Add set** saves a set with the card's time. The new set shows as "0:45" (Time only) or "0:45 × 10 kg" (with weight). A timed set has no reps. **PROPOSED:** a new timed exercise starts at a goal of 1:00 and then follows the last set's goal, as the Reps card follows the last reps. decided
- **TIME-5. Start.** A small **outlined play button** sits in the corner of the Time card (boards 133, 134). Tapping it starts the stopwatch (TIME-6). While a hold runs, the card shows the elapsed time and "of 1:00" (board 135), and the play button is replaced by the running state. decided
- **TIME-6. The full-screen stopwatch.** Start opens a **full-screen overlay**: the exercise name and "Set 4" (and the weight for weighted ones, "Set 4 · 10 kg"), a big time counting **up** inside a **progress ring**, "of 1:00" under it, "Last set 0:50", one big **Stop** button, and a **minimize** chevron that returns to the Log while the hold keeps running. **No banner ad** on this screen, and the **screen stays awake** while it is open. The ring fills clockwise to the goal. **Past the goal**, a white arc continues around the ring and the time shows "+0:02" with "Goal reached" (board 140). Boards 139, 140. decided
- **TIME-7. Sounds at the goal.** A short beep each second in the **last 3 seconds** before the goal. At the goal, the sound and the notification (TIME-12) come **immediately**, with the **same channel, sound and vibration as the rest timer** and **no grace period**. The clock keeps counting in overtime ("Goal reached · +0:02"). Respect the phone's silent and vibrate modes as the rest timer does. decided
- **TIME-8. The result view.** Tapping **Stop** opens the result view (boards 141 to 143): "YOU HELD", the held time, and "Goal 1:00 · +0:02". Below, two buttons: **Add goal** ("Add 1:00" with "your goal") and **Add held** ("Add 1:02" with "what you held"). **Exactly one is filled** (the suggested one), the other is outlined. Which one is filled: decided
 - **The goal is filled** when the overtime is within a threshold that depends on the goal: goal under 30 s: **2 s**; goal 30 s to 60 s: **3 s**; goal over 60 s: **5 s**. Board 141 (1:02 on a 1:00 goal).
 - **Otherwise the held time is filled** (board 142, 1:07 on a 1:00 goal).
 - **No silent rounding.** The saved value is always exactly the number on the button the user taps.
 - A **Discard** link below drops the hold without saving.
 - **Stopped before the goal** (board 143, "Goal 1:00 · 0:32 short"): only one button, **Add 0:28** (what you held). The card returns to the goal afterwards.
- **TIME-9. No goal.** With the goal at 0:00 the stopwatch counts up with "No target", the ring is **one minute that restarts**, and there is **no sound** and **no choice** at Stop: the result view has only "Add 0:41" (what you held) and Discard. Board 144. decided
- **TIME-10. After Add.** **Add** saves the set (with the weight card's value for weighted exercises), **starts the rest timer** (unless the exercise's rest time is 0:00, TIMER-1 applies), closes the overlay and returns to the Log with the new set in THIS SESSION. The Time card goes back to the goal. decided
- **TIME-11. Rest timer and a hold.** **Starting a hold cancels a running rest timer** (the timer goes to idle). A hold never runs together with the rest timer. decided
- **TIME-12. Notifications.** While a hold runs, an **ongoing notification that cannot be swiped away** shows a chronometer: "Plank 0:32 of 1:00" with a **Stop** action. **PROPOSED:** the Stop action stops the hold and opens the app on the result view. At the goal, a **second notification with sound** shows "Plank: goal reached 1:00", "Keep holding or tap Stop". Both disappear on Stop, Add or Discard. They use the rest timer's channel. Board 138. **CHECK** what the app's notification code supports (a foreground service or not, chronometer, channel, sound, the keep-awake call) and what permission it needs (PRIV-8).
- **TIME-13. Timestamps.** The hold is based on **start and end timestamps** from the injected Clock, never a counter, so it survives the screen locking and the app going to the background. **PROPOSED:** the start timestamp of a running hold is stored, so if the app is killed during a hold, reopening it shows the overlay again with the correct time.
- **TIME-14. Lists, History and the Graph.** In THIS SESSION and in History a time set reads "0:45" or "0:45 × 10 kg", and a History card's header counts sets ("3 sets") and **PROPOSED** the total time ("3 sets · 2:15"). History keeps showing earlier sets of an exercise that had weight turned on as "8 reps". The **Graph** of a Time only exercise plots the **longest hold per session**, and for Time and weight the same metrics as a weighted exercise plus the longest hold. **CHECK** how the Graph chooses its metric today. A timed set has no reps, so nothing counts it in the reps totals.

## F. Records, presets and volume for timed exercises

- **PR-15. Longest hold.** A **Time only** exercise has the record type **Longest hold** (in the place of Most reps). A **Time and weight** exercise has **Longest hold** and **Heaviest weight**. The new-record sheet, the Records strip, the RECORD mark, the Records screen and the details sheet handle it like the others. Ties and the first session are not records. No separate "New best" cue on the stopwatch result view. decided
- **PR-16. A set with weight 0 is no weight record.** A set whose weight is 0 or missing (for example early sets of an exercise that had weight turned on later) can never be a **Heaviest weight**, **Best set volume** or **estimated one-rep max** record. decided
- **PR-17. Volume skips time sets.** Volume and "kg lifted" totals (Home stats, Calendar, Statistics, the History header) **skip** sets that are timed. Time and weight sets do not add to kg lifted. decided
- **PRE-18. Plank and Dead Hang.** The **Bodyweight** preset pack gains **Plank** and **Dead Hang**, both **Time only** (7 exercises become 9). **PROPOSED** goals: Plank 1:00, Dead Hang 0:30. This **reverses** PRE-17 (Plank was removed from the pack in sprint 7 because it was reps based, and a hold needs the Time count). Sprint 5's decision S5-D16 is superseded by this rule. decided
- **PRE-19. Loading again.** Loading the Bodyweight pack again on a phone that has the old 7 **adds only the 2 missing exercises** and does not touch the others or the owner's own exercises of the same name. A user's own "Plank" (Reps) is left as it is and the preset is skipped by the existing duplicate-name rule (**CHECK** how the loader handles a name that already exists). decided

## G. Cardio with intervals (INT)

A cardio session is a list of intervals, like an exercise is a list of sets. Use case: on the Stairmaster, 1 minute at level 6, 2 at 8, then 10 at 10. Boards 155 to 163.

- **INT-1. A session holds intervals.** A cardio session has a list of **intervals**, each with a duration and the activity's per-interval values, plus **whole-session values** entered once at the end. decided
- **INT-2. The Log.** The cardio Log looks like the exercise Log: a card for **Duration** and a card for each **per-interval field** (Level, Speed, Incline, and custom fields that count per interval), an **Add interval** button with the date button next to it (as for exercises), and below it THIS SESSION with "N intervals · total duration" (boards 155 to 157). Whole-session fields (INT-6) are **not** on the Log. decided
- **INT-3. The list.** Each added interval is a row such as "01:00 · Level 6" with a **pencil** and a **×**. The pencil loads the interval into the cards and the button becomes **Save interval N**. × removes it. The next interval is **prefilled from the last added one** (the first one from the last interval of the previous session, as the cards prefill today). An empty list says: "No intervals yet. Add one for each speed or level you do. Finish session with nothing added saves the values above as one interval." decided
- **INT-4. Finish session.** With an **empty list**, Finish saves the **current card values as one interval**. With a **list**, values left in the cards and not added are **ignored** (decision 2A). A session with no intervals and no values cannot be finished (as today). decided
- **INT-5. The whole-session sheet.** After Finish, if the activity has whole-session fields, a sheet **"Whole session"** opens: "3 intervals · 13:00 total", then a field for each (Calories, Floors, Distance, Heart rate ...), "Optional. Leave a field empty to skip it.", **Cancel** (back to the Log, nothing saved) and **Save session**. An empty field stays empty. If the activity has no whole-session fields, the sheet is skipped. The WARN-7 warning sits in this sheet. Boards 158, 159. decided
- **INT-6. Which fields count how.** decided
 - **Whole session:** the presets **Distance**, **Calories** and **Heart rate** (the session average).
 - **Per interval:** **Duration**, **Speed**, **Incline** and **Level**.
 - **Custom fields** get a choice **"Per interval | Whole session"** in the field editor (board 163), default per interval, with the text "Per interval: you enter it for every interval. Whole session: you enter it once, when you finish. Saved sessions keep what you entered."
 - Changing a field's scope later does **not** rewrite saved sessions.
- **INT-7. History.** One card per session (boards 160, 161). **Duration, Distance and Calories** show **totals**. **Speed, Incline and Level** show the **duration-weighted average** with "avg" ("9.4 avg"). Heart rate shows the entered average. A row **Intervals** (44 dp) opens the interval list (rows "01:00 · Level 6"). **Old sessions and sessions with one interval show no Intervals row.** decided
- **INT-8. Graph.** The Graph plots the same numbers as the History card (totals and averages per session). decided
- **INT-9. Edit cardio session.** The edit screen (board 162) lists the intervals as rows with Duration and each per-interval field, a **+ Add interval** row, then a WHOLE SESSION group with its fields, **Save changes** and **Delete session**. The unusual-value check runs (WARN-8). decided
- **INT-10. Drafts.** A cardio session that was started but not finished is a **draft**, with the intervals added so far, handled by the same draft rules as an unfinished exercise (expiry, the Unfinished screen). **CHECK** how a cardio draft is stored today.
- **INT-11. No rest timer.** Cardio has no rest timer and never starts one. decided
- **INT-12. Old sessions.** A session saved before this sprint reads as **one interval** with its existing values, and its Distance, Calories and so on count as whole-session values. Nothing is rewritten. Export and import: **CHECK**, see `DATA_MODEL_V8.md`. decided

## H. Supersets (SSET)

Two or more exercises done back to back, one set each, then repeated (bench press, then pull-ups, then bench press again). The app calls it a **Superset** for any group of 2 to 4. Routines only. Boards 164 to 169.

- **SSET-1. Rules of a group.** Only in **routines**. A group is **2 to 4 neighbouring exercises**. **Cardio can't be linked.** A routine can have several groups. An exercise belongs to at most one group. decided
- **SSET-2. Edit routine.** Between each two neighbouring strength or timed exercises sits a **link icon** with a **44 dp** tap area (boards 164, 169). **Unlinked:** a quiet small icon (14 dp, a muted blue-grey that is clearly weaker than the text), so nothing looks pressed. **Linked:** a filled blue link, the neighbouring rows joined by a "SUPERSET" label and a joined outline. Under the list: "Tap the link between two exercises to do them back to back as a superset. Up to 4 in a group. Cardio can’t be linked." The link is disabled when the group would have more than 4 or when a neighbour is cardio. **Dragging an exercise out of a group breaks its link.** Removing an exercise from a group of two dissolves the group. decided
- **SSET-3. The routine in progress.** A group shows as **one outlined block** with the label **SUPERSET · NEXT UP** when it is the next to do (board 165). Each exercise inside keeps its own **Swap** and **Skip**. The progress still counts **exercises** ("0 of 4 done"). Tapping the block opens the combined Log (SSET-4). decided
- **SSET-4. The combined Log.** The page title is **Superset**. In the place of the Log, History and Graph tabs a **switcher** of the member exercises (chips: "Bench Press", "Pull-Up") is shown, and **"Round N"** with the note "Rest starts after Pull-Up". Below, the cards of the selected exercise (Reps and Weight, a Time card for a timed member, with its stopwatch), Add set, and THIS SESSION **grouped by round** ("ROUND 1": each member's set in order, "Up next" for the one still to do). The footer button is **Finish superset**. Boards 166, 167. decided
- **SSET-5. Auto-advance.** **Add set** saves the set for the selected exercise and **moves the switcher to the next exercise** of the group. After the last one a new round starts. The user can tap the switcher at any time. **Uneven rounds are allowed:** an exercise can have more sets than another, and Finish superset does not require equal counts. decided
- **SSET-6. The rest timer.** It starts only **after the last exercise of a round**, never between members. Its length is the **longest rest time among the members** (each member's own rest time as set in POP-4 or its default). TIMER-1 still applies: a running timer is not restarted. A timed member's hold cancels a running rest timer as in TIME-11. decided
- **SSET-7. Finish superset.** It finishes **all members at once**, each as a normal finished exercise (the draft rules, the finish animation once, the records sheet once with all records of the group). **Timed exercises are allowed** in a group, and a finished hold counts as a set. An exercise with no sets in the group is finished as skipped, not saved. decided
- **SSET-8. History, Graph, records and Calendar** are **unchanged**: each member has its own sessions and sets. A History card of a member shows a small tag **"Superset with Pull-Up"** (with 3 or more: "Superset with Pull-Up, Row"), derived from a shared key stored with the member sessions (`DATA_MODEL_V8.md`). Board 168. decided
- **SSET-9. Unusual values and drafts.** The WARN checks run per member exercise on the combined Log. If a superset is left unfinished, **each member stays a draft** by the normal rules, and reopening a draft member opens its normal Log. **PROPOSED:** the pencil on a finished group (RUN-13) reopens **all members** as drafts and opens the combined Log.
- **SSET-10. Not built.** Supersets outside routines (started ad hoc from Exercises), cardio in a group, circuits with a timed rest between exercises, and a separate tag in Calendar. decided

## I. Release

- **REL-16. Version.** **0.8.0**. The build number must be higher than the last upload (the owner states it).
- **REL-17. Uploads.** Upload separate builds to the closed test after Y3 (the Home fix and the warnings), after Y5 (timed exercises and the stopwatch), after Y7 (intervals and supersets) and after Y8 (the last). The release notes mention: unusual-value warnings, timed exercises with a stopwatch (and the notification while a hold runs), cardio intervals, supersets, and the Home fix.
- **PRIV-8. Notification text.** The stopwatch notification (TIME-12) may need a foreground service or another permission. **CHECK** in Y0 what it needs. If it needs a new permission, ask the owner **before** adding it. Update section 4 of `PRIVACY_POLICY.md` and the Data safety answer if the text changes. No data is collected either way. The owner updates the hosted page.

## J. Both looks and light mode

- **LOOK-7.** Every screen of this sprint works with and without ads, in all **eight** palettes (the sprint 5 both-looks rule and THEME-11), except the stopwatch overlay, which has no ad (TIME-6). Sheets and dialogs sit above the banner.
- **LIGHT-5.** The warning coral follows WARN-3 in light mode (`#B03A32`), and the ring, the overtime arc and the link icon follow THEME-12 and THEME-15 in light mode, in every palette.
