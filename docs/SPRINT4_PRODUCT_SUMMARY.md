# Sprint 4 product summary: what changed in the app

As of 26 Oct 2026, after phase U9. It covers look and function, not technology. The app before this sprint is described in `SPRINT1_PRODUCT_SUMMARY.md` to `SPRINT3_PRODUCT_SUMMARY.md`; this document covers only what sprint 4 changed.

## At a glance

Sprint 4 made the app something a stranger can pick up cold, ahead of a closed Google Play test with about 15 testers (D60). All ten planned phases (U0 to U9) are built, and the owner's ten phone findings (25 to 34) are fixed. **None of it has been checked on the owner's phone yet**; the emulator cannot show 3-button navigation.

What the user notices:

- **A fixed app shell.** The five main pages share one header that stays still while you swipe, a five-segment page bar, and one + button that does not slide.
- **A streak pill** in the header ("4 week streak") that opens a sheet with the last 12 weeks.
- **A first-run flow** on a fresh install: Welcome, Units, Start.
- **Preset packs** of ready-made exercises, cardio activities and routines, loadable at any time.
- **Six one-time hints** and a **backup reminder**, plus "Last exported" lines.
- **Smaller fixes:** editing a set before finishing, "Discard changes?" on edit screens, tidier kg and lb rounding, a Cardio chip in the routine picker, a new Tools order.

This document covers look and behaviour only. Screen numbers refer to the wireframes; D, Q and A numbers refer to the decisions log.

## Main pages: one fixed shell

The five main pages now behave like one app shell: the header and the + stay put, and only the title and the page content change (findings 26, 27, 34; screen 54).

- **Swipe loop:** Home, Exercises, Cardio, Routines, Tools, in menu order, no wrap. **Settings left the loop** (finding 26). The menu opens it as a sub-screen with a **back arrow**, not wireframe 13's menu button (D85).
- **Header (64 dp):** menu button, page title, and the streak pill on the right. It does not move while swiping. Swipes start in the page content; dragging the header itself does nothing.
- **Title change:** the old title fades out over the first half of the swipe and the new one fades in over the second half. A true cross-fade overlapped both words into an unreadable blur mid-swipe.
- **Page bar:** directly under the header, five thin segments (4 dp, rounded). The current page is lit in the accent; mid-swipe the two pages involved are half-lit. TalkBack reads "Page 2 of 5". This bar is the answer to finding 27 (show that swiping exists).
- **One shared + button** (60 dp, bottom right) for Exercises, Cardio and Routines. It stays in the same spot and fades out towards Home, Tools and any empty page. Its label follows the page: "New exercise", "New cardio activity", "New routine".
- **Sub-screens** (Log, History, edit screens, Settings and so on) keep their own back-arrow header, with no page bar and no pill.
- Page content starts 10 dp lower than in sprint 3 to make room for the bar, as the sprint 4 boards draw it.

## Streak pill and sheet

The streak moved out of Statistics into a permanent, tappable pill in the header (finding 31; screens 1, 40). The sprint 3 Home banner and the Statistics streak card are both gone (D73).

- **Pill:** "4 week streak" with a flame icon in the accent colour (an icon, not an emoji). It sits at the right end of the header on the five main pages only, and is **hidden when the streak is 0**. TalkBack: "4 week streak. Show details".
- **Sheet** (tap the pill): a compact bottom sheet with a flame block, the current streak in large numbers ("4 weeks"), the caption "Current streak · at least 1 workout a week", and "Best" on the right.
- **Last 12 weeks:** a label, a counter such as "8 of 12", then 12 dots, oldest left, this week right. Trained weeks are filled accent, missed weeks gray. **This week is an outline ring** until it has a workout, then it fills. Captions "12 weeks ago" and "This week". The dots are not tappable.
- **Rules unchanged from sprint 3:** a streak is consecutive weeks with at least one workout, and the current week cannot break it until it ends. The best streak may lie outside the 12 weeks shown.
- **Week start:** Settings offers **Monday or Sunday only**. Saturday was briefly built, then cut by the owner (D84).
- **Light mode:** the flame, dots and ring turn dark green so they stay visible; the flame block keeps its lime fill.

## First-run flow

A fresh install now opens on a three-step, fully skippable setup (screens 59 to 62, D76). An install that is upgraded from an earlier build never sees it.

1. **Welcome (59):** app logo, the name "Workout Tracker" (the board's "Workout Log" is a placeholder), one line and three facts, including "Everything stays on this phone. No account, no cloud." Button **Get started**; **Skip** top right goes straight to Home.
2. **Units (60):** three large segmented choices: Weight kg or lb, Distance and speed km or mi, Week starts on Monday or Sunday, with the helper "Your streak counts whole weeks." Each tap is saved at once and is the same setting Settings shows. Skip keeps what is selected.
3. **Start (61):** two cards, **Load presets** (opens the pack picker, below) and **Start empty** (Home). There is no Skip here.

How it looks and behaves:

- A three-segment progress bar in the header shows the step. Every step after Welcome has a back arrow that goes one step back.
- **Region defaults (D86):** the phone's region preselects the units. The US gets lb, mi and Sunday; the UK gets kg, mi and Monday; Sunday-first countries (Canada, Brazil, Japan, India and others) get Sunday; everyone else kg, km and Monday.
- The flow ends on Home. After loading presets Home is still its "no workouts yet" state, because presets add exercises and routines but no workouts.
- If the app is killed mid-flow, the flow shows again on the next launch.
- **Replay tutorial:** Settings has a new **Help** card (after Data) with "Replay tutorial" and the note "Shows the setup and hints again. Kept for testing." It reopens the flow over Settings and resets the hints. It deletes nothing and never reloads presets by itself. It may be removed after testing.

## Preset packs

Users can now add a ready-made starting set in four packs, either during the first run or later (screens 62 to 64, D77). Loaded items are ordinary: they can be renamed, hidden or deleted like anything the user made.

| Pack | Contents | Default |
| --- | --- | --- |
| Gym basics | 24 exercises in 7 categories (Chest, Back, Shoulders, Biceps, Triceps, Legs, Abs) | ticked |
| Bodyweight | 8 exercises (Push-Up, Pull-Up, Chin-Up, Dip, Bodyweight Squat, Lunge, Plank, Sit-Up) | unticked |
| Cardio machines | 6 activities (Treadmill, Rowing machine, Stairmaster, Exercise bike, Elliptical, Outdoor run), each with its own fields | ticked |
| Routines | 4 routines: Push, Pull, Legs, Full body | ticked |

**Where to load them**

- **First run (62), "Choose presets":** the pack list with each pack's size and a button "Add N items" that loads straight away and goes to Home.
- **Later (63), "Load presets":** from Settings > Data (last row, after Import / Export, Categories and Hidden items), or from a new **Load presets** button under the main button on the empty Exercises, Cardio and Routines pages. Each row shows how many items are new and how many already exist ("24 exercises. 2 already exist."). **Review** opens a preview dialog (64) with counts for exercises, cardio activities, routines, new categories and "Skipped, already exist"; **Back** returns, **Load** adds.

**Rules the user sees**

- Ticking Routines also ticks Gym basics and locks it, with the tag "Needed by Routines".
- Anything whose name already exists (any capitalisation) is skipped; routines then use the user's existing exercise. Loading twice adds nothing.
- A pack with nothing new starts unticked.
- After loading from Settings or an empty page, a message reads "Added 22 exercises, 6 cardio activities, 4 routines" (or "Nothing added: everything already exists."). This message was not drawn.
- All 32 exercises are **Reps & weight**; bodyweight sets are logged at 0 kg. Names are English only.

## Hints and backup reminder

Six small in-screen hints teach the app once each, and a backup reminder warns that a lost phone loses everything (screens 65 to 71, D78, D79). Hints are cards or callouts inside the screen, never overlays.

| Hint | Screen | Shows when | Copy | Look |
| --- | --- | --- | --- | --- |
| H1 | Log (65) | The session has its first set | "Add set saves one set. Finish exercise saves the whole exercise. An unfinished exercise is kept for about 3 days." | Card under the Add set row |
| H2 | Log (68) | Same, on a later visit after H1 | "Logging an old workout?" / "Tap the date to change when it happened." | Callout pointing at the date button |
| H3 | Home (69) | The unfinished banner is on screen | "Unfinished exercises stay here for about 3 days. Tap to continue." | Callout under the banner |
| H4 | Home (66) | After the first finished exercise | "Swipe to move between pages" / "Home, Exercises, Cardio, Routines and Tools are one swipe apart." | Card at the top of Home |
| H5 | Home (67) | The streak pill first appears | "Your first streak week" / "Train at least once a week to keep your streak going." | Callout pointing at the pill |
| H6 | Home (70, 71) | Backup due (below) | "Back up your data" or "Your last backup is N weeks old" | Card at the top of Home |

**How hints behave**

- Each has a **Got it** button and shows **once**: it counts as seen the moment it appears, so leaving the screen also retires it.
- **At most one hint per visit.** On Home the order is H3, H4, H5, H6; on Log, H1 then H2. A visit ends when Home is swiped away or the exercise screen closes.
- No hints during the first-run flow, none on the empty Home, none on the cardio Log, and H1 and H2 hide while a set is being edited.
- **Look:** a dark lime-tinted card (#14180B) with a thin accent border, gray 13 dp body text, "Got it" in the accent. Callouts have a small arrow pointing at the control. In light mode the tint is a pale lime (#F1F6E2) and the accents turn dark green.

**Backup reminder (H6)**

- **First version:** "Back up your data" after **10 finished exercises** or **14 days** from first launch, if the user never exported.
- **Repeat version:** "Your last backup is N weeks old" once the last export is more than **12 weeks** old.
- Body: "Your data stays private on this phone, with no account and no cloud copy. If the phone is lost or reset, it is gone. Export a backup in Tools > Import / Export."
- Link **Open Import / Export**, and **Got it**, which snoozes the card for **4 weeks**. A completed export clears it; a cancelled save or an import does not.

**"Last exported" lines**

- **Tools:** the Import / Export tile's subtitle reads "Last exported 3 weeks ago" (or "today", "N days ago") or "Never exported", replacing "Back up your data".
- **Import / Export dialog:** a new row under the Export text: "Last exported" with "21 Sept 2026 · 3 weeks ago", or "Never".

## Owner findings and smaller changes

All ten of the owner's phone findings from sprint 3 are fixed, and the sprint 3 open questions were decided and built.

| # | Finding | What the app does now |
| --- | --- | --- |
| 25 | Default category on New exercise | The + on a category-filtered Exercises list preselects that category. From All, or if the category was hidden meanwhile, it stays None (screen 58). |
| 26 | Settings reachable by swiping | Settings is out of the swipe loop, opened from the menu only. |
| 27 | Nothing shows that swiping exists | The page bar under the header, plus hint H4. |
| 28 | kg/lb conversions not rounded | A converted weight shows **one decimal**: 8 kg reads 17.6 lb, 88 lb reads 39.9 kg. Switching back shows exactly the original number. Applies everywhere a single exercise weight is shown; body weight keeps 2 decimals, totals stay whole (D82). |
| 29 | Suggestion should follow the original measurement | The steppers suggest the last set's original number and unit, converted and rounded the same way. Limit: history migrated from the old app reads as kg until logged again in the app (D81). |
| 30 | No Cardio choice in the routine picker | The add-to-routine picker has a built-in **Cardio** chip with a pulse icon after All (screens 55, 56). All shows EXERCISES and CARDIO groups; a category chip hides cardio. A user category can no longer be named "Cardio" ("Cardio is built in. Use another name."). |
| 31 | Streak as a permanent badge | The header pill and sheet (section above). |
| 32 | Tools order | Calendar, Weight, Statistics, History, Import / Export. |
| 33 | Edit a set before finishing | Each unfinished set has a pencil beside the X. It loads the set into the steppers and outlines the row in the accent; Add set reads **Save set N** and a **Cancel** button replaces the date button (screen 57). Leaving the screen drops the edit silently. |
| 34 | Static header and + | The fixed shell (section above). |

**Sprint 3 questions, as decided**

- **Discard changes? (D61, D83):** Edit exercise, Edit routine, New routine, Edit weight entry and Edit cardio activity now ask "Discard changes?" (Keep editing / Discard) when something changed, for the X, Back and the edge swipe. Undoing a change closes silently again. The body names the thing: "Your changes to this routine will be lost."
- **Reset label (D64):** the date and time dialog reads "Reset to start" when the exercise already has sets, "Reset to now" otherwise (screen 72). It still goes back to the first set's time.
- **Expired routine runs (D62):** a run left open for 12 hours with at least one finished exercise now counts as done, dated the day of its last exercise. Home and the Calendar show the routine line.
- **Statistics chart (D65):** the y-axis labels now sit on their grid lines, like the exercise graph; the "0" sits on the baseline.
- Unchanged by decision: the routine line goes on the day Finish workout was pressed, and a routine deleted mid-workout continues as "Workout" (D63).

**Clean-ups:** all chips are 44 dp tall; Edit cardio activity has no Type row; the cardio Log button reads **Finish session**; the Settings hint for distance reads "Used by cardio activities."

## Open items and what comes next

Five owner questions are still open, the boards need a few updates to match what was built, and the phone checks for sprints 3 and 4 are still to do. Sprint 5 is ads, billing and release work (D60).

**Open questions for the owner**

| # | Question | Built for now |
| --- | --- | --- |
| Q29 | Where does Categories sit in Settings > Data? | Wireframe order: Import / Export, Categories, Hidden items, Load presets |
| Q30, Q38 | Approve the preset lists. The old app's categories are "Shoulder" and "Leg", so Gym basics would add near-duplicates "Shoulders" and "Legs". Keep Plank (a timed hold) in a reps-based app? Should the 8 bodyweight exercises be Reps only? | Lists as drafted, plural names, Plank kept, all Reps & weight |
| Q32 | After restoring a backup on a new phone, should the first-run flow and hints show again? | They show: a new phone is a fresh install, and an import does not change that |
| Q33 | H1 and H2 both due: which first? | H1, then H2 on the next Log visit |
| Q37 | Is there a category named "Cardio" on the owner's phone? | If so it keeps its name; only new names are blocked |

**Where the app differs from the boards** (keep, or redraw the board)

- Settings has a back arrow; board 13 draws a menu button (D85).
- The Units step offers Monday and Sunday; board 60 still draws Saturday (D84).
- Welcome reads "Workout Tracker"; board 59's "Workout Log" is a placeholder.
- Statistics labels sit on the grid lines; board 39 still draws the old placement.
- The page title fades out, then in, rather than cross-fading.
- Dates use the phone's format, so en-GB shows "21 Sept 2026" where board 24 says "Sep".
- "Last exported 3 weeks ago" wraps to two lines on the Tools tile.
- Not drawn at all: the five Discard changes dialogs, the presets confirmation message, the "Never exported" states, packs where everything exists, and light mode for every new screen.

**Phone checks still owed** (emulator cannot show 3-button navigation)

- [ ] Swipe all five main pages both ways; edge swipe back from sub-screens; the drawer; the Statistics and Weight graphs.
- [ ] Edge swipe out of each edit screen with and without a change.
- [ ] Log screen: the kg/lb switch on a real exercise, and editing a set.
- [ ] Add a cardio activity to a routine from the picker; leave a run overnight and look at Home.
- [ ] A streak across a week boundary; the open-week ring filling after a workout.
- [ ] Load presets on a database with data, then hide a preset exercise.
- [ ] Clean reinstall for the first run; install over existing data for the upgrade case (export a backup first).
- [ ] The hint sequence from a clean install; the backup reminder thresholds.
- [ ] The sprint 3 checks that are still pending.

**Parked after sprint 4:** ads, rewarded "support the developer" ads, a paid remove-ads version, consent, a Remove ads entry, final app name, package id and icon, privacy policy URL, Play listing, translated preset names, personal records and Analysis, light-mode artboards, a "Never exported" wireframe, and tappable streak dots. New phone findings start at number 35.
