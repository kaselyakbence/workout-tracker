# Sprint 3 report: phone-testing items and cardio (for sprint 4 planning)

Written 2026-10-19 by the implementing agent, after phase T9, for the agent planning sprint 4 and for the owner. Read it with:

- `docs/TEST_NOTES.md`: the owner's findings; 1 to 13 `verified`, 14 to 24 `fixed` (phone checks pending);
- `docs/DECISIONS.md`: decisions D46 to D59 and the T0 to T9 log;
- `docs/fidelity/SPRINT3_REVIEW_1.md` (after T7) and `docs/fidelity/SPRINT3_AUDIT.md` (T9);
- `CLAUDE.md`: the repo rules and gotchas.

`SPRINT1_REPORT.md` and `SPRINT2_REPORT.md` describe the earlier sprints; this one covers only what sprint 3 changed.

## 1. Where things stand

- **Status:** phases T0 to T9 of `docs/sprint3/SPRINT3_PLAN.md` are done and committed, with one review between T7 and T8. Nothing was deferred.
- **Versions:** app `0.1.0+1`, database schema **v3** (the second migration), backup format **v3** (reads v1, v2 and v3).
- **Owner testing:** the sprint 2 phone checks all passed (2026-10-18). **No sprint 3 phone check has been reported yet**, so items 14 to 24 read "fixed". The last phone build before T9 was `build/WorkoutTracker-T4-arm64.apk`; T9 adds `build/WorkoutTracker-T9-arm64.apk` (section 7).
- **Checks at the end of T9:**
  - `dart format`, `flutter analyze` and `flutter test` are clean and green (1,499 passed, 70 skipped; the skipped ones are the capture harness, which runs only with `CAPTURE_DIR`);
  - all on-device paths pass on the emulator: the MVP and routine paths, and the new cardio, Statistics and category-filter paths;
  - the profile-mode perf run passes (now with 300 cardio sessions).
- **Size:** about 30,300 lines of Dart in `lib/` (172 files, excluding generated code) and 22,900 lines of tests (82 test files plus 3 on-device tests). Sprint 3 changed 209 files before T9 (+28,500 / −7,000 lines).

## 2. What was built

Rule ids refer to `PRODUCT_SPEC.md`, into which the sprint 3 change record was merged (T0).

| Phase | What | Test notes |
|---|---|---|
| T0 | Sprint 3 docs merged into the main docs; CLAUDE.md updated | — |
| T1 | Home's share button and the share code removed; the Finish workout dialog keeps the routine by default | 14, 18 |
| T2 | Log screen: date and time in a modal behind a button beside Add set (accent dot and "THIS SESSION · dd/MM HH:mm" when changed); `kg \| lb` switch on the Weight card, setting the exercise's own unit | 15, 19 |
| T3 | Categories: no page; a filter pill and sheet on Exercises; "+ New" and a Rename mode in New/Edit exercise; Settings > Categories to hide and show | 23 |
| T4 | One gesture layer for the swipe convention (NAV-10 to NAV-18): main pages as a pager in drawer order, edge swipe = menu or back, tab and period swipes; every route declares its page type | 16 |
| T5 | **Schema v3** (duration on entries, cardio fields and values, routine completions; `cardio_intervals` dropped after an emptiness check) and **backup v3** | storage |
| T6 | Routine completions (Home's routine line, the Calendar day card); Discard workout on an untouched run | 17, 22 |
| T7 | Streaks (weeks with a workout, current-week grace) and the Statistics tool; the 5-second streak banner on Home | 20, 21 |
| Review 1 | Fidelity and behaviour review of T1 to T7 (`docs/fidelity/SPRINT3_REVIEW_1.md`); fixed a NAV-16 bug on main pages and kept stray cardio rows out of Exercises | — |
| T8 | **Cardio as its own area**: drawer item and list, New cardio activity, preset and custom fields, the activity page (Log, History, Graph), Edit cardio activity, Edit session (cardio), drafts, routines, Home, History (all), Calendar, Statistics, streaks, Hidden items | 24 |
| T9 | Fidelity audit; regression on device incl. three new paths; accessibility of the new controls; performance with cardio; this report | — |

**Architecture added in sprint 3** (same layering as before):

- **Pure domain:** `LogRules.isTimeChanged` / `changedAt`; `exercise_filter.dart` (filter options); `Weeks`, `Workouts.spans`, `StreakRules` (`streaks.dart`); `StatisticsRules` (windows, buckets, ticks, ranking, chart); `RunRules.completes` / `canDiscard`; `CalendarRules.daySummary(completions:)`; `cardio.dart` (`CardioDuration`, `CardioUnits`, `CardioLog`, `CardioRows`, `CardioGraph`, `CardioFieldEdits`, `CardioSessionEdit`) and `CardioRules`.
- **Gesture layer:** `lib/app/gestures/` (`AppRoute`, `PageType`, `MainPager`, `EdgeBackStrip`, `SwipeTabView`, `PeriodSwipeDetector`) with a registry test that fails on an undeclared route.
- **Data:** the v2 → v3 migration in one transaction; `DriftCardioFieldRepository`, `DriftRoutineCompletionRepository`, `DriftStatisticsRepository` (aggregates in SQL, never loads sets); backup codec v3.
- **Shared widgets:** `DateTimeButton` and `showDateTimeModal`, `UnitSwitch`, `CategoryFilterPill` and sheet, `RoutineLine`, `FlameSquare`, `CardioSessionRows`, `LolliPlot` with `LolliGeometry` (graph, Statistics, cardio).

## 3. How development went

**Process.** Same method as sprints 1 and 2: one phase at a time, format, analyze and tests, a commit, a six-part report, a stop. The owner answered between phases; open questions Q22 to Q27 were raised during the sprint and are still open (section 5).

**Tests first, again.** Every rule with a risk of silent damage had unit tests before UI: the migration (against the exact v1 and v2 schemas), backup v1/v2/v3, streak weeks (grace rule, week start, DST, year boundary), Statistics windows and buckets, completion matching, Discard, cardio duration parsing and field edits. The bugs that remained were in layout, gestures and accessibility.

**Bugs worth knowing about:**

- **Fast taps lose updates** when a handler computes from values captured in `build` (two field chips in one frame, T8; the same lesson as `log_tab.dart` in sprint 2). Changes are now functions of the current state.
- **Double Finish** could log a cardio session twice (T8); Finish now stops further draft writes.
- **The main-page pager changes what tests find** (T4): `find.byType(Scrollable).first` and `PageView` finders hit the pager. The **perf test had silently stopped working at T4** for that reason (found in T9), and its earlier numbers had measured the wrong widgets (below).
- **Light mode outlines** (T9): outlines on transparent backgrounds must use `accentText`, not `accent` (D26). Several sprint 3 controls and two older ones (the accent-outline button, the focus ring) did not. Fixed; the rule is now in CLAUDE.md.
- **Hidden-tap warnings are real failures** (review 1): tests tapped controls under a bottom bar at 360 dp / 1.3x and never opened what they checked.

**Visual fidelity.** The markup-measured layout tests caught most differences at build time. The T9 audit found one layout difference (the cardio chart's size, section 4) and the light-mode outline problem.

**Performance** (profile mode, emulator, 3,000 entries + 300 cardio sessions + 10 routines, semantics on as the test harness sets it):

| Action | UI work per frame (avg / p90) |
|---|---|
| Exercises scroll | 5–10 ms / 13–17 ms |
| History (all) scroll | 8.4 ms / 16 ms |
| A cardio activity's History (100 sessions) | 8.3 ms / 14 ms |
| Statistics, all four ranges and a scroll | 3.9 ms / 13 ms |
| Calendar month pills | 3.5–4 ms / 2.3 ms |
| Home load | 7.6–8.2 ms |

These look worse than sprint 2's table, but sprint 2's numbers did not measure list scrolling (the perf test flung the category chip row and never left the first screen). The same probe on the sprint 2 build and on today's build gives the same cost per frame; most of it is semantics (3.2 to 3.7 ms), which a phone without TalkBack does not compute. Host queries: each Statistics window 3–14 ms, streaks over 3,300 entries 75 ms, cardio summaries 2 ms. A phone run is still needed.

## 4. Deviations and accepted differences (summary)

All are in `DECISIONS.md` (T0 to T9) and the fidelity documents. The ones a planner may trip over:

- **Cardio is a type of exercise in storage** (`exercises.type = cardio`) but never appears in Exercises; `watchSummaries` excludes it and the Cardio area reads `watchCardioSummaries`. Every exercise link (`/exercises/:id`, edit, edit session) hands a cardio id to the cardio screens.
- **Cardio drafts:** opening never creates one; the first change with a duration of at least 1 s does; 00:00 deletes it.
- **Edit cardio activity shows the locked Type row** as the wireframe draws it, although CARDIO-10 does not list it (conflict logged in T8).
- **Completions are matched by finish time** (local finish date on the Calendar), so a run finished after midnight shows on the next day (Q25).
- **Statistics' "0" label** follows wireframe 39 (below the baseline), not the exercise graph (Q26).
- **The cardio graph is smaller than the exercise graph**, as wireframe 29 draws it (T9).
- **Not wireframed and built minimally:** Edit session (cardio), "Show field" for a hidden custom field, the cardio Hidden items meta, the routine picker's Cardio group.

## 5. Open items carried into sprint 4

**Owner's phone checks for sprint 3** (with 3-button navigation; also in `KNOWN_ISSUES.md`):

1. **Before installing:** export a backup in the current app (the T5 migration to v3 runs on first launch if you skipped earlier T builds).
2. **Swipes (T4):** every row of the swipe table: edge swipe from the left edge on Home, Exercises, Cardio, Routines, Tools, Settings opens the menu; on any other page it goes back; soft swipes move between main pages (no wrap), between Log/History/Graph (exercise, cardio, Weight), between weeks (History (all)), months (Calendar) and windows (Statistics). On a graph with many points a drag scrolls the chart. Nothing moves while a sheet, dialog or the menu is open.
3. **Log screen (T2):** log 6+ sets at your font size; change the date/time (dot and header appear, and stay after leaving and resuming); try a future time (blocked); switch kg/lb on Bench Press (88 lb ↔ 39.92 kg) and check History and Graph follow.
4. **Category filter (T3):** pick a category in two taps; search inside it; rename a category in Edit exercise; hide one in Settings > Categories and check it leaves the filter.
5. **Finish and Discard (T1, T6):** start a routine and leave at once: the button reads Discard workout and asks first; log one set: it turns into Finish workout; finish with a skipped exercise: Home and Calendar show the routine's name.
6. **Streak banner (T7):** the first exercise finished in a new week (with a streak of 2+) shows the floating banner at the bottom of Home for 5 seconds, once.
7. **Cardio walkthrough (T8):** create "Stairmaster" with Level, Calories and a custom "Floors"; log a session, kill the app from recents, reopen (the draft is there), finish; check Home, History (all), Calendar, the Graph, Statistics; edit and delete the session; add the activity to a routine and run it; Exercises never shows it.
8. **Export and import across a reinstall** with cardio and completions.
9. **Perf (optional):** the perf command in `KNOWN_ISSUES.md` with the phone connected.

**Owner decisions still open** (DECISIONS section 4): Q22 (Reset to now on a resumed draft), Q23 (should Edit exercise, Edit routine and Edit weight entry ask before discarding changes), Q24 (completion when the routine was deleted mid-run), Q25 (Calendar line for a run finished after midnight), Q26 (Statistics "0" label), Q27 (legacy cardio rows). Older: Q1, Q3, Q4, Q6, Q12 (release), Q19 (old Stairmaster sessions), Q20.

**Parked** (DECISIONS section 6, D46): backup safety (a "last backup" indicator or reminder), Analysis and personal records, routine targets and history, presets and tutorials, release readiness.

**Suggestions for the planner** (not decisions):

- Q23 is small and touches the swipe convention (an edge swipe on those screens discards silently today).
- Backup safety is the largest remaining risk for a local-only app; the export already exists, so a reminder is cheap.
- A phone perf run would settle whether long lists need work for TalkBack users.

## 6. Environment constraints (the build machine)

Unchanged from sprint 2 (`SPRINT2_REPORT.md` section 6), plus:

- The emulator (`WorkoutTracker_390x844`, AVD home `D:\AndroidAVD`) has held builds up to versionCode 5800 (debug screenshot build of T9).
- `git worktree` folders under `D:\AndroidAVD\tmp` hit Windows' path length limit on removal; delete them with `rd /s /q \\?\D:\…` and `git worktree prune`.

## 7. Installing on the owner's phone

`build/WorkoutTracker-T9-arm64.apk` (release, arm64, debug-signed, versionCode 2001, no network permission). It installs over the sprint 2 and earlier T builds without data loss (same package id and key). The first launch migrates the database to v3 if it is still v2. Older builds can't open a v3 database or import a v3 backup, so **export a backup first**. To go back: uninstall, reinstall the older APK, and import a backup made by that older build.
