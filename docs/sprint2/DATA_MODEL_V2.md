# Data model v2 (database schema version 2)

The first schema migration of the app: **v1 to v2**. Everything here is additive. No existing column is changed or removed and no existing row is rewritten. Conventions from `DATA_MODEL.md` still apply (UUID text keys, UTC milliseconds plus offset, kg and metres/centimetres stored, foreign keys on, no `updated_at`). In phase S0 the agent merges this into `DATA_MODEL.md`.

**Rule:** never edit the shipped v1 definition. Add a migration step, bump `schemaVersion` to 2, and add migration tests (see "Migration tests").

## 1. Changes to `exercises`

| Column | Type | Notes |
|---|---|---|
| `type` | TEXT | gains the value `cardio` (existing: `repsWeight`, `repsOnly`). **Check how v1 defines this column.** If v1 has a SQL `CHECK` listing the allowed values, SQLite cannot alter it in place; rebuild the table in the migration (create new, copy, drop, rename) and re-create indexes and the type-immutability trigger. If there is no CHECK, nothing to change. |
| `rest_seconds` | INTEGER NULL (new) | custom rest time, 15 to 600 (`CHECK (rest_seconds IS NULL OR rest_seconds BETWEEN 15 AND 600)`); `NULL` = use the Settings default (EX-14). Meaningless for cardio; keep `NULL`. |
| `weight_unit` | TEXT NULL (new) | `kg`, `lb` or `NULL` = follow Settings (UNIT-10). Keep `NULL` for cardio. |
| `cardio_metrics` | TEXT NULL (new) | JSON array of metric keys in catalog order, for example `["level","calories"]`; non-null only when `type = 'cardio'` (repository enforces). Allowed keys: `distance`, `speed`, `incline`, `level`, `heart`, `calories`. Duration is implicit and never listed. |

Existing rows after migration: `rest_seconds`, `weight_unit`, `cardio_metrics` are all `NULL`. That preserves today's behaviour exactly (every exercise follows the Settings default).

The v1 trigger that prevents changing `type` must keep working after the migration (re-create it if the table is rebuilt).

## 2. New tables for cardio

### `cardio_intervals`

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

## 3. New tables for routines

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

## 4. Settings keys

Two new keys in the `settings` table (typed accessors with defaults; a missing key means the default):

| Key | Values | Default |
|---|---|---|
| `autoStartRestTimer` | `true` / `false` | `true` |
| `distanceUnit` | `km` / `mi` | `km` |

Existing keys unchanged. `weightUnit` default is `kg` (already the case since D18).

## 5. Derived data added

| Derived | Definition |
|---|---|
| **Cardio interval metric totals/maxima** | Additive (duration, distance, calories): sum over the entry's intervals, ignoring nulls. Others (speed, incline, level, heart rate): max over the intervals, ignoring nulls. Used by the Graph (CARD-10). |
| **Cardio entry summary** | `{n} interval(s) · {sum of durations}`. |
| **Exercises list right column (cardio)** | Sum of durations of the last finished entry. |
| **Effective weight unit** | `exercise.weight_unit ?? settings.weightUnit`. |
| **Effective rest time** | `exercise.rest_seconds ?? settings.restSeconds`. |
| **Run item state** | Skipped if `skipped`; else Done / To do as above. Next up = first To do in position order. |
| **Run expiry** | `now - max(started_at, latest finished_at among entries after started_at) > 12 h` (ROUT-10). |
| **Update routine** | New item list = run items in position order, excluding skipped, with `exercise_id` (the substitute) in place; added items last (ROUT-9). |

## 6. Queries to add or change

- Exercises list: include cardio (right column from the last finished entry's interval durations) and the effective unit for each strength top set.
- Entries for Home, History (all), Calendar, share text: join `sets` **or** `cardio_intervals` by exercise type.
- Cardio graph series per metric for a date range.
- Routines: list with item counts and preview names; get with ordered items; active run with items and derived states.
- Delete entry: cascades remove sets or intervals.
- Export/import for the new columns and tables (`EXPORT_FORMAT_V2.md`).

## 7. Migration (v1 to v2)

In order, inside one migration step:

1. If v1's `exercises.type` has a `CHECK`, rebuild `exercises` (see section 1); otherwise skip.
2. `ALTER TABLE exercises ADD COLUMN rest_seconds ...`, `weight_unit ...`, `cardio_metrics ...`.
3. `CREATE TABLE cardio_intervals`, `routines`, `routine_items`, `routine_runs`, `routine_run_items`, with their indexes.
4. No data conversion. No settings rows are written (defaults apply).

## 8. Migration tests (mandatory)

- Build a **v1 database fixture** (generate it with drift's schema tooling from the shipped v1 schema, or from a seeded database at the Sprint 1 commit), migrate it, and assert: every row of every v1 table is unchanged; new columns are `NULL`; new tables are empty; foreign keys check passes (`PRAGMA foreign_key_check`); the draft partial unique index and the type-immutability trigger still work.
- Open a fresh database directly at v2 and compare its schema with a migrated one (they must be identical).
- Seeded performance fixture (about 3,000 entries) migrates in a reasonable time.
- A sprint 1 export file (`schemaVersion` 1) imports into a v2 database (see `EXPORT_FORMAT_V2.md`).
