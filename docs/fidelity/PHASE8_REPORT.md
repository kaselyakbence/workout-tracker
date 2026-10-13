# Phase 8 report: full audit, accessibility, performance, release readiness

## Setup

- **Renders:** every screen and state at 390×844 dp in dark and light: `CAPTURE_DIR=… flutter test test/fidelity/capture_test.dart` (76 images, real fonts, sample profiles, fixed clock Mon 12 Oct 2026 17:00, lb).
- **Comparison:** each dark render beside its page of `docs/Workout Log – Dark wireframes v2.pdf`, both scaled to 390 dp wide. Light mode has no wireframe and was judged against `DESIGN_TOKENS.md`.
- **Device:** `WorkoutTracker_390x844` emulator (API 37) from `D:\AndroidAVD`, release build, TalkBack on.

## Full audit (dark, against the PDF)

| # | Screen | PDF page | Result | Accepted differences (decision) |
|---|---|---|---|---|
| 1 | Home | 1 | Match | — |
| 2 | Drawer | 2 | Match | App name "Workout Tracker" (D19). |
| 3 | Exercises | 3 | Match | Same-day rows in a different order: the seeder's times differ from the drawn ones. |
| 4 | New exercise | 4 | Match | The base profile has more categories than drawn. |
| 5 | Categories | 5 | Match | — |
| 6 | Tools | 6 | Match | — |
| 7 | Log | 8 | Match | Steppers pre-fill from the last set: 6, not the drawn 8 (D21). |
| 8 | History | 9 | Match | — |
| 9 | Graph | 10 | Match | — |
| 10 | Calendar | 11 | Match | `Sept 2026` (en_GB locale). |
| 11 | History (all) | 12 | Match | No ⋮ button (no spec actions). |
| 12 | Weight | 13 | Match | — |
| 13 | Settings | 7 | Match | — |
| 14 | Unfinished sheet | 14 | Match | — |
| 15 | Home first run | 17 | Match | — |
| 16 | Exercises empty | 18 | Match | — |
| 17 | Categories empty | 19 | Match | — |
| 18 | Log empty | 20 | Match | — |
| 19 | History empty | 21 | Match | — |
| 20 | Graph empty | 22 | Match | — |
| 21 | History (all) empty | 23 | Match | — |
| 22 | Calendar empty | 24 | Match | Pills start at the current month (CAL-1). The card is dashed per the markup; the PDF rasterises it solid. |
| 23 | Weight empty | 25 | Match | — |
| 24 | Import / Export | 15 | Match | Dialog centred (Phase 2 rule). |
| 25 | Edit session | 16 | Match | — |
| 26 | Edit exercise | 26 | Match | — |
| 27 | Edit category | 27 | Match | — |
| 28 | Hidden items | 28 | Match | — |

No new visual differences were found since the per-phase reports.

## Light mode

All 38 light states were reviewed (the 28 screens plus dialogs, sheets and secondary tabs). Every surface, border, chip, stepper, chart and dialog uses the light tokens. Accent text uses `accentText`, and no default Material colour or shape leaks through. Contrast is checked by `textContrastGuideline` on every screen (below).

## Robustness

- **Widths and text scale:** the new `test/features/full_app_robustness_test.dart` sweeps Home, the drawer, Exercises, Categories, Settings, Hidden items, the exercise screen, Edit exercise, Edit session and the startup error screen. It uses long names and four-digit weights, at 360 and 412 dp, 1.0× and 1.3×, and finds no overflow. Phases 4 to 7 sweep their own screens in more states.
- **Database won't open:** a recovery screen ("Your data couldn't be opened", Try again) replaces a crash. The file is never touched (`test/app/bootstrap_test.dart`).
- **Huge import:** files over 50 MB are refused before reading. Decoding and planning run off the UI thread (`Isolate.run`). A 3,000-entry backup (1.6 MB) exports in 225 ms, decodes and plans in 101 ms and imports in 210 ms (test VM).
- **Low storage on export:** when both "save as" and the share fallback fail, the dialog shows "The backup couldn't be saved." and stays open.
- **Locale and 12/24 h:** en_GB, en_US (12-hour, and 24-hour when the phone says so) and hu format correctly (`test/features/locale_and_zone_test.dart`). On the en_US emulator the app shows `10/13/2026` and `11:52 AM`.
- **Time zone change:** after moving from +02:00 to −04:00, past entries keep their original wall-clock time (TIME-2).

## Accessibility

- **Automated, on every screen in dark and light (52 tests):** 44 dp targets, labelled targets, text contrast, and a new guideline: every enabled button has a tap action (`test/helpers/a11y.dart`).
- **TalkBack smoke test (release build):** reading order and labels on Home are correct. Double-tap opens the drawer, the Tools and Weight cards, the stepper value dialog and Back.
- **Bug found and fixed:** TalkBack announced the icon buttons (menu, back, close, edit, share, remove set), the steppers' − / + and value, the date/time chips, the calendar days and the timer's play button, but a double-tap did nothing. Their `Semantics(excludeSemantics: true)` dropped the child's tap action. Widget tests missed it because `tester.tap` taps by position. The Home banner, Tools cards and Weight rows also exposed an empty, actionless "button" node next to the real one. Both patterns are fixed, and the new guideline fails if either comes back.

## Performance (seed: 3,000 entries, about 12,000 sets; profile build on the emulator)

| Scenario | Frames | Build avg / p90 | Raster avg / p90 | Frames over 16 ms (raster) |
|---|---|---|---|---|
| Exercises: fling the list | 216 | 2.8 / 3.8 ms | 10.7 / 18.0 ms | 36 |
| History (all), all time: fling | 221 | 2.5 / 3.5 ms | 8.8 / 15.7 ms | 22 |
| Calendar: swipe months | 143 | 2.5 / 3.7 ms | 11.2 / 17.9 ms | 24 |
| Home: first load | 11 | 9.3 / 18.4 ms | 8.7 / 10.0 ms | 1 |

The app's own work (build) is far inside the budget, and lists are lazy and queries indexed. The raster misses come from the emulator's GPU path; a real phone is needed to confirm (KNOWN_ISSUES).

## Release

- **Release APK** builds, installs and runs. Permissions: `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, `VIBRATE` and AndroidX's app-private receiver permission. **No `INTERNET`.**
- **Cloud backup off:** `android:allowBackup="false"`, so Auto Backup never copies the database (body measurements included) to Google Drive.
- **Draft launch icon:** an adaptive icon with a monochrome layer, plus a dark splash (Android 12+ splash API and legacy). It was checked under round, squircle and themed masks: the glyph sits inside the 66 dp safe zone. Awaiting owner approval (Q1).
- **Signing:** `android/key.properties` (git-ignored) is read when present, with debug signing as the fallback. Steps are in `docs/RELEASE.md`.

## MVP definition of done

| Item | Status |
|---|---|
| Every wireframed screen exists and matches, dark and light, including the nine empty states | Done (audit above) |
| All PRODUCT_SPEC rules implemented or listed as deviations | Done. 104 of 108 rule IDs are referenced in code, tests or DECISIONS. The other four (HOME-8, SET-2, SET-6, FMT-4) are implemented and visible in the audit. |
| Unit tests for domain logic; export/import round trip and idempotency | Done |
| Integration test: empty → exercise → sets → finish → Home, History, Calendar | Done; passes on the emulator |
| Killing the app mid-exercise loses nothing | Done (same integration test) |
| Hide/restore; delete confirmations | Done |
| Backup export/import on a real device with a file from another install | **Emulator only**; a real-phone check is pending (owner) |
| Rest timer matches TIMER rules or documented best effort | Done (Phase 7 matrix); audible sound on a real phone pending |
| No network permission; no analytics, ads or billing | Done |
| `flutter analyze` clean, `flutter test` green | Done (see the phase summary) |
