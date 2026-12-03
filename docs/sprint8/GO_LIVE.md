# Go-live: from mock ads to real ads

Not part of sprints 5 to 8. This is the checklist for **a later sprint**, the step after sprint 8, when the owner has settled the legal side and wants real ads. Sprint 8 adds features and fixes only and keeps the ads mock. The mock ads were built so that this is a swap behind one interface and not a redesign, but it is not a single flag: several things outside the code change too.

## 1. Owner prerequisites (not app work, not legal advice)

Settle these first. They are the reason the ads are mock for now.

- **Business and tax:** whether real ad revenue needs a business registration and tax registration in Germany, and what the owner must do before AdMob pays out. Ask a German source (for example the IHK or a tax adviser).
- **Impressum:** whether the app needs a legal notice, and whether the owner is willing to show a serviceable address. If yes, turn on the Legal notice row (PRIV-3) and add the text.
- **Play Console developer information:** the EU "trader" declaration and the contact details it can put on the store listing.
- **AdMob:** the existing account (shared with another app). Add this app, create a banner unit and a rewarded unit, complete the payments profile, and set up the consent message (Privacy and messaging) for the app. Keep the placement rules: the account is shared, so a policy problem here could affect the other app.

## 2. Code changes

1. **Add the real gateway.** Implement the ads interface (banner and rewarded) with Google's official Flutter mobile-ads plugin. Check pub.dev for the current package and for any newer SDK that replaces it. The screens do not change.
2. **Consent first.** Add the consent platform. No ad request and no SDK initialisation before consent is resolved. Nothing during the first-run flow. The form shows only where Google requires it (EEA, UK, Switzerland). Add the "Privacy options" row to the SUPPORT card, visible only when required, and a debug way to force the EEA geography.
3. **IDs and manifest.** Add the real AdMob app ID to the manifest, and the real banner and rewarded unit IDs through build configuration, never committed. Use Google's test IDs and a registered test device for every development build.
4. **Permissions.** Add `INTERNET` and the advertising ID permission (`com.google.android.gms.permission.AD_ID`). Nothing else.
5. **Label.** Since sprint 7 there is no line above the ad except on screens with a bottom action, and the words "Sample ad" are in the ad's corner badge. Change the badge to "Ad", and the slot's accessibility label. Sprint 8 added a full-screen stopwatch (TIME-6) that has **no banner**: keep it ad-free when the real ads arrive.
6. **Support the developer.** Replace the sample ad with the real rewarded ad. Change the copy: the dialog and the thank-you no longer say "sample" or "nothing is earned yet" (suggested: "Watch a short ad to support the app. It is optional and there is nothing to unlock. Thank you!" and "Thank you for supporting Workout Tracker!"). Add the offline state ("You are offline. Try again later.") and the "Ads are off for your consent choice" state.
7. **Remove ads.** Replace the menu switch (right above the line over Settings) with the one-time purchase: the Remove ads sheet (screen 82), Restore purchase, the paid state, and Play billing. Remove the wording "Free while testing". The purchase plugs into the same "ads allowed" check. The paid state also hides the consent form and does not initialise the SDK.
8. **Build mode.** Select the live gateway in release builds. Keep the mock for debug builds and tests.

## 3. Play Console and documents

- **Ads declaration:** yes (already yes in the mock stage).
- **Data safety:** now declare the data the ads software collects and shares: advertising ID and device identifiers, app interactions and diagnostics, shared with Google. The answers must agree with the live policy text.
- **Privacy policy:** replace the page text with `PRIVACY_POLICY_LIVE.md` before the build with real ads reaches any tester or user. Keep the same URL.
- **Release notes:** tell testers that the ads are now real, that the Remove ads switch becomes a purchase, and that earlier free removals reset.
- **Store listing:** it shows a "Contains ads" label.

## 4. Test before release

- Test ads only, on a registered test device. Never click a live ad. Closed-test users must not be asked to click ads.
- Consent form on a German-locale device or the forced geography: shown once, decline and accept, Privacy options reopens it.
- No ad before consent, nothing in the first run, the banner rules unchanged (the 24 dp rule, the keyboard, the + button, sheets, pop-ups and the menu above it), and no ad on the stopwatch overlay.
- Purchase: internal testing with a license tester, restore after a reinstall, the paid state.
- Watch AdMob's policy centre and invalid-traffic notices after launch.
