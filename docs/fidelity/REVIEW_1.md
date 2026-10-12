# Review 1: visual fidelity and behaviour (after Phase 3)

Date: 2026-10-12. Scope: all screens built so far (Drawer 2, Exercises 3, New exercise 4, Categories 5 plus the New category dialog, Log 7, Settings 13, empty states 16/17/18, Edit exercise 26 plus the Hide dialog, Edit category 27, Hidden items 28). No new features.

## Method

- **Reference:** `docs/wireframes/*.dc.html` markup, the wireframe PDF, and `WIREFRAME_SAMPLE_DATA.md` profiles (`base`, `log`, `logEmpty`, `empty`).
- **App rendering:** the real app (real fonts, fixed clock Mon 12 Oct 2026 17:00, en_GB, lb) at 390×844 dp, dark and light.
  - Rendered with `test/fidelity/capture_test.dart` (`CAPTURE_DIR=… flutter test test/fidelity/capture_test.dart`).
  - The emulator was not usable during the review because of host memory pressure; the harness renders the same widget tree with the same fonts.
- **Comparison:** side by side against the PDF pages, plus element rectangles measured in `test/fidelity/layout_test.dart`.
  - Expected values in the measurements are computed from the markup (CSS border-box, `line-height: normal`).
  - The layout test is in the normal suite, so these positions are now guarded against regressions.
- **Robustness:** 360/412 dp widths and 1.3× text scale come from the existing widget tests; light mode was checked on every capture.
  - New `a11y_guidelines_test.dart` covers six screens × two themes for 44 dp tap targets, labelled tap targets and text contrast.

## 1. Measured layout (dp, top / height)

"Before" describes the deviation found at the start of the review, where there was one.

| Screen | Element | Wireframe | App | Before | Status |
|---|---|---|---|---|---|
| Settings 13 | APPEARANCE label top | 74 | 74 | 74 | OK |
| Settings 13 | Appearance card | 98.4 / 139.6 | 98 / 140 | taller (line height) | Fixed |
| Settings 13 | UNITS label top | 258 | 258 | 3–7 lower (cumulative) | Fixed |
| Settings 13 | Units card | 282.4 / 157.4 | 282 / 158 | lower and taller | Fixed |
| Settings 13 | TRAINING label top | 459.8 | 460 | 3–7 lower | Fixed |
| Settings 13 | Training card | 484.2 / 204 | 484 / 204 | lower and taller | Fixed |
| Settings 13 | Data card | 732.6 / 123 | 732 / 123 | 3–7 lower | Fixed |
| Exercises 3 | "All" chip | 130 / 44 | 130 / 44 | | OK |
| Exercises 3 | Row 1 / row 2 | 186 / 72, 268 / 72 | 186 / 72, 268 / 72 | 2 short (border) | Fixed |
| Exercises 3 | FAB | 756 / 60 | 756 / 60 | | OK |
| Drawer 2 | Width | 304 | 304 | | OK |
| Drawer 2 | Home item / LATER / Settings item | 96 / 52, 336, 768 / 52 | 96 / 52, 336, 768 / 52 | | OK |
| Categories 5 | Abs tile / Biceps tile | 72 / 112, 196 / 112 | 72 / 112, 196 / 112 | 2 short (border) | Fixed |
| Hidden items 28 | Intro text | 64 / 42 | 64 / 42 | taller (line height) | Fixed |
| Hidden items 28 | EXERCISES label, first row | 130; 154.4 / 72 | 130; 154 / 72 | rows 2 short (border) | Fixed |
| Hidden items 28 | CATEGORIES label, Forearm row | 332; 356.4 / 72 | 332; 356 / 72 | lower (cumulative) | Fixed |
| Log 7 | Date/time chips | 132 / 44 | 132 / 44 | | OK |
| Log 7 | Stepper card | 188 / 172.5 | 188 / 172 | | OK |
| Log 7 | Add set | 372.5 / 54 | 372 / 54 | | OK |
| Log 7 | First set row | 466.9 / 45 | 466 / 45 | | OK |
| Log 7 | Notes field | 613.9 / 48 | 613 / 48 | height 50 | Fixed |
| Log 7 | Finish exercise | 770 / 54 | 770 / 54 | | OK |
| Edit exercise 26 | Name field | 94.4 / 52 | 94 / 52 | | OK |
| Edit exercise 26 | Field text inset (left) | 35 | 35 | 39 | Fixed |
| Edit exercise 26 | "None" chip | 344.4 / 44 | 342 / 44 | | Kept (see K10) |
| Edit exercise 26 | Bottom action bar | 691 / 153 | 691 / 153 | border not counted | Fixed |
| Edit category 27 | Sheet | 425.4 / 418.6 | 426 / 418 | 2 short | Fixed |
| Empty state 16 | Title top | 392.5 | 393 | | OK |
| Empty state 16 | Add exercise button | 499.5 / 56 | 499 / 56 | | OK |

## 2. Visual elements

| Screen | Element | Wireframe | App (before → after) | Status |
|---|---|---|---|---|
| All | Text line height | CSS `normal` (Manrope ≈1.366, JetBrains Mono ≈1.32) | Unset heights inherited Material 3's 1.43 → every `AppText` style pins the font's normal height | Fixed |
| All | Card, chip, sheet, bar and dialog borders | 1 px border inside the box (border-box) | Material shape borders took no space (2 dp short) → `AppSize.border` added to padding | Fixed |
| All | Text field inset | 14 padding + 1 border = 15 | 19 (Material outlined decorator adds 4) → `contentPadding` horizontal 11 | Fixed |
| All | Placeholder colour | `mutedDim` | Light: `mutedDim` on white was 3.98:1 → `muted` in both themes (4.5:1+) | Fixed (K8) |
| All | Tooltips | not drawn | Material default bubble → themed with tokens | Fixed |
| All | Inline text styles | named type scale | inline `TextStyle`/`copyWith` uses in features → named `AppText` styles (`drawerSection`, `bodyStrong`, `paragraph`, `footnote`, `smallNote`, `fieldNote`, `badge`, `monoSet`, `monoValue`) | Fixed |
| Sheets | Handle radius | 2 | literal `2` → `AppRadius.handle` | Fixed |
| All | Icon fallback colour | `text` token | hard-coded fallback → `context.tokens.text` | Fixed |
| Categories 5 | Footnote colour, light | `muted` light | rendered with dark `muted` (#9BA1AA) after a theme switch (stale builder context) → own widget | Fixed |
| Drawer 2 | Header, items, LATER, Soon badge, divider, Settings | as markup | matches in both themes | OK |
| Exercises 3 | Search field, chips, rows (name 600, meta, mono top set), FAB | as markup | matches | OK |
| New exercise 4 | Sheet, Name, Type segmented, Category chips, dashed "+ New", Cancel/Save | as markup | matches | OK |
| Categories 5 | Tiles, "…" button, dashed New category tile | as markup | matches | OK |
| Log 7 / 18 | Tabs, chips, steppers, Add set, set rows, dashed empty card, timer bar, disabled Finish | as markup | matches; light play button uses `barControl` | OK |
| Settings 13 | Segmented controls, steppers (mono), Week starts on, Data rows with chevrons | as markup | matches | OK |
| Edit exercise 26 | Locked type field with lock icon, chips, bottom bar | as markup | matches | OK |
| Hide dialog | Title, body, Cancel/Hide | as markup | matches (vertically centred, K6) | OK |
| Hidden items 28 | Rows, Restore (accent) / Restored (outline, muted) | as markup | matches | OK |
| Empty 16/17 | 88 px icon square, title, body, accent button | as markup | matches | OK |
| Copy | All strings on these screens | wireframe text | identical, except K2/K4/K7 | OK |

## 3. Fixes made

1. Line-height inheritance: every named style now pins the font's normal height. This was the real cause of the Phase 3 "stepper 7 dp too tall"; the DECISIONS entry is corrected.
2. Border-box padding on `AppCard`, `PillChip`, `AppBottomSheet`, `BottomActionBar` and `AppDialog`.
3. Input text inset (11 + Material's 4); notes field 48 dp.
4. Inline styles replaced with named styles; radius and colour literals replaced with tokens; tooltip theme.
5. Stale theme in lazily built rows: the Categories footnote is its own widget.
6. Light placeholder contrast.
7. **Touch target:** segmented segments that draw under 44 dp (Settings "Mon/Sun", 40 dp) now have a 44 dp hit area. Semantics are kept as one selectable node.
8. **Lazy lists:** Categories (rows of two) and Hidden items (slivers) now use builders.
9. **Logic moved out of widgets:** exercise ordering (EX-8) into `domain/exercise_order.dart`; the Settings stepper rules into `RestTimerLimits.step` and `DraftPolicy.stepRetentionDays`.
10. **Naming:** the drift row class was renamed `SetRow` → `WorkoutSetRow` (it clashed with the widget).
11. **Debug entry point:** shows a background colour immediately and seeds on a background isolate. On the emulator the seeder had blocked the UI thread long enough to cause ANRs.
12. **Edit exercise title:** blank while loading. The back button label is "Back to exercises".

## 4. Differences kept on purpose

| # | Difference | Why |
|---|---|---|
| K1 | Android status bar above the app bar | Real device chrome; the wireframe frame has none. |
| K2 | App name "Workout Tracker" in the drawer | Owner decision D19. |
| K3 | Sample-data differences: stepper shows 6 (not 8), extra categories in pickers, never-logged rows | The data follows the spec (LOG-3 / Q8), not the drawing. The sample-data doc correction is proposed in DECISIONS. |
| K4 | Pencil on the empty Log header (18) | Consistency with 7; Edit exercise must stay reachable. |
| K5 | `2 Feb 2022` instead of `02 Feb 2022` | Locale date format rule (TIME-7). |
| K6 | Dialogs vertically centred (≈13 dp below the drawn `top: 270`) | Height varies with text and font scale. |
| K7 | Light theme hint "Dark is the default." | The wireframe's light text describes its own preview. |
| K8 | Placeholder in `muted`, slightly lighter than drawn | 4.5:1 contrast in light mode. |
| K9 | Material (US-style) date/time pickers | `flutter_localizations` blocked by the intl pin (Phase 9). |
| K10 | Sub-pixel and rounding drift ≤ 2.5 dp, dash pattern spacing | Flutter rounds text line boxes to whole pixels; dashes are painted, not CSS. |

## 5. Behaviour against PRODUCT_SPEC

| Area | Rules | Result | Tests |
|---|---|---|---|
| Unit conversion and rounding | UNIT-1..4 | Stored in kg; half-up after snapping to 6 decimals; every 0–9999 value with 2 decimals round-trips | `units_test` (existing); UNIT-6 display switch on Log added to `log_test` |
| Input parsing | UNIT-5 | `.`/`,` accepted; negative, exponent and thousands separators rejected; 9999 limit in the display unit | existing parsing tests |
| Workout grouping | HOME-1 | 3h59 and 4h00 together, 4h01 splits; gaps between consecutive entries; uses instants, so DST and mixed offsets are handled | `workout_grouper_test` (existing); DST and zone cases added in `time_edge_cases_test` |
| Drafts | DRAFT-1..3, 7 | Created on the first Add set; persisted immediately; notes saved; one per exercise; "expires in" from `createdAt` + 24 h days | repository and Log widget tests; LOG-10 UI added |
| Draft expiry purge | DRAFT-4 | `purgeExpiredDrafts` exists and is tested, but nothing calls it yet. MVP_PLAN schedules the launch/resume/Home trigger in **Phase 5**. | `entry_repository_test` |
| Hide vs delete | EX-5, EX-7, CAT-x, D8 | Exercises and categories are only hidden; their entries and sets stay and reappear on restore | new "hide is not delete" group in `entry_repository_test` |
| Relative time | FMT-1 | Uses the stored local date, not the UTC date | added in `time_edge_cases_test` |
| Time zones / offsets | TIME-1..5 | Stored offset per entry; a new date gets the offset in force on that date; future times blocked | added in `time_edge_cases_test` |
| Rest timer default | TIMER-1 | 90 s shows 01:30 | added to `log_test` |
| Ordering | EX-8 | Last completed first, ties by entry id, then never-logged by name | `exercise_order_and_steps_test` (new) |

No behaviour bugs were found beyond those listed in the Phase 3 report.

## 6. Code audit (item 4)

| Check | Result |
|---|---|
| `DateTime.now()` outside `Clock` | None (only `SystemClock` and debug-only code). |
| Hard-coded colours | None in `lib/` outside `app/theme`. |
| Hard-coded sizes / radii | One radius literal fixed (handle). The remaining numbers are wireframe layout metrics local to their widget. |
| Default Material leaking | Tooltip fixed; pickers themed (K9). No raw `ElevatedButton`/`Chip`/`ListTile` in features. |
| Icon-only buttons without labels | None; enforced by `labeledTapTargetGuideline` on six screens in both themes. |
| Touch targets < 44 dp | One (segmented Mon/Sun), fixed; enforced by `iOSTapTargetGuideline` (44 dp). |
| Non-lazy lists | Categories and Hidden items, fixed. Exercises was already lazy. |
| Logic in widgets | EX-8 ordering and the settings step rules moved to `domain/`. |
