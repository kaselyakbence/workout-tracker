<p align="center">
  <img src="docs/store/listing/feature_graphic_1024x500.png" alt="Workout Tracker: log your training, see your progress. No account, everything stays on your phone." width="100%">
</p>

# Workout Tracker

[![Checks](https://github.com/kaselyakbence/workout-tracker/actions/workflows/checks.yml/badge.svg?branch=main)](https://github.com/kaselyakbence/workout-tracker/actions/workflows/checks.yml)

**A simple, fast and private gym log for Android.** Pick an exercise, set the reps and weight, tap _Add set_. That's it.

There is no account to create and nothing is uploaded. Your workouts stay on your phone.

> **Status:** in closed testing on Google Play. [Want to try it?](#join-the-test)

## Log a workout in seconds

<p align="center">
  <img src="docs/readme/log.png" width="31%" alt="Logging Bench Press: reps and weight with plus and minus buttons, the sets so far and a rest timer">
  <img src="docs/readme/stopwatch.png" width="31%" alt="Full-screen stopwatch during a plank, 32 seconds into a 1 minute goal">
  <img src="docs/readme/home.png" width="31%" alt="Home screen with the last workout, its totals and a 4 week streak">
</p>

- **Big buttons, little typing.** The app suggests numbers from your last session, so you often only tap _Add set_.
- **Saved as you go.** Leave halfway through an exercise and Home offers to pick up where you stopped. Unfinished exercises are kept for a few days, and you can change how long in Settings.
- **Rest timer** that alerts you when it's time for the next set.
- **Stopwatch** for exercises you hold, such as planks and dead hangs, with a 3-second countdown to get into position.
- **Typo check.** Enter 600 kg instead of 60 kg and the app points it out, without getting in your way.
- **Kilograms or pounds**, chosen separately for each exercise if you like.

## See your progress

<p align="center">
  <img src="docs/readme/graph.png" width="31%" alt="Graph of the heaviest Bench Press weight over three months">
  <img src="docs/readme/records.png" width="31%" alt="List of personal records for five exercises">
  <img src="docs/readme/calendar.png" width="31%" alt="Calendar with the training days marked and the routine done on the chosen day">
</p>

- **History and graphs** for every exercise: heaviest weight, total volume, most reps or longest hold.
- **Personal records**, with a note when you set a new one.
- **Calendar** of the days you trained, with the routines and exercises of each day.
- **Statistics** for the last weeks, months or all time, including your most trained exercises.
- **Weekly streak**, with optional reminders before it ends.

## Follow a routine

<p align="center">
  <img src="docs/readme/routine-run.png" width="31%" alt="A routine in progress, with Bench Press and Pull-Up linked as a superset and marked as next">
  <img src="docs/readme/superset.png" width="31%" alt="Logging a superset of Bench Press and Pull-Up round by round">
  <img src="docs/readme/finished.png" width="31%" alt="A finished routine: rated 4 of 5 stars with a note, its totals and every set, one of them a new record">
</p>

- Build routines such as _Push day_ or _Leg day_, and see what's done and what's next as you train.
- Machine taken? **Swap or skip** an exercise just for today. The routine itself doesn't change.
- Link two to four exercises into a **superset** to do them back to back.
- **Rate the workout** when you're done, from 1 to 5 stars with a note, and look back at it later.

## Track your cardio

<p align="center">
  <img src="docs/readme/cardio-intervals.png" width="31%" alt="A Stairmaster session split into three intervals with different levels">
  <img src="docs/readme/cardio-graph.png" width="31%" alt="Graph of Stairmaster session durations">
</p>

- Treadmill, outdoor runs, bike, rowing, stairs, or **any activity you add yourself**.
- Choose what each one records: distance, speed, incline, level, calories, or something of your own.
- Split a session into **intervals**, for example a warm-up, a hard part and a cool-down.

## Follow your body

<p align="center">
  <img src="docs/readme/weight-log.png" width="31%" alt="Logging weight, body fat, muscle mass and waist, with the last value under each">
  <img src="docs/readme/weight-graph.png" width="31%" alt="Line graph of body weight over three months, with a 7-day average">
</p>

- **Body weight, body fat, muscle mass, water, waist and chest**, or a measurement of your own. Show only the ones you use.
- **A graph that shows the trend**, not the ups and downs of single days, from the last month to all time.

## Make it yours

<p align="center">
  <img src="docs/readme/themes.png" width="100%" alt="The Home screen in the four themes: Cobalt, Blush, Forest and Neon">
</p>

- **Four themes** (Cobalt, Blush, Forest and Neon), each in light and dark. The app icon changes to match.
- Create your own exercises and categories, or start from **ready-made packs** such as Push, Pull and Legs.

## Your data stays yours

- **No account, no cloud, no tracking.** The app doesn't even ask Android for internet access.
- **You make the backups.** Export everything to a single file whenever you want, and import it on a new phone. There is no automatic backup, so it's worth doing now and then. The file isn't encrypted, so keep it somewhere safe.
- **About the ads:** this test version shows placeholder banners marked "Sample ad". They are drawn by the app itself, nothing is sent anywhere, and you can switch them off in the menu.

Read the full [privacy policy](https://kaselyakbence.github.io/workout-tracker-privacy/privacy).

## Join the test

Workout Tracker is currently in **closed testing**, so you won't find it by searching Google Play yet. If you'd like to try it, you're welcome to join:

1. Write to **[kaselyakbence.dev@gmail.com](mailto:kaselyakbence.dev@gmail.com?subject=Workout%20Tracker%20test)** and say you'd like to test the app.
2. Include the email address of the Google account you use on your Android phone. Google Play needs it to give you access.

I'll reply with how to install it. Feedback of any kind is welcome.

## Good to know

- Works on Android phones (Android 7.0 or newer), in portrait. An iPhone version is planned for later.
- The app is in English. Dates and numbers follow your phone's settings.
- The names and numbers in the screenshots are sample data. The app starts empty.

---

## How it's built

Workout Tracker is written in [Flutter](https://flutter.dev), with Riverpod for state and [drift](https://drift.simonbinder.eu) on SQLite for storage. Everything you log stays in that database on the phone, and backups are plain JSON files.

**The rules are separate from the screens.** Records, streaks, unit conversion, supersets and the rest are plain Dart in [`lib/domain`](lib/domain), which imports neither Flutter nor the database. Screens reach the data only through repositories.

```
lib/
  core/       clock, units, formatting
  domain/     the rules of the app, in plain Dart
  data/       database, migrations and repositories
  features/   one folder per area: home, logging, routines, cardio, tools, settings, ...
  shared/     widgets used by several features
  app/        theme, navigation, gestures, notifications
```

**Updates must not lose anyone's training history.** A gym log is worth as much as the years in it, and there is no copy on a server.

- The database is at version 8. Every step from an older version is [tested against a frozen copy](test/fixtures) of that version's real schema.
- The app reads backups from every earlier version of the format, and the tests import one of each.
- An import runs in a single transaction: it either finishes or changes nothing.

**More than 3,000 automated tests** cover the rules, the database, the screens and accessibility (labels, touch targets, contrast in all eight colour schemes and larger text). Time always comes from a clock the tests control, so timers and streaks are tested without waiting. Formatting, static analysis and all tests [run on every push](.github/workflows/checks.yml).

**Privacy is checked too.** Each release build is inspected before upload, and one that asks for internet access is not released.

To run it, install Flutter, connect an Android phone or start an emulator, then:

```bash
flutter pub get
flutter run
```

Before committing a change:

```bash
dart run build_runner build      # only after changing the database; commit the *.g.dart files
dart format .
flutter analyze
flutter test
```

More detail:

- [Product spec](docs/PRODUCT_SPEC.md): what the app does, rule by rule
- [Data model](docs/DATA_MODEL.md) and [backup file format](docs/EXPORT_FORMAT.md)
- [Decision log](docs/DECISIONS.md): what was decided and why, including the assumptions
- [Release guide](docs/RELEASE.md)
- [CLAUDE.md](CLAUDE.md): conventions for working in this repo

**Fonts:** Manrope and JetBrains Mono are bundled in `assets/fonts/` under the SIL Open Font License (licence texts alongside). Manrope's static weights (400/500/600/700) were instanced from the Google Fonts variable font with `fonttools varLib.instancer`.
