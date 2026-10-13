# Known issues and limits (MVP)

What a tester or the owner may run into, as of Phase 8. Deliberate design choices are in `DECISIONS.md`; this file lists rough edges and things not yet verified.

## Not yet verified on a real phone

All device testing so far ran on the `WorkoutTracker_390x844` emulator (Android API 37).

| Item | Why it matters | Owner check |
|---|---|---|
| Scrolling smoothness | On the emulator, build times are well within budget (avg ≈ 2.5 ms, p90 < 4 ms), but 10–17 % of frames miss the 16 ms raster budget. That is typical of the emulator's GPU, but has to be confirmed on hardware. | Run the perf test on a phone (below) or scroll Exercises, History (all) and Calendar after seeding. |
| Rest timer alert sound | The emulator has no audio. Notification timing was verified (on time with "Alarms & reminders", up to ~8 s late without). | Background the app during a rest and listen, with ringer on and in silent mode. |
| OEM battery savers | Some manufacturers (Xiaomi, Huawei, Samsung "deep sleep") delay or drop scheduled alerts beyond stock Android. | Try on the owner's phone. |
| Backup from another install | The MVP definition of done asks for export/import across installs on a real device. | Export, uninstall, reinstall, import. |

Perf test on a phone: `flutter drive --profile --no-dds --driver=test_driver/perf_driver.dart --target=integration_test/perf_test.dart -d <device>`. It seeds about 3,000 entries into a temporary database and writes summaries to `build/perf/`.

## Limits by design (MVP)

- **No automatic backup.** Data lives only on the phone; Android cloud backup is switched off for privacy. A lost phone loses everything since the last export. (Backup reminders: Q6, post-MVP.)
- **Backup files are not encrypted.** They contain body measurements. The export dialog says to keep the file safe.
- **Rest alert after force-stop:** Android cancels scheduled alerts when the user force-stops the app in Settings. Swiping the app away is fine.
- **Rest alert may be late** unless the user allows "Alarms & reminders". The Log screen shows a one-line hint while a timer runs.
- **English only.** Dates, times and numbers follow the device locale (12/24-hour included); UI text is English.
- **Portrait phones only.** No landscape or tablet layout.
- **Very large imports** are capped at 50 MB per file (about 30 times the 3,000-entry test set).

## Placeholders awaiting the owner

- Application id `com.example.workouttracker`, name "Workout Tracker" and the draft launch icon (Q1). Play rejects `com.example.*`.
- Privacy policy URL (Q3); text drafted in `PRIVACY_POLICY.md`.
- Without `android/key.properties` the release build is signed with the debug key (`RELEASE.md`).

## Cosmetic differences from the wireframes (accepted)

Listed per screen in `docs/fidelity/PHASE8_REPORT.md`. In short: dialogs are vertically centred; `Sept` instead of `Sep` (en_GB locale data); History (all) has no "More options" button (no spec actions); the Log steppers pre-fill from the last set.
