# Workout Log

A local-first workout tracker for Android, built with Flutter. Data stays on the device; backups are a JSON file the user exports.

- How to work in this repo: [CLAUDE.md](CLAUDE.md)
- What the app does: [docs/PRODUCT_SPEC.md](docs/PRODUCT_SPEC.md)
- Build plan: [docs/MVP_PLAN.md](docs/MVP_PLAN.md)

## Commands

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # drift codegen
dart format .
flutter analyze
flutter test
flutter run                     # connected Android device/emulator
flutter build apk --release     # release build (check permissions, see CLAUDE.md)
```

## Fonts

Manrope and JetBrains Mono are bundled in `assets/fonts/` under the SIL Open Font License (licence texts alongside). Manrope's static weights (400/500/600/700) were instanced from the Google Fonts variable font with `fonttools varLib.instancer`.
