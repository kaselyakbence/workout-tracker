# Test notes (owner's device testing)

One block per finding. Numbers are never reused. Types: bug / improvement / question. How bad: blocker / annoying / cosmetic. Status: open / confirmed / fixed / won't do.

Started 2026-10-13 on the owner's phone (3-button navigation), release build 0.1.0.

## 1. Home "+" button not needed
- Type: improvement
- Where: Home
- What: remove the floating "+" button. The drawer and the Exercises screen already lead to logging.
- How bad: cosmetic
- Status: fixed (2026-10-16, phase S1): Home has no + button; first-run Home unchanged. Owner's phone check pending.
- Spec impact: HOME-6 and wireframe 1 show the button; removing it changes both (owner decision). The first-run Home keeps its "Add your first exercise" / "Log an exercise" button.

## 2. Rest timer should reset after it finishes
- Type: improvement
- Where: Log screen, rest timer bar
- Steps: Add set, wait for the countdown to reach 00:00
- Expected: once the sound plays, the display goes straight back to the rest time (e.g. 01:45), ready for the next set
- Actual: it stays at 00:00 until Reset or the next Add set
- How bad: annoying
- Status: fixed (2026-10-16, phase S2): at zero the sound plays and the timer goes back to idle at once, showing the exercise's rest time (TIMER-9). Owner's phone check pending.
- Spec impact: adds to TIMER-4/6: reaching zero returns the timer to idle with the exercise's rest time (see 3).

## 3. Rest time per exercise
- Type: improvement
- Where: Log screen, rest timer bar
- What: each exercise remembers its own rest time. A new exercise starts from the Settings default. Pressing − / + while the timer is **idle** saves the new time for that exercise. Adjusting a **running** countdown is a one-off. Reset and the end of a countdown (2) return to the exercise's saved time.
- How bad: annoying
- Status: fixed (2026-10-15, phase S5): each exercise keeps its own rest time, stored in the database. Idle −/+ on the timer saves it; running −/+ is one-off. Edit exercise has a Rest time row with "Use default rest time" (EX-14, TIMER-3'). Owner's phone check pending.
- Spec impact: TIMER-1, TIMER-3, TIMER-4 change ("never change the default" becomes "saved per exercise"). Needs a database change (a rest time on each exercise, schema v2 migration) and an optional field in the backup (additive, so `schemaVersion` stays 1, but EXPORT_FORMAT.md needs updating by the owner). The timer stays app-global: one countdown at a time.

## 4. Weight unit per exercise
- Type: improvement
- Where: New / Edit exercise, and every place that shows or enters that exercise's weights (Log, History, Edit session, Graph, Home set rows)
- What: some equipment is labelled in lb and some in kg. Each exercise can use the Settings unit (default) or its own kg / lb. Its set rows, steppers, input and graph use that unit.
- Totals: Home's "lifted" tile, the share text and other totals across exercises stay in the Settings unit.
- How bad: annoying
- Status: fixed (2026-10-15, phase S5): New and Edit exercise have a Weight unit control (Settings, kg, lb). The exercise's unit is used for its steppers, typed input, set rows, History, Edit session, Graph, Home cards, Exercises list, Unfinished sheet, History (all) and share lines. Totals and body weight stay in the Settings unit (UNIT-10 to UNIT-12). Owner's phone check pending.
- Spec impact: UNIT-2 and UNIT-6 (one global unit) change. Weights stay stored in kg (UNIT-1 unchanged). Needs a database change (an optional unit on each exercise; can share the schema v2 migration with 3) and an optional backup field (same as 3). Edit exercise needs a new control (not wireframed). Open detail: should body weight (Tools > Weight) keep following the Settings unit? Assumed yes.

## 5. "+" button on Exercises partly under the Android navigation buttons
- Type: bug
- Where: Exercises (probably every screen with a floating "+" button)
- Steps: phone set to 3-button navigation, open Exercises
- Expected: the button sits above the navigation bar, with the wireframe's spacing
- Actual: part of the button is under the 3 virtual buttons
- How bad: annoying
- Status: fixed (2026-10-16, phase S1): the + button sits 28 dp above the safe area. Reproduced and covered by `test/app/navigation_bar_insets_test.dart`. Owner's phone check pending.
- Cause (shared with 6): `AppScaffold` always gives the Scaffold a bottom bar (the empty slot reserved for a future banner). Flutter then hands the bottom system inset to that bar instead of the body, and the empty slot ignores it. The + button is positioned from the screen bottom for the same reason.
- Test: `test/app/navigation_bar_insets_test.dart` (skipped until fixed).

## 6. End of lists can't be reached
- Type: bug
- Where: History (all) opened from a Calendar day; probably all long lists
- Steps: 3-button navigation, open a day with several exercises, scroll to the end
- Expected: the last card scrolls fully into view, with space below it
- Actual: the last card is partly hidden and can't be scrolled into view
- How bad: annoying
- Status: fixed (2026-10-16, phase S1): every list ends at the navigation bar, not under it (same fix and tests as 5). Owner's phone check pending.

## 7. Ongoing notification while the rest timer runs
- Type: improvement
- Where: notification shade
- What: whenever a rest timer is running (app open or not), a notification shows the live countdown. It disappears when the timer is paused, reset or finished; the existing "rest is over" alert stays.
- How bad: annoying
- Status: fixed (2026-10-15, phase S6): while the rest timer runs, a silent notification "Rest · {exercise}" counts down in the shade, whether the app is open or not. It is updated on −/+, removed on pause, reset, Finish exercise and at zero (also if the app was closed), and the "Rest is over" alert is unchanged (TIMER-12). Checked on the emulator; owner's phone matrix pending.
- Spec impact: extends TIMER-6. Can be done without new permissions (notifications are already asked for). Limitation: since Android 14, users can swipe ongoing notifications away. Making it truly un-dismissible needs a foreground service, which the Phase 7 spike rejected (Play review, 3-minute limit for the short type). Proposal: a normal ongoing notification, and accept that it can be swiped away.

## 8. Swipe between an exercise's Log / History / Graph tabs
- Type: improvement
- Where: an exercise screen, Log / History / Graph tabs
- What: swipe left/right to move to the neighbouring tab, as well as tapping the tab. Swiping between the main pages (Home, Tools, …) is out of scope for now (owner, 2026-10-15).
- How bad: annoying
- Status: fixed (2026-10-16, phase S3): swipe left/right between Log, History and Graph; on a scrollable chart a drag scrolls the chart, elsewhere it changes the tab (NAV-1, NAV-3). Owner's phone check pending.
- Notes for planning: a contained change (a page view under the existing tabs) that also fixes 12, because all three tabs stay alive side by side. The Graph tab's chart scrolls sideways when it has many points; a swipe on the chart should scroll the chart, and a swipe elsewhere should change the tab. Not wireframed.

## 9. A new session should follow the last session set by set
- Type: improvement
- Where: Log tab, the reps and weight steppers
- Steps: open Shrug (last session 12, 12, 10, 10 reps × 24 kg) and start a new session
- Expected: set 1 starts at 12 × 24 (last session's set 1), set 2 at 12 × 24, set 3 at 10 × 24, set 4 at 10 × 24
- Actual: every set starts from the last set of the last session (10 × 24) or of the current draft
- How bad: annoying
- Status: fixed (2026-10-16, phase S3): set k starts from the last session's set k; beyond that from the set just added; a changed value does not carry (LOG-3', LOG-3a). Shrug example covered by a test. Owner's phone check pending.
- Spec impact: changes LOG-3 / D21 (steppers start from the draft's last set, else the last finished set). Open detail, assumed: once the new session has more sets than the last one, the steppers follow the set just added.

## 10. Auto-start of the rest timer as a setting
- Type: improvement
- Where: Settings > Training; Log tab
- What: a setting to switch off "Add set starts the rest timer". Default on, which is today's behaviour.
- How bad: annoying
- Status: fixed (2026-10-16, phase S2): Settings > Training > "Start timer after each set" (on by default); with it off, Add set leaves the timer alone (TIMER-1', SET-9). Owner's phone check pending.
- Spec impact: TIMER-1 becomes conditional; new setting (SET rules); Settings has no wireframed control for it (a switch row next to Rest timer).

## 11. Timer shows 00:00 when opening an exercise
- Type: bug (visual)
- Where: Log tab, rest timer bar
- Steps: default rest set to 1:30; let a rest timer run to the end; open any exercise
- Expected: the bar shows the rest time (1:30)
- Actual: it shows 00:00, on that exercise and on every other, until Play is pressed; Play then correctly starts 1:30
- How bad: annoying
- Status: fixed (2026-10-16, phase S2): same fix as 2; an idle bar always shows the open exercise's rest time (TIMER-10). Owner's phone check pending.
- Same cause as 2 (the timer keeps a "done" state after reaching zero); fixing 2 fixes this.

## 12. Log tab loses its state when switching tabs
- Type: bug
- Where: an exercise, Log tab
- Steps: on Shrug's Log tab raise reps from 10 to 12 with +, open History, come back to Log
- Expected: reps still 12 (and anything else typed but not yet added)
- Actual: reps back to 10
- How bad: annoying
- Status: fixed (2026-10-16, phase S3): the three tabs stay alive; stepper values, notes, date/time and the Graph's metric and range survive switching (NAV-2). Owner's phone check pending.
- Cause: the exercise screen rebuilds the Log tab from scratch on every tab change, so values not yet added as a set are lost. Sets already added and the note are saved and survive. Fits with 8 (b): both keep the three tabs alive side by side.

## 13. Finish exercise should reset the rest timer
- Type: improvement
- Where: Log tab, Finish exercise
- What: tapping Finish exercise stops the rest timer and returns it to the rest time, ready for the next exercise.
- Actual today: the timer keeps running after Finish (2026-10-15, emulator: 01:41 at Finish, 01:25 on the next exercise). That follows TIMER-5 (the timer is app-global).
- How bad: annoying
- Status: fixed (2026-10-16, phase S2): Finish exercise stops the timer and returns it to idle; "Save as finished" from the Home sheet does not (TIMER-11). Owner's phone check pending.
- Spec impact: adds to TIMER-4/5. With 3 (rest time per exercise), "the rest time" means the next exercise's own value.
