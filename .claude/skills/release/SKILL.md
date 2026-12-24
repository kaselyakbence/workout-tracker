---
name: release
description: Build a Google Play release of the workout tracker (version bump, checks, signed app bundle, manifest verification), keep the store listing, its graphics and the privacy policy current, and draft the Play Console release name and release notes. Use when the owner types /release.
argument-hint: "[X.Y.Z new version name] [notes: what to stress or leave out]"
disable-model-invocation: true
---

# /release: a Play upload, built and described

Arguments: `$ARGUMENTS`. An `X.Y.Z` sets a new version name (otherwise it stays as in pubspec); anything else is guidance for the release notes.

CLAUDE.md is loaded and still applies. The release steps are `docs/RELEASE.md` sections 3 and 4; this skill runs them. Uploaded builds are marked with annotated git tags `play/<versionCode>` (baseline `play/1` = 0.5.0 (1) at `9a08fb4`, the end of sprint 5); the highest tag is the last upload.

Helper (from the repo root): `python .claude/skills/release/scripts/release.py <status|bump|verify|notes|store|tag>`.

Store listing (owner's choices, 2026-11-03): the text is `docs/store/LISTING.md` (short and full description), the graphics `docs/store/listing/` (built by `docs/store/store_assets.py`), the Play icon `docs/store/icon-cobalt-light-512.png`, the privacy policy `docs/PRIVACY_POLICY.md` (its page text is published on GitHub Pages by `.github/workflows/privacy.yml` when a push to `main` changes it, D193). **Edit the listing text and show the change; never publish the policy**: edit `docs/PRIVACY_POLICY.md` and alert the owner that their push puts it live.

## Steps

Stop at the first failure, say what failed and what the owner must do. Never work around a blocker.

1. **Preflight.** `release.py status`. Blockers: tracked uncommitted changes (someone's work: ask, don't commit it), missing `android/key.properties`, a placeholder in `AppInfo.privacyPolicyUrl` (Q66), no `play/` tag. Untracked files are fine. If `status` says the build number is already used, step 2 bumps it; if it says unused, keep it (versionCodes need not be contiguous, only increasing, REL-11).
2. **Version.** `release.py bump` (add `--name X.Y.Z` if the arguments give one). It writes `pubspec.yaml` and `lib/core/app_info.dart` together. If the version name looks like it should change (a new sprint since the last tag) but none was given, ask.
3. **Checks.** `bash .claude/skills/phase/scripts/check.sh` (format, analyze, all tests). Must be clean and green. Nothing else may run `flutter test` or a build at the same time.
4. **Build** (TMP/TEMP on D:, see CLAUDE.md; pipe through `tail -5`):
   ```bash
   export TMP='D:\AndroidAVD\tmp\flutter' TEMP='D:\AndroidAVD\tmp\flutter'
   flutter build appbundle --release 2>&1 | tail -5   # "failed to strip debug symbols" is expected here; the .aab is fine
   flutter build apk --release 2>&1 | tail -5         # only for verify (and the owner's phone)
   android/gradlew --stop
   ```
   Build the bundle first, then the APK, so verify's freshness check passes. A build that fails while something else uses the machine: retry once alone.
4b. **Store listing and privacy policy** (after the builds, before verify; it runs `flutter test`, so never alongside a build).
   - `bash .claude/skills/release/scripts/store_shots.sh`: recaptures the screens (kg and km, `CAPTURE_UNITS=metric`) and rebuilds the feature graphic and the eight screenshots. Captures are deterministic, so the files it lists as changed are exactly the ones to re-upload. Look at each changed image (Read) and check its caption still fits what it shows; if a screen no longer shows a feature well, say so rather than swapping screens on your own.
   - `release.py store`: Play's limits (80 and 4000 characters, image sizes, 2 to 8 screenshots), the hosted policy against the local page text, the policy date, and the review input since the last upload (files that can affect the policy, dependency changes, feature commits).
   - **Listing text:** read the full description against the feature commits and the test notes from `notes`. A new user-visible feature, a removed one or a claim that is no longer true: edit `LISTING.md` (same voice, plain words, no rule ids) and recount. Never claim what the app does not do.
   - **Privacy policy:** for each file `store` lists as a policy trigger, read its diff and decide whether a statement in the page text became untrue (data stored or sent, permissions, internet, ads, backups, third parties). If so, edit `docs/PRIVACY_POLICY.md`, set **Last updated** to today, keep the owner's notes section in step, and alert. When real ads arrive the page is replaced by `PRIVACY_POLICY_LIVE.md`, which is the owner's decision: alert, don't switch.
   - Every `ALERT` line from `store` goes in the report. None of them blocks the build.
5. **Verify.** `release.py verify`. It checks the APK's version equals pubspec, the permissions equal RELEASE.md's table (no `INTERNET`, nothing new), `allowBackup` false, the four launcher aliases (one per theme) with exactly one enabled, the upload key (not "Android Debug"), and that the `.aab` exists and is fresh. Any PROBLEM blocks the release. A new permission means a dependency added it: find which before going on.
6. **Commit.** `chore: release <name> (<code>)` with the version files only, attribution trailer. If 4b changed anything under `docs/store/` or `docs/PRIVACY_POLICY.md`, commit it first as `docs: store listing for <name> (<code>)`. Then `release.py tag` (tags HEAD as `play/<code>`). Don't push unless asked.
7. **Draft the Play Console text** from `release.py notes` (commits and test notes changed since the last tag). Read only what that output leaves unclear; the rule texts are in `brief.py` if needed.
   - **Release name** (Play: max 50 characters, not shown to users): `<name> (<code>) – <one-phrase theme>`, e.g. `0.6.0 (2) – themes and animations`.
   - **Release notes**: inside `<en-US>` … `</en-US>`, **at most 500 characters** between the tags (Play's limit; count them and say the count). Written for testers: what they will see or can now do, plainest words, no rule ids, no phase names, no file or code names, no "mock" jargon beyond "sample ads". Short `•` lines, new features first, then fixes. Leave out internal work (docs, refactors, tests, skills) and parked or unfixed items; describe a change by what the tester sees (Replay tutorial going debug-only is "Replay tutorial removed from Settings"). Follow the owner's guidance from the arguments.
8. **Report** (short):
   - The `.aab` path and size, version `name (code)`, the tag.
   - The verify lines (permissions, signer).
   - The release name and notes in one code block each, ready to paste, with the character count.
   - **Store listing** (always, even when nothing changed: then one line "Store listing and privacy policy unchanged"): the graphics to re-upload (feature graphic, which screenshots, in order); for changed text, old and new lines and which Play field to repaste (Main store listing > Short / Full description), with the counts; the `ALERT` lines.
   - **Privacy policy:** if the page text changed, say plainly that it is not live yet: it goes live with the owner's push to `main`; the next `/release` checks the hosted page. If the hosted page differs although everything is pushed, the "Privacy policy page" workflow failed: say so.
   - The owner's remaining steps: upload the `.aab` in Play Console (the track they choose), paste the text, and the REL-6 smoke test on the phone (`docs/RELEASE.md` section 5; `adb install -r build/app/outputs/flutter-apk/app-release.apk`). Say plainly that the smoke test was not run.
   - If Play rejects the upload: `git tag -d play/<code>` so the next run reuses or re-bumps correctly.

## Don'ts

- No upload to Play from here (no API, no service account), no git push, and no change to the `workout-tracker-privacy` repo (it only redirects old builds to the new address and must stay public).
- Never edit `android/key.properties` or print anything from it.
- Never change the application id (`com.kaselyakbence.workouttracker`).
- Never lower or reuse a versionCode; `bump` refuses one not above the last tag.
