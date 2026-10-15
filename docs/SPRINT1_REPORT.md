# Sprint 1 report: the MVP build (for sprint 2 planning)

Written 2026-10-15 by the implementing agent, for the agent planning sprint 2. Read it with `docs/TEST_NOTES.md` (the owner's findings from device testing, the main input for sprint 2). The repo's own rules are in `CLAUDE.md`. Every deviation from the spec is logged in `docs/DECISIONS.md`. This report summarises them and points there, so it doesn't restate them.

## 1. Where things stand

- **Status:** all phases of `docs/MVP_PLAN.md` (0–8) are done and committed. The last phase commit is `9a95465` ("phase 8: hardening, accessibility fixes and release readiness"). App version `0.1.0+1`.
- **Owner testing:** since 2026-10-13 the owner has run the release APK (debug-signed, placeholder package id) on their own phone with their real history imported from the old app (2,545 sessions, 11,320 sets). Seven findings so far, all in `TEST_NOTES.md`.
- **Uncommitted work in the tree (commit it, or decide, before sprint 2 starts):**

| Change | State |
|---|---|
| Fix: import froze on a real phone (background-isolate bug, see section 4) | Done, tested, verified on a release build. `lib/app/services/backup_tasks.dart`, dialog, tests, DECISIONS and CLAUDE.md entries |
| Old-app migration script `tools/old_app_migration/convert.py` + 8 unit tests on synthetic data | Done; used once to produce the owner's import file |
| `docs/TEST_NOTES.md` | Owner's findings, converted and clarified with the owner |
| `test/app/navigation_bar_insets_test.dart` | Reproduces TEST_NOTES 5 and 6; skipped (`_skipUntilFixed`) until the fix lands |

- **Checks on the current tree:** `dart format` clean, `flutter analyze` clean, `flutter test` 677 passed, 38 skipped. The skips are 34 screenshot-capture tests that run only with `CAPTURE_DIR`, plus the 4 reproduction tests. The migration script's tests pass.
- **Size:** about 16,900 lines of Dart in `lib/` (excluding generated code, 123 files) and about 9,200 lines of tests (50 test files plus 2 on-device tests).

## 2. What was built

Everything below follows `PRODUCT_SPEC.md` unless DECISIONS says otherwise. Spec rule ids are in brackets.

**Exercises and categories** (EX-1..13)
- Create, rename and recategorise; the type can't change after creation, enforced by a database trigger.
- Hide and restore, never delete (Settings > Hidden items).
- Names are unique case-insensitively, hidden items included.
- The Exercises list has search, category chips, top set and "last completed".
- Categories show as a 2-column grid.
- Two exercise types: Reps & weight, Reps only.

**Logging** (LOG, DRAFT, TIMER-1..4)
- Log screen: steppers (pre-filled from the draft's last set, else the last finished set), typed input, Add set, set list with delete, notes, date/time chips (no future times).
- Sets are a persisted draft until Finish exercise.
- Drafts expire after N days (setting; purged on launch, resume and Home).
- Home banner and sheet for unfinished exercises: Resume, Save as finished, Discard.

**Rest timer** (TIMER-1..9)
- Starts on Add set; −/+ 15 s, reset, play/pause.
- App-global and `endsAt`-based; plays a sound on completion.
- In the background, a scheduled notification with sound. It is exact when the user allows "Alarms & reminders", inexact otherwise, with a hint on the Log screen.
- No foreground service (the Phase 7 spike rejected it; see DECISIONS).

**History and editing** (HIST, GRAPH)
- Per-exercise History tab.
- Edit session (sets, date/time), and Delete session after confirmation.
- Graph tab with a custom "lollipop" chart: max weight / volume / max reps, a date range, best and sessions tiles.

**Home** (HOME-1..9)
- Latest workout (entries grouped by a 4-hour gap), four stat tiles, per-exercise cards.
- Share as plain text.
- A first-run variant when nothing is logged yet.

**Tools**
- History (all) with a date range.
- Calendar: month pills, day markers, a day card that opens History (all) for that day.
- Weight: body weight, body fat and extra measurements (log, history with deltas, graph, edit/delete).
- Import / Export modal.

**Backup** (IO, `EXPORT_FORMAT.md`)
- Versioned JSON with validation and a preview with counts.
- Import is idempotent (ids) and merges by name; a type clash gets a `(2)` suffix (D23, D31).
- Applied in one transaction.
- Export uses the system "save as", with share as the fallback.
- Files over 50 MB are refused; parsing runs off the UI thread.

**Settings**
- Theme (dark default, light, system), weight unit (kg default; one global unit), rest timer default, draft retention, week start.
- Import / Export, Hidden items.

**Cross-cutting**
- Dark and light token sets, verified on every screen.
- Bundled fonts (Manrope, JetBrains Mono); own icon paths copied from the wireframes (no icon package).
- Locale-aware dates and numbers (12/24-hour); time zones stored per instant (TIME-1..7).
- 44 dp targets, TalkBack labels and actions, 1.3× text checked at 360 and 412 dp.

**Release readiness**
- Release APK has no `INTERNET` permission; `allowBackup="false"` (no cloud copy of health data).
- Draft adaptive icon and dark splash.
- Signing via a git-ignored `key.properties`.
- `docs/RELEASE.md`, `docs/PRIVACY_POLICY.md` (draft), `docs/KNOWN_ISSUES.md`.

**Tooling** (used in sprint 2 too)
- Debug entry point `lib/debug/main_debug.dart`: fixed clock and seed profiles from `WIREFRAME_SAMPLE_DATA.md`, unreachable in release.
- Screenshot harness `test/fidelity/capture_test.dart` (every screen, both themes, no emulator needed) and markup-measured layout tests.
- On-device happy-path test (`integration_test/`), including "kill the app mid-exercise".
- Profile-mode perf run on 3,000 seeded entries.

**Dependencies**
- Runtime: flutter_riverpod, go_router (pinned 17.x), drift + drift_flutter, intl, uuid, path_provider, path_parsing, audioplayers, share_plus, file_picker, flutter_local_notifications, timezone.
- No analytics, ads, billing or network code.

## 3. How development went

**Process.** The agent built one `MVP_PLAN` phase at a time. Each ended with format, analyze and tests, a commit, a six-part report and a stop for owner review; the owner answered open questions between phases. Phases 0–8 ran over 2026-10-12 and 2026-10-13. One mid-course review ("Review 1", after Phase 3) re-measured everything against the wireframe markup. The owner moved the background timer into Phase 7 (D29), so the plan has 8 phases, not 9.

**Visual fidelity took the most effort.** The owner requires the app to match the wireframes exactly, not approximately. What made the difference:
- Measuring from the `.dc.html` markup instead of estimating from images.
- Comparing app screenshots side by side with the PDF.
- Automated layout tests against markup values.

Recurring causes of 1–7 dp drift, now fixed and written up as CLAUDE.md gotchas:
- Material's default line height leaking into text.
- CSS border-box versus Flutter borders.
- Content-box minimum heights.
- Text-field padding.

The final audit (Phase 8) found no new differences on any of the 28 screens; the accepted differences are listed in DECISIONS. Light mode has no wireframe and was judged against the tokens.

**Spec gaps were small.** Most were resolved by owner decisions D18–D31 or recorded as assumptions (A1–A14). "Not wireframed" items were built minimally and logged (section 3 of DECISIONS). Conflicts between the spec and the wireframes were logged, never resolved silently.

**Bugs worth knowing about, and what they taught:**
- **TalkBack (Phase 8):** icon buttons, steppers, date chips, calendar days and the timer button could be focused but not activated. Widget tests tap by position and couldn't see it. A custom accessibility guideline now fails the suite if it recurs.
- **Background alerts (Phase 7):** the timer's own completion tick cancelled the background alert; found only by a manual matrix on the emulator.
- **Import froze on the owner's phone (after Phase 8):** the background-isolate task captured the dialog's state, and tests ran that work inline, so they never saw it. Fixed; two tests now use a real isolate.
- **Bottom insets with 3-button navigation (TEST_NOTES 5, 6):** missed because the emulator uses gesture navigation. Reproduced in a test; not yet fixed.
- **The pattern:** the expensive bugs were the ones where the test environment differs from a phone (fake taps, inline isolates, gesture navigation, emulator GPU). Sprint 2 should budget real-device checks for anything touching the system: notifications, insets, files, background work.

**Performance.** With 3,000 entries the app's own frame work is about 2.5 ms on average, far inside the budget. On the emulator 10–17 % of frames missed the raster budget, attributed to the emulator's GPU. Real-device numbers are still open.

## 4. Deviations and accepted differences (summary)

All are in `DECISIONS.md`, sections 1 and 5. The ones a planner is most likely to trip over:
- One global weight unit, kg by default (D18; UNIT-2). TEST_NOTES 4 asks to change this.
- The rest timer's −/+ never change the default (TIMER-3). TEST_NOTES 3 asks to change this.
- Dialogs are vertically centred instead of the drawn fixed offset.
- History (all) has no "More options" menu (no spec actions).
- Calendar pills start at the first logged month (CAL-1). Locale month names (`Sept`).
- The Log steppers pre-fill from the last set (D21).
- Material pickers are English-only. `flutter_localizations` conflicts with `intl` on the current Dart; it is also why go_router is pinned to 17.x. A Flutter SDK upgrade would unblock both.
- **Not done in the app by design:** the old-app migration. It is a separate script (`tools/old_app_migration/`), already written and used.

## 5. Open items carried into sprint 2

**Owner decisions still open** (DECISIONS section 4):
- Q1: final name, package id and icon. Play rejects `com.example.*`, and the id can't change after the first upload.
- Q3: privacy policy URL.
- Q4: Play testing requirements.
- Q6: backup reminders.
- Q12: keep Android cloud backup off?
- `EXPORT_FORMAT.md` import step 5 still describes the old suffix rule; the owner must edit it (the agent may not), and it should be done with the sprint 2 format additions below.

**Not yet verified on a real phone** (`KNOWN_ISSUES.md`):
- Scrolling smoothness.
- Rest-alert sound, including silent mode.
- OEM battery savers delaying alerts.
- Backup export/import across installs. This one is still an MVP definition-of-done item; the owner's migration import partly covers it.

**Placeholders:** the debug-signed APK and placeholder id. Moving to the final id means a new app install; data moves through Export → Import.

## 6. Sprint 2 input: the owner's findings

Full detail, the owner's answers and the spec impact are in `TEST_NOTES.md`. Technical notes for planning:

| # | Item | Type | Technical shape | Depends on / groups with |
|---|---|---|---|---|
| 5, 6 | + button and list ends under the 3-button navigation bar | bug, confirmed | One change in `AppScaffold`: the empty banner slot passed as `bottomNavigationBar` takes the bottom inset from the body and doesn't apply it. Fix there and in `WireframeFabLocation`; un-skip `navigation_bar_insets_test.dart`. Small. | Must keep the reserved banner slot working (ads later, D16) |
| 1 | Remove Home's + button | improvement | Small code change, but it changes HOME-6 and wireframe 1 (owner-approved spec change, log in DECISIONS). | none |
| 2 | Timer returns to the rest time when it reaches zero | improvement | Pure domain change in `RestTimerState` (no "done" state left showing 00:00), plus tests. Small. | Do with 3 |
| 3 | Rest time per exercise (−/+ while idle saves it; reset and finish return to it) | improvement | First **schema migration** (v1 → v2: a nullable rest time on exercises), repository, timer controller, an additive optional backup field. Medium. | Shares the v2 migration with 4; with 2 and 7 |
| 7 | Ongoing countdown notification while the timer runs | improvement | `flutter_local_notifications` ongoing notification with a countdown chronometer, kept in sync with `TimerAlertsWatcher`; no new permissions. Users can swipe it away on Android 14+ (accepted unless the owner wants a foreground service, which brings Play review). Medium; needs real-device testing. | Timer work (2, 3) |
| 4 | Weight unit per exercise (totals stay in the Settings unit) | improvement | The largest item. Same v2 migration (a nullable unit on exercises) and backup field. Every place that formats or parses an exercise's weight (Log, History, Edit session, Graph, Home rows, Exercises list top set, share text) must take the exercise's unit; Home totals keep the global one. New control on New/Edit exercise (not wireframed). Large. | After 3, sharing its migration |

**Planning notes:**
- **Schema migration:** v2 would be the app's first. `CLAUDE.md` forbids editing v1; add a migration step with migration tests, from v1 data to v2. Do 3 and 4 in one migration if they ship together.
- **Backup format:** new optional fields keep `schemaVersion` 1 (EXPORT_FORMAT "Versioning"), but the owner has to update `EXPORT_FORMAT.md`, and the importer must accept files without them.
- **UI work:** it falls under the visual-fidelity protocol in `CLAUDE.md`. The new controls for 3 and 4 have no wireframe, so they are built minimally and logged as "Not wireframed".
- **Real-device checks:** 5/6 need a phone or an emulator with 3-button navigation, and 7 needs a phone.
- **TEST_NOTES** stays the intake file: new findings get new numbers, and fixed items are marked `fixed`, not deleted.

## 7. Environment constraints (the build machine)

- **C: is almost full** (about 1.6 GB free of 238 GB on 2026-10-14). The Flutter test compiler crashed writing to the temp folder. Workaround: set `TMP`/`TEMP` to `D:\AndroidAVD\tmp\flutter` for Flutter commands. The owner has been told; nothing on C: was deleted.
- **RAM:** the PC has 15.8 GB with about 1 GB free while the emulator runs. The AVD (`WorkoutTracker_390x844`, on D: by owner request) has only 2 GB of guest RAM. Its launcher often hangs on "Pixel is starting…", and it never shows the 3-button navigation bar, so that mode can't be tested on it. Its first 5 minutes after boot are too loaded to use. Stop the Gradle daemon (`android/gradlew --stop`) after builds.
- **Recommendation:** for 5, 6 and 7, test on the owner's phone or a second, lighter AVD. Free space on C: first.
