# Test notes (owner's device testing)

One block per finding. Numbers are never reused. Types: bug / improvement / question. How bad: blocker / annoying / cosmetic. Status: open / confirmed / fixed / won't do.

Started 2026-10-13 on the owner's phone (3-button navigation), release build 0.1.0.

## 1. Home "+" button not needed
- Type: improvement
- Where: Home
- What: remove the floating "+" button. The drawer and the Exercises screen already lead to logging.
- How bad: cosmetic
- Status: open
- Spec impact: HOME-6 and wireframe 1 show the button; removing it changes both (owner decision). The first-run Home keeps its "Add your first exercise" / "Log an exercise" button.

## 2. Rest timer should reset after it finishes
- Type: improvement
- Where: Log screen, rest timer bar
- Steps: Add set, wait for the countdown to reach 00:00
- Expected: once the sound plays, the display goes straight back to the rest time (e.g. 01:45), ready for the next set
- Actual: it stays at 00:00 until Reset or the next Add set
- How bad: annoying
- Status: confirmed (current behaviour, `RestTimerState` keeps a "done" state)
- Spec impact: adds to TIMER-4/6: reaching zero returns the timer to idle with the exercise's rest time (see 3).

## 3. Rest time per exercise
- Type: improvement
- Where: Log screen, rest timer bar
- What: each exercise remembers its own rest time. A new exercise starts from the Settings default. Pressing − / + while the timer is **idle** saves the new time for that exercise. Adjusting a **running** countdown is a one-off. Reset and the end of a countdown (2) return to the exercise's saved time.
- How bad: annoying
- Status: open
- Spec impact: TIMER-1, TIMER-3, TIMER-4 change ("never change the default" becomes "saved per exercise"). Needs a database change (a rest time on each exercise, schema v2 migration) and an optional field in the backup (additive, so `schemaVersion` stays 1, but EXPORT_FORMAT.md needs updating by the owner). The timer stays app-global: one countdown at a time.

## 4. Weight unit per exercise
- Type: improvement
- Where: New / Edit exercise, and every place that shows or enters that exercise's weights (Log, History, Edit session, Graph, Home set rows)
- What: some equipment is labelled in lb and some in kg. Each exercise can use the Settings unit (default) or its own kg / lb. Its set rows, steppers, input and graph use that unit.
- Totals: Home's "lifted" tile, the share text and other totals across exercises stay in the Settings unit.
- How bad: annoying
- Status: open
- Spec impact: UNIT-2 and UNIT-6 (one global unit) change. Weights stay stored in kg (UNIT-1 unchanged). Needs a database change (an optional unit on each exercise; can share the schema v2 migration with 3) and an optional backup field (same as 3). Edit exercise needs a new control (not wireframed). Open detail: should body weight (Tools > Weight) keep following the Settings unit? Assumed yes.

## 5. "+" button on Exercises partly under the Android navigation buttons
- Type: bug
- Where: Exercises (probably every screen with a floating "+" button)
- Steps: phone set to 3-button navigation, open Exercises
- Expected: the button sits above the navigation bar, with the wireframe's spacing
- Actual: part of the button is under the 3 virtual buttons
- How bad: annoying
- Status: confirmed. With a 48 dp navigation bar the button's bottom edge is at 816 dp, but the bar starts at 796 dp, so 20 dp of the button is under it. The same happens on Home.
- Cause (shared with 6): `AppScaffold` always gives the Scaffold a bottom bar (the empty slot reserved for a future banner). Flutter then hands the bottom system inset to that bar instead of the body, and the empty slot ignores it. The + button is positioned from the screen bottom for the same reason.
- Test: `test/app/navigation_bar_insets_test.dart` (skipped until fixed).

## 6. End of lists can't be reached
- Type: bug
- Where: History (all) opened from a Calendar day; probably all long lists
- Steps: 3-button navigation, open a day with several exercises, scroll to the end
- Expected: the last card scrolls fully into view, with space below it
- Actual: the last card is partly hidden and can't be scrolled into view
- How bad: annoying
- Status: confirmed. Lists run to the very bottom of the screen (844 dp) instead of stopping at the navigation bar (796 dp), so the last 48 dp of every list (Exercises, History (all), …) is under the 3 buttons. Same cause as 5.

## 7. Ongoing notification while the rest timer runs
- Type: improvement
- Where: notification shade
- What: whenever a rest timer is running (app open or not), a notification shows the live countdown. It disappears when the timer is paused, reset or finished; the existing "rest is over" alert stays.
- How bad: annoying
- Status: open
- Spec impact: extends TIMER-6. Can be done without new permissions (notifications are already asked for). Limitation: since Android 14, users can swipe ongoing notifications away. Making it truly un-dismissible needs a foreground service, which the Phase 7 spike rejected (Play review, 3-minute limit for the short type). Proposal: a normal ongoing notification, and accept that it can be swiped away.
