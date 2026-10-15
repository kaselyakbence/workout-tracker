# Sprint 2 review 1 (after phase S3)

Visual fidelity and behaviour review of phases S1 to S3, no new features. 2026-10-16.

**Setup:**
- Widget captures at 390 × 844 in both themes (`test/fidelity/capture_test.dart`) and markup-measured layout tests (`test/fidelity/layout_test.dart`).
- The `WorkoutTracker_390x844` emulator from `D:\AndroidAVD`, running the debug screenshot build (fixed clock Mon 12 Oct 2026 17:00, seed profiles `base`, `empty`, `log`). Screenshots in `D:\AndroidAVD\tmp\review`.
- Everything ran on D:, except Gradle's existing cache on C:.

## 1. Fidelity: new and changed screens so far

| Screen | Element | Wireframe value | App value | Status |
|---|---|---|---|---|
| 1 Home | Floating "+" | none (`Main.dc.html`, sprint 2) | none | Match (test + emulator) |
| 1 Home | Everything else | as sprint 1 | unchanged | Match (emulator vs PDF p1) |
| 15 Home first run | Whole screen | unchanged | unchanged | Match (emulator) |
| 3 Exercises | FAB position | 20 from the right, 28 above the bottom | 28 dp above the safe-area edge (LAYOUT-1) | Match (test at 0 and 48 dp insets) |
| 13 Settings | Weight note | "Default for lifts and body weight. An exercise can use its own unit." | same | Match |
| 13 Settings | Weight options | Kilograms (kg), Pounds (lb) | same order | Match |
| 13 Settings | Divider in Units | 1 px `line`, 16 above and below | 1 dp `line`, 16/16 | Match |
| 13 Settings | Distance and speed | 16/600 title, "Used by cardio exercises.", segmented "km and km/h \| mi and mph" | same | Match |
| 13 Settings | Units card height | 296.0 (computed) | 297.0 | Match (within 1.5) |
| 13 Settings | Switch row | min height 64, gap 12, title 16/600, subtitle 13 muted "Add set starts the rest timer" | 64 at 692.8 (markup 692.8), gap 12, same copy | Match |
| 13 Settings | Switch | target 56 × 44; track 52 × 30, r 15, padding 3, 1 px border; thumb 22 | same | Match |
| 13 Settings | Switch colours on | accent track and border, `#0E0F11` thumb | `accent`, `onAccent` | Match (dark and light) |
| 13 Settings | Switch colours off | dark `#222629` / `#3A4048` / `#9BA1AA`; light `#ECEEE9` / `#C4C8C1` / `#5C636B` | `raised` / `lineStrong` / `muted` (same hex) | Match (dark and light) |
| 13 Settings | Cards below | TRAINING 598.4, card 622.8 / 269, DATA 911.8, card 936.2 | same (layout test) | Match |
| 7 Log | Timer bar (idle) | 01:45 | the exercise's rest time (01:45 default) | Match (emulator) |
| 7, 8, 9 tabs | Look | unchanged | unchanged; swipe is not wireframed | Match (emulator + captures vs PDF p8 to p10) |

Light mode (no wireframe): Settings, Home and the switch states were checked against `DESIGN_TOKENS.md`; no issues.

## 2. TEST_NOTES items marked fixed

| N# | Rule (SPEC_CHANGES) | Proof | Fully fixed? |
|---|---|---|---|
| 1 | HOME-6 removed | `home_test`: "Home has no + button"; layout test Home (1); emulator | Yes |
| 2 | TIMER-9 | `rest_timer_s2_test`: "the bar never stays at 00:00"; review test "a run that ended while the app slept reads as idle"; domain tests | Yes (phone check pending) |
| 5 | LAYOUT-1, LAYOUT-2 | `navigation_bar_insets_test` (26 tests, 48 dp and 0 dp) | Yes in tests; **3-button bar not visible on the emulator**, phone check pending |
| 6 | LAYOUT-1 | same file, "lists end above the bar" on 13 screens | Yes in tests; phone check pending |
| 8 | NAV-1, NAV-3 | `exercise_tabs_test`: swipe and scrollable-chart tests; emulator swipe | Yes (phone check pending) |
| 9 | LOG-3', 3a, 3b | `prefill_test` (11), `exercise_tabs_test` Shrug, draft resume; review tests for set removal and the next visit | Yes |
| 10 | TIMER-1', SET-9 | `rest_timer_s2_test`: auto-start off; Settings switch saves; repository tests | Yes |
| 11 | TIMER-9, TIMER-10 | "another exercise opens at its rest time, not 00:00"; emulator | Yes |
| 12 | NAV-2 | `exercise_tabs_test`: Log values and notes survive; Graph keeps its metric; emulator | Yes |
| 13 | TIMER-11 | "Finish exercise stops the timer"; "Save as finished … leaves the timer running" | Yes |

**Partly fixed (not marked fixed):** N3. Idle −/+ sets the exercise's rest time, but only in memory until S5 stores it.

## 3. Behaviour re-check

| Area | Status |
|---|---|
| Timer state machine | Covered. **Added:** Reset returns to the exercise's own rest time (TIMER-4'); a run that ended while timers were asleep reads as idle (TIMER-9); a new Settings default reaches exercises without their own value, not those with one (EX-14). |
| Pre-fill set by set | Covered. **Added:** removing a set leaves the steppers alone (S3 decision); the next visit pre-fills from the session just finished. |
| Effective weight unit, totals in the Settings unit | Not built yet (S5). |
| Cardio totals vs maxima | Not built yet (S7). |
| Routine run states, update routine | Not built yet (S8). |
| Version 1 backup import | Sprint 1 tests unchanged and green (`backup_test`, `backup_repository_test`, `import_export_test` with `test/fixtures/backup_v1.json`). v2 comes in S4. |
| Migration from a v1 database | Not built yet (S4). |

## 4. Code audit

| # | Finding | Action |
|---|---|---|
| F1 | `AppSwitch` used literal sizes and radius (matching the markup) | **Fixed:** `AppSize.switchTargetWidth`, `switchTrackWidth`, `switchTrackHeight`, `switchTrackPadding`, `switchThumb`, `AppRadius.switchTrack` |
| F2 | Swiping past the first or last tab shows Android's stretch overscroll | No change: every scrollable has done so since sprint 1, as native Android does |
| — | `DateTime.now()` outside Clock | None |
| — | Hard-coded colours outside the theme | None |
| — | Material defaults | `Divider` only, with token colour and the theme's 1 dp thickness; no Material Switch |
| — | Semantics on new controls | Switch: label, toggled state, tap action. Tabs and swipe: existing tab buttons. Drag handles, skip and swap don't exist yet (S8). |
| — | Touch targets | Switch 56 × 44; nothing new under 44 |
| — | Lists | Settings is a short fixed list (not lazy, by design); all lists end at the safe area (insets tests) |
| — | Logic in widgets | The timer bar only routes −/+ (idle: exercise rest time, else the timer); pre-fill and stepping are in `domain/` |

## Emulator notes

- The emulator had the per-ABI release build (version code 4001), so the debug build was installed with `--build-number=5000` after `pm uninstall -k` (app data kept). To put a release build back on it later, uninstall with `-k` first or build with a higher number.
- 3-button navigation still can't be shown on this AVD (sprint 1 finding).
