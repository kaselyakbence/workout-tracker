# Phase 6 fidelity report: Tools, History (all), Calendar, Weight

## Setup

- **Emulator:** `WorkoutTracker_390x844` (390×844 dp), run from `D:\AndroidAVD`.
- **App build:** the debug entry point, with the fixed clock Mon 12 Oct 2026 17:00, dark theme and lb.
- **Seeder profiles:** `base` for screens 6, 10, 11 and 12; `empty` for 21, 22 and 23.
- **Wireframe PDF pages:** 6 (Tools), 12 (History), 11 (Calendar), 13 (Weight), 23 (History empty), 24 (Calendar empty) and 25 (Weight empty).
- **Comparison:** side by side with those pages, plus element positions checked against the markup in `test/fidelity/layout_test.dart`.
- **Weight History and Graph states, and light mode:** rendered with `test/fidelity/capture_test.dart`.

## Values used (from the markup)

| Element | Value |
|---|---|
| Tools | 2×2 grid, gap 12, padding 8/20; tiles min 150, padding 16, radius 20; accent icon box 48 (radius 16, icon 24 at stroke 2.2); title 17/700; subtitle 13 `muted` (+2) |
| History (all) range | chips 44, radius 12, mono 14; "to" 14 `muted`; list 14 below |
| History (all) cards | padding 14/16/8/16, radius 18, gap 12; name 17/700 with a 44 dp edit button (margin −10); date 13 `muted` and time mono 13 (+4); sets +8, rows 32 + hairline |
| Calendar pills | 44 high, radius 22, padding 16; selected accent w700; others `lineStrong` |
| Calendar grid | headers 12/600 `muted` (+6 below); 7 columns, gap 4; cells 56, radius 12, `surface`, `line` border, padding 7/6; day 14/500 (700 today, `mutedDim` outside the month); marker 16 at stroke 2.6; today 1.5 accent outline |
| Calendar legend and card | legend +16, 13 `muted`; day card +14, padding 16, radius 18, date 16/700, two 13 `muted` lines, chevron 20 |
| Calendar empty card | dashed 1.5 `lineStrong`, radius 18, padding 20/16; title 16/700; text 13 at 1.45 |
| Weight tabs | Log / History / Graph tab track as on the exercise screens |
| Weight Log | chips 44; steppers padding 14, radius 18, label 12/600, value mono 40, buttons 48; ADD MEASUREMENT +20/8; dashed chips 44; notes 48 (+18); Save entry 56, radius 18, 24 from the bottom |
| Weight History | cards padding 14/16/8/16, radius 18; date 16/700 and time mono 13; rows 40 + hairline: label 14 `muted` (96 wide), value mono 16, delta mono 13 `muted` |
| Weight Graph | chips 44 (selected accent fill and outline; others `lineStrong`, w500); chart card +14, as on the exercise graph with right-aligned y labels; tiles Latest / Since {date} |

## Per-screen result

| Screen | State | Result | Differences |
|---|---|---|---|
| 6 Tools | `base`, dark | Match | None visible. |
| 11 History (all) | `base`, dark | Match | No "More options" (⋮): the spec gives it no actions. |
| 21 History (all) empty | `empty`, dark | Match | The block sits higher by the gesture-bar inset (device chrome). |
| 10 Calendar | `base`, dark | Match | `Sept 2026` (en_GB locale) for `Sep 2026`. Markers about 1.4 dp higher. |
| 22 Calendar empty | `empty`, dark | Match | Pills start at Oct (CAL-1). The card's sentence wraps onto two lines where Chrome fits it on one: same 17.5 dp inset, different line breaking. |
| 12 Weight Log | `base`, dark | Match | Save entry sits higher by the gesture-bar inset. |
| 12 Weight History | harness, dark | As markup | Deltas `−0.7`, `−1.3`, `−2`, `+1` as drawn. |
| 12 Weight Graph | harness, dark | As markup | The y axis reads 62–66 (wireframe 63–67): one axis rule for both graphs. |
| 23 Weight empty | harness, dark | Match | The History and Graph empty states are as drawn. |
| All of the above | light | Legible | Markers, today's outline and chart marks use `accentText` (olive). |

## Measured positions (dp, top / height; tolerance 1.5)

| Screen | Element | Markup | App |
|---|---|---|---|
| 6 | Tile row 1 / row 2 | 72 / 150, 234 / 150 | 72 / 150, 234 / 150 |
| 11 | Range chips | 64 / 44 | 64 / 44 |
| 11 | First card, second card | 122 / 242.8, 376.8 | 122 / 243, 377 |
| 10 | Month pill | 64 / 44 | 64 / 44 |
| 10 | Weekday header | 124 | 124 |
| 10 | First cell | 146.4 / 56 | 146 / 56 |
| 10 | Legend | 458.4 | 458 |
| 10 | Day card | 490.2 / 98.1 | 490 / 98 |
| 12 | Date chips | 132 / 44 | 132 / 44 |
| 12 | Stepper card | 188 / 167.2 | 188 / 167 |
| 12 | ADD MEASUREMENT | 375.2 | 375 |
| 12 | Save entry | 764 / 56 | 764 / 56 |
| 12 History | First card | 132 / 136.9 | 132 / 136 |
| 12 Graph | Metric chip | 132 / 44 | 132 / 44 |
| 12 Graph | Chart | 190 / 280 | 190 / 280 |
| 12 Graph | Stat tile | 482 / 79.4 | 482 / 79 |

## Robustness

- **Widths and text scale:** at 360 and 412 dp, at 1.0× and 1.3× text, Tools, History (all), Calendar and Weight (Log with a Waist and a Custom field, History, Graph) show no overflow (`phase6_robustness_test.dart`). These tests found the 56 dp calendar cell overflowing with large text; cells now grow instead.
- **Accessibility:** tap targets, labels and contrast pass on all Phase 6 screens and their empty variants, in dark and light (`a11y_guidelines_test.dart`).

## Bugs found and fixed while measuring

- **Month pills opened at the oldest month** (Feb 2022 in the sample data). The pill to scroll to was not built yet in a lazy list. The pills are now built eagerly.
- **Calendar blanked briefly** when the day, month or week start changed. It now keeps showing the last data while the new data loads.

## Not matched

- **Device chrome:** status bar and gesture-bar inset.
- **Locale:** `Sept`.
- **Behaviour over the wireframe:** CAL-1's pill range on the empty calendar.
- **Axis rule:** the shared axis rule on the weight graph.
- **Text rendering:** the line break of one empty-card sentence.
