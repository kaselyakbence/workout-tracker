# Privacy policy source: Workout Tracker, test version

This is the text for the hosted policy page (PRIV-2) **while the ads are mock** (sprints 5 and 6): the app has no ads software and no network use. It is published on GitHub Pages from this repository (PRIV-5, PRIV-6, D193): **a push to `main` that changes the page text puts it live**. The part between the first and second divider is the page text. The notes after the second divider are for the owner and are not part of the page. At go-live, `PRIVACY_POLICY_LIVE.md` replaces it.

---

# Privacy Policy: Workout Tracker

**Last updated:** 4 December 2026

## 1. Who I am

Workout Tracker ("the app") is developed by Bence Kaselyák ("I", "me"). You can reach me at kaselyakbence.dev@gmail.com.

## 2. The short version

- The app has no accounts and no cloud. Your workouts, exercises, routines, weights and settings stay on your phone.
- I don't collect, receive or sell your data. The app contains no analytics, no crash reporting of its own, and no advertising software.
- The app does not use the internet.

## 3. Data on your phone

Everything you enter is stored only on your device. It is never sent to me or to anyone else. Uninstalling the app removes it, and you can also clear it in Android's app settings.

The Export function creates a backup file that you save wherever you choose. I never receive it. Anyone who has the file can read it, so keep it somewhere safe.

## 4. Permissions

The app asks to show notifications, for the rest timer and the stopwatch and, if you turn them on, the streak reminders, and, if you allow it, to set exact alarms so the rest timer and the stopwatch alert you on time. Android asks you once, and you can refuse or change it any time. The app doesn't use your location, contacts, camera, microphone or the internet.

## 5. Sample ads

This is a test version. The banners and the "Support the developer" video you may see are **sample ads** drawn by the app itself, to try out the layout. They are labelled "Sample ad". No advertising company is involved, nothing is sent anywhere, and nothing is earned. You can switch them off in the menu with "Remove ads".

## 6. Google Play

If you installed the app from Google Play, Google may collect technical information about the installation and about crashes under its own privacy policy, and may give me aggregated reports. I receive no information that identifies you. See <https://policies.google.com/privacy>.

## 7. Your rights

I hold no personal data about you, so there is nothing for me to show, correct or delete. You have the right to complain to your local data protection authority.

## 8. Children

The app is not directed at children under 13. I don't knowingly collect data from children.

## 9. Security

I don't transmit your data, so there is no server holding it. Your phone's own protections (screen lock and device encryption) protect it.

## 10. Changes

If I change this policy, for example when real ads are added, I will post the new version here with a new date. For significant changes I will also say so in the app.

## 11. Contact

Questions about this policy: kaselyakbence.dev@gmail.com

---

## Notes for the owner (not part of the page)

**Sprint 7:** section 4 now names notifications. It is only correct if the rest timer and the streak reminders are the only permission the app asks for. The agent checks this (PRIV-7). Update the hosted page when the build with the reminders goes out, with a new "Last updated" date. *(X0: the release APK also declares "Alarms & reminders" (SCHEDULE_EXACT_ALARM, used by the rest timer when allowed) and VIBRATE; see `DECISIONS.md`, X0 check 9, and Q76.)* *(X6: Q76's proposal applied to section 4 in both texts: the exact-alarm clause. Streak reminders add no permission (inexact, no boot receiver). Republish the hosted page with the X6/X7 build; the Data safety answer stays "no data collected".)* *(0.7.0 (3): Last updated set to 7 November 2026 for this text; republish before or with the upload.)* *(Y5, PRIV-8: the stopwatch (TIME-12) adds no permission and no service; section 4 now names it beside the rest timer, in both texts. Last updated 4 December 2026; republish the hosted page with the 0.8.0 upload. The Data safety answer stays "no data collected".)*

**Fill in or check before publishing**
- **Developer name:** it must match the name on the Play listing. Google requires the policy to name the developer or the app.
- **Email and date:** filled in (published 3 November 2026).
- **Age line:** it must match the target audience chosen in Play Console. 13 is published; change it if the Play Console audience differs.
- **Section 4 and 5:** true only while the build has no ads software, no network use and no new permission (REL-7, ADS-3). If that changes, switch to the live version.
- **Data safety form:** the answers must agree with this text: no data collected or shared. The draft answers are in `SPEC_CHANGES.md`, section K.
- **Page rules:** the page must be public, on an active URL, readable in a normal browser (not a PDF) and labelled as a privacy policy.
- **Impressum:** a separate legal notice, not covered here. Check whether one is required before you publish beyond the closed test.
- **Where it goes:** `.github/workflows/privacy.yml` builds the page text above with `scripts/privacy_page.py` and publishes it with GitHub Pages at `https://kaselyakbence.github.io/workout-tracker/privacy`; nothing else of the repository is published. It was in the separate repository `workout-tracker-privacy` from 2026-11-03 (D193): **keep that repository public**, because builds up to 0.9.0 (5) link to it and its page redirects here (`docs/privacy_redirect/privacy.html`). The new URL goes in the Play Console field, and Settings > About > Privacy policy links to the same page. Changing the URL later needs a new app build.
- **GitHub Pages:** keep both repositories public, and check that the page opens in a normal browser without signing in. Do not use a PDF.
