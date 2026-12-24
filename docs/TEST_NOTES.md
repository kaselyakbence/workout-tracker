# Test notes (owner's device testing)

One block per finding. Numbers are never reused. Types: bug / improvement / question. How bad: blocker / annoying / cosmetic. Status: open / confirmed / fixed / verified (checked on the owner's phone) / won't do.

Started 2026-10-13 on the owner's phone (3-button navigation), release build 0.1.0.

## 1. Home "+" button not needed
- Type: improvement
- Where: Home
- What: remove the floating "+" button. The drawer and the Exercises screen already lead to logging.
- How bad: cosmetic
- Status: verified (2026-10-18, owner's phone: everything from sprint 2 works). Fixed (2026-10-16, phase S1): Home has no + button; first-run Home unchanged.
- Spec impact: HOME-6 and wireframe 1 show the button; removing it changes both (owner decision). The first-run Home keeps its "Add your first exercise" / "Log an exercise" button.

## 2. Rest timer should reset after it finishes
- Type: improvement
- Where: Log screen, rest timer bar
- Steps: Add set, wait for the countdown to reach 00:00
- Expected: once the sound plays, the display goes straight back to the rest time (e.g. 01:45), ready for the next set
- Actual: it stays at 00:00 until Reset or the next Add set
- How bad: annoying
- Status: verified (2026-10-18, owner's phone: everything from sprint 2 works). Fixed (2026-10-16, phase S2): at zero the sound plays and the timer goes back to idle at once, showing the exercise's rest time (TIMER-9).
- Spec impact: adds to TIMER-4/6: reaching zero returns the timer to idle with the exercise's rest time (see 3).

## 3. Rest time per exercise
- Type: improvement
- Where: Log screen, rest timer bar
- What: each exercise remembers its own rest time. A new exercise starts from the Settings default. Pressing − / + while the timer is **idle** saves the new time for that exercise. Adjusting a **running** countdown is a one-off. Reset and the end of a countdown (2) return to the exercise's saved time.
- How bad: annoying
- Status: verified (2026-10-18, owner's phone: everything from sprint 2 works). Fixed (2026-10-15, phase S5): each exercise keeps its own rest time, stored in the database. Idle −/+ on the timer saves it; running −/+ is one-off. Edit exercise has a Rest time row with "Use default rest time" (EX-14, TIMER-3').
- Spec impact: TIMER-1, TIMER-3, TIMER-4 change ("never change the default" becomes "saved per exercise"). Needs a database change (a rest time on each exercise, schema v2 migration) and an optional field in the backup (additive, so `schemaVersion` stays 1, but EXPORT_FORMAT.md needs updating by the owner). The timer stays app-global: one countdown at a time.

## 4. Weight unit per exercise
- Type: improvement
- Where: New / Edit exercise, and every place that shows or enters that exercise's weights (Log, History, Edit session, Graph, Home set rows)
- What: some equipment is labelled in lb and some in kg. Each exercise can use the Settings unit (default) or its own kg / lb. Its set rows, steppers, input and graph use that unit.
- Totals: Home's "lifted" tile, the share text and other totals across exercises stay in the Settings unit.
- How bad: annoying
- Status: verified (2026-10-18, owner's phone: everything from sprint 2 works). Fixed (2026-10-15, phase S5): New and Edit exercise have a Weight unit control (Settings, kg, lb). The exercise's unit is used for its steppers, typed input, set rows, History, Edit session, Graph, Home cards, Exercises list, Unfinished sheet, History (all) and share lines. Totals and body weight stay in the Settings unit (UNIT-10 to UNIT-12).
- Spec impact: UNIT-2 and UNIT-6 (one global unit) change. Weights stay stored in kg (UNIT-1 unchanged). Needs a database change (an optional unit on each exercise; can share the schema v2 migration with 3) and an optional backup field (same as 3). Edit exercise needs a new control (not wireframed). Open detail: should body weight (Tools > Weight) keep following the Settings unit? Assumed yes.

## 5. "+" button on Exercises partly under the Android navigation buttons
- Type: bug
- Where: Exercises (probably every screen with a floating "+" button)
- Steps: phone set to 3-button navigation, open Exercises
- Expected: the button sits above the navigation bar, with the wireframe's spacing
- Actual: part of the button is under the 3 virtual buttons
- How bad: annoying
- Status: verified (2026-10-18, owner's phone: everything from sprint 2 works). Fixed (2026-10-16, phase S1): the + button sits 28 dp above the safe area. Reproduced and covered by `test/app/navigation_bar_insets_test.dart`.
- Cause (shared with 6): `AppScaffold` always gives the Scaffold a bottom bar (the empty slot reserved for a future banner). Flutter then hands the bottom system inset to that bar instead of the body, and the empty slot ignores it. The + button is positioned from the screen bottom for the same reason.
- Test: `test/app/navigation_bar_insets_test.dart` (skipped until fixed).

## 6. End of lists can't be reached
- Type: bug
- Where: History (all) opened from a Calendar day; probably all long lists
- Steps: 3-button navigation, open a day with several exercises, scroll to the end
- Expected: the last card scrolls fully into view, with space below it
- Actual: the last card is partly hidden and can't be scrolled into view
- How bad: annoying
- Status: verified (2026-10-18, owner's phone: everything from sprint 2 works). Fixed (2026-10-16, phase S1): every list ends at the navigation bar, not under it (same fix and tests as 5).

## 7. Ongoing notification while the rest timer runs
- Type: improvement
- Where: notification shade
- What: whenever a rest timer is running (app open or not), a notification shows the live countdown. It disappears when the timer is paused, reset or finished; the existing "rest is over" alert stays.
- How bad: annoying
- Status: verified (2026-10-18, owner's phone: everything from sprint 2 works). Fixed (2026-10-15, phase S6): while the rest timer runs, a silent notification "Rest · {exercise}" counts down in the shade, whether the app is open or not. It is updated on −/+, removed on pause, reset, Finish exercise and at zero (also if the app was closed), and the "Rest is over" alert is unchanged (TIMER-12). Checked on the emulator.
- Spec impact: extends TIMER-6. Can be done without new permissions (notifications are already asked for). Limitation: since Android 14, users can swipe ongoing notifications away. Making it truly un-dismissible needs a foreground service, which the Phase 7 spike rejected (Play review, 3-minute limit for the short type). Proposal: a normal ongoing notification, and accept that it can be swiped away.

## 8. Swipe between an exercise's Log / History / Graph tabs
- Type: improvement
- Where: an exercise screen, Log / History / Graph tabs
- What: swipe left/right to move to the neighbouring tab, as well as tapping the tab. Swiping between the main pages (Home, Tools, …) is out of scope for now (owner, 2026-10-15).
- How bad: annoying
- Status: verified (2026-10-18, owner's phone: everything from sprint 2 works). Fixed (2026-10-16, phase S3): swipe left/right between Log, History and Graph; on a scrollable chart a drag scrolls the chart, elsewhere it changes the tab (NAV-1, NAV-3).
- Notes for planning: a contained change (a page view under the existing tabs) that also fixes 12, because all three tabs stay alive side by side. The Graph tab's chart scrolls sideways when it has many points; a swipe on the chart should scroll the chart, and a swipe elsewhere should change the tab. Not wireframed.

## 9. A new session should follow the last session set by set
- Type: improvement
- Where: Log tab, the reps and weight steppers
- Steps: open Shrug (last session 12, 12, 10, 10 reps × 24 kg) and start a new session
- Expected: set 1 starts at 12 × 24 (last session's set 1), set 2 at 12 × 24, set 3 at 10 × 24, set 4 at 10 × 24
- Actual: every set starts from the last set of the last session (10 × 24) or of the current draft
- How bad: annoying
- Status: verified (2026-10-18, owner's phone: everything from sprint 2 works). Fixed (2026-10-16, phase S3): set k starts from the last session's set k; beyond that from the set just added; a changed value does not carry (LOG-3', LOG-3a). Shrug example covered by a test.
- Spec impact: changes LOG-3 / D21 (steppers start from the draft's last set, else the last finished set). Open detail, assumed: once the new session has more sets than the last one, the steppers follow the set just added.

## 10. Auto-start of the rest timer as a setting
- Type: improvement
- Where: Settings > Training; Log tab
- What: a setting to switch off "Add set starts the rest timer". Default on, which is today's behaviour.
- How bad: annoying
- Status: verified (2026-10-18, owner's phone: everything from sprint 2 works). Fixed (2026-10-16, phase S2): Settings > Training > "Start timer after each set" (on by default); with it off, Add set leaves the timer alone (TIMER-1', SET-9).
- Spec impact: TIMER-1 becomes conditional; new setting (SET rules); Settings has no wireframed control for it (a switch row next to Rest timer).

## 11. Timer shows 00:00 when opening an exercise
- Type: bug (visual)
- Where: Log tab, rest timer bar
- Steps: default rest set to 1:30; let a rest timer run to the end; open any exercise
- Expected: the bar shows the rest time (1:30)
- Actual: it shows 00:00, on that exercise and on every other, until Play is pressed; Play then correctly starts 1:30
- How bad: annoying
- Status: verified (2026-10-18, owner's phone: everything from sprint 2 works). Fixed (2026-10-16, phase S2): same fix as 2; an idle bar always shows the open exercise's rest time (TIMER-10).
- Same cause as 2 (the timer keeps a "done" state after reaching zero); fixing 2 fixes this.

## 12. Log tab loses its state when switching tabs
- Type: bug
- Where: an exercise, Log tab
- Steps: on Shrug's Log tab raise reps from 10 to 12 with +, open History, come back to Log
- Expected: reps still 12 (and anything else typed but not yet added)
- Actual: reps back to 10
- How bad: annoying
- Status: verified (2026-10-18, owner's phone: everything from sprint 2 works). Fixed (2026-10-16, phase S3): the three tabs stay alive; stepper values, notes, date/time and the Graph's metric and range survive switching (NAV-2).
- Cause: the exercise screen rebuilds the Log tab from scratch on every tab change, so values not yet added as a set are lost. Sets already added and the note are saved and survive. Fits with 8 (b): both keep the three tabs alive side by side.

## 13. Finish exercise should reset the rest timer
- Type: improvement
- Where: Log tab, Finish exercise
- What: tapping Finish exercise stops the rest timer and returns it to the rest time, ready for the next exercise.
- Actual today: the timer keeps running after Finish (2026-10-15, emulator: 01:41 at Finish, 01:25 on the next exercise). That follows TIMER-5 (the timer is app-global).
- How bad: annoying
- Status: verified (2026-10-18, owner's phone: everything from sprint 2 works). Fixed (2026-10-16, phase S2): Finish exercise stops the timer and returns it to idle; "Save as finished" from the Home sheet does not (TIMER-11).
- Spec impact: adds to TIMER-4/5. With 3 (rest time per exercise), "the rest time" means the next exercise's own value.

Sprint 3 additions (items 14 to 24, from the owner's phone testing 2026-10-16 to 2026-10-18 and the follow-up design discussion; merged from `docs/sprint3/TEST_NOTES_ADDITIONS.md` in phase T0).

## 14. Remove the share button on Home
- Type: improvement
- Where: Home, app bar
- What: delete the share icon; realistically it won't be used.
- How bad: cosmetic
- Status: fixed (2026-10-18, phase T1): Home's app bar has only the menu button and the title; the share button, the share text and `ShareService` are removed (`share_plus` stays for the export fallback).
- Spec impact: HOME-5 removed (SPEC_CHANGES A1).

## 15. The Log screen is cluttered vertically: move date and time into a modal
- Type: improvement
- Where: an exercise's Log tab, the date and time chips above the steppers
- What: the chips take too much height; after a few sets the list no longer fits. Make "Add set" narrower and put a button beside it that opens a date/time picker modal.
- How bad: annoying
- Status: fixed (2026-10-18, phase T2): no date/time chips on the Log tab; Add set shares its row with a date/time button that opens the Date and time modal (Date, Time, Reset to now, Cancel, Done). A changed time shows an accent dot and `THIS SESSION · dd/MM HH:mm`, and is kept with the draft. Six sets fit above the bottom bar at 390 x 844. Edit session keeps its chips.
- Spec impact: LOG-1' replaces the chips; new LOG-11, LOG-12; wireframes 7, 41, 42 (SPEC_CHANGES A2). Edit session keeps its chips.

## 16. Extra navigation swipes
- Type: improvement
- Where: whole app
- What (owner's words, paraphrased): two kinds of swipe exist: "hard right" (edge swipe, opens the menu) and "soft left/right" (the swipes between Log, History and Graph).
  - Main pages (Home, Exercises, Routines, ...): soft left/right moves between them.
  - Exercise page and Edit exercise: hard right goes back to all exercises (same as the back arrow when opened from elsewhere).
  - Tools > History: soft left/right moves the period by a week; hard right goes back to Tools.
  - Tools > Calendar: soft left/right changes the month; hard right goes back to Tools.
  - Tools > Weight: works exactly like an exercise page.
  - All future pages should follow the same behaviours.
- How bad: annoying
- Status: fixed (2026-10-18, phase T4; to be checked on the owner's phone with 3-button navigation). Main pages swipe in drawer order (Home, Exercises, Routines, Tools, Settings; Cardio joined between Exercises and Routines in T8), an edge swipe opens the menu there and goes back everywhere else (the same action as the back arrow or X), Weight's tabs swipe and keep their state, History (all) moves by a week and Calendar by a month. Every route declares its page type, so future pages (Statistics, Cardio) follow the same rules.
- Spec impact: NAV-10 to NAV-18 (SPEC_CHANGES A3). Statistics: soft swipes shift its window by its own length.

## 17. Show that a routine was done
- Type: improvement
- Where: Home (last workout) and the Calendar day card
- What: when a routine was finished, Home's last workout and the Calendar day card show the routine's name. Not as a badge: as a plain text line on Home (above the exercise cards, where the "Details" label would be) and the same text line in the Calendar card.
- How bad: annoying
- Status: fixed (2026-10-19, phase T6): Finish workout with at least one exercise done records the routine (name as it was, kept after a rename or delete). Home shows the line "▸ Routine  {name}" above the exercise cards in place of "DETAILS"; the Calendar day card shows the same line under the date. A workout outside a routine still shows "DETAILS".
- Spec impact: ROUT-16, HOME-2', CAL-4'; needs a stored record of finished routines (schema v3).

## 18. Finish workout dialog: the buttons are the wrong way round
- Type: improvement
- Where: Routine run, Finish workout dialog (shown after skipping an exercise)
- What: "Finish and update routine" looked like the primary button and "Finish, keep routine as it was" the secondary one. It should be the other way around.
- How bad: annoying
- Status: fixed (2026-10-18, phase T1): "Finish, keep routine as it was" is the filled primary button on top, "Finish and update routine" the outlined one below, then "Keep training" (ROUT-9'). When nothing was done, keep is the only button and is primary.
- Spec impact: ROUT-9' (SPEC_CHANGES A5); wireframe 34.

## 19. Switch the weight unit while adding a set
- Type: improvement (the owner described the problem, not the solution)
- Where: Log tab, Weight input
- What: with the app set to kg, a user meets equipment that is only in lb. They should be able to switch to lb quickly while adding a set, type the value in lb and let the app convert.
- How bad: annoying
- Status: fixed (2026-10-18, phase T2): the Weight card has a `kg | lb` switch. Choosing a unit sets the exercise's own unit (History, Graph and the rest follow) and the number shown converts (88 lb ↔ 39.92 kg); stored kg and the Settings unit are unchanged.
- Spec impact: UNIT-13 (SPEC_CHANGES A6): a `kg | lb` switch on the Weight card that sets the exercise's unit and converts the number shown.

## 20. Streaks
- Type: improvement (new feature)
- Where: Statistics and a Home banner
- What: weeks in a row with at least N workouts, N = 1 for now. Shown in Statistics and as a banner after the first exercise of a week. The banner floats at the bottom of the screen and disappears by itself after 5 seconds.
- How bad: n/a
- Status: fixed (2026-10-19, phase T7; the banner timing to be checked on the owner's phone): a week counts with at least 1 workout (weeks follow "Week starts on"); the current week cannot break a streak until it ends. Statistics shows the current and best streak. Finishing the first exercise of a week that continues a streak of 2 weeks or more shows "{n}-week streak" as a floating card at the bottom of Home; it disappears after 5 seconds or on a tap, once per week.
- Spec impact: STREAK-1 to STREAK-5 (SPEC_CHANGES A7).

## 21. New tool: Statistics
- Type: improvement (new feature)
- Where: Tools
- What: most trained exercises and categories, workouts per week and month (chart), totals (workouts, sets, reps, volume), and the streak.
- How bad: n/a
- Status: fixed (2026-10-19, phase T7): Tools > Statistics with range chips (4 weeks, 3 months, 12 months, All time), earlier/later buttons and soft swipes, the streak card, totals (workouts, sets, reps, lifted), workouts per week, month or year, and Most trained by exercise or category.
- Spec impact: STATS-1 to STATS-7 (SPEC_CHANGES A8); wireframe 39.

## 22. Discard a routine that was started by accident
- Type: improvement
- Where: Routine run
- What: there should be a way to discard a routine workout started by mistake. Allowed only while nothing has been logged in it.
- How bad: annoying
- Status: fixed (2026-10-19, phase T6): while nothing in the run is done and no run exercise has unfinished sets, the run screen's bottom button is "Discard workout" with the note; it asks first, deletes the run only (no record, routine unchanged) and opens Routines. Adding a set or finishing an exercise turns it into "Finish workout" by itself.
- Spec impact: ROUT-17 (SPEC_CHANGES A9); wireframe 43.

## 23. The Categories page is overkill and the category chips are clumsy
- Type: improvement
- Where: Categories page, Exercises (category chips), New exercise
- What: the Categories page only lists categories and adds new ones, so it is overkill as a menu item. On Exercises, choosing the last of 8 categories needs a lot of horizontal scrolling. Idea (owner): remove the page; a single filter button with a sheet for choosing; creating a category stays in New exercise; renaming moves into New exercise; hiding moves into Settings. Renaming and hiding are rare.
- How bad: annoying
- Status: fixed (2026-10-18, phase T3): the Categories page and its drawer item are gone. Exercises has one filter pill with a sheet (every category reachable in two taps, no horizontal scrolling); "+ New" and a Rename mode are in New and Edit exercise; Settings > Categories shows or hides each category. Hidden items lists exercises only.
- Spec impact: CAT-1 to CAT-6 (SPEC_CHANGES A10); wireframes 3, 4, 26, 28, 48 to 52; the Categories page, its empty state and the Edit category sheet are removed.

## 24. Cardio should be its own menu point
- Type: improvement (design change to the cardio plan)
- Where: menu, Exercises, cardio design
- What: cardio is clearly distinct from other exercises, so it should have its own menu item and not be part of Exercises. It has no categories, counts everywhere (Home, History, Calendar, Statistics, streaks) and can be part of routines.
- How bad: n/a
- Status: fixed (2026-10-19, phase T8; the Log screen and the edge swipe to be checked on the owner's phone): Cardio has its own drawer item between Exercises and Routines and its own list (last session's time and duration). New cardio activity picks Duration plus any of the six presets and custom fields (name, unit, step). An activity's page has Log (Duration card, one card per field, notes, Finish exercise and the date/time button), History (label/value rows, Edit session) and Graph (Duration plus each field). Fields can be turned off (values kept) and on again in Edit cardio activity. Cardio never appears in Exercises; it counts on Home, in History (all), Calendar, Statistics and streaks, and can be part of a routine. T9 (2026-10-19): the Graph's chart now has wireframe 29's size, and in light mode the selected field chips, the custom field chip and Finish exercise have a visible (olive) outline; on-device cardio path added to the integration tests.
- Spec impact: CARDIO-1 to CARDIO-15 (SPEC_CHANGES section B); wireframes 45 to 47 and 29, 30; menu and swipe order change.

Sprint 4 additions (items 25 to 34, from the owner's notes after sprint 3; merged from `docs/sprint4/TEST_NOTES_ADDITIONS.md` in phase U0). The handoff gives no severity for them, so "How bad" is left out. Items 14 to 24 stay `fixed` until the owner's phone checks of sprint 3 are reported. New findings from that phone testing continue from **#35**.

## 25. Default category on New exercise
- Type: improvement
- Where: Exercises (category filter) and New exercise
- What: when I add a new exercise and a category is already chosen in the list, the new exercise should have that category as default. Example: I pick Abs, the exercise I want is not in the list, I tap Add and want Abs preselected.
- Status: verified (2026-10-29, owner's phone: the sprint 4 checks are clean; swipes that sometimes feel clumsy are item 40). Fixed (2026-10-26, phase U1): New exercise opened with the + on Exercises preselects the category chosen in the filter; from All, or if that category was hidden meanwhile, it stays None.
- Spec impact: FIX-25; wireframes 58, 4.

## 26. Settings should not be reachable by swiping
- Type: improvement
- Where: main pages, Settings
- What: Settings should not be reachable by swiping.
- Status: verified (2026-10-29, owner's phone: the sprint 4 checks are clean; swipes that sometimes feel clumsy are item 40). Fixed (phase U5)
- Spec impact: FIX-26, NAV-19, NAV-26.

## 27. Show that swiping between pages exists
- Type: improvement
- Where: main pages
- What: something should show that you can navigate by swiping, not only with the menu.
- Status: verified (2026-10-29, owner's phone: the sprint 4 checks are clean; swipes that sometimes feel clumsy are item 40). Fixed (the page bar in phase U5; the swipe hint H4 in phase U9)
- Spec impact: FIX-27, NAV-23 (page bar), HINT-4 and the swipe hint H4; wireframes 54, 66.

## 28. Round kg to lb conversions
- Type: improvement
- Where: every place that shows a weight converted between kg and lb (the Log screen's Weight card and `kg | lb` switch first)
- What: kg to lb conversions should be rounded. 8 kg should not become 17.64 lb.
- Status: verified (2026-10-29, owner's phone: the sprint 4 checks are clean; swipes that sometimes feel clumsy are item 40). Fixed (phase U2)
- Spec impact: FIX-28 (one decimal for conversions; the stored value is not changed); wireframe 7.

## 29. Suggestion from the original measurement
- Type: improvement
- Where: Log tab, the reps and weight steppers
- What: the suggestion should be taken from the last record with the same original measurement.
- Status: verified (2026-10-29, owner's phone: the sprint 4 checks are clean; swipes that sometimes feel clumsy are item 40). Fixed (phase U2)
- Spec impact: FIX-29 (prefill from the last record's original number and unit, converted and rounded as FIX-28); check 1 of phase U0.

## 30. A Cardio choice in the add-to-routine picker
- Type: improvement
- Where: Edit routine, "+ Add exercises" picker
- What: when adding exercises to a routine there should be a category for cardio. Today I pick All and scroll to the bottom.
- Status: verified (2026-10-29, owner's phone: the sprint 4 checks are clean; swipes that sometimes feel clumsy are item 40). Fixed (phase U4)
- Spec impact: FIX-30 (built-in Cardio chip; no user category may be named "Cardio"); wireframes 55, 56.

## 31. The streak as a permanent badge
- Type: improvement
- Where: Statistics, the main pages' header
- What: move the streak out of Statistics into a clickable permanent badge at the top of the screen.
- Status: verified (2026-10-29, owner's phone: the sprint 4 checks are clean; swipes that sometimes feel clumsy are item 40). Fixed (2026-10-26, phase U6): the header pill "N week streak" on the five main pages opens the streak sheet (current, best, last 12 weeks); the Statistics card and the Home banner are gone.
- Spec impact: FIX-31, STREAK-10 to STREAK-16 (header pill and sheet; the Statistics card and the Home banner are removed); wireframes 1, 40.

## 32. Tools order
- Type: improvement
- Where: Tools
- What: Tools order: Calendar, Weight, Statistics, History, Import / Export.
- Status: verified (2026-10-29, owner's phone: the sprint 4 checks are clean; swipes that sometimes feel clumsy are item 40). Fixed (2026-10-26, phase U1): Tools reads Calendar, Weight, Statistics, History, Import / Export.
- Spec impact: FIX-32; wireframe 6.

## 33. Edit a set before finishing the exercise
- Type: improvement
- Where: Log tab, "This session" list
- What: there should be a way to edit a set before adding the whole exercise, with an edit icon beside the delete X.
- Status: verified (2026-10-29, owner's phone: the sprint 4 checks are clean; swipes that sometimes feel clumsy are item 40). Fixed (2026-10-26, phase U3): each set of the unfinished exercise has a pencil beside the X; it loads the set into the steppers, Add set reads "Save set N" and Cancel replaces the date button.
- Spec impact: FIX-33; wireframe 57.

## 34. Static header and + button
- Type: improvement
- Where: main pages (Home, Exercises, Cardio, Routines, Tools)
- What: the top part of the screen (menu button, title, badge) should not move when swiping between pages, only the text should change. The + button is in the same place on several pages and should not move either.
- Status: verified (2026-10-29, owner's phone: the sprint 4 checks are clean; swipes that sometimes feel clumsy are item 40). Fixed (phase U5)
- Spec impact: FIX-34, NAV-21 to NAV-24; wireframe 54.

## 35. Cardio search
- Type: improvement
- Where: Cardio (list)
- What: Cardio should have a search line too, exactly like Exercises.
- Status: fixed (2026-10-30, phase V1): Cardio has the Exercises search line ("Search cardio", 48 dp, magnifier), filtering by name; no category picker; the empty page has none.
- Spec impact: FIX-35; wireframes 45, 54.

## 36. Search and category picker on one line
- Type: improvement
- Where: Exercises
- What: the search bar and the category picker could sit on the same line next to each other.
- Status: fixed (2026-10-30, phase V1): search and the category pill (filter mark, "All" or the category, chevron) share one row; the pill is capped so search stays at least 190 dp wide and a long name is cut inside the pill.
- Spec impact: FIX-36; wireframes 3, 54, 80.

## 37. The swipe indicator lights two pages
- Type: bug
- Where: page bar on the five main pages
- What: the swipe indicator at the top is not smooth. When swiping for about a second it shows two pages lit at once. Strictly one should be lit, the page that is most on screen.
- Status: fixed (2026-10-30, phase V1): exactly one segment is lit, the page most on screen, switching at the halfway point (`PagerRules.litPage`); the title, the page-bar label and the + follow the same rule.
- Spec impact: FIX-37 (replaces the half-lit segments of NAV-23); wireframe 54.

## 38. Streak flame bigger and centred
- Type: improvement
- Where: streak sheet (and the header pill)
- What: the icon in the streak widget (green with a flame) should be reworked: the flame bigger and centred.
- Status: fixed (2026-10-30, phase V3): the sheet's flame block is 52 dp (radius 16) with a centred flame about 30 dp tall; the header pill draws the same centred flame.
- Spec impact: FIX-38; wireframe 40.

## 39. Perfect streak effect
- Type: improvement
- Where: streak sheet
- What: when the 12 of 12 weeks are all trained (a perfect score) the streak widget should have an extra effect. The owner chose option B (ring and sparkles).
- Status: fixed (2026-10-30, phase V3): with a workout in all 12 weeks (this week included) the sheet shows option B: double ring, seven sparkles, star, accent "12 of 12"; the dots fill in order and the ring pulses once per opening (no animation with reduced motion).
- Spec impact: FIX-39; wireframe 83.

## 40. Swipes feel clumsy sometimes
- Type: bug
- Where: swipes (not yet narrowed down)
- What: swipes feel clumsy sometimes. Low priority, to be checked later.
- How bad: annoying
- Status: parked (sprint 5, D107: no threshold changes this sprint; the owner rechecks it in phase V8 and records the page, the direction and what the finger was doing, Q45); sprint 6: still parked, no threshold changes, the owner rechecks it in phase W8, S6-Q5; sprint 7: still parked, no threshold changes, the owner rechecks it in phase X7, S7-Q5 (Q73); sprint 8: still parked, no threshold changes, the owner rechecks it in phase Y8 (FIX-40); Y8 (2026-12-04): no gesture code changed; the owner's recheck on the 0.8.0 build is still to come; sprint 9: still parked, no threshold changes, the owner rechecks it in phase Z8 (FIX-40); Z8 (2026-12-24): no gesture code changed; the owner's recheck on the 0.9.0 build is still to come
- Spec impact: FIX-40.

Sprint 6: items 41 to 49 come from the owner's Google Play closed test and a tester's report (added in phase W0 from `docs/sprint6/TEST_NOTES_ADDITIONS.md`). New findings continue from #50.

## 41. The extra line above the ad
- Type: improvement
- Where: banner slot (every screen with the ad)
- What: remove the extra line above the ad from most of the app. Keep it on the exercise and cardio logging screens, without the text.
- How bad: cosmetic
- Status: fixed (2026-11-02, phase W1): the separator text is gone everywhere; the 24 dp gap is empty except below the Log tab's panel (exercise and cardio), which keeps a plain 1 px line (Q64 proposal); the corner badge reads "Sample ad"; the + keeps its place.; retested (2026-11-02, phase W8): emulator, Home has the empty 24 dp gap, Log the 1 dp `border2` line inside the panel's 20 dp padding (board 75); captures 75, 76, 79 to 81 in all six palettes.
- Spec impact: FIX-41 (a to d), amends ADS-6 and ADS-8; boards 75, 76, 79 to 81; phase W1.

## 42. Perfect streak sparkles should move
- Type: improvement
- Where: streak sheet, perfect state
- What: in the perfect streak, the little stars just stand there. They should move: twinkle and slowly drift, only while the sheet is open.
- How bad: cosmetic
- Status: fixed (2026-11-02, phase W7): the seven sparkles twinkle (scale 1 to 0.6, opacity 1 to 0.5) on their own 1.4 to 2.6 s periods and drift round a loop of up to 6 dp, from the end of the opening until the sheet closes; a ticker, so no frames while the sheet is covered or the app is in the background; reduced motion keeps them still (screen 99).; retested (2026-11-02, phase W8): emulator, the open perfect sheet's sparkle area (y 597 to 730 dp) changes between frames 0.5 s apart; capture 99 frames in all six palettes.
- Spec impact: FIX-42, ANIM-4; storyboard 99; phase W7.

## 43. Privacy policy on GitHub Pages
- Type: improvement
- Where: Settings > About, Play Console
- What: move the privacy policy to GitHub Pages.
- How bad: annoying
- Status: fixed (2026-11-02, phase W1): `AppInfo.privacyPolicyUrl` is `https://kaselyakbence.github.io/<repo-name>/privacy`; `<repo-name>` waits for the owner's repository name (Q66). About still opens it.; retested (2026-11-02, phase W8): About still opens `AppInfo.privacyPolicyUrl`, but the URL still holds the literal `<repo-name>` (Q66 open), so the page it links to does not exist yet. Partly fixed until the owner gives the repository name.; fixed (2026-11-03): the policy is live at `https://kaselyakbence.github.io/workout-tracker-privacy/privacy` (repository `workout-tracker-privacy`) and `AppInfo.privacyPolicyUrl` points there from 0.6.0 (2); to be checked from About on the phone.
- Spec impact: FIX-43, PRIV-5, PRIV-6; phase W1.

## 44. Finish animations
- Type: improvement
- Where: Log (finish exercise), routine run
- What: when I finish an exercise there should be a small animation: a streak running around the edge of the screen. Finishing a routine gets a bigger version.
- How bad: cosmetic
- Status: fixed (2026-11-02, phase W6): finishing an exercise runs one 800 ms streak clockwise around the content edge with a haptic tick; finishing the last exercise of a routine runs two thicker laps, an edge glow, a check that pops and "<routine> done", with a double haptic. Both stop above the ad strip, never block input or Back, and follow reduced motion (a 200 ms outline flash; the check and name fading in).; retested (2026-11-02, phase W8): emulator screen recording, the streak starts at the top right corner and runs down the right edge; the debug build stalls on Home's first build, so the full run is the owner's phone check (release); captures 97 and 98 frames in all six palettes.
- Spec impact: FIX-44, ANIM-1, ANIM-2; storyboards 97, 98; phase W6.

## 45. Remove ads above the line
- Type: improvement
- Where: menu
- What: the Remove ads button should sit right on top of the line above Settings (Settings, line, Remove ads, reading from the bottom up).
- How bad: cosmetic
- Status: fixed (2026-11-02, phase W1): menu order is the pages, Remove ads, the line, Settings (RM-6).; retested (2026-11-02, phase W8): emulator, menu reads the pages, Remove ads, the line, Settings; `sprint6_a11y_test.dart` checks the order and the row's tap action in all six palettes.
- Spec impact: FIX-45, RM-6 (amends RM-1); boards 85, 86; phase W1.

## 46. The banner over the side menu
- Type: bug
- Where: menu with ads on
- What: the ad banner should not display over the side menu.
- How bad: annoying
- Status: fixed (2026-11-02, phase W1): the banner hides while the menu is open (`BannerRules.visible(menuOpen:)`, ADS-14); the menu uses the full height.; retested (2026-11-02, phase W8): emulator, no banner while the menu is open and the menu uses the full height.
- Spec impact: FIX-46, ADS-14 (amends ADS-10); boards 2, 85; phase W1.

## 47. Remove Replay tutorial
- Type: improvement
- Where: Settings
- What: remove Replay tutorial from Settings for now.
- How bad: cosmetic
- Status: fixed (2026-11-02, phase W1): the HELP card with Replay tutorial shows only in debug builds (`replayTutorialEnabledProvider`, default `kDebugMode`).; retested (2026-11-02, phase W8): `replayTutorialEnabledProvider` is `kDebugMode`, so the release build has no HELP card; the release APK was built (no new permission).
- Spec impact: FIX-47 (amends RUN-8): release builds have no Help card, debug builds keep the entry; board 13; phase W1.

## 48. More animations
- Type: improvement
- Where: whole app
- What: more animations for a smoother feel: theme fade, a new set sliding in, switches and buttons, a smoother title change, rows collapsing (not the streak pill bump).
- How bad: cosmetic
- Status: fixed (2026-11-02, phase W7): a new set slides in from the right (220 ms) and its numbers tick in (150 ms); the switch knob and the segment highlight slide (150 ms); buttons press in to 0.97 (100 ms); the page title truly cross-fades (220 ms); a deleted set collapses (220 ms). The theme fade was W3 (ANIM-5). No pill bump. All from `lib/core/motion.dart`, all still with reduced motion.; retested (2026-11-02, phase W8): captures of the W7 motion frames in all six palettes; the owner judges the feel on the phone.
- Spec impact: FIX-48, ANIM-5 to ANIM-10; phase W7.

## 49. The mock banner grows
- Type: bug
- Where: banner slot (Home, Cardio)
- What: a tester saw the mock banner ad grow in size, now and then, after closing and reopening the app. It could not be reproduced. The agent should check. Screenshots: about 85 dp tall on Home and about 47 dp on Cardio, a minute apart.
- How bad: annoying
- Status: fixed (2026-11-02, phase W1): cause: every app start (a new Flutter engine after system Back on Home or a swipe from Recents) drew a new random height from 50, 56, 90 dp (W0 check 3). The mock is now always 56 dp unless a debug scenario forces 50 or 90 (ADS-15); the creative is centred at any height (it was top-aligned) and moves right of the badge on short slots (ADS-16); tests cover ten page changes and a resume.; retested (2026-11-02, phase W8): emulator, five cold starts (force stop, Home and Cardio alternately) all drew a 56.0 dp banner.
- Spec impact: FIX-49, ADS-15 to ADS-17 (amends ADS-4); phase W1. Cause found in W0 (DECISIONS, W0 check 3).

Sprint 7: items 50 to 57 come from the owner's closed test and use of the app (added in phase X0 from `docs/sprint7/TEST_NOTES_ADDITIONS.md`). Item 40 is still parked. Sprint 7 also builds personal records (PR-1 to PR-14) and streak reminders (REM-1 to REM-12), which are not test notes. New findings continue from #58.

## 50. Ads on by default
- Type: improvement
- Where: banner slot, Remove ads (menu)
- What: make ads display by default. The ads were off (Remove ads on) at launch. Flip it around.
- How bad: annoying
- Status: fixed (2026-11-07, phase X1): the switch already defaulted to "ads on" (a missing `adsRemoved` key reads as off, and only the menu switch writes it, X0 check 1), so no reset; what testers saw was the release mock refusing about one request in five, which then waited 30 s and a screen change. The mock now always fills unless a debug scenario asks otherwise (`fill=random`/`never`), a banner arrives in 0.4 to 1 s, and a test pins the first request as the first run ends (ADS-18).
- Retest (2026-11-07, phase X7): `banner_slot_test.dart` (the first request as the first run ends, the mock always fills) and `ads_test.dart` (ADS-18 default) pass; captures 75, 76, 79 to 81, 102 to 109 show the sample banner in all eight palettes.
- Spec impact: FIX-50, ADS-18 (amends ADS-4, ADS-7, RM-2); phase X1.

## 51. The stripe above the ad
- Type: improvement
- Where: banner slot (every screen with the ad)
- What: remove the stripe above the ad in general. Keep a separator line only on screens with an action button at the bottom: the exercise and cardio pages, the running routine page and the weight entry page, plus the other bottom-action screens agreed (Add to routine, new and edit forms, the unfinished exercise screen, Import / Export).
- How bad: cosmetic
- Status: fixed (2026-11-07, phase X1): the ad sits right under the content with no gap and no line; the + is 28 dp above it (84 dp from the bottom with a 56 dp banner). A "has bottom action" flag per route in the placement list (`BannerPlacement.bottomAction`) decides the 24 dp gap with a plain line: the exercise and cardio pages, the routine in progress, the weight page, Edit exercise and Edit cardio activity, New and Edit routine, Edit session and Edit measurement; their panel (and Save entry) drops its bottom padding. Bottom sheets keep at least 24 dp of bottom padding (ADS-19, Q77).
- Retest (2026-11-07, phase X7): `banner_slot_test.dart` (no gap or line on plain screens, the + 28 dp above the ad, the Log panel without bottom padding, the edit and weight panels) and the ADS-19 placement test pass; captures 102 (run) and 103 (weight) show the gap and line, 106 and 109 (Records with ads) show none, in all eight palettes and with the 90 dp banner.
- Spec impact: FIX-51, ADS-19 (amends FIX-41, ADS-6, ADS-8, ADS-9); boards 75, 76, 79 to 81, 102, 103; phase X1.

## 52. A new set restarts the rest timer
- Type: bug
- Where: Log tab, rest timer
- What: when a rest timer is already running and I add a new set in the same exercise, it must not reset the clock and start again.
- How bad: annoying
- Status: fixed (2026-11-07, phase X1): Add set now starts the rest timer only when it is idle or at zero; a running timer, or a paused one with time left, is left alone (`RestTimerState.afterSet`). Reset, play and Finish exercise are unchanged. Unit and widget tests cover running, paused, zero and idle (TIMER-1 (sprint 7)).
- Retest (2026-11-07, phase X7): `rest_timer_test.dart` (afterSet: running, paused, zero, idle) and `rest_timer_s2_test.dart` ("running: the next set leaves it alone", "paused: the next set keeps it paused") pass.
- Spec impact: FIX-52, TIMER-1 (sprint 7) (a new rule reusing the ID TIMER-1, Q68); phase X1.

## 53. Going back to a finished exercise in a routine
- Type: improvement
- Where: routine in progress
- What: in a running routine, if I click Finish exercise by accident, there should be a way back to that exercise. The owner's idea: change the skip button to an edit one. Decided: a pencil on done exercises that reopens the exercise as a draft.
- How bad: annoying
- Status: fixed (2026-11-07, phase X3): on the routine in progress a done exercise shows a pencil (44 dp) in place of the chevron; it reopens the latest session finished in the run as a draft with its sets and opens its Log. The card goes back to "In progress", the progress and "N of M done" drop, and Finish exercise plays the animation again. If the exercise already has a new draft, the pencil opens that one (Q78a). To do items keep Swap and Skip; after Finish workout there is no run, so no pencil.
- Retest (2026-11-07, phase X7): `routines_test.dart` (the pencil on done items, Swap and Skip on to-do items, an existing draft opened, cardio reopened with its duration, no pencil after Finish workout) and the eight-palette a11y test of the pencil pass; captures 34, 34c, 34d in all eight palettes.
- Spec impact: FIX-53, RUN-13 to RUN-17; boards 34, 102; phase X3.

## 54. The app icon colours
- Type: bug
- Where: launcher icon
- What: the app icons still use the dark-mode colours. They should be the light-mode primaries.
- How bad: cosmetic
- Status: fixed (2026-11-07, phase X2): the Cobalt, Blush and Forest icons are the light-mode primaries (#2457E6, #D6336C, #1B6B47) with a white barbell; a fourth alias, Neon, is the original lime icon (#C8F25C) with the dark glyph (#0E0F11). Adaptive backgrounds and foregrounds recoloured, the 20 legacy PNGs regenerated by `scripts/launcher_icons.py`; the icon still follows the theme, never the Mode.
- Retest (2026-11-07, phase X7): `launcher_icons_test.dart` (one alias per theme, Cobalt alone enabled, Kotlin list equal to `AppIconRules.aliasFor`, tile and glyph colours) and `app_icon_test.dart` pass. The icon on a home screen is the owner's device check.
- Spec impact: FIX-54, ICON-9, ICON-10 (replace ICON-2's colours); board 95; phase X2.

## 55. The theme picker in Settings is too big
- Type: improvement
- Where: Settings, Appearance
- What: the theme and mode picker in Settings takes too much space. Use the compact picker.
- How bad: cosmetic
- Status: fixed (2026-11-07, phase X1): Settings > Appearance is one compact card (board 100): the Theme row with the selected name at the right, one tile per theme (swatch, name, ring and check on the selected one), a divider, then the Mode row with "Follows your phone" when System is on, and the Light, Dark, System switch. About 257 dp tall instead of about 400. Three tiles until Neon arrives in X2 (THEME-13).
- Retest (2026-11-07, phase X7): `settings_screen_test.dart` (the compact card) and sprint 6's eight-palette a11y test of the theme tiles pass; captures 100, 100b, 100c, 101 in all eight palettes, at 360 and 412 dp and at 1.3x.
- Spec impact: FIX-55, THEME-13 (amends THEME-7); boards 100, 101; phase X1.

## 56. Neon as a fourth theme
- Type: improvement
- Where: themes (Settings, first run, icons)
- What: add the original neon look as a fourth theme.
- How bad: cosmetic
- Status: fixed (2026-11-07, phase X2): Neon is the fourth theme (Cobalt, Blush, Forest, Neon) in Settings and in the first run, light and dark. Neon dark is the original lime look; in Neon light lime is a fill only and marks, lines and outlines use `primaryText` (#59780A) through a derived `mark` colour (THEME-15). The first-run Look step is tightened to fit four cards (board 87). The contrast test covers all eight palettes and the mark rule.
- Retest (2026-11-07, phase X7): `app_tokens_test.dart` and `contrast_test.dart` (eight palettes, the mark rule) pass; the Neon light captures show lime only as a fill and `primaryText` on trophies, RECORD marks, rings and outlines.
- Spec impact: FIX-56, THEME-14 to THEME-16, LIGHT-4; boards 87, 88, 95, 101; phase X2.

## 57. Plank in the Bodyweight pack
- Type: question
- Where: presets (Bodyweight pack)
- What: check that Plank is gone from the Bodyweight preset pack.
- How bad: cosmetic
- Status: fixed (2026-11-07, phase X1): confirmed that Plank is not in the Bodyweight pack: 7 exercises, all Reps only (Push-Up, Pull-Up, Chin-Up, Dip, Bodyweight Squat, Lunge, Sit-Up). A test now pins it (PRE-17). Installs that loaded the pack earlier keep what they have (PRE-16).
- Retest (2026-11-07, phase X7): `presets_test.dart` ("Bodyweight has no Plank: 7 exercises, all Reps only (PRE-17)") passes.
- Spec impact: FIX-57, PRE-17; phase X1.

Sprint 8: item 58 comes from the owner's use of version 0.7.0 (added in phase Y0 from `docs/sprint8/TEST_NOTES_ADDITIONS.md`). Item 40 is still parked. Sprint 8 also builds unusual-value warnings (WARN-1 to WARN-10), timed exercises with a stopwatch (TIME-1 to TIME-14 (sprint 8), PR-15 to PR-17, PRE-18, PRE-19), the typed-time pop-up (POP-1 to POP-5), cardio intervals (INT-1 to INT-12) and supersets (SSET-1 to SSET-10), which are not test notes. New findings continue from #59.

## 58. Home's last workout shows only the late-saved exercise
- Type: bug
- Where: Home ("YOU LAST WORKED OUT")
- What: the last exercise of my Pull routine was saved late from a draft. History and the Calendar show the whole workout (7 exercises, 24 sets), but Home's "last workout" shows only the late exercise: 1 exercise, 0 sets. I want the late exercise to belong to its routine. Investigate the reason first and report before any fix.
- How bad: annoying (not stated in the note; assumed in phase Y0)
- Status: fixed (2026-12-04, phase Y2): a session now stores the routine run it was started from (schema v4, `entries.run_id`, kept however late the draft is saved; the completion stores the same id). Home, the streak, Statistics and the reminders merge workouts that share a run; Home's routine line and the Calendar's routine label follow the link. With the reproduction data Home shows Routine Pull, 7 exercises and 24 sets in History's order, and the streak counts one workout (`test/data/home_last_workout_test.dart`). Sessions with no run group by time as before (HOME-5). The migration also links past routine workouts (the sessions of the routine's exercises finished inside each completion's window), so your own 30 Nov workout is joined too. Earlier: investigating (2026-12-03, phase Y1): Home groups finished entries by `performedAt` (the session start) with a 4-hour gap, but finds its routine line by `finishedAt` inside the run's window; Incline walking was stamped 19:28, more than 4 hours after 14:58, so it forms a workout of its own. Report sent to the owner; the fix waits for Q83 (phase Y2).
- Retest (2026-12-04, phase Y8): `test/data/home_last_workout_test.dart` passes on the reproduction data (Home 7 exercises and 24 sets with "Pull", in History's order; the Calendar's 30 Nov reads 7 exercises, 24 sets and Pull; the streak and Statistics count one workout; the same when the run ends by expiry, when the draft is saved two days later without reopening the run, and 9 hours later), with `routines_test.dart` (the link stored on the sessions and the completion), `migration_v4_test.dart` (past routine workouts relinked) and `backup_v4_test.dart`. The captures `01s8-home-latesave` and `01s8b-home-latesave-end` (profile `homeLateSave`) show the whole Pull workout on Home in all eight palettes. Still needs the owner's check on the phone after the upload: the 30 Nov Pull workout on Home after the upgrade.
- Spec impact: FIX-58, HOME-1 to HOME-5 (sprint 8); phase Y1 (investigate and report, status `investigating`), phase Y2 (the fix after the owner approves). Reproduction data: `docs/WIREFRAME_SAMPLE_DATA.md`, sprint 8 appendix, section 1.

Sprint 9: items 59, 61 and 62 come from the owner's use of the app in December 2026, item 60 was seen in the owner's Statistics screenshot while planning (added in phase Z0 from `docs/sprint9/TEST_NOTES_ADDITIONS.md`). Item 40 is still parked. Sprint 9 also builds the rating and the Finished Routine page (RATE-1 to RATE-13), several workouts on one day (CAL-6 to CAL-10, HOME-14 to HOME-18), running items on top (LIVE-1 to LIVE-6), the stopwatch lead-in (TIME-15 to TIME-20) and the Weight graph (BODY-15 to BODY-23), which are not test notes. New findings continue from #63.

## 59. The Statistics switch is not filled
- Type: improvement
- Where: Statistics, Most trained
- What: the selected option of the Exercises and Categories switch looks silly, because the blue does not fill the area around it. It should fill it.
- How bad: cosmetic (not stated by the owner; assumed in `TEST_NOTES_ADDITIONS.md`)
- Status: fixed (2026-12-24, phase Z5): the selected option fills its whole half of the switch: two equal halves in a 36 dp box, each still 44 dp high to tap. The switch also stays beside "Most trained" on a 360 dp wide phone, where it used to drop under it.
- Retest (2026-12-24, phase Z8): the selected half is filled in every palette, at 360 dp and at 1.3x text (captures `193`, `193b`); `test/features/statistics_test.dart` measures the filled half against the box.
- Spec impact: FIX-59; board 193; phase Z5.

## 60. Chart dots sit under their value
- Type: bug
- Where: Statistics, Workouts per week; the exercise and cardio graphs use the same chart
- What: the dots sit under their value: 5 workouts looks like 4.7 and 1 looks like 0.7.
- How bad: cosmetic (not stated by the owner; assumed in `TEST_NOTES_ADDITIONS.md`)
- Status: fixed (2026-12-24, phase Z5): the centre of a dot is on its value in Statistics, the exercise graph and the cardio graph (and in the Weight graph until Z7 replaces it), also for 0. The chart has room for half a dot above the highest line and below the baseline, so nothing is cut off and a dot at 0 stays clear of the dates; the cards keep their height.
- Retest (2026-12-24, phase Z8): `test/features/statistics_test.dart` measures the drawn dots: their centre is on the value in Statistics, the exercise graph and the cardio graph, also for 0. The Weight graph is a line since Z7. Also fixed: in a chart that scrolls, the first and last date were cut in half.
- Spec impact: FIX-60; board 193; phase Z5.

## 61. A skipped-over exercise only comes back at the end
- Type: bug
- Where: routine in progress
- What: when a machine is taken I do the second exercise first. Then the app jumps to the third, and the first one never comes up naturally. It should come next, and finished exercises should go on top for today.
- How bad: annoying (not stated by the owner; assumed in `TEST_NOTES_ADDITIONS.md`)
- Status: fixed (2026-12-24, phase Z4): Finish exercise and Finish superset open the first exercise still to do, the same as NEXT UP, and the page of the running routine shows the finished ones on top in the order they were finished, then those to do, then the skipped ones. Only for today: the saved routine keeps its order.
- Retest (2026-12-24, phase Z8): starting with the second exercise and finishing it opens the first one (`test/features/run_order_test.dart`, `test/domain/run_order_test.dart`). Also fixed: a skipped exercise that you log anyway is no longer listed as skipped (A190).
- Spec impact: FIX-61, ROUT-18 to ROUT-22; boards 194, 195; phase Z4.

## 62. Measurements must be added again on every weight entry
- Type: improvement
- Where: Weight, Log
- What: only Weight and Body fat are always there. I have to add the rest every time. Only Weight should be compulsory, and the usual ones should come from my previous entries.
- How bad: annoying (not stated by the owner; assumed in `TEST_NOTES_ADDITIONS.md`)
- Status: fixed (2026-12-24, phase Z6): every measurement is a card with − and +, two to a row, and only Weight must be there. A new entry opens with what was saved in any of the last 3 entries, your own measurements included; the rest are chips. A card starts at "–" with "Last 42.1" under it, which one tap fills in, and a card left at "–" is not saved (Body fat too). Edit entry uses the same cards.
- Retest (2026-12-24, phase Z8): `test/features/weight_cards_test.dart` and `test/domain/body_cards_test.dart` cover the last 3 entries, "Last", and that a card at "–" is not stored. Also fixed: an entry saved on a page left open since yesterday gets today's date.
- Spec impact: FIX-62, BODY-8 to BODY-14; boards 187 to 189, 192; phase Z6.

## 63. Text is cut at large font sizes on three older screens
- Type: bug
- Where: the Date and time pop-up; Edit session of a cardio activity; the "Best" box of the cardio graph
- What: found by the phase Z8 captures, not by the owner. At font size 1.3x the last digit of the date in the pop-up is cut, "55 floors" reads "55 floo…", and the column title "Duration" is shortened. On a 360 dp wide phone at 1.3x the duration in Edit session and "280 kcal" are cut too.
- How bad: cosmetic, only with a large font size
- Status: open (not part of sprint 9)
- Spec impact: none.
