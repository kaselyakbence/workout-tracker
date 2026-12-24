# Data model

SQLite via drift. This is the logical schema; translate it to drift `Table` classes. Behavioural rules live in `PRODUCT_SPEC.md`; this file only describes storage.

**Schema version 2** (sprint 2, D43): `docs/sprint2/DATA_MODEL_V2.md` is merged here (phase S0) and stays as the change record. Version 2 is additive: no v1 column is changed or removed and no existing row is rewritten. **Never edit the shipped v1 definition**; changes go in migration steps (see "Migrations").

**Schema version 3** (sprint 3, D57): `docs/sprint3/DATA_MODEL_V3.md` is merged here (phase T0) and stays as the change record. Version 3 is the app's second migration (v2 to v3): additive except for one table that was never used (`cardio_intervals`, dropped). **Never edit the shipped v1 or v2 definitions**: add a migration step, bump `schemaVersion` to 3, and add migration tests.

**Sprint 4** (D60): `docs/sprint4/DATA_MODEL_V4.md` is merged here (phase U0) and stays as the change record. Sprint 4 adds mostly **per-install state** (new `settings` entries) and one loader. The preferred outcome is **no schema change**; a **schema v4** migration is only needed if a check fails, and then the owner decides before it is built. **Never edit the shipped v1, v2 or v3 definitions.** The phase U0 answers to the checks are in `DECISIONS.md` (section 5, U0).

**Sprint 5** (D87): `docs/sprint5/DATA_MODEL_V5.md` is merged here (phase V0) and stays as the change record. Sprint 5 needs **no schema change**: a little more per-install state, changed preset data, and the ads gateway (not data). The schema stays **v3** (there is no v4: sprint 4 added none) and the backup stays **v3**. Never edit the shipped v1, v2 or v3 definitions. The phase V0 answers to the checks are in `DECISIONS.md` (section 5, V0).

**Sprint 7** (D126): `docs/sprint7/DATA_MODEL_V7.md` is merged here (phase X0) and stays as the change record. Sprint 7 needs **no schema change** in the best case: records are derived from history (PR-2) and reminders are a per-install setting. The one place that may need care is reopening a finished exercise (RUN-14; X0 found a status flip, no migration). The schema stays **v3** and the backup **v3**. Never edit shipped definitions.

**Sprint 8** (D144): `docs/sprint8/DATA_MODEL_V8.md` is merged here (phase Y0, section "Sprint 8 storage" below) and stays as the change record. Sprint 8 **probably needs a schema change** (Count, Use weight and a time goal on exercises, a duration on sets, cardio intervals and field scopes, superset links and keys). The phase Y0 schema plan is in `DECISIONS.md` (section 5, Y0) and waits for the owner's decision (Q85): **nothing is migrated before the owner agrees.** The backup stays additive. Never edit the shipped v1, v2 or v3 definitions, and keep every older schema and backup fixture.

**Sprint 9** (D169): `docs/sprint9/DATA_MODEL_V9.md` is merged here (phase Z0, section "Sprint 9 storage" below) and stays as the change record. Sprint 9 needs **one small additive change**: `rating` and `note` on `routine_completions` (schema v8) and the same two fields in the backup (v8). It waits for the owner's decision (Q96). Everything else is derived. Never edit a shipped step or fixture. *(Agreed, D191; built in Z1, see "v7 to v8" under Migrations.)*

## Conventions

- **Primary keys:** `TEXT` UUID v4, generated client-side (`uuid`). They make export/import idempotent.
- **Instants:** `INTEGER` UTC epoch milliseconds, always paired with `utc_offset_minutes INTEGER` (see PRODUCT_SPEC TIME-1/2).
- **Weights:** `REAL` kilograms. **Lengths:** `REAL` centimetres. **Distances:** `REAL` metres; **speeds:** `REAL` km/h (v2). **Cardio field values (v3):** canonical units for presets (metres, km/h, percent, number, bpm, kcal); custom field values as typed.
- **Booleans:** `INTEGER` 0/1 (drift `BoolColumn`).
- **Enums:** `TEXT` with a drift `TypeConverter` (store the stable string, never the index).
- **Foreign keys:** enable `PRAGMA foreign_keys = ON` in `beforeOpen`.
- **No `updated_at`:** there is no sync, so it is not needed.
- **Times in tests:** inject `Clock`; never read the system clock in repositories.

## Tables

### `categories`

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | UUID |
| `name` | TEXT NOT NULL | 1 to 40 chars, trimmed |
| `name_key` | TEXT NOT NULL UNIQUE | lower-cased, trimmed name, used for case-insensitive uniqueness |
| `hidden` | INTEGER NOT NULL DEFAULT 0 | |
| `created_at` | INTEGER NOT NULL | UTC ms |

### `exercises`

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `name` | TEXT NOT NULL | 1 to 60 chars, trimmed |
| `name_key` | TEXT NOT NULL UNIQUE | lower-cased, trimmed |
| `type` | TEXT NOT NULL | `repsWeight` or `repsOnly`; **v2** adds `cardio`. Immutable after insert (enforce in the repository). **v2:** check how v1 defines this column. If v1 has a SQL `CHECK` listing the allowed values, SQLite cannot alter it in place; rebuild the table in the migration (create new, copy, drop, rename) and re-create indexes and the type-immutability trigger. If there is no CHECK, nothing to change. |
| `category_id` | TEXT NULL | FK `categories(id)` ON DELETE SET NULL (categories are never deleted in the app; this is a safety net). **v3:** always `NULL` for cardio activities (repository rule). |
| `hidden` | INTEGER NOT NULL DEFAULT 0 | |
| `created_at` | INTEGER NOT NULL | |
| `rest_seconds` | INTEGER NULL (v2) | custom rest time, 15 to 600 (`CHECK (rest_seconds IS NULL OR rest_seconds BETWEEN 15 AND 600)`); `NULL` = use the Settings default (EX-14). Meaningless for cardio; keep `NULL`. |
| `weight_unit` | TEXT NULL (v2) | `kg`, `lb` or `NULL` = follow Settings (UNIT-10). Keep `NULL` for cardio. |
| `cardio_metrics` | TEXT NULL (v2) | **Deprecated in v3: left in place, unused, always `NULL`** (avoids a table rebuild just to drop a column; document it as deprecated in code). Cardio fields live in `cardio_fields` (v3). *v2 meaning, never used:* JSON array of metric keys in catalog order, for example `["level","calories"]`. |

Existing rows after the v2 migration: `rest_seconds`, `weight_unit`, `cardio_metrics` are all `NULL`. That preserves sprint 1 behaviour exactly (every exercise follows the Settings default). The v1 trigger that prevents changing `type` must keep working after the migration (re-create it if the table is rebuilt).

**Cardio activities (v3)** are exercise rows of type `cardio` that belong to the separate Cardio area of the app: they never appear in the Exercises list, **`category_id` is always NULL** for them (repository rule), and exercise and cardio-activity names share one unique namespace (`name_key`).

### `entries` (an exercise performed once)

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `exercise_id` | TEXT NOT NULL | FK `exercises(id)` ON DELETE RESTRICT |
| `status` | TEXT NOT NULL | `draft` or `finished` |
| `performed_at` | INTEGER NOT NULL | UTC ms, user-editable via the date/time chips |
| `utc_offset_minutes` | INTEGER NOT NULL | offset at `performed_at` |
| `notes` | TEXT NULL | |
| `created_at` | INTEGER NOT NULL | when the draft was created; drives expiry (DRAFT-4) |
| `finished_at` | INTEGER NULL | set when finished |
| `duration_seconds` | INTEGER NULL (v3) | `CHECK (duration_seconds IS NULL OR duration_seconds >= 1)`. Non-null for cardio entries, `NULL` for all others (repository enforces by exercise type). Existing rows: `NULL`. |

A cardio entry (v3) lives in `entries` like any other (status, `performed_at`, offset, notes, draft rules, indexes). It has **no rows in `sets`**; its values are in `cardio_values`.

Constraints and indexes:

- Partial unique index: at most one draft per exercise (`UNIQUE(exercise_id) WHERE status = 'draft'`). drift supports custom indexes via `customStatement` in a migration; alternatively enforce in the repository and test it.
- `INDEX entries_status_performed (status, performed_at)`: Home, calendar, history, grouping.
- `INDEX entries_exercise_performed (exercise_id, status, performed_at)`: exercise history/graph, "last completed", "top set".

### `sets`

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `entry_id` | TEXT NOT NULL | FK `entries(id)` ON DELETE CASCADE |
| `position` | INTEGER NOT NULL | 1-based, contiguous; `UNIQUE(entry_id, position)` |
| `reps` | INTEGER NOT NULL | >= 1 |
| `weight_kg` | REAL NULL | NULL for `repsOnly`; `0` is a valid bodyweight set |

`INDEX sets_entry (entry_id)`.

### `cardio_intervals` (v2, **dropped in v3**)

> Created by the v2 migration (shipped in S4) and **never populated** (cardio was not built in sprint 2, D45). The v3 migration checks it is empty, then drops it (see "Migrations"). Its v2 definition (in the v2 code and `docs/sprint2/DATA_MODEL_V2.md`) is never edited.

Repository rule (v3): an entry's exercise type decides where its values live: `sets` for strength and reps-only, `entries.duration_seconds` plus `cardio_values` for cardio. An entry never has both.

### `cardio_fields` (v3)

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `exercise_id` | TEXT NOT NULL | FK `exercises(id)` ON DELETE RESTRICT |
| `kind` | TEXT NOT NULL | `preset` or `custom` |
| `preset_key` | TEXT NULL | for presets: `distance`, `speed`, `incline`, `level`, `heart`, `calories` |
| `name` | TEXT NULL | custom only, 1 to 30 chars |
| `name_key` | TEXT NULL | custom only: lower-cased, trimmed name |
| `unit` | TEXT NULL | custom only, up to 12 chars, optional |
| `step` | REAL NULL | custom only: 0.1, 1, 5 or 10 (presets take their step from the catalog) |
| `position` | INTEGER NOT NULL | display order within the exercise |
| `hidden` | INTEGER NOT NULL DEFAULT 0 | hidden fields keep their values |

Constraints: `UNIQUE(exercise_id, preset_key)` (rows with a non-null `preset_key`); `UNIQUE(exercise_id, name_key)` (rows with a non-null `name_key`). A preset row has `preset_key` set and the custom columns `NULL`; a custom row the opposite (repository enforces; add `CHECK` constraints if convenient).

`INDEX cardio_fields_exercise (exercise_id, position)`.

### `cardio_values` (v3)

| Column | Type | Notes |
|---|---|---|
| `entry_id` | TEXT NOT NULL | FK `entries(id)` ON DELETE CASCADE |
| `field_id` | TEXT NOT NULL | FK `cardio_fields(id)` ON DELETE RESTRICT |
| `value` | REAL NOT NULL | canonical units for presets (metres, km/h, percent, number, bpm, kcal); as typed for custom fields |

`PRIMARY KEY (entry_id, field_id)`. A missing row means "no value" (null). Fields are never deleted in the app (only hidden), which is why RESTRICT is safe.

### `body_measurements`

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `measured_at` | INTEGER NOT NULL | UTC ms |
| `utc_offset_minutes` | INTEGER NOT NULL | |
| `weight_kg` | REAL NOT NULL | weight is required (PRODUCT_SPEC BODY-2) |
| `body_fat_percent` | REAL NULL | |
| `notes` | TEXT NULL | |

`INDEX body_measured (measured_at)`.

### `body_measurement_values` (extra measurements)

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `measurement_id` | TEXT NOT NULL | FK `body_measurements(id)` ON DELETE CASCADE |
| `kind` | TEXT NOT NULL | `muscle_mass_percent`, `water_percent`, `waist_cm`, `chest_cm`, `custom` |
| `name` | TEXT NULL | custom only |
| `unit` | TEXT NULL | custom only, free text |
| `value` | REAL NOT NULL | cm for the length kinds |

### Routines (v2)

### `routines`

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `name` | TEXT NOT NULL | 1 to 40 chars, trimmed |
| `name_key` | TEXT NOT NULL UNIQUE | lower-cased, trimmed |
| `created_at` | INTEGER NOT NULL | |

### `routine_items`

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `routine_id` | TEXT NOT NULL | FK `routines(id)` ON DELETE CASCADE |
| `position` | INTEGER NOT NULL | 1-based; `UNIQUE(routine_id, position)` |
| `exercise_id` | TEXT NOT NULL | FK `exercises(id)` ON DELETE RESTRICT; `UNIQUE(routine_id, exercise_id)` |

### `routine_runs` (the active workout; at most one row)

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `routine_id` | TEXT NULL | FK `routines(id)` ON DELETE SET NULL (the routine may be deleted during a run) |
| `started_at` | INTEGER NOT NULL | UTC ms |
| `utc_offset_minutes` | INTEGER NOT NULL | |

At most one row: enforce in the repository (and optionally with a unique expression index on a constant). A finished or discarded run is **deleted**, not kept.

### `routine_run_items`

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `run_id` | TEXT NOT NULL | FK `routine_runs(id)` ON DELETE CASCADE |
| `position` | INTEGER NOT NULL | `UNIQUE(run_id, position)` |
| `exercise_id` | TEXT NOT NULL | FK `exercises(id)` ON DELETE RESTRICT; the exercise currently planned (the substitute after a swap) |
| `original_exercise_id` | TEXT NULL | FK `exercises(id)` ON DELETE RESTRICT; set when swapped, shows "Instead of ..." |
| `source` | TEXT NOT NULL | `routine` or `added` |
| `skipped` | INTEGER NOT NULL DEFAULT 0 | |

`UNIQUE(run_id, exercise_id)` (the picker excludes exercises already in the run).

**Done is derived, never stored:** an item is Done when a finished entry of its `exercise_id` exists with `finished_at >= run.started_at`. Draft in progress is derived from the draft table the same way.

### `routine_completions` (v3)

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `routine_id` | TEXT NULL | FK `routines(id)` ON DELETE SET NULL |
| `routine_name` | TEXT NOT NULL | name as typed when the workout was finished |
| `started_at` | INTEGER NOT NULL | UTC ms (the run's start) |
| `finished_at` | INTEGER NOT NULL | UTC ms (Finish workout) |
| `utc_offset_minutes` | INTEGER NOT NULL | offset at `finished_at` (used for the local date) |
| `run_id` | TEXT NULL | *(v4, sprint 8)* the finished run's id, the one its entries carry in `entries.run_id`; `NULL` before v4 |
| `rating` | INTEGER NULL | *(v8, sprint 9)* CHECK 1 to 5; `NULL` = unrated, never 0 (RATE-5) |
| `note` | TEXT NULL | *(v8, sprint 9)* the rating's note, trimmed; `NULL` = none |

`INDEX routine_completions_finished (finished_at)`.

### `settings`

Key/value store: `key TEXT PK`, `value TEXT NOT NULL`. Keys: `theme` (`dark|light|system`; *sprint 6: read once to migrate to `modeSetting`, see below*), `weightUnit` (`kg|lb`), `restSeconds`, `draftRetentionDays`, `weekStart` (`mon|sun|sat`; `sat` since sprint 4, U6). Wrap in a typed `SettingsRepository` with defaults; a missing key means "use the default".

v2 adds two keys (typed accessors with defaults; a missing key means the default):

| Key | Values | Default |
|---|---|---|
| `autoStartRestTimer` | `true` / `false` | `true` |
| `distanceUnit` | `km` / `mi` | `km` |

Existing keys unchanged. `weightUnit` default is `kg` (already the case since D18).

v3 adds one key:

| Key | Values | Default |
|---|---|---|
| `streakBannerWeek` | text `YYYY-MM-DD`, the start date of the week the streak banner was last shown | none |

Existing keys unchanged. The `distanceUnit` key (added in v2, previously hidden) is now used and visible.

Sprint 4 (per-install state, `DATA_MODEL_V4.md` section 1). Store these in the existing settings store (key and value):

| Key | Type | Meaning | Default |
|---|---|---|---|
| `firstRunDone` | bool | The first-run flow ended or was skipped (RUN-7) | false on a fresh install. **True when upgrading an existing install** (so current users never see the flow) |
| `firstLaunchAt` | UTC timestamp | Set once, on first launch of a build that has this key. For an upgrade, set it to the time of the first launch after the upgrade | now |
| `weekStartsOn` | enum | Monday or Sunday (STREAK-14, STREAK-15; Saturday cut by D84; the existing key `weekStart`) | from the phone's region; an existing install keeps its current behaviour |
| `hintsSeen` | set of hint ids | `H1` to `H5` that were shown (HINT-1) | empty. For an upgrade, **mark nothing as seen** (existing users get the hints too), except where the condition cannot occur |
| `lastExportAt` | UTC timestamp, nullable | Set when an export completes (BKP-5, BKP-6). Never set by an import | null |
| `backupHintSnoozedUntil` | UTC timestamp, nullable | Set to now + 28 days when "Got it" is pressed on H6 | null |

Notes:
- Weight and distance units already exist in settings (RUN-3 writes them).
- **Not included in the backup file** (proposed): `firstRunDone`, `firstLaunchAt`, `hintsSeen`, `lastExportAt`, `backupHintSnoozedUntil`. They describe this install, not the data. After a restore on a new phone the user sees the first-run flow and hints again unless the code finds a reason to treat a restored database as "not new". Decide and log it.
- "Replay tutorial" (RUN-8) clears `hintsSeen` and `backupHintSnoozedUntil`, and re-opens the flow. It leaves `lastExportAt` alone.
- All "now" values come from the injected Clock.

*(Phase U0, check 3 and 8: the store is key and value, so these need no migration. The week start already exists as the key `weekStart` with the values `mon` and `sun`; `weekStartsOn` above is that setting with `sat` added (see `DECISIONS.md`, U0).)*

Sprint 5 (per-install state, `DATA_MODEL_V5.md` section 1). Store these in the same settings store that holds the sprint 4 state (`firstRunDone`, `hintsSeen`, `lastExportAt`, `backupHintSnoozedUntil`).

| Key | Type | Meaning | Default |
|---|---|---|---|
| `adsRemoved` | bool | The Remove ads switch in the menu (RM-1 to RM-3). Decides "ads allowed" (ADS-1) | false |
| `rewardedCount` | int | Completed sample ads on `rewardedCountDate` (SUP-4) | 0 |
| `rewardedCountDate` | local date, `yyyy-MM-dd` | The local day the count belongs to. When today differs, treat the count as 0 | none |
| `adsDebugScenario` | debug builds only | Forces the mock's load delay, no-fill and banner height (ADS-4) | none |

Notes:
- Mock ads store nothing else. There is no consent state, because there is no ads software.
- These keys are **not** part of the backup file. They describe this install.
- All "now" values come from the injected Clock. The day boundary is the local midnight.
- Nothing about purchases or entitlement is stored in sprint 5. When the purchase arrives it plugs into the same "ads allowed" check.

*(Phase V0, check 8: the same key and value store and the same repository as the sprint 4 keys, `DriftInstallStateRepository`; no migration. Replay tutorial must not clear these keys.)*

Sprint 6 (per-install state, `docs/sprint6/DATA_MODEL_V6.md`). **No schema change**; the backup stays **v3**. Never edit the shipped v1 to v3 definitions. Store these in the same settings store as the earlier per-install state (`firstRunDone`, `hintsSeen`, `lastExportAt`, `adsRemoved`, `rewardedCount` and the others).

| Key | Type | Meaning | Default |
|---|---|---|---|
| `themeId` | `cobalt`, `blush` or `forest` | The selected theme (THEME-1) | `cobalt` |
| `modeSetting` | `light`, `dark` or `system` | The Mode (THEME-2). Replaces the old dark/light setting | `system` for a fresh install |
| `iconThemeApplied` | same ids, optional | The launcher icon alias that was last enabled (ICON-4, ICON-5). Used to detect a mismatch after a failed switch | none |

Notes:
- **Migration of the old setting.** **CHECK** its name and values in W0. A stored dark becomes `modeSetting = dark`, a stored light becomes `light`, nothing stored becomes `system`. An upgraded install gets `themeId = cobalt` and keeps its mode. Keep the old key readable for one version, then drop it.
- The mock banner's session height is **not stored**. It lives in memory for the process and is chosen once (ADS-15).
- These keys are **not** part of the backup file. A restore on a new phone starts with Cobalt and System (the first-run flow decides).
- All "now" values come from the injected Clock. Nothing about ads or purchases changes here.
- **Palettes.** `docs/sprint6/palettes.json` is the data for the six palettes. The app loads it as constants, not at runtime from a file the user can edit. The roles are in `DESIGN_TOKENS.md`. A test loads the JSON and checks every contrast pair (THEME-5).
- **The app icon.** The icon aliases are manifest entries, not data. One per theme, named after the theme id. `iconThemeApplied` is compared with `themeId` at startup. If they differ (for example the switch was interrupted), switch again at the next safe moment, never during a screen transition.
- **Motion.** All animation durations and curves are constants in one file (ANIM-10). Reduced motion is read once from the system setting and exposed to every animation. The perfect streak loops (ANIM-4) hold no state beyond the animation controllers, and dispose them when the sheet closes.

*(Phase W0, check 2: the old setting is the key `theme` in this table, with the values `dark`, `light` and `system` (enum `ThemePreference`, default `dark` when nothing is stored). It is part of `AppSettings`, so the v3 export writes it as `settings.theme`; the import ignores the settings block. See `DECISIONS.md`, W0, for the migration and backup questions, Q61 and Q62.)*

Sprint 7 (per-install state, `docs/sprint7/DATA_MODEL_V7.md`). **No schema change** in the best case; the backup stays **v3**. Never edit the shipped v1 to v3 definitions. Store these in the same settings store as the earlier per-install state (`themeId`, `modeSetting`, `adsRemoved`, `rewardedCount`, `firstRunDone` and the others).

| Key | Type | Meaning | Default |
|---|---|---|---|
| `themeId` | `cobalt`, `blush`, `forest` or `neon` | Gains the value `neon` (THEME-16) | `cobalt` |
| `adsRemoved` | bool | Default is now false on a fresh install (ADS-18). Existing stored values are kept, unless the one-time reset in ADS-18 is needed | false |
| `streakReminders` | bool | The Streak saver switch (REM-11) | false |
| `streakRemindersDenied` | bool | The notification permission was refused from the switch (REM-7; X6, cleared once notifications are allowed again) | false |
| `adsResetV7` | bool, optional | Set once if the one-time ads reset runs, so it never runs twice | none |

Notes:
- None of these are part of the backup file. They describe this install.
- All "now" values come from the injected Clock. The week start comes from the existing setting.
- Records need no stored state. The set of "records already announced in this run" (RUN-15) lives in memory for the run and is dropped when the run ends.
- **Palettes.** `docs/sprint7/palettes.json` holds eight palettes. The app loads them as constants. The contrast test is generic over the file and also checks the mark rule (THEME-15): marks and lines use `primary` where it has 3:1 on the background, and `primaryText` otherwise.

*(Phase X0: `adsRemoved` is written only by the menu switch (`setAdsRemoved`); a missing key reads as false (ads shown), so no stored value comes from a default and the one-time reset (`adsResetV7`) is not needed. See `DECISIONS.md`, section 5, X0 check 1.)*

## Relationships

```
categories 1 ── 0..n exercises 1 ── 0..n entries 1 ── 1..n sets                 (strength)
exercises (cardio) 1 ── 0..n cardio_fields 1 ── 0..n cardio_values n ── 1 entries (cardio, v3)
routines 1 ── 1..n routine_items n ── 1 exercises                                 (v2)
routine_runs 0..1 ── 1..n routine_run_items n ── 1 exercises                      (v2)
routines 0..1 ── 0..n routine_completions                                         (v3, SET NULL)
body_measurements 1 ── 0..n body_measurement_values
```

## Derived data (never stored)

Compute in `domain/` from plain objects; fetch only what is needed.

| Derived | Definition |
|---|---|
| **Workout** | Finished entries sorted by `performed_at`, split where the gap between consecutive entries is > 4 hours (PRODUCT_SPEC HOME-1). Query only the recent window needed for the latest workout (e.g. entries from the last 48 hours of the most recent entry), not the whole table. |
| **Entry volume** | `sum(reps * weight_kg)` over its sets with a non-null weight. |
| **Top set** | Set with the highest `weight_kg`; ties broken by higher `reps`. For `repsOnly`, the highest `reps`. |
| **Last completed (exercise)** | `max(performed_at)` among finished entries of the exercise. |
| **Local date of an entry** | `date(performed_at + utc_offset_minutes)`. |
| **Calendar days with workouts** | Distinct local dates of finished entries in the visible range. |
| **Draft expiry** | `created_at + draftRetentionDays`. |
| **Effective weight unit** | `exercise.weight_unit ?? settings.weightUnit`. |
| **Effective rest time** | `exercise.rest_seconds ?? settings.restSeconds`. |
| **Run item state** | Skipped if `skipped`; else Done / To do as above. Next up = first To do in position order. |
| **Run expiry** | `now - max(started_at, latest finished_at among entries after started_at) > 12 h` (ROUT-10). |
| **Update routine** | New item list = run items in position order, excluding skipped, with `exercise_id` (the substitute) in place; added items last (ROUT-9). |
| **Week** (v3) | Local-date week starting on the `weekStart` setting. |
| **Workouts per week** (v3) | Workouts (HOME-1 groups) assigned to the week of their **last entry's local date**. |
| **Qualifying week** (v3) | At least `MIN_WORKOUTS_PER_WEEK` (1) workouts. |
| **Current / best streak** (v3) | STREAK-2 and STREAK-3 over the weekly counts. |
| **Statistics window** (v3) | Whole weeks, months or years ending with the current one (STATS-3). |
| **Totals** (v3) | Sum over strength and reps-only entries in the window (sets, reps, volume in kg converted for display); workouts from groups with at least one entry in the window. |
| **Ranking** (v3) | Count of finished entries per exercise (cardio activities included, by name) or per category (entries without a category, including all cardio, are left out) in the window. |
| **Completion for a workout** (v3; *replaced in sprint 9, HOME-18: a session belongs to the run it is linked to (`run_id`), and only an unlinked session to an unlinked run, by its finish time; `RunSessions.ownerOf`*) | The completion whose `[started_at, finished_at]` contains the workout's latest entry `finished_at`; most recent wins. |
| **Completions for a day** (v3; *replaced in sprint 9, CAL-7: the runs that own a session of that day; `SessionsByRun`*) | Completions whose local finish date (`finished_at + offset`) is that day. |
| **Cardio entry rows** (v3) | Duration, then the exercise's fields in position order with their value (if any). |
| **Cardio last-session duration** (v3) | `duration_seconds` of the exercise's most recent finished entry. |

Sprint 4 (`DATA_MODEL_V4.md` section 2, no storage):

- **Streak and the 12 weeks:** computed from finished sets and cardio sessions with the week boundary from `weekStartsOn` (STREAK-14). Add the window function (this week and the previous 11) next to the existing streak maths in `domain/`.
- **"10 finished exercises" for BKP-2:** count finished exercises in the database.
- **Backup reminder due:** a pure function of `lastExportAt`, `firstLaunchAt`, the finished-exercise count, `backupHintSnoozedUntil` and the Clock (BKP-2, BKP-3, BKP-5).

Sprint 5 (`DATA_MODEL_V5.md` sections 2 to 5, no new storage):

- **Presets:** `docs/sprint5/presets.json` replaces the sprint 4 file. The Bodyweight pack has 7 exercises and each has the type Reps only. Plank is removed (PRE-14, PRE-15). **CHECK** how the app represents the Reps only type, and map the `type` field of each preset exercise to it. Installs that already loaded the old pack keep their data (PRE-16). Counts: 24 gym exercises + 7 bodyweight = 31 exercises, 6 cardio activities, 4 routines, 7 categories.
- **Application id (REL-2):** The id changes to `com.kaselyakbence.workouttracker`. Android treats this as a different app. The two installs have separate databases. The old install's data reaches the new one only through **export and import** (backup v3). Before any build with the new id is installed on the owner's phone, remind the owner to export a backup. Do not add any migration code for this.
- **Notes (LOG-1 (sprint 5)):** The session note stays where it is stored today. Only the way it is entered changes. **CHECK** the current storage in V0. If the note is stored per session, the note editor reads and writes that value. If a session has no note, nothing is stored. *(V0, check 3: `entries.notes`, nullable TEXT, one per session.)*
- **The ads gateway (ADS-2):** Not data, but the main structure of this sprint. The interface has a banner part (request, a loaded ad with a height and a creative, no-fill) and a rewarded part (request, show, reward earned, closed early). The mock implements it with the delay, no-fill rate and heights in ADS-4, driven by the injected Clock and a seeded random source so tests are deterministic. A real implementation replaces it at go-live without changes to any screen.


### Personal records (sprint 7, PR-2)

- A pure function `recordsFor(exercise, finishedSessions)` returns the record values, the sets that hold them, and the previous value of each (for "was ..."). Inputs are in kg. Types: heaviest weight (with its reps), best set volume, estimated one-rep max (Epley, sets of 12 reps or fewer, details only), and most reps (Reps only exercises).
- Rules to cover with tests: a tie is not a record, the first session is not a record, a back-dated session is compared with all other finished sessions, drafts are ignored, hidden exercises are ignored by the Records screen only, and a deleted or edited session changes the records.
- "New record" at finish is the difference between the records with and without the session being finished, for heaviest weight, best set volume and most reps.
- Cache per exercise and invalidate when its sessions change.

### Reopening a finished exercise (sprint 7, RUN-14)

**CHECK** how the app models a finished session and a draft today (a flag, a status column, or two tables). The reopen turns a finished session back into a draft with its sets, while the routine run keeps the exercise as "in progress". If this needs a schema change, **stop and ask**: never edit shipped definitions, and plan a migration (v4 database) with a test against exact copies of the older schemas. If it is only a status flip, no migration is needed. Check that the derived screens (History, the Calendar, Statistics, the streak) recompute.

*(Phase X0: it is a status flip on `entries` (`status` draft/finished and `finished_at`), so no schema change; the unique "one draft per exercise" index and draft expiry need care. See `DECISIONS.md`, section 5, X0 check 4.)*

### Streak reminders (sprint 7, REM-10)

- A pure function `plan(now, weekStart, lastWorkoutDate, streakWeeks)` returns up to two notifications in a 14 day horizon: a date and time (18:00 local), an id, and the text values (N, the last weekday name).
- The id of each notification is derived from its date, so re-planning replaces or removes it cleanly.
- The streak value for the texts is the streak counted up to last week.

## Queries to implement (repository level)

- Exercises list: visible exercises + category + last finished entry + that entry's top set, ordered per EX-8. Avoid N+1; use one query plus in-memory assembly or a join.
- Latest workout entries (with sets) for Home.
- Finished entries by exercise in a date range (History, Graph).
- Finished entries in a date range across exercises (History all, Calendar).
- Drafts: list all, get by exercise, purge expired.
- Body measurements: list newest first, latest, range.
- Counts for import preview and export.

v2 adds or changes:

- Exercises list: include cardio (right column from the last finished entry's interval durations) and the effective unit for each strength top set.
- Entries for Home, History (all), Calendar, share text: join `sets` **or** `cardio_intervals` by exercise type.
- Cardio graph series per metric for a date range.
- Routines: list with item counts and preview names; get with ordered items; active run with items and derived states.
- Delete entry: cascades remove sets or intervals.
- Export/import for the new columns and tables (`EXPORT_FORMAT_V2.md`).

v3 adds or changes:

- Weekly workout counts for the whole history (streaks) and for a window (statistics chart); bucket counts by week, month or year.
- Totals and rankings for a window, in one or two queries each; avoid loading every set into memory.
- Latest completion matching a workout; completions for a day. *(Sprint 9: the sessions of the latest workout, or of a day, with the completions that may own them, HOME-18.)*
- Cardio: history by exercise (entries + values + fields), graph series per field, last session duration, prefill from the last finished session.
- Entries by exercise type now join `sets` or `cardio_values`.
- Export and import for the new columns and tables (`EXPORT_FORMAT.md`, version 3).
- *(The v2 items above that mention cardio intervals are superseded by these.)*

v4 notes (sprint 4):

**Original measurement (FIX-29, a CHECK):**

Weights are stored in kg. FIX-29a needs the number the user originally typed and its unit.
- If the stored kg value keeps full precision and converting back to the original unit and rounding to one decimal reproduces what was typed, no change is needed.
- If it does not (for example the stored value was rounded), the original is not recoverable. Stop and ask the owner. The likely fix is two nullable columns on sets (`entered_value`, `entered_unit`), added in a v4 migration, with existing rows left null (they use the converted kg value).

**Preset loader:**

- Presets ship as bundled data (`presets.json` is a neutral draft; map it to whatever the app can import).
- Loading is **add-only**. If the existing import can only replace the database, write a separate add-only path that uses the same validation and the same repositories as the UI. Do not call the replace-style import.
- Rules: PRE-3 to PRE-8 (`PRODUCT_SPEC.md` section 23). In one transaction: create missing categories, create exercises and cardio activities that do not exist, then create routines that point at the final exercise ids. A failure rolls back everything.
- The loader returns counts (new, skipped, categories created) for the preview and the optional confirmation.
- Cardio activities are created with Duration plus their listed fields, using the existing preset field keys.

**Backup:**

- The backup stays **v3**. No new fields are required (see the sprint 4 `settings` entries above).
- A completed export sets `lastExportAt`. Make sure a failed or cancelled export does not.
- Keep the v1, v2 and v3 fixtures and tests.

All list queries should be streams (`watch`) so screens update when data changes.

## Migrations

- `schemaVersion = 1` for the first release. Never edit a shipped migration; add a new version with a step.
- `schemaVersion = 2` (sprint 2). Never edit the shipped v1 definition.
- **Current: `schemaVersion = 3`** (sprint 3, built in phase T5). Never edit the shipped v1 or v2 definitions.
- Sprint 4: no schema change is planned. A `schemaVersion = 4` step is added only if a phase U0 check requires it and the owner agrees; never edit the shipped v1, v2 or v3 definitions.
- When version 2 is introduced, add drift schema-migration tests (drift's `schema` tooling and generated test helpers).

### v1 to v2

In order, inside one migration step:

1. If v1's `exercises.type` has a `CHECK`, rebuild `exercises` (see section 1); otherwise skip.
2. `ALTER TABLE exercises ADD COLUMN rest_seconds ...`, `weight_unit ...`, `cardio_metrics ...`.
3. `CREATE TABLE cardio_intervals`, `routines`, `routine_items`, `routine_runs`, `routine_run_items`, with their indexes.
4. No data conversion. No settings rows are written (defaults apply).

### Migration tests (mandatory)

- Build a **v1 database fixture** (generate it with drift's schema tooling from the shipped v1 schema, or from a seeded database at the Sprint 1 commit), migrate it, and assert: every row of every v1 table is unchanged; new columns are `NULL`; new tables are empty; foreign keys check passes (`PRAGMA foreign_key_check`); the draft partial unique index and the type-immutability trigger still work.
- Open a fresh database directly at v2 and compare its schema with a migrated one (they must be identical).
- Seeded performance fixture (about 3,000 entries) migrates in a reasonable time.
- A sprint 1 export file (`schemaVersion` 1) imports into a v2 database (see `EXPORT_FORMAT_V2.md`).
- The export format has its own `schemaVersion` (see `EXPORT_FORMAT.md`); the two evolve independently.

### v2 to v3

Inside one migration step:

1. `ALTER TABLE entries ADD COLUMN duration_seconds INTEGER NULL ...`.
2. `CREATE TABLE cardio_fields`, `cardio_values`, `routine_completions` and their indexes.
3. Verify `cardio_intervals` is empty, then `DROP TABLE cardio_intervals`. If it unexpectedly holds rows, the migration must not drop it silently; fail the migration test and report.
4. No data conversion; no settings rows written.

`exercises.cardio_metrics` stays (unused, always `NULL`; see the `exercises` table).

### Migration tests for v3 (mandatory)

- A **v2 database fixture** (generate it with drift's schema tooling from the shipped v2 schema, or from a seeded database at the sprint 2 commit) migrates with every row of every v2 table unchanged; new columns `NULL`; new tables empty; `PRAGMA foreign_key_check` passes; the draft partial unique index and the type-immutability trigger still work.
- A **v1 fixture** migrates through v2 to v3 in one run.
- A fresh v3 database has the same schema as a migrated one.
- A v2 database with a (hypothetical) non-empty `cardio_intervals` makes the migration test fail loudly instead of dropping data.
- The seeded 3,000-entry database migrates in reasonable time.
- Sprint 1 and sprint 2 export files import into a v3 database (`EXPORT_FORMAT.md`, version 3).

### v3 to v4 (sprint 8, phase Y2; Q85, Q90 (a))

The owner agreed to a v4 with only the items Y2 needs; the rest of the Y0 schema plan comes in later steps (v5 and on). Inside the same one-transaction `onUpgrade`, after v1 to v2 and v2 to v3; additive only, no row rewritten except the copy in 4:

1. `ALTER TABLE entries ADD COLUMN run_id TEXT NULL` and `CREATE INDEX entries_run ON entries (run_id)`: the routine run a session was started from (or counted done in) (HOME-1 (sprint 8)). Not a foreign key: the run row is deleted at Finish.
2. `ALTER TABLE routine_completions ADD COLUMN run_id TEXT NULL`: the same id on the completion.
3. `ALTER TABLE exercises ADD COLUMN rest_seconds_v4 INTEGER NULL CHECK (rest_seconds_v4 BETWEEN 0 AND 3599)`: an exercise's own rest time, 0:00 (no rest) to 59:59, any second (POP-2, POP-4).
4. `UPDATE exercises SET rest_seconds_v4 = rest_seconds`. The v2 column `rest_seconds` (CHECK 15..600) stays in the table, **unused**, like `cardio_metrics`.
5. **Past routine workouts get their link back** (the owner's answer in Y2, D167): a finished entry of one of the routine's exercises (`routine_items` of the completion's routine), finished inside a completion's window (`started_at` to `finished_at`, both included: the rule the run used for Done), takes that completion's id as its `run_id` (the newest completion wins), and every completion with linked entries takes its own id as `run_id`. Exercises swapped or added during an old run are not in the routine and keep the time rule; completions of deleted routines link nothing.

Other entries get no link (`NULL`) and group by time as before (HOME-5 (sprint 8)). The shipped v2 to v3 step creates `routine_completions` from frozen SQL since Y2 (the table class has grown), so it still produces exactly the shipped v3 table.

**Who sets the link:** a new draft (strength or cardio) takes the active run's id when its exercise is one of the run's items; finishing a draft without a link takes it the same way; Finish workout and run expiry link every session the run counts as done that has none yet. Reopen and Edit session keep it. **Who reads it:** `WorkoutGrouper` (time groups merged when they share a run id) for Home, the streak, Statistics and reminders; since sprint 9 (Z3) `RunSessions.ownerOf` for Home, the Calendar and the Finished Routine page (by run id; the time window only for a session and a completion that both have no link).

### Migration tests for v4 (sprint 8: `migration_v4_test.dart`)

From `test/fixtures/schema_v3.sql` (frozen in Y2 before the step): every v3 row intact; links `NULL`; rest times copied; the new CHECK (0 to 3599) and the old one hold; a fresh v4 database has the same structure as a migrated one; a migrated file reopens without migrating again. `migration_test.dart` and `migration_v3_test.dart` now migrate on to v4.

### v4 to v5 (sprint 8, phase Y4; TIME-1 to TIME-4 (sprint 8))

Timed exercises, in the same one-transaction `onUpgrade` after the earlier steps. **Count** is the immutable `exercises.type`: the new value `timed` is Count = Time; `repsWeight` and `repsOnly` both mean Count = Reps (their difference is now **Use weight**, a column). No set is rewritten (TIME-2).

1. `ALTER TABLE exercises ADD COLUMN use_weight INTEGER NOT NULL DEFAULT 0 CHECK (use_weight IN (0, 1))`, then `UPDATE exercises SET use_weight = 1 WHERE type = 'repsWeight'` (TIME-2: Reps and weight is Use weight on; Reps only, Bodyweight and cardio off). Free to change afterwards (TIME-3); the type never changes (the v1 trigger).
2. `ALTER TABLE exercises ADD COLUMN time_goal_seconds INTEGER NULL CHECK (time_goal_seconds BETWEEN 0 AND 3599)`: a timed exercise's last goal (TIME-4; 0 = no target, null = never set, read as 1:00, A95). Written by Add set when the Time card's value differs.
3. **`sets` rebuilt** (SQLite cannot drop a `NOT NULL`): `CREATE TABLE sets_v5` from frozen SQL (`_v5SetsTable`: `reps INTEGER NULL CHECK (reps >= 1)`, `duration_seconds INTEGER NULL CHECK (duration_seconds >= 1)`, `CHECK ((reps IS NULL) <> (duration_seconds IS NULL))`, the same foreign key, primary key and `UNIQUE (entry_id, position)`), `INSERT ... SELECT` every row (reps and weight unchanged, no duration), `DROP INDEX sets_entry`, `DROP TABLE sets`, `ALTER TABLE sets_v5 RENAME TO sets`, `CREATE INDEX sets_entry`.

A **time set** has `reps NULL` and `duration_seconds` 1 to 3599, with or without a weight (TIME-4, TIME-14); in the domain it is `SetData.timed` (reps read as 0). SQL sums skip it by themselves (`SUM(reps)` and `SUM(reps * weight_kg)` ignore NULL), so Statistics' reps and volume leave time sets out (PR-17) and count them as sets.

### Migration tests for v5 (sprint 8: `migration_v5_test.dart`)

From `test/fixtures/schema_v4.sql` (frozen before the step, its own commit): every v4 row intact (sets compared by id: the rebuilt table has new rowids); `use_weight` by type; no goal; the new CHECKs (reps or a time, never both or neither; goal 0 to 3599); deleting an entry still deletes its sets; a fresh v5 database has the same structure as a migrated one; a migrated file reopens without migrating again. The v1 to v4 migration tests now end at v5.

### v5 to v6 (sprint 8, phase Y6; INT-1, INT-6, INT-10, INT-12)

Cardio intervals, in the same one-transaction `onUpgrade` after the earlier steps. Nothing is rewritten (INT-12).

1. `ALTER TABLE cardio_fields ADD COLUMN scope TEXT NULL` (`interval` or `session`), then `UPDATE cardio_fields SET scope = 'interval' WHERE kind = 'custom'`. A preset's scope is fixed and derived (`CardioPreset.scope`: Distance, Calories, Heart rate are `session`, the others `interval`), so presets keep null; a custom field reads null as `interval`.
2. `CREATE TABLE cardio_session_intervals` (`id` text primary key, `entry_id` → `entries` ON DELETE CASCADE, `position` ≥ 0, `duration_seconds` ≥ 1, `UNIQUE (entry_id, position)`) and `CREATE INDEX cardio_session_intervals_entry`.
3. `CREATE TABLE cardio_interval_values` (`interval_id` → `cardio_session_intervals` ON DELETE CASCADE, `field_id` → `cardio_fields` ON DELETE RESTRICT, `value` real; primary key both).

Meaning: `entries.duration_seconds` stays the session's total (the sum of its intervals when it has any); `cardio_values` holds the whole-session values, and for a session without interval rows (every session saved before v6, and an unsplit draft, A131) all its values. A session without interval rows reads as **one interval** (`CardioData.intervals`, `CardioSummary.intervalsOf`). Totals and duration-weighted averages are derived (`CardioSummary`, INT-7). A draft with a list stores its intervals the same way (INT-10).

### Migration tests for v6 (sprint 8: `migration_v6_test.dart`)

From `test/fixtures/schema_v5.sql` (frozen before the step, its own commit): every v5 row intact; custom fields get `interval`, presets null; old cardio sessions keep their values and get no interval rows; deleting an entry deletes its intervals and their values; a fresh v6 database has the same structure as a migrated one. The v1 to v5 migration tests now end at v6.

### v6 to v7 (sprint 8, phase Y7; SSET-1 to SSET-9)

Supersets, in the same one-transaction `onUpgrade` after the earlier steps. Nothing is rewritten: after the upgrade nothing is linked.

1. `ALTER TABLE routine_items ADD COLUMN linked_next INTEGER NOT NULL DEFAULT 0`: the item is linked to the next item of the routine (SSET-1, SSET-2). Groups are derived: a run of linked items, 2 to 4, never a cardio activity (`SupersetLinks.groups`); the last item never carries the flag (`_writeItems` drops it).
2. `ALTER TABLE routine_run_items ADD COLUMN linked_next INTEGER NOT NULL DEFAULT 0`: the run's copy, made at start (`SupersetLinks.startFlags`; a hidden exercise left out of the run carries its link on to the next one kept), so editing the routine mid-run does not change the run. Finish workout's "update the routine" writes the run's links back (`keptLinks`).
3. `ALTER TABLE entries ADD COLUMN superset_key TEXT NULL`: the members finished together by Finish superset share one new id (SSET-8; only with two or more members logged, A137). History's tag "Superset with Pull-Up" reads the other entries with the same key (`watchSupersetPartners`); History, the Graph, records and the Calendar otherwise ignore it.

The shipped v1 to v2 step now creates `routine_items` and `routine_run_items` from frozen SQL (`_v2RoutineItemsTable`, `_v2RoutineRunItemsTable`), because their table classes gained a column.

### Migration tests for v7 (sprint 8: `migration_v7_test.dart`)

From `test/fixtures/schema_v6.sql` (frozen before the step, its own commit): every v6 row intact; nothing linked, no key; the repositories read the migrated data; a fresh v7 database has the same structure as a migrated one; a migrated file reopens without migrating again. The v1 to v6 migration tests now end at v7.

### v7 to v8 (sprint 9, phase Z1; RATE-5)

The rating of a finished run, in the same one-transaction `onUpgrade` after the earlier steps. No row is rewritten: old completions are unrated.

1. `ALTER TABLE routine_completions ADD COLUMN rating INTEGER NULL CHECK (rating BETWEEN 1 AND 5)`.
2. `ALTER TABLE routine_completions ADD COLUMN note TEXT NULL`.

`RoutineCompletionRepository.rate(id, rating:, note:)` writes both at once; the range is `RatingRules` in `domain/rating.dart`.

### Migration tests for v8 (sprint 9: `migration_v8_test.dart`)

From `test/fixtures/schema_v7.sql` (frozen before the step): every v7 row intact; completions unrated, with and without a run link; the database refuses 0 and 6; a fresh v8 database has the same structure as a migrated one; a migrated file reopens without migrating again. The v1 to v7 migration tests now end at v8.

### Migration tests for v4 (sprint 4, only if a migration is added)

- v3 database with data migrates to v4 with all rows intact.
- New columns or settings default correctly.
- A v1, v2 and v3 backup file still imports.

### Tests to write first (sprint 4)

- Week-window and streak maths for each week start, including a week boundary and the open this-week state.
- Rounding to one decimal and the round trip (8 kg to lb and back is exactly 8).
- Prefill from the original measurement (FIX-29).
- Reminder thresholds: 10 exercises, 14 days, 84 days, snooze 28 days, export clears.
- Preset loader: skipped duplicates, case-insensitive match, routine pointing at an existing exercise, Routines requiring Gym basics, loading twice, rollback on failure.
- Expired routine run: completion exists and is dated the day of the last finished exercise (RC-1, RC-2).

### Tests to write first (sprint 5)

- Page-bar lit segment for each swipe offset, with the switch at the halfway point (FIX-37).
- Perfect streak detection: 12 of 12 including this week is perfect, 11 of 12 with an open this week is not (FIX-39). Uses the week window from sprint 4.
- `adsRemoved`: persists, flips "ads allowed", hides the slot and the Support row (RM-2).
- Rewarded counter: increments, resets at local midnight, survives a restart, caps at 3 (SUP-4).
- The mock: delay, no-fill rate, the three heights, retry wait, and that nothing leaves the phone (ADS-3, ADS-4).
- The placement list: hidden screens are hidden, every other screen is shown (ADS-12).
- Slot geometry: + offset `28 + 24 + banner height`, and a Finish panel with no bottom padding when the banner shows (ADS-8, ADS-9).
- Preset loader with the new Bodyweight pack: 7 items, Reps only, no Plank, loading twice adds nothing (PRE-15).

### Tests to write first (sprint 6)

- Palette contrast for all six palettes, with the targets in THEME-5, loaded from `palettes.json`.
- Mode migration: dark to Dark, light to Light, none to System. An upgrade gives Cobalt.
- System mode resolves to the phone's brightness, and changes when it changes.
- The first-run step: the default is Cobalt and System, tapping a theme recolours, Skip keeps the defaults.
- The icon alias logic: exactly one alias enabled, the choice follows the theme and never the mode, nothing switches during live preview.
- The mock banner: one height per session across page changes and a simulated resume, and 56 dp in tester builds (ADS-15). The creative at 50, 56 and 90 dp (ADS-16).
- The menu hides the banner while open and restores it on close (ADS-14).
- Finish animation durations, that they stop above the ad strip, and the reduced-motion behaviour (ANIM-1, ANIM-2).
- The perfect streak loop starts on open and is disposed on close (ANIM-4).
- No hard-coded colour in feature code (THEME-3), as a lint or a test.

### Tests to write first (sprint 7)

- The records function (all the rules in "Personal records" above) and the new-record difference at finish.
- The reopen: a done exercise becomes a draft, the run state updates, derived values recompute, and records already announced are not announced again.
- The rest timer: a new set leaves a running or paused timer alone, and starts it when it is at zero or idle (TIMER-1 (sprint 7)).
- `adsRemoved` default on a fresh install, the first banner request at the end of the first run, and the one-time reset logic if used.
- The placement flag: the twelve screens have the gap and the line, the others do not, and the + offset is `28 + banner height`.
- Palette contrast for all eight palettes, including the Neon light mark rule, loaded from `palettes.json`.
- The icon aliases: four, exactly one enabled, following the theme and never the mode.
- The reminder planner across time zones, daylight saving and both week starts, and the cancellation by a workout.
- The Records screen sort, the NEW tag after 7 days, the empty state, and the History jump to an old session.

## Sprint 8 storage (`DATA_MODEL_V8.md`, phase Y0)

Merged as written. **CHECK** items are answered in `DECISIONS.md`, section 5 (Y0 rows), together with the proposed schema plan (section 8 below), which waits for the owner (Q85).

### 1. Per-install state

No new per-install setting is expected. The warning has no switch (WARN-1). **PROPOSED (TIME-13):** the start timestamp of a running hold, so a hold survives the app being killed. It is per install and is not part of the backup.

### 2. Exercises: Count and Use weight (TIME-1, TIME-2)

| Field | Meaning | Default for existing exercises |
|---|---|---|
| Count mode | `reps` or `time`. Fixed at creation | `reps` |
| Use weight | bool. Free to change | true if the exercise has a weight, false for Reps only (**CHECK** how Bodyweight is stored today and map it) |
| Time goal | seconds, 0 means no goal. The last goal used, as the Reps card follows the last reps | none |

- Old sets are never rewritten. With Use weight on, a set with no weight reads as 0 (TIME-3, PR-16). With Use weight off, saved weights are kept and hidden.
- **CHECK** whether the exercise's weight unit and rest time need anything new (no).

### 3. Sets (TIME-4, TIME-14)

A set needs a **duration in seconds** for a timed exercise, next to the existing reps and weight. Reps is empty for a timed set. **CHECK** whether the existing set table can hold it (a nullable column) or whether reps is required. Volume and "kg lifted" totals skip timed sets (PR-17). The records function (PR-15) returns **Longest hold** from the duration. The weight-0 rule (PR-16) lives in the records function.

### 4. Unusual-value reference (WARN-4)

Derived, never stored. A pure function reads the last 5 finished sessions of the exercise (or activity, or body weight entries) and returns the reference and the verdict. Cache per exercise and invalidate when its sessions change, as for records. Hidden sessions and drafts are ignored. Compare in kg.

### 5. Cardio intervals (INT-1, INT-6, INT-10, INT-12)

| Piece | Meaning |
|---|---|
| Interval | belongs to a cardio session: position, duration, and the values of the per-interval fields |
| Whole-session values | the session's values for the whole-session fields (Calories, Floors, Distance, Heart rate average) |
| Field scope | per field of an activity: `interval` or `session`. Presets: Distance, Calories, Heart rate are `session`, the others `interval`. Custom fields choose, default `interval` |

- **Old sessions** read as one interval with their stored values. Their Distance and Calories count as whole-session values. Nothing is rewritten: either the reader handles a session without intervals, or the migration adds one interval per old session. The agent proposes one in Y0 (**CHECK**: how a cardio session and its field values are stored).
- Changing a field's scope later does not touch saved sessions: a saved value stays where it was entered.
- The History card's totals and duration-weighted averages are derived (sum of durations, sum of distance and calories, and sum of value times duration divided by total duration).
- An unfinished cardio session is a draft with its intervals (INT-10): **CHECK** how a cardio draft is stored today.
- **Backup:** exported intervals and scopes are additive. An old file imports as one interval per session. A new file imported by an older app is not supported (as in earlier sprints).

### 6. Supersets (SSET-1, SSET-8)

- **A routine item carries a link to the previous item** (or a group key). **CHECK** how routine items are stored and ordered. A group is 2 to 4 neighbours, so the link is stored as "grouped with the next one", and the group is derived. Dragging an exercise out clears its link and a group of one is dissolved.
- **Sessions carry a shared superset key**, the same for all members of one run of the group, so History can show "Superset with Pull-Up". It is empty for ordinary sessions. Nothing else changes: each member keeps its own sessions and sets, records and Calendar stay as they are.
- A routine run holds the group as one step in the UI, but the progress counts exercises.
- **Backup:** both fields are additive and optional.

### 7. The Home bug (FIX-58, HOME-1 to HOME-5)

*(Built in Y2: `entries.run_id` and `routine_completions.run_id`, see "v3 to v4" under Migrations.)* The cause is unknown until phase Y1. The target is that a draft exercise saved later keeps its **routine run link** and that Home, Calendar and History group a workout by that link, not by time. **CHECK** in Y1: how a resumed draft is stored, which timestamp it gets, whether it keeps the routine run id, and what the "Reset to start" action in the date and time dialog changes. If the fix needs a schema change, **stop and ask**.

### 8. The schema plan (what Y0 must deliver)

One list, smallest first, each item with its migration and the phase that needs it:
1. Exercise: count mode, use weight, time goal (Y4).
2. Set: duration (Y4).
3. Cardio: intervals, whole-session values, field scope (Y6).
4. Routine item: link to the neighbour (Y7).
5. Session: superset key (Y7).
6. Anything the Y1 report finds (Y2).

Group them into **one migration if possible**, and say when each is needed. Keep the older fixtures (v1 to the current version) and add fixtures for the new version.

## Sprint 9 storage (`DATA_MODEL_V9.md`, phase Z0)

Merged as written. **CHECK** items are answered in `DECISIONS.md`, section 5 (Z0 rows), together with the schema plan, which the owner agreed to (Q96, D191). Built in Z1.

The app has **schema v7 and backup v7** (seen in the repo on 15 December 2026). Sprint 9 needs **one small additive change**. The agent proposes it in phase Z0 and **stops to ask the owner before the migration**. Never edit a shipped step or fixture.

The notes say **what must be stored**. Names are suggestions. **CHECK** marks what depends on the code.

### 1. The rating and the note (RATE-5, Z1)

`routine_completions` is already the record of a finished run: the name as it was, start, finish and the run link. Add two columns at the end of the table:

| Column | Type | Meaning |
|---|---|---|
| `rating` | INTEGER, nullable | 1 to 5. `NULL` means not rated. Never 0. |
| `note` | TEXT, nullable | trimmed. Empty is stored as `NULL`. |

- **Schema v8:** two added columns, no rewrite. Existing completions are unrated.
- One new repository call sets both values for one completion. Watchers of completions must see the change (Home, the Calendar, the page).
- **Validation** lives in `domain/`: a rating outside 1 to 5 is refused.

### 2. Backup (BKP-8, Z1)

- **Backup v8:** `routineCompletions` gets two optional fields, `rating` and `note`. Files from versions 1 to 7 still import, and their completions are unrated. An app with an older version refuses a newer file, as today.
- An invalid rating in a file is an error like any other invalid value. **CHECK** how the codec reports one.
- When an import meets a completion that already exists, it follows today's rule for existing completions (**CHECK**: matched by id). It must not silently clear a rating on the phone. If today's rule would do that, say so in the Z0 report.
- Add a v8 fixture and keep all older ones.

### 3. Nothing else is stored

| Feature | Where the data comes from |
|---|---|
| Sessions of a finished run (RATE-12) | the run link on sessions and completions (schema v4). A completion without one uses its start and finish time. The v3 to v4 migration already linked most old runs. The rest are mainly runs whose routine had been deleted, swapped or added exercises, and imported older backups. |
| Calendar cards and Home blocks (CAL-7, HOME-15) | derived by one pure function from the sessions and completions |
| The order in a running routine (ROUT-19) | derived from the state and the finish time of each item. The stored `position` does not change. |
| Running items (LIVE-1) | the drafts, the stored hold and the active run |
| The lead-in (TIME-20) | the hold's start timestamp, 3 seconds after the tap. The stored hold has no new field: a start up to 3 seconds in the future is the lead-in (Z5). |
| Which weight cards open, and "Last" (BODY-11, BODY-12) | the saved entries |
| The averages, weeks and months of the graph (BODY-17, BODY-18) | the saved entries |

No new per-install setting. The graph range is kept only while the page is open. No new permission, no network.

### 4. The schema plan (what Z0 must deliver)

1. The migration v7 to v8 with its two columns (Z1).
2. The backup v8 fields and the import behaviour of section 2 (Z1).
3. Anything the code checks find.

Old Body fat values that were saved without being measured (FIX-62) can't be told apart from real ones. **Leave them.**

## Size and performance expectations

The owner's real data is about 2,500 entries and 11,000 sets over five years. Target: Home renders in well under a second on a mid-range phone with 3,000 entries and 12,000 sets; lists use `ListView.builder`; History (all) and Graph load by date range, not the entire table.
