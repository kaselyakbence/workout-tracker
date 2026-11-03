---
name: release
description: Build a Google Play release of the workout tracker (version bump, checks, signed app bundle, manifest verification) and draft the Play Console release name and release notes. Use when the owner types /release.
argument-hint: "[X.Y.Z new version name] [notes: what to stress or leave out]"
disable-model-invocation: true
---

# /release: a Play upload, built and described

Arguments: `$ARGUMENTS`. An `X.Y.Z` sets a new version name (otherwise it stays as in pubspec); anything else is guidance for the release notes.

CLAUDE.md is loaded and still applies. The release steps are `docs/RELEASE.md` sections 3 and 4; this skill runs them. Uploaded builds are marked with annotated git tags `play/<versionCode>` (baseline `play/1` = 0.5.0 (1) at `9a08fb4`, the end of sprint 5); the highest tag is the last upload.

Helper (from the repo root): `python .claude/skills/release/scripts/release.py <status|bump|verify|notes|tag>`.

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
5. **Verify.** `release.py verify`. It checks the APK's version equals pubspec, the permissions equal RELEASE.md's table (no `INTERNET`, nothing new), `allowBackup` false, the three launcher aliases with exactly one enabled, the upload key (not "Android Debug"), and that the `.aab` exists and is fresh. Any PROBLEM blocks the release. A new permission means a dependency added it: find which before going on.
6. **Commit.** `chore: release <name> (<code>)` with the version files only, attribution trailer. Then `release.py tag` (tags HEAD as `play/<code>`). Don't push unless asked.
7. **Draft the Play Console text** from `release.py notes` (commits and test notes changed since the last tag). Read only what that output leaves unclear; the rule texts are in `brief.py` if needed.
   - **Release name** (Play: max 50 characters, not shown to users): `<name> (<code>) – <one-phrase theme>`, e.g. `0.6.0 (2) – themes and animations`.
   - **Release notes**: inside `<en-US>` … `</en-US>`, **at most 500 characters** between the tags (Play's limit; count them and say the count). Written for testers: what they will see or can now do, plainest words, no rule ids, no phase names, no file or code names, no "mock" jargon beyond "sample ads". Short `•` lines, new features first, then fixes. Leave out internal work (docs, refactors, tests, skills) and parked or unfixed items; describe a change by what the tester sees (Replay tutorial going debug-only is "Replay tutorial removed from Settings"). Follow the owner's guidance from the arguments.
8. **Report** (short):
   - The `.aab` path and size, version `name (code)`, the tag.
   - The verify lines (permissions, signer).
   - The release name and notes in one code block each, ready to paste, with the character count.
   - The owner's remaining steps: upload the `.aab` in Play Console (the track they choose), paste the text, and the REL-6 smoke test on the phone (`docs/RELEASE.md` section 5; `adb install -r build/app/outputs/flutter-apk/app-release.apk`). Say plainly that the smoke test was not run.
   - If Play rejects the upload: `git tag -d play/<code>` so the next run reuses or re-bumps correctly.

## Don'ts

- No upload to Play from here (no API, no service account), no git push.
- Never edit `android/key.properties` or print anything from it.
- Never change the application id (`com.kaselyakbence.workouttracker`).
- Never lower or reuse a versionCode; `bump` refuses one not above the last tag.
