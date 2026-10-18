# Test notes additions (items 14 to 24)

Paste these into `docs/TEST_NOTES.md` after item 13 (same format; numbers are never reused). They come from the owner's phone testing note (2026-10-16 to 2026-10-18) and the clarifying conversation. Items 1 to 13 were **verified on the owner's phone** (2026-10-18: everything from sprint 2 works); mark them `verified` in `TEST_NOTES.md`. Items 23 and 24 come from the owner's later design discussion (categories, cardio).

## 14. Remove the share button on Home
- Type: improvement
- Where: Home, app bar
- What: delete the share icon; realistically it won't be used.
- How bad: cosmetic
- Status: open
- Spec impact: HOME-5 removed (SPEC_CHANGES A1).

## 15. The Log screen is cluttered vertically: move date and time into a modal
- Type: improvement
- Where: an exercise's Log tab, the date and time chips above the steppers
- What: the chips take too much height; after a few sets the list no longer fits. Make "Add set" narrower and put a button beside it that opens a date/time picker modal.
- How bad: annoying
- Status: open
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
- Status: open
- Spec impact: NAV-10 to NAV-18 (SPEC_CHANGES A3). Statistics: soft swipes shift its window by its own length.

## 17. Show that a routine was done
- Type: improvement
- Where: Home (last workout) and the Calendar day card
- What: when a routine was finished, Home's last workout and the Calendar day card show the routine's name. Not as a badge: as a plain text line on Home (above the exercise cards, where the "Details" label would be) and the same text line in the Calendar card.
- How bad: annoying
- Status: open
- Spec impact: ROUT-16, HOME-2', CAL-4'; needs a stored record of finished routines (schema v3).

## 18. Finish workout dialog: the buttons are the wrong way round
- Type: improvement
- Where: Routine run, Finish workout dialog (shown after skipping an exercise)
- What: "Finish and update routine" looked like the primary button and "Finish, keep routine as it was" the secondary one. It should be the other way around.
- How bad: annoying
- Status: open
- Spec impact: ROUT-9' (SPEC_CHANGES A5); wireframe 34.

## 19. Switch the weight unit while adding a set
- Type: improvement (the owner described the problem, not the solution)
- Where: Log tab, Weight input
- What: with the app set to kg, a user meets equipment that is only in lb. They should be able to switch to lb quickly while adding a set, type the value in lb and let the app convert.
- How bad: annoying
- Status: open
- Spec impact: UNIT-13 (SPEC_CHANGES A6): a `kg | lb` switch on the Weight card that sets the exercise's unit and converts the number shown.

## 20. Streaks
- Type: improvement (new feature)
- Where: Statistics and a Home banner
- What: weeks in a row with at least N workouts, N = 1 for now. Shown in Statistics and as a banner after the first exercise of a week. The banner floats at the bottom of the screen and disappears by itself after 5 seconds.
- How bad: n/a
- Status: open
- Spec impact: STREAK-1 to STREAK-5 (SPEC_CHANGES A7).

## 21. New tool: Statistics
- Type: improvement (new feature)
- Where: Tools
- What: most trained exercises and categories, workouts per week and month (chart), totals (workouts, sets, reps, volume), and the streak.
- How bad: n/a
- Status: open
- Spec impact: STATS-1 to STATS-7 (SPEC_CHANGES A8); wireframe 39.

## 22. Discard a routine that was started by accident
- Type: improvement
- Where: Routine run
- What: there should be a way to discard a routine workout started by mistake. Allowed only while nothing has been logged in it.
- How bad: annoying
- Status: open
- Spec impact: ROUT-17 (SPEC_CHANGES A9); wireframe 43.

## 23. The Categories page is overkill and the category chips are clumsy
- Type: improvement
- Where: Categories page, Exercises (category chips), New exercise
- What: the Categories page only lists categories and adds new ones, so it is overkill as a menu item. On Exercises, choosing the last of 8 categories needs a lot of horizontal scrolling. Idea (owner): remove the page; a single filter button with a sheet for choosing; creating a category stays in New exercise; renaming moves into New exercise; hiding moves into Settings. Renaming and hiding are rare.
- How bad: annoying
- Status: open
- Spec impact: CAT-1 to CAT-6 (SPEC_CHANGES A10); wireframes 3, 4, 26, 28, 48 to 52; the Categories page, its empty state and the Edit category sheet are removed.

## 24. Cardio should be its own menu point
- Type: improvement (design change to the cardio plan)
- Where: menu, Exercises, cardio design
- What: cardio is clearly distinct from other exercises, so it should have its own menu item and not be part of Exercises. It has no categories, counts everywhere (Home, History, Calendar, Statistics, streaks) and can be part of routines.
- How bad: n/a
- Status: open
- Spec impact: CARDIO-1 to CARDIO-15 (SPEC_CHANGES section B); wireframes 45 to 47 and 29, 30; menu and swipe order change.
