# Sprint 5 decisions, assumptions and open questions

IDs are sprint-local (`S5-D1`, ...). In phase V0, merge them into `docs/DECISIONS.md` with the next free `D` numbers and keep this file as the source. The sprint scope is owner decision **S5-D1**.

## 1. Decisions

| ID | Decision | Reason |
|---|---|---|
| S5-D1 | Sprint 5 contains the device-testing fixes (35 to 39), the Log changes, the preset changes, release prerequisites for a closed test, the privacy policy link, and **mock ads** with a Remove ads switch in the menu. Real ads, the one-time purchase, Play billing and the legal and tax steps for revenue are later (`GO_LIVE.md`). | The Play account is accepted, so a closed test can start. The owner's legal situation for ad revenue is not settled, so real ads must wait. |
| S5-D2 | The eventual ad model is a permanent banner, an optional rewarded "Support the developer" ad, and a one-time purchase that removes ads. Not a subscription. | A subscription needs sustained or recurring value under Google's policy and adds states and obligations. A one-time purchase fits an app with no server and no new content. |
| S5-D3 | Ads are **mock** for now: drawn by the app, no ads software, no network, no AdMob account, no permissions. They behave like real ones (load delay, no-fill, three banner heights). | They earn nothing and collect nothing, which avoids data protection, consent and revenue questions, and they test the real layout. |
| S5-D4 | Going live is a swap behind one interface (the ads gateway), plus the steps in `GO_LIVE.md`. It is not a single flag. | The SDK, consent, IDs, permissions, Play declarations and the policy all change. |
| S5-D5 | The banner is an edge strip with a 24 dp separator row (the label line) above it, on every screen except the first run, the full-screen sample ad and while the keyboard is open. The label reads SAMPLE AD while ads are mock. | Chosen by the owner from drawn options. The separator and the 24 dp distance follow AdMob's placement guidance on proximity to controls. The label must not pass a mock for a real ad. |
| S5-D6 | Log keeps its layout. The Finish panel drops its bottom padding when the banner shows. The notes field becomes an icon and, in a routine run, the previous/next strip becomes a header subtitle. These apply with and without ads. | Finish is the least used control, so it is the one next to the ad. The two changes win about 110 dp, so Log keeps about five set rows. |
| S5-D7 | The + button sits 28 dp above the separator row. Sheets, dialogs and the menu end above the banner. The banner is hidden while the keyboard is open. | The + is a control and must keep its distance. The banner must not float over fields or be covered by dim layers. |
| S5-D8 | The banner appears once the first sample ad has loaded and stays for the session. No ad, no slot. | At most one layout shift per session, and no blank strip. |
| S5-D9 | **Remove ads** is a switch at the bottom of the menu and, for now, only there. On: no banner, no Support row. Off: they return. Stored on the phone. | Testers must be able to compare both looks. The menu is two taps away from anywhere. The owner chose menu only, so there is no Settings row and no Home card. |
| S5-D10 | "Support the developer" stays as a mock rewarded ad with honest wording: a sample ad, nothing earned yet, thank-you "Thanks for trying it!". At most 3 a day. Hidden while Remove ads is on. | The owner wanted the mock there too, but a button that claims to support the developer while earning nothing would mislead testers. |
| S5-D11 | Every screen works with and without ads. The existing boards are the no-ads look. A few with-ads boards show the slot and the rest follow the rule. | Fewer boards, one rule. Testable on a phone with the menu switch. |
| S5-D12 | App name Workout Tracker, id `com.kaselyakbence.workouttracker`, version 0.5.0+1. | The id is permanent once published and is based on the owner's domain. |
| S5-D13 | The first closed-test upload follows phase V4 and contains no ads. Later phases arrive as updates to the same test. | The 14-day clock starts as early as possible. |
| S5-D14 | The privacy policy is hosted on the owner's own site and linked from Settings > About. There are two texts: `PRIVACY_POLICY.md` for the mock stage (no ads software) and `PRIVACY_POLICY_LIVE.md` for go-live. | Google requires a link in Play Console and a link or text in the app, and the policy must match what the build does. |
| S5-D15 | Copy changes from "Everything stays on this phone" to "Your workouts stay on this phone". | Real ads will collect some data, so "everything" would become too broad. Changing it now avoids a later change. |
| S5-D16 | Presets: Plank is removed and the Bodyweight pack is 7 exercises of type Reps only. | The owner's decision. A timed hold does not fit a reps-based app, and bodyweight exercises have no weight. |
| S5-D17 | Perfect streak: all 12 weeks including this one. Look: option B, a double ring, sparkles and a star. Proposed animation: dots fill, then the ring pulses once. | The owner's choice from two drawn options. |
| S5-D18 | The streak sheet flame is bigger (52 dp block, about 30 dp flame) and centred. | The old icon was drawn off-centre. |
| S5-D19 | The page bar lights one segment only, the page most on screen. | Half-lit segments looked like two pages active at once. |
| S5-D20 | Cardio gets a search line like Exercises. Exercises puts search and category on one row. | The owner's device-testing findings. |
| S5-D21 | Swipes feeling clumsy sometimes is parked. No threshold changes this sprint. | Low priority and not diagnosed. |
| S5-D22 | The Remove ads purchase sheet, Restore purchase and the paid state stay as later designs. | Out of scope for this plan. |

## 2. Assumptions (log any you change)

- **A1.** The privacy policy URL is `https://kaselyakbence.com/workout-tracker/privacy` until the owner says otherwise.
- **A2.** The note editor is a small bottom sheet (LOG-1) and the sample ad dialogs use the copy in SUP-2 to SUP-5. Both are proposed.
- **A3.** The pill flame is recentred too (FIX-38c, proposed).
- **A4.** The target audience in the policy is 13 and over. The owner confirms before Play Console.
- **A5.** The Legal notice row stays off until the owner decides.
- **A6.** The animation of the perfect state (FIX-39c) is proposed.
- **A7.** The Play ads declaration for the mock build is "yes" (K in the spec). The owner confirms in Play Console.
- **A8.** The mock's numbers (delay 0.8 to 2 s, one in five no-fill, heights 50, 56 and 90 dp, retry after 30 s, a 5 second sample ad) are proposed and easy to change.

## 3. Open questions for the owner

| ID | Question | Status |
|---|---|---|
| S5-Q1 | The legal situation for real ad revenue: business registration and tax, an Impressum, EU trader status on the Play listing, an AdMob payments profile. These gate go-live, not sprint 5. Check a German source. | Open. See `GO_LIVE.md`. |
| S5-Q2 | The final privacy policy URL and the developer name as it will appear on the Play listing. | Open. A placeholder is used. |
| S5-Q3 | The real AdMob app ID and ad unit IDs. | Open until go-live. |
| S5-Q4 | Does the owner have a "Cardio" category on the phone? | Open. If so it keeps its name and only new names are blocked. |
| S5-Q5 | The swipe problem (FIX-40): which page, which direction, what was the finger doing? | Open. Reported when it recurs. |
| S5-Q6 | Which declaration answers does Play Console want for a build with banner placeholders (the ads question)? | Open. Proposed: yes. |

## 4. Parked (not this sprint)

Real ads and consent, the one-time purchase, Remove ads sheet and Restore purchase, Play billing and its tests, a Remove ads row in Settings, a Home card for Remove ads (drawn and dropped), live ad unit IDs, store graphics and listing, translated preset names, the swipe tuning (FIX-40), tappable streak dots, light-mode artboards.
