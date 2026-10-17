# Sprint 2 product summary: what changed, what was decided, what's next

For the agent planning sprint 3. It covers product and design, not technology; the technical side is in `SPRINT2_REPORT.md`. The app as it stood after sprint 1 is described in `SPRINT1_PRODUCT_SUMMARY.md`, and this document only covers what sprint 2 changed. Decision numbers (D…), assumptions (A…) and questions (Q…) refer to `DECISIONS.md`, which has the full wording. The owner's findings are in `TEST_NOTES.md`.

**Sprint 2's goal** (D32): the app has every function the owner personally uses. In scope were the owner's 13 findings from testing sprint 1 on their phone, plus routines and cardio. **Cardio was moved to the next sprint** midway (D45). Release readiness, preset exercises, tutorials and Analysis were out of scope from the start.

## 1. What changed for the user

**The owner's 13 findings: all fixed.** Every one is covered by automated tests. None has been confirmed on the owner's phone yet (see section 4).

| # | Finding | What the app does now |
|---|---|---|
| 1 | Home's "+" button wasn't needed | Removed. The first-run Home still offers "Add your first exercise". |
| 2 | The rest timer stayed at 00:00 after finishing | At zero the sound plays and the timer returns to the rest time at once. |
| 3 | Rest time per exercise | Each exercise remembers its own rest time. Pressing −/+ while the timer is stopped changes it for that exercise; during a countdown −/+ only change this rest. Edit exercise shows the rest time, with **"Use default rest time"** to go back to the Settings default. |
| 4 | Weight unit per exercise | New and Edit exercise have a **Weight unit** choice: "Settings (lb)", kg or lb. That exercise's weights use its unit everywhere: logging, history, graph, Home cards, the Exercises list and the share text. Totals across exercises and body weight stay in the Settings unit. Changing the unit never changes the stored weights. |
| 5, 6 | The "+" button and the ends of lists were under the 3-button navigation bar | Everything now stops above the navigation bar, on every screen. |
| 7 | A countdown in the notification shade | While a rest runs, a silent notification "Rest · {exercise}" counts down, whether the app is open or not. It disappears on pause, reset, Finish exercise and at zero, even if the app was closed. The "Rest is over" alert is unchanged. On Android 14 and later the user can swipe it away (accepted). |
| 8 | Swipe between an exercise's tabs | Log, History and Graph can be swiped. On a scrollable graph a drag scrolls the graph, and elsewhere it changes the tab. |
| 9 | A new session should follow the last one set by set | Set 1 starts from the last session's set 1, set 2 from its set 2, and so on. A value the user changed doesn't carry over. Beyond the last session's sets, the steppers follow the set just added. |
| 10 | Auto-start of the rest timer as a setting | Settings > Training > **"Start timer after each set"** (on by default). |
| 11 | The timer showed 00:00 when opening an exercise | An idle timer always shows the open exercise's rest time. |
| 12 | The Log tab lost what was typed when switching tabs | All three tabs keep their state: steppers, note, date and time, and the graph's metric and range. |
| 13 | Finish exercise should reset the timer | It does. "Save as finished" from Home's unfinished-exercise sheet leaves a running timer alone. |

**Routines: new** (D34, D44). A routine is a named list of exercises, done in one workout. It stores no targets (sets, reps or weights).

- **Routines** is in the drawer, second after Exercises. Each routine shows its exercises and a play button. The routine in progress is outlined and shows "In progress · 2 of 5 done" with a Resume button.
- **A routine's own screen** lists its exercises with when each was last done ("Back · last completed 3 years ago", "never logged"). The play button starts the workout at the first exercise; tapping an exercise starts it there.
- **The editor:** name, drag to reorder, remove, "+ Add exercises" (a picker with search and category filters), Save, and Delete with a confirmation. Deleting a routine never touches exercises or history. A hidden exercise stays in the routine, tagged "Hidden", and is left out when the routine is started.
- **During a workout** (the run screen):
  - progress ("2 of 5 done · 1 skipped") and a segmented bar;
  - one card per exercise: done (with its sets and top set), to do, or skipped;
  - the next one is marked "NEXT UP";
  - any exercise can be done in any order;
  - **Skip** (with Undo), **Swap** for another exercise for this workout only, and **"+ Add exercise for today"**.
- **Logging from a routine:** the Log screen shows a strip with ‹ and › to move between the routine's exercises (moving never marks anything done) and "Push day · 1 of 5 · Next: Incline Press". **Finish exercise goes straight to the next exercise still to do**, like the old app, and returns to the run screen when everything is done or skipped.
- **Finish workout:** if the workout differed from the routine (something skipped, not done, swapped or added), the app asks whether to update the routine to match or keep it as it was. If nothing differed, it just finishes.
- **Home** shows a "Routine in progress" card above everything else.
- **Safety:** a workout in progress survives closing the app. One left untouched for 12 hours is dropped quietly, and its logged exercises stay. Only one routine can run at a time; starting another asks "Finish the current workout first?".
- **Backups** include routines. Workouts in progress are not exported.

**Under the hood, visible only as safety:**
- **The database was upgraded to a second version on first launch.** The upgrade only adds; it was tested against an exact copy of the sprint 1 structure.
- **Backups are now version 2** and still import every version 1 file. A version 2 file can't be opened by the sprint 1 app.

## 2. Decisions made during the sprint

### 2.1 Scope (owner)
- **Sprint 2 = everything the owner personally uses** (D32): the 13 findings, routines and cardio. Analysis and personal records, presets, tutorials and release work stayed out.
- **Cardio deferred to the next sprint, as a whole** (D45, 2026-10-16). The owner considers its specification wrong and will redo it. Until then:
  - New exercise offers only "Reps & weight" and "Reps only";
  - routines hold strength exercises only;
  - the **"Distance and speed"** setting is **hidden** (owner request).

  The cardio rules and screens 29 and 30 remain in the docs as a draft, marked "not current".
- **Swiping between the main pages** (Home, Tools, …) stays out; only the exercise tabs swipe (D40).

### 2.2 Decisions on behaviour (owner)
- **Rest time per exercise** is set from the timer's −/+ while it is stopped. The way back to the default is "Use default rest time" in Edit exercise (D37).
- **Weight unit per exercise:** the default follows Settings, and changing it is display-only. **Body weight follows Settings,** and so do totals (D38).
- **Set-by-set pre-fill:** a set the user changed doesn't affect the next one (D39).
- **The countdown notification may be swiped away** on Android 14+. The alternative, a permanent background service, was rejected (Play review, limits) (D36).
- **Routines are flexible** (D34): skip, swap and add during a workout, with an optional update afterwards. They're modelled on the owner's old routine screens (routine screen, previous/next arrows).
- **Finish exercise inside a routine goes to the next exercise** (D44), as in the old app.
- **"Update routine" drops exercises left undone,** like skipped ones (confirmed by the owner in S1).
- **Phase order:** per-exercise settings were built before the notification, at the agent's suggestion.

### 2.3 Decisions where the spec or wireframes were unclear (agent, accepted)
- **An exercise logged after it was skipped counts as done.**
- **Finish workout:**
  - the question also counts exercises not done and added, not only skipped and swapped;
  - if nothing was done, "update routine" isn't offered (a routine needs at least one exercise);
  - hidden exercises that a workout left out stay in the routine when it's updated.
- **"Finish it and start"** (starting a second routine) ends the current workout and keeps its routine as it was, with no update question.
- **Stale workouts:** a workout idle for 12 hours is also dropped when the user returns to the app, not only at launch.
- **Bench Press's sample timer** shows its own 02:00, where the old wireframe drew 01:45. The behaviour rules win.
- **Dialogs stay vertically centred** (as in sprint 1), including the new routine dialogs.

### 2.4 Things built that the wireframes don't show (minimal, consistent with nearby screens)
- **The multi-select exercise picker** in the routine editor. It is the swap sheet's layout with category filters and an "Add 3" button.
- **"Add exercise for today":** the same sheet, single choice.
- **Dialogs:**
  - "Finish the current workout first?" (Resume current / Finish it and start / Cancel);
  - "Can't start this routine" when all its exercises are hidden.
- **The strip's last exercise** says "Last exercise" instead of "Next: …".
- **A workout whose routine was deleted** meanwhile is titled "Workout".
- **Editor errors:** "Add at least one exercise."; name errors as on Edit exercise.
- **TalkBack reordering** in the editor: "Move up" / "Move down" on each exercise.
- **The countdown notification** (system UI; no wireframe).

## 3. Future improvement ideas not in TEST_NOTES

### 3.1 Parked by the owner
- **Cardio**, re-specified (D45). This also unlocks importing the old app's 3 Stairmaster sessions (Q14).
- **Analysis and personal records.**
- **Routine targets** (sets, reps, weights per exercise) and **routine history**, or showing the routine's name on Home's last workout.
- **A preset exercise and category library; tutorials.**
- **Release readiness:** store listing, privacy policy URL, final icon, package id.
- **Backup reminders** (Q6), **ads and the remove-ads purchase** (Q2), **swiping between main pages**, **iOS**, **localisation**.

### 3.2 Gaps noticed during the sprint
- **What counts as "done" in a routine** is when the session was *finished*, not its date. "Save as finished" on an old unfinished exercise during a workout marks it done. That follows the rule as written; the owner may prefer the session's date.
- **A swiped-away countdown** only comes back on the next timer change (−/+, pause and play, Add set), not when the user reopens the app. This is deliberate, so it never fights the user, but some may expect it back.
- **Routines can't be duplicated**, and the picker can't add an exercise that doesn't exist yet: the user has to create it in Exercises first.
- **Pickers are English-only and start the week on Sunday** (carried over from sprint 1).
- **The Weight graph still has no date range,** and the exercise graph's range now persists only while the screen is open (see sprint 1 notes).
- **Moving to a new phone** still depends entirely on export and import. A version 2 backup can't go back into a sprint 1 install.
- **The backup file is not encrypted** and now also holds routines (no health data beyond sprint 1's).

### 3.3 Decisions still open
- **Q1:** final app name, package id and icon. The package id can never change after the first store upload.
- **Q3:** where the privacy policy is published.
- **Q4:** Google Play's testing requirements.
- **Q6:** backup reminders.
- **Q12:** keep Android cloud backup off?
- **Q14:** import the 3 old Stairmaster sessions once cardio exists?

## 4. How it went, in short

- **Approach:** the work was planned in phases S0 to S9, each ending with a report and the owner's review. S7 (cardio) was dropped by the owner's decision. Two mid-sprint reviews re-checked every screen against the wireframes and every fix against its rule. Both found no product problems, only small code tidy-ups.
- **Look:** every new or changed screen matches its wireframe, and light mode follows the colour tokens. The accepted differences are the cardio-related ones above, the sample-data texts, and centred dialogs.
- **What is still owed is the owner's phone.** Everything that touches the system was verified only in tests and on an emulator that can't show 3-button navigation and has no sound: the navigation bar, the timer sound, the notification, swipe gestures, the database upgrade, and the full routine walkthrough. The checks are listed in `KNOWN_ISSUES.md`. **Back up before installing:** the first launch upgrades the database, and the sprint 1 app can't read it afterwards.
- **Planning advice for sprint 3:**
  - Start by collecting the owner's phone results; new findings get new numbers in `TEST_NOTES.md`.
  - Then re-specify cardio. Parts of its storage already exist and are unused, so the new design may need its own small database and backup upgrade.
