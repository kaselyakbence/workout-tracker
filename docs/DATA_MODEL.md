# Data model

SQLite via drift. This is the logical schema; translate it to drift `Table` classes. Behavioural rules live in `PRODUCT_SPEC.md`; this file only describes storage.

**Schema version 2** (sprint 2, D43): `docs/sprint2/DATA_MODEL_V2.md` is merged here (phase S0) and stays as the change record. Version 2 is additive: no v1 column is changed or removed and no existing row is rewritten. **Never edit the shipped v1 definition**; changes go in migration steps (see "Migrations").

## Conventions

- **Primary keys:** `TEXT` UUID v4, generated client-side (`uuid`). They make export/import idempotent.
- **Instants:** `INTEGER` UTC epoch milliseconds, always paired with `utc_offset_minutes INTEGER` (see PRODUCT_SPEC TIME-1/2).
- **Weights:** `REAL` kilograms. **Lengths:** `REAL` centimetres. **Distances:** `REAL` metres; **speeds:** `REAL` km/h (v2).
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
| `category_id` | TEXT NULL | FK `categories(id)` ON DELETE SET NULL (categories are never deleted in the app; this is a safety net) |
| `hidden` | INTEGER NOT NULL DEFAULT 0 | |
| `created_at` | INTEGER NOT NULL | |
| `rest_seconds` | INTEGER NULL (v2) | custom rest time, 15 to 600 (`CHECK (rest_seconds IS NULL OR rest_seconds BETWEEN 15 AND 600)`); `NULL` = use the Settings default (EX-14). Meaningless for cardio; keep `NULL`. |
| `weight_unit` | TEXT NULL (v2) | `kg`, `lb` or `NULL` = follow Settings (UNIT-10). Keep `NULL` for cardio. |
| `cardio_metrics` | TEXT NULL (v2) | JSON array of metric keys in catalog order, for example `["level","calories"]`; non-null only when `type = 'cardio'` (repository enforces). Allowed keys: `distance`, `speed`, `incline`, `level`, `heart`, `calories`. Duration is implicit and never listed. |

Existing rows after the v2 migration: `rest_seconds`, `weight_unit`, `cardio_metrics` are all `NULL`. That preserves sprint 1 behaviour exactly (every exercise follows the Settings default). The v1 trigger that prevents changing `type` must keep working after the migration (re-create it if the table is rebuilt).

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

### `cardio_intervals` (v2)

> Created by the v2 migration (shipped in S4) but **unused until cardio arrives in the next sprint (D45)**. The re-specification may change it through a v3 migration; never edit v2 once shipped.

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `entry_id` | TEXT NOT NULL | FK `entries(id)` ON DELETE CASCADE |
| `position` | INTEGER NOT NULL | 1-based, contiguous; `UNIQUE(entry_id, position)` |
| `duration_seconds` | INTEGER NOT NULL | `CHECK (duration_seconds >= 1)` |
| `distance_m` | REAL NULL | metres |
| `speed_kmh` | REAL NULL | km/h |
| `incline_percent` | REAL NULL | |
| `level` | REAL NULL | unitless machine level |
| `heart_rate_bpm` | INTEGER NULL | |
| `calories_kcal` | REAL NULL | |

`INDEX cardio_intervals_entry (entry_id)`.

A cardio entry lives in `entries` exactly like a strength entry (status, `performed_at`, offset, notes, draft rules, indexes). Its children are `cardio_intervals` instead of `sets`. Repository rule: an entry's exercise type decides which child table is used; an entry never has both.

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

### `settings`

Key/value store: `key TEXT PK`, `value TEXT NOT NULL`. Keys: `theme` (`dark|light|system`), `weightUnit` (`kg|lb`), `restSeconds`, `draftRetentionDays`, `weekStart` (`mon|sun`). Wrap in a typed `SettingsRepository` with defaults; a missing key means "use the default".

v2 adds two keys (typed accessors with defaults; a missing key means the default):

| Key | Values | Default |
|---|---|---|
| `autoStartRestTimer` | `true` / `false` | `true` |
| `distanceUnit` | `km` / `mi` | `km` |

Existing keys unchanged. `weightUnit` default is `kg` (already the case since D18).

## Relationships

```
categories 1 ── 0..n exercises 1 ── 0..n entries 1 ── 1..n sets               (strength)
                                             entries 1 ── 1..n cardio_intervals   (cardio, v2)
routines 1 ── 1..n routine_items n ── 1 exercises                               (v2)
routine_runs 0..1 ── 1..n routine_run_items n ── 1 exercises                    (v2)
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
| **Cardio interval metric totals/maxima** | Additive (duration, distance, calories): sum over the entry's intervals, ignoring nulls. Others (speed, incline, level, heart rate): max over the intervals, ignoring nulls. Used by the Graph (CARD-10). |
| **Cardio entry summary** | `{n} interval(s) · {sum of durations}`. |
| **Exercises list right column (cardio)** | Sum of durations of the last finished entry. |
| **Effective weight unit** | `exercise.weight_unit ?? settings.weightUnit`. |
| **Effective rest time** | `exercise.rest_seconds ?? settings.restSeconds`. |
| **Run item state** | Skipped if `skipped`; else Done / To do as above. Next up = first To do in position order. |
| **Run expiry** | `now - max(started_at, latest finished_at among entries after started_at) > 12 h` (ROUT-10). |
| **Update routine** | New item list = run items in position order, excluding skipped, with `exercise_id` (the substitute) in place; added items last (ROUT-9). |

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

All list queries should be streams (`watch`) so screens update when data changes.

## Migrations

- `schemaVersion = 1` for the first release. Never edit a shipped migration; add a new version with a step.
- **Current: `schemaVersion = 2`** (sprint 2). Never edit the shipped v1 definition.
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

## Size and performance expectations

The owner's real data is about 2,500 entries and 11,000 sets over five years. Target: Home renders in well under a second on a mid-range phone with 3,000 entries and 12,000 sets; lists use `ListView.builder`; History (all) and Graph load by date range, not the entire table.
