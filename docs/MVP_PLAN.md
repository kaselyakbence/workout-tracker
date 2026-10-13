# MVP plan

**Goal:** an Android app that looks like the wireframes and implements every rule in `PRODUCT_SPEC.md`, with unit-tested domain logic and a backup/restore that users can trust.

Work **one phase at a time**. Each phase ends with: `dart format .`, `flutter analyze` clean, `flutter test` green, a short summary (done / deviations / next), an updated `DECISIONS.md`, and then **stop for review**. Phases are ordered so that risky logic is tested before UI depends on it.

Spec references use the rule IDs from `PRODUCT_SPEC.md`. Wireframe numbers refer to artboard titles (`SCREENS.md`).

---

## Phase 0: Project setup and app shell

**Goal:** an empty but correctly structured app that runs on a device, with the theme system and navigation in place.

Tasks
1. `flutter create` (org and app id to be chosen by the owner; use placeholders `com.example.workoutlog` until told, and note it in `DECISIONS.md`). Portrait only. Android first.
2. Add dependencies from the `CLAUDE.md` stack table. Set up `flutter_lints`. Create the folder layout from `CLAUDE.md`.
3. Bundle Manrope and JetBrains Mono as assets (OFL licences included in the repo).
4. Implement `AppTokens` (dark and light), `ThemeData`, and the shared basics: `AppScaffold`, `AppBarTitle`/`IconSquareButton`, `AppCard`, `PillChip`, `SegmentedTabs`, `EmptyState`.
5. Router with all routes from `SCREENS.md` pointing at placeholder screens. Drawer shell with the correct items (Routines disabled with a "Soon" tag).
6. `Clock` abstraction and Riverpod provider.
7. A `README` stub with the commands. Initial `CLAUDE.md` additions (anything you learned).

Acceptance: app launches; the drawer opens and closes and navigates between the placeholder screens; dark and light themes switch (temporary debug toggle is fine); analyzer clean.

Tests: token/theme smoke test; drawer navigation widget test.

Wireframes: 2 (drawer), visual language of all.

---

## Phase 1: Domain core and data layer

**Goal:** all the rules that must never break, implemented and tested **without UI**.

Tasks
1. drift schema from `DATA_MODEL.md` (tables, indexes, partial unique draft index, foreign keys on). `AppDatabase`, in-memory database for tests.
2. `domain/` pure Dart: models; `UnitConverter` (UNIT-1..9); input parsing/validation (UNIT-5); time helpers (stored offset, local date, wall-clock <-> instant, TIME-1..6); `WorkoutGrouper` (HOME-1); metrics (volume, top set, max weight/reps, total reps); relative-time formatter (FMT-1); `DraftPolicy` (expiry, "expires in", DRAFT-4/7).
3. Repositories (interfaces in `domain`, drift implementations in `data`): categories, exercises, entries/sets (including draft lifecycle), body measurements, settings (typed, with defaults).
4. Debug-only **seed tool**: generates about 3,000 entries / 12,000 sets across 100 exercises for performance checks.

Acceptance: all rule IDs above have tests; repositories enforce uniqueness (EX-2, EX-10), type immutability (EX-3), one draft per exercise (DRAFT-1), cascade delete of sets (HIST-4), draft purge (DRAFT-4).

Tests (mandatory, the heart of the phase): conversion and rounding including 88 lb round trip; parsing of `,`/`.` and 2-decimal limits; grouping with gaps of 3h59, 4h00, 4h01 and across midnight; top set tie-break; volume with null weights; relative time boundaries; offset handling when the device zone changes; draft expiry at boundaries; repository constraint tests.

---

## Phase 2: Settings, categories and exercises

**Goal:** the user can configure the app and manage exercises and categories, including hide and restore.

Tasks
1. **Settings screen (13)** with all controls: theme (applies globally, default Dark), weight unit, rest timer default, unfinished-sets retention, week start. The Import/Export row is present but opens a placeholder until Phase 7. Hidden items row opens screen 28.
2. **Categories (5, 17 empty)**: grid, new category dialog, **Edit category sheet (27)** with rename and hide; counts of visible exercises.
3. **Exercises (3, 16 empty)**: list ordering and meta per EX-8 (top set and last-completed will show once entries exist; wire the queries now), search and chips (EX-9), **New exercise sheet (4)**, FAB.
4. **Edit exercise (26)**: rename, category, locked type, hide with confirmation (EX-3..6).
5. **Hidden items (28)**: restore exercises and categories (EX-6, EX-11).
6. Light theme verified on every screen built so far.

Acceptance: create/rename/hide/restore flows work and persist across restarts; duplicate names show the right errors including the hidden-clash message; hidden items disappear from lists and pickers; changing theme/unit applies immediately.

Tests: widget tests for empty states, create-exercise validation, hide/restore; repository tests for name uniqueness; settings persistence.

---

## Phase 3: Logging an exercise

**Goal:** the core loop: add sets, persist as a draft, finish. In-app rest timer.

Tasks
1. **Exercise detail shell** with the pill tabs (Log, History, Graph) and the pencil button to Edit exercise.
2. **Log screen (7, 18 empty)**: date/time chips with pickers (future blocked), `StepperCard` (tap-to-type, +/-1, up to 2 decimals, `repsOnly` variant), initial values (LOG-3), "Add set" (LOG-4), session list with X (LOG-5), notes, "Finish exercise" (LOG-6).
3. Draft persistence on every change; resume on reopen (LOG-8/9/10); leaving the screen never discards (LOG-7).
4. **Rest timer bar** in-app: auto-start on Add set, minus/plus 15 s, reset, play/pause, global timer service based on `endsAt` (TIMER-1..5). Foreground sound on completion. (Background behaviour comes in Phase 8.)
5. After Finish, navigate Home (placeholder Home is fine until Phase 5).

Acceptance: add several sets, kill the app, reopen the exercise: the sets are still there; Finish is disabled with zero sets; typed decimals and unit setting behave per UNIT rules; timer restarts on each Add set and survives leaving the screen.

Tests: widget/integration test of the add-set to finish flow; draft created on first set and deleted when the last set is removed; timer service unit tests with a fake clock.

---

## Phase 4: History, editing, deleting, graph

**Goal:** review and correct data per exercise.

Tasks
1. **Exercise History tab (8, 19 empty)** with stacked sets and the edit button.
2. **Edit session (25)**: editable date/time and set rows, add/remove sets, save validation (HIST-3), delete with confirmation (HIST-4), unsaved-changes prompt (HIST-5).
3. **Exercise Graph tab (9, 20 empty)**: metrics per GRAPH-1, date range (GRAPH-3), `LolliChart` (GRAPH-2, 6, 7), stat tiles.
4. Wire the Exercises list's "top set" and "last completed" to real finished entries.

Acceptance: edits and deletes reflect immediately in History, Graph and the Exercises list; empty range shows "No data"; charts render correctly in dark and light; 200+ points scroll horizontally.

Tests: metrics per GRAPH-1/4; chart data builder unit tests (ticks, labels); widget tests for edit/delete flows; performance check with the seed data.

---

## Phase 5: Home, grouping and drafts UI

**Goal:** the landing screen and the unfinished-exercise experience.

Tasks
1. **Home (1, 15 first-run)**: latest workout via `WorkoutGrouper`, relative day label, stat tiles, details cards (HOME-1..4), share summary (HOME-5), FAB (HOME-6), first-run variant and its two buttons (HOME-7).
2. **Draft banner and Unfinished sheet (14)**: banner text and multi-draft behaviour (DRAFT-5), Resume / Save as finished / Discard with confirmation (DRAFT-6).
3. **Draft expiry** executed on launch, on resume from background and when Home loads (DRAFT-4/7).
4. Log screen's Finish now lands on the real Home.

Acceptance: Home totals match a hand-computed example; drafts never affect totals; an expired draft disappears on the next launch; saving a draft keeps its original date/time.

Tests: Home view-model unit tests (grouping, stats, labels); draft banner widget tests; expiry tests using the fake clock; share text formatting test.

---

## Phase 6: Tools (History, Calendar, Weight)

**Goal:** the Tools hub and its three tools.

Tasks
1. **Tools hub (6)**.
2. **History (all) (11, 21 empty)**: date-range filter (default last 7 days), entry cards with edit button reusing screen 25, lazy list.
3. **Calendar (10, 22 empty)**: month pills, grid with week start, markers, selected-day card, navigation to History for that day (CAL-1..5).
4. **Weight (12, 23 empty)**: Log (weight, body fat, extra measurements), History with deltas, Graph with metric chips, edit/delete (BODY-1..7).

Acceptance: calendar markers agree with History; the week-start setting reorders the grid; deltas are correct and signed; unit setting applies to weights and lengths; empty variants appear for brand-new users.

Tests: calendar builder (month boundaries, week start Mon/Sun, adjacent-month days), delta computation, weight validation, History range query.

---

## Phase 7: Import and export, and the background rest timer

**Goal:** a trustworthy backup and restore.

Tasks
1. `BackupService` in `domain` per `EXPORT_FORMAT.md`: export, parse, validate, preview counts, apply.
2. **Import / Export modal (24)** reachable from Tools, Settings and Home first-run. Export via system "save as" with share fallback. Import via file picker, preview, confirm.
3. Fixture files in `test/fixtures/`.

Acceptance: export then import into an empty database reproduces all data; importing twice is a no-op; a corrupt or newer-version file is refused with a clear message and no partial data; hidden items survive the round trip; drafts are not exported.

Tests: round trip (including unit-converted values, time offsets, `repsOnly`, hidden items, extra measurements); idempotency; atomic failure; name-clash suffixing; invalid references.

*(Owner decision D29: the background rest timer, formerly Phase 8, is part of this phase.)*

### Background rest timer

**Goal:** the timer keeps running with the app in the background and plays a sound when done.

1. **Spike first (timeboxed).** Compare: (a) `endsAt` + a scheduled local notification with sound; (b) a foreground service while the timer runs; (c) exact-alarm based scheduling. Check current Android versions' restrictions, battery optimisations and Google Play policy for exact alarms and foreground services. Write the findings and the choice in `DECISIONS.md`. Prefer the approach that needs the fewest sensitive permissions.
2. Implement TIMER-5..8: notification channel, lazy permission request, graceful degradation when denied, reschedule on adjust/pause/reset.
3. Manual test matrix on a real device: screen off, app backgrounded, app killed, Doze, notification permission denied, silent mode.

Acceptance: with the app backgrounded the user gets the alert at the right time (or the documented best-effort behaviour is clearly described); denial never breaks the in-app timer.

Tests: scheduling logic unit tests with a fake notification scheduler; manual matrix recorded in `DECISIONS.md`.

---

## Phase 8: Hardening and release readiness

Tasks
1. **Audit every screen against the wireframes** (dark and light), including all empty states. Fix spacing, type, radii and colours via tokens.
2. **Accessibility pass:** semantics labels on icon buttons, 44 px targets, 1.3x font scale, TalkBack smoke test, contrast check of light theme.
3. **Performance pass** with seed data (3,000 entries / 12,000 sets): Home, History (all), Calendar and graphs are fast; no jank when scrolling.
4. **Robustness:** DB open failure handling, import of huge files, locale and 12/24 h check, time zone change test, low-storage export error.
5. **Release config:** application id and name (owner decides), launch icon and splash (owner supplies or approves), signing instructions (do not commit secrets), release build runs, verify the release manifest has no `INTERNET` permission, minimal permissions only.
6. **Docs:** draft privacy policy text (local-only data; health-related body measurements; no data leaves the device unless the user exports), update `CLAUDE.md` and `DECISIONS.md`, list of known issues.

Acceptance: see the checklist below.

---

## MVP definition of done

- [ ] Every screen in the wireframe inventory exists and matches it in dark and light modes, including the nine empty states.
- [ ] All rules in `PRODUCT_SPEC.md` are implemented or explicitly listed as deviations in `DECISIONS.md`.
- [ ] Unit tests cover the domain logic listed in Phase 1; export/import round trip and idempotency are tested.
- [ ] The integration test passes: empty app, create an exercise, add sets, finish, see it on Home, History and Calendar.
- [ ] Killing the app mid-exercise loses nothing.
- [ ] Hide/restore works for exercises and categories; session and set deletion asks for confirmation.
- [ ] Backup export and import work on a real device with a file from another install.
- [ ] Rest timer behaviour matches TIMER rules or the documented best effort.
- [ ] No network permission in the release build; no analytics, ads or billing code.
- [ ] `flutter analyze` is clean and `flutter test` is green.

## Risks to watch

| Risk | Mitigation |
|---|---|
| Background timer is unreliable on some Android versions/OEMs | Spike in Phase 8; endsAt-based design; clear degradation |
| Time zone and DST bugs | Store offset with every instant; fake-clock and offset tests in Phase 1 |
| Float drift in weights | kg storage with 2-decimal display rounding; round-trip tests |
| Partial unique index in drift | Create it in a migration with a custom statement and test it; enforce in repository too |
| Light theme looks wrong (only dark was drawn) | Token-based theming from Phase 0; audit in Phase 8 |
| Scope creep (routines, cloud, ads) | They are out of scope; log requests in `DECISIONS.md` instead of building them |
