# Release guide

How to build a signed release of Workout Tracker. Nothing secret is ever committed: the keystore and its passwords stay on the machine that signs.

## Before the first release (owner decisions)

*Sprint 5: decided by the owner (V0) and applied in phase V4. Name **Workout Tracker**, id `com.kaselyakbence.workouttracker` (`applicationId` and `namespace`; `MainActivity` moved to the matching Kotlin package), version `0.5.0+1` (D98, REL-1 to REL-3); the current icon is kept (REL-5); the policy URL is `AppInfo.privacyPolicyUrl` (PRIV-2, A69), its test-stage text `docs/PRIVACY_POLICY.md`, the go-live text `docs/PRIVACY_POLICY_LIVE.md` (D100). The bullets below are the original questions.*

**The new id is a new app.** Android installs it next to the old `com.example.workouttracker` install, with an empty database. Export a backup from the old install first, import it into the new one, check it, and only then uninstall the old one (REL-2).

- **Application id** (Q1). Today it is the placeholder `com.example.workouttracker` in `android/app/build.gradle.kts`. Google Play rejects `com.example.*`, and the id can never change after the first upload. Pick it before signing anything.
- **App name** (Q1). `android:label` in `android/app/src/main/AndroidManifest.xml` and `Strings.appName`.
- **Launch icon** (Q1, sprint 6 W5). One icon per theme (ICON-1, ICON-9, ICON-10; sprint 7 X2): the barbell placeholder in white on each theme's light-mode `primary`, Neon's dark glyph on lime, as four adaptive icons (`mipmap-anydpi-v26/ic_launcher.xml` Cobalt, `ic_launcher_blush.xml`, `ic_launcher_forest.xml`, `ic_launcher_neon.xml`: a background colour in `values/ic_launcher_background.xml`, a vector foreground `drawable/ic_launcher_foreground*.xml` each, the shared monochrome layer) plus legacy PNGs (`mipmap-*/ic_launcher*.png`), switched as launcher aliases (DECISIONS W5). To replace the glyph with the owner's icon, swap the three foregrounds and the monochrome layer (108 dp canvas, artwork inside the central 66 dp circle) and regenerate the 20 PNGs (`scripts/launcher_icons.py` draws the placeholder). The Play listing icon is `docs/store/icon-cobalt-light-512.png` (the owner's new icon; the launcher icons follow in sprint 7). Listing text and graphics: `docs/store/`. **Release notes (ICON-6):** changing the theme changes the home screen icon; the app may close and the icon can take a moment; on some launchers a home-screen icon disappears and must be re-added from the app drawer (also once after this update).
- **Privacy policy URL** (Q3). Play requires a public URL. The text is drafted in `docs/PRIVACY_POLICY.md`.

## 1. Create the upload key (once)

```bash
keytool -genkey -v -keystore ~/workout-tracker-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

- Keep the `.jks` file **outside the repository** and back it up somewhere safe (a password manager, an encrypted drive). With Play App Signing, Google holds the app signing key, and this upload key can be reset through Play support if it is lost. Losing it is still a delay.
- Never commit it. `.gitignore` already excludes `*.jks`, `*.keystore`, `*.p12` and `android/key.properties`.

## 2. Point the build at the key

Create `android/key.properties` (git-ignored):

```properties
storePassword=<keystore password>
keyPassword=<key password>
keyAlias=upload
storeFile=C:/Users/<you>/workout-tracker-upload.jks
```

`android/app/build.gradle.kts` reads this file. When it is missing, the release build is signed with the debug key, so `flutter build apk --release` still works locally. Such a build **cannot** be uploaded to Play.

## 3. Version

Bump `version:` in `pubspec.yaml` (`0.5.0+1` = versionName `0.5.0`, versionCode `1`). Every Play upload needs a higher versionCode (sprint 6, W1: `0.6.0+2`, provisional until the owner confirms the last uploaded build, Q58). Keep `AppInfo.version` and `AppInfo.build` (`lib/core/app_info.dart`) equal to the two halves; a unit test checks them, and Settings > About shows them ("Version 0.5.0 (1)").

## 4. Build and check

```bash
dart format . && flutter analyze && flutter test
flutter build appbundle --release                  # for Play: build/app/outputs/bundle/release/app-release.aab
flutter build apk --release                        # for a phone: build/app/outputs/flutter-apk/app-release.apk
aapt2 dump permissions build/app/outputs/flutter-apk/app-release.apk
```

The permission list must be exactly:

| Permission | Why |
|---|---|
| `POST_NOTIFICATIONS` | Rest timer alert while the app is in the background (asked on first timer start) |
| `SCHEDULE_EXACT_ALARM` | On-time rest alerts if the user allows "Alarms & reminders" (optional) |
| `VIBRATE` | Rest timer alert (added by `flutter_local_notifications`) |
| `…DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` | App-private, added by AndroidX |

**No `INTERNET`.** If anything else appears, a dependency added it: find it before shipping. `url_launcher` (the privacy policy link, sprint 5) adds no permission, only a `<queries>` entry for `https` VIEW intents in the manifest, so the link can find a browser.

Cloud backup must stay off (health data never leaves the device unless exported):

```bash
aapt2 dump xmltree --file AndroidManifest.xml build/app/outputs/flutter-apk/app-release.apk | grep allowBackup   # must be 0x0
```

Check the signature: `apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk` should show your upload certificate, not "Android Debug".

## 5. Smoke test the release build

On a real phone (`adb install -r …/app-release.apk`):

The REL-6 smoke test (sprint 5):

1. **First run:** a fresh install opens on Welcome ("Workout Tracker"); pick units, then Choose presets; the packs load.
2. **Logging:** log two sets on a preset exercise, finish, see it on Home, History and Calendar. Start a rest timer, send the app to the background, and hear the alert when it ends.
3. **Presets:** Settings > Load presets shows the loaded items as already there and adds only what is new.
4. **Backup and restore:** import the backup exported from the old install; everything is back. Export again, uninstall, reinstall, import: everything is back.
5. **About:** Settings > About shows "Version 0.5.0 (1)"; Privacy policy opens the browser at the policy URL.
6. Switch to light theme and to kg; restart the app; both are kept.
7. **Mock ads** (from phase V5 on; the V4 build has none, REL-10): the banner and the sample ad show with Remove ads off and are gone with it on.

## 6. Play Console notes

- **Data safety form:** no data collected, no data shared. Body measurements are stored on the device only. The user's own export file is user-initiated and is not collected by the developer.
- **Health apps declaration:** the app stores body weight and body fat locally. Answer the health declaration accordingly when Play asks (check current requirements at release time, Q4).
- **Exact alarms:** `SCHEDULE_EXACT_ALARM` needs no declaration. `USE_EXACT_ALARM` is not used (see DECISIONS, Phase 7 TIMER-9).
- **Ads / in-app purchases:** none in the MVP.

## 7. Closed test (sprint 5)

From `docs/sprint5/SPEC_CHANGES.md`, section K (phase V0). The first upload is the build after phase V4 (REL-10, D99). Real ads come later.

These are not app work. They are listed so the first upload does not stall. Nothing here is legal advice.

- **Create the app** in Play Console with the name and id above and choose Play App Signing. Upload the app bundle from REL-6 to a closed testing track. A new personal account needs at least 12 testers opted in for 14 continuous days before production access, so recruit about 15 and ask them to use the app on several days.
- **Privacy policy:** the page text of `PRIVACY_POLICY.md` is published by a push to `main` (`.github/workflows/privacy.yml`, D193). Its URL is `AppInfo.privacyPolicyUrl`; the same one belongs in Play Console.
- **Ads declaration (PROPOSED):** answer **yes**, because the build shows banner placeholders labelled as ads. Misrepresenting ads can lead to suspension, so when in doubt, say yes.
- **Data safety:** no data collected or shared, because the app has no network use and no ads software.
- **Target audience and content rating:** not directed at children. **PROPOSED:** 13 and over, matching the policy text. The questionnaire for a fitness tracker with no user-generated content.
- **Developer information:** Google may ask whether you are a "trader" under EU rules, which can publish your contact details on the listing, and the Impressum question in PRIV-3 is related. These are legal questions for the owner. Decide them before publishing beyond the closed test.
