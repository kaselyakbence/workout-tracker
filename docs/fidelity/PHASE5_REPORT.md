# Phase 5 fidelity report: Home, first run, Unfinished sheet

## Setup

- **Emulator:** `WorkoutTracker_390x844` (390×844 dp), run from `D:\AndroidAVD`.
- **App build:** the debug entry point, with the fixed clock Mon 12 Oct 2026 17:00, dark theme and lb.
- **Seeder profiles:**
  - `base` for Home (1), the Unfinished sheet (14) and the Discard dialog.
  - `empty` for first run (15).
- **Comparison:**
  - Side by side with the wireframe PDF pages 1 (Home), 14 (Unfinished) and 17 (first run).
  - Element positions checked against the markup in `test/fidelity/layout_test.dart`.
- **Light mode:** rendered with `test/fidelity/capture_test.dart`.

## Values used (from the markup)

| Element | Value |
|---|---|
| App bar | menu 44; title "Home" 24/700; share 22 at stroke 1.9 ("Share summary"). Body padding 6/20 |
| Draft banner | dashed 1.5 accent, radius 16, padding 12/14, `surface`, 18 below; pencil box 36 (radius 12, `raised`, icon 18); title 14/700; subtitle 12 `muted` (+2); chevron 20 |
| Day header | eyebrow 12/700 at 0.08em; +4; "Today" 34/700 at −0.02em on the same baseline as the 14 `muted` date, gap 10 |
| Stat tiles | +14; 4 tiles, gap 8 (flex 1/1/1/1.3); padding 12/10, radius 16; mono 20 accent value; 11 `muted` label (+4) |
| Details | "DETAILS" 22 above, 10 below; cards gap 10; padding 14/16/8/16, radius 18; name 17/700 and time mono 13 on one baseline; sets +6; rows 32 + hairline |
| FAB | 60, radius 20, 20 from the right, 28 from the bottom, plus icon 26 at stroke 2.4 |
| First run | padding 24/20; logo 72 (radius 24, accent, barbell 38 at stroke 2.2); title 30/700 at line height 1.15 (+20); text 15 at 1.5 (+10); primary 56 (+24); "Import a backup" 52 `lineStrong` (+10) |
| How it works | label 32 above, 10 below; card radius 18, padding 4/16; rows 60 (+hairline from the 2nd); badge 28 at 13/700; title 15/600; text 13 `muted` (+2) |
| Unfinished sheet | radius 24, padding 14/20/28; handle 40×4, 18 below; eyebrow; title 24/700 (+6); "Started" 13 `muted` (+4) |
| Sheet sets and note | sets +14, rows 40 + hairline; note +12, padding 12/14, radius 14, `bg` fill, 13 at 1.45 |
| Sheet buttons | Resume 54 (+18); Save as finished / Discard 52, gap 12 (+10) |

## Per-screen result

| Screen | State | Result | Differences |
|---|---|---|---|
| 1 Home | `base`, dark, with draft | Match | The FAB sits higher by the gesture-bar inset (device chrome). The banner's painted dashes differ slightly from Chrome's. |
| 14 Unfinished sheet | `base`, dark | Match | Internal spacing is identical. The sheet sits higher by the gesture-bar inset. Dates read `Sun 11 Oct` / `Wed 14 Oct` (en_GB locale) where the wireframe has `Sun, 11 Oct`. |
| 14 Discard dialog | `base`, dark | Not wireframed | The shared dialog frame, like Delete session. |
| 15 First run | `empty`, dark | Match | None visible. |
| All of the above | light | Legible | The banner dashes and stat values use `accentText` (olive). |

## Measured positions (dp, top / height; tolerance 1.5)

| Screen | Element | Markup | App |
|---|---|---|---|
| 1 | Draft banner | 70 / 63 | 70 / 64 |
| 1 | "YOU LAST WORKED OUT" | 151 | 152 |
| 1 | "Today" | 171.4 / 46.4 | 172 / 46 |
| 1 | First stat tile | 231.8 / 71.4 | 232 / 71 |
| 1 | "DETAILS" | 325.3 | 325 |
| 1 | First detail card | 351.7 / 218.2 | 351 / 218 |
| 1 | FAB | 756 / 60 | 756 / 60 |
| 15 | Title | 180 / 34.5 | 180 / 35 |
| 15 | "Add your first exercise" | 293.5 / 56 | 293 / 56 |
| 15 | "Import a backup" | 359.5 / 52 | 359 / 52 |
| 15 | "HOW IT WORKS" | 443.5 | 443 |
| 15 | Steps card | 469.9 / 192 | 469 / 192 |
| 14 | Sheet | 336.5 / 507.5 | 336 / 508 |

## Robustness

- **Widths and text scale:** 360 and 412 dp, at 1.0× and 1.3× text. Home (with a long exercise name, a 6-digit total and two drafts), first run and the Unfinished sheet show no overflow (`phase5_robustness_test.dart`).
- **Accessibility:** tap targets, labels and contrast pass on Home, Home first run and the Unfinished sheet, in dark and light (`a11y_guidelines_test.dart`).
- **Network:** the release APK declares no `INTERNET` permission (checked with `aapt2` after adding `share_plus`).

## Not matched

- **Device chrome:** status bar and gesture-bar inset.
- **Dash rhythm:** painted dashes differ slightly from Chrome's.
- **Locale date format:** the comma after the weekday in the sheet.
