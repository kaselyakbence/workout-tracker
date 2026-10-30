# Known issues and limits

What a tester or the owner may run into, as of the end of sprint 3 (phase T9). Deliberate design choices are in `DECISIONS.md`; this file lists rough edges and things not yet verified.

## Not yet verified on a real phone

All sprint 3 device testing ran on the `WorkoutTracker_390x844` emulator (Android API 37, **gesture navigation**, no audio). The sprint 2 phone checks passed (2026-10-18). The sprint 3 phone checks are listed at the end of each T phase report and gathered in `SPRINT3_REPORT.md`.

| Item | Why it matters | Owner check |
|---|---|---|
| Swipes with 3-button navigation (T4, T7, T8) | The emulator can't show 3-button navigation, where the left edge belongs to the app. Widget tests cover every page type. | Every row of the swipe table (`CLAUDE.md`): edge swipe on main pages opens the menu, elsewhere goes back; soft swipes between main pages, tabs (exercise, cardio, Weight), weeks (History (all)), months (Calendar) and windows (Statistics). No conflict with the graph, month pills or range chips. |
| Edge swipe with gesture navigation (NAV-16) | With gesture navigation the system's edge swipe is Back; the app must not also open the menu. Tested on the emulator and in widget tests. | If you can borrow a phone with gesture navigation: an edge swipe on Home is the system's Back only. |
| The Log screen at your font size (T2) | Six sets fit above the bottom bar at 390 × 844 and default text; the date/time modal and the `kg \| lb` switch were tested at 1.3x. | Log a long session; change the time; switch kg and lb. |
| Streak banner timing (T7) | 5 seconds, once per week, floats at the bottom; covered by tests with a fake clock. | Finish the first exercise of a new week. |
| Cardio walkthrough (T8) | The Log screen's draft writes and the edge swipe on the cardio tabs. | The T8 acceptance line: create "Stairmaster" with Level, Calories and a custom "Floors", log, kill the app, finish, check Home, History, Calendar, Graph, Statistics, edit, delete, add to a routine, export and re-import. |
| Migration of your real sprint 2 database (T5) | Tested with the exact v1 and v2 schemas and fixtures. **Export a backup before installing.** | Install over the sprint 2 build and check history, drafts, routines and settings. |
| Scrolling smoothness | Emulator, profile mode, with semantics on (the test harness's default, as TalkBack would): 3.5 to 10 ms of UI work per frame on long lists, 4 ms on Statistics. Raster misses come from the emulator's GPU, as before. | Run the perf test on the phone (below). |
| Backup across a reinstall | Export, uninstall, reinstall, import, now with cardio and routine completions. | As written. |

Perf test on a phone: `flutter drive --profile --no-dds --driver=test_driver/perf_driver.dart --target=integration_test/perf_test.dart -d <device>`. It seeds about 3,000 entries, 300 cardio sessions and 10 routines into a temporary database and writes summaries to `build/perf/`.

## Limits by design

- **One routine runs at a time.** A run left alone for 12 hours is dropped on launch or resume; its logged exercises stay (ROUT-10). Discard is offered only while nothing in the run is done or in progress (ROUT-17).
- **A routine deleted during its run** records no completion when the run finishes (the run does not keep the name; Q24).
- **Routines have no targets** (sets, reps or weights per exercise) and runs are not kept as history beyond the completion line (parked).
- **Cardio fields are never deleted**, only hidden; their values stay in History. Custom units are not converted.
- **Legacy cardio rows** from a hand-made sprint 2 backup show in the Cardio list without durations; the app's own export of such a row is refused on import (Q27). Your data has none.
- **The ongoing rest countdown can be swiped away** (Android 14 and later). It comes back on the next timer change. No foreground service by design (TIMER-12).
- **No automatic backup.** Data lives only on the phone, and Android cloud backup is off for privacy. A lost phone loses everything since the last export (backup safety is parked, Q6).
- **Backup files are not encrypted.** They contain body measurements. The export dialog says to keep the file safe.
- **Rest alert after force-stop:** Android cancels scheduled alerts when the user force-stops the app in Settings.
- **Rest alert may be late** unless the user allows "Alarms & reminders". The Log screen shows a one-line hint while a timer runs.
- **English only.** Dates, times and numbers follow the device locale; UI text is English.
- **Portrait phones only.**
- **Very large imports** are capped at 50 MB per file.

## Placeholders awaiting the owner

- *Resolved in sprint 5 (V4):* the id is `com.kaselyakbence.workouttracker`, the name "Workout Tracker", the icon kept (REL-1, REL-2, REL-5).
- The privacy policy page at `AppInfo.privacyPolicyUrl` (PRIV-2, proposed URL) is hosted by the owner; until then the About link opens a page that does not exist. Its section 4 on permissions is still open (Q51).
- Without `android/key.properties`, the release build is signed with the debug key (`RELEASE.md`).

## Cosmetic differences from the wireframes (accepted)

Sprint 1: `docs/fidelity/PHASE8_REPORT.md`. Sprint 2: `docs/fidelity/SPRINT2_AUDIT.md`. Sprint 3: `docs/fidelity/SPRINT3_AUDIT.md`. In short:

- Dialogs and the Date and time modal are vertically centred.
- en_GB writes `Sept`.
- Text lines are rounded to whole dp by Flutter (at most 0.4 dp per line).
- The category filter sheet is as tall as its rows; the Statistics range chips scroll at 390 dp; cardio graph chips wrap onto a second row with many fields.
- The `kg | lb` switch's targets are 44 × 44 (drawn 40 × 44).
