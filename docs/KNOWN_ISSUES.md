# Known issues and limits

What a tester or the owner may run into, as of the end of sprint 2 (phase S9). Deliberate design choices are in `DECISIONS.md`; this file lists rough edges and things not yet verified.

## Not yet verified on a real phone

All device testing so far ran on the `WorkoutTracker_390x844` emulator (Android API 37, gesture navigation, no audio). The owner's phone checks for sprint 2 are listed in the S1–S8 reports and summarised in `SPRINT2_REPORT.md`.

| Item | Why it matters | Owner check |
|---|---|---|
| Insets with 3-button navigation (S1) | The emulator can't show 3-button navigation. Tests cover a 48 dp inset on every screen. | Switch the phone to 3-button navigation and check Exercises' "+" and the end of every long list, including Routines and the run screen. |
| Rest timer end to end (S2, S5, S6) | Sound, idle after zero, per-exercise rest time and the ongoing countdown are covered by tests and the emulator, but not by a phone. | See the S6 matrix: screen off, backgrounded, swiped from recents, notification swiped away, permission denied, silent mode, battery saver. |
| Ongoing countdown on OEM skins | Some manufacturers hide or delay low-importance notifications, or stop alarms when the app is swiped away. | Part of the S6 matrix. |
| Swipe between tabs on a graph (S3) | The gesture split (chart scroll vs tab swipe) is tested in widget tests only. | Swipe on Bench Press's Graph with many points. |
| Migration of a real sprint 1 database (S4) | Tested with the exact v1 schema and fixtures. **Export a backup before installing.** | Install over the sprint 1 build and check history, drafts and settings. |
| Scrolling smoothness | On the emulator, the app's build work averages about 2 ms per frame (p90 < 4.2 ms). Some frames miss the raster budget on the emulator's GPU, as in sprint 1 (S9 numbers in `DECISIONS.md`). | Run the perf test on a phone (below). |
| Backup from another install | Export, uninstall, reinstall, import, now with routines in the file. | As written. |

Perf test on a phone: `flutter drive --profile --no-dds --driver=test_driver/perf_driver.dart --target=integration_test/perf_test.dart -d <device>`. It seeds about 3,000 entries and 10 routines into a temporary database and writes summaries to `build/perf/`.

## Limits by design

- **No cardio yet.** Cardio is deferred to the next sprint (D45). The "Distance and speed" setting is hidden. A hand-made version 2 backup with a cardio exercise still imports, but the app has no screen for it; files the app exports never contain one.
- **The ongoing rest countdown can be swiped away** (Android 14 and later). It comes back on the next timer change (−/+, pause and play, Add set). No foreground service by design (TIMER-12).
- **One routine runs at a time.** A run left alone for 12 hours is dropped on launch or resume; its logged exercises stay (ROUT-10).
- **Routines have no targets** (sets, reps or weights per exercise), and runs are not kept as history (parked, D32).
- **No automatic backup.** Data lives only on the phone, and Android cloud backup is off for privacy. A lost phone loses everything since the last export (backup reminders: Q6).
- **Backup files are not encrypted.** They contain body measurements. The export dialog says to keep the file safe.
- **Rest alert after force-stop:** Android cancels scheduled alerts when the user force-stops the app in Settings.
- **Rest alert may be late** unless the user allows "Alarms & reminders". The Log screen shows a one-line hint while a timer runs.
- **English only.** Dates, times and numbers follow the device locale; UI text is English.
- **Portrait phones only.**
- **Very large imports** are capped at 50 MB per file.

## Placeholders awaiting the owner

- Application id `com.example.workouttracker`, the name "Workout Tracker" and the draft launch icon (Q1). Play rejects `com.example.*`.
- Privacy policy URL (Q3); the text is drafted in `PRIVACY_POLICY.md`.
- Without `android/key.properties`, the release build is signed with the debug key (`RELEASE.md`).

## Cosmetic differences from the wireframes (accepted)

Sprint 1: listed per screen in `docs/fidelity/PHASE8_REPORT.md`. Sprint 2: listed in `docs/fidelity/SPRINT2_AUDIT.md`. In short:

- Dialogs are vertically centred.
- en_GB writes `Sept`.
- Text lines are rounded to whole dp by Flutter (at most 0.4 dp per line).
- The cardio screens and the Cardio type are not built (D45).
