# Data model v3 (database schema version 3)

The second migration of the app: **v2 to v3**. Additive except for one table that was never used. Conventions from `DATA_MODEL.md` and `docs/sprint2/DATA_MODEL_V2.md` still apply (UUID text keys, UTC milliseconds plus offset, metric canonical units, foreign keys on). In phase T0 the agent merges this into `DATA_MODEL.md`.

**Rule:** never edit shipped v1 or v2 definitions. Add a migration step, bump `schemaVersion` to 3, and add migration tests.

## 1. Changes to `entries`

| Column | Type | Notes |
|---|---|---|
| `duration_seconds` | INTEGER NULL (new) | `CHECK (duration_seconds IS NULL OR duration_seconds >= 1)`. Non-null for cardio entries, `NULL` for all others (repository enforces by exercise type). Existing rows: `NULL`. |

**Cardio activities** are exercise rows of type `cardio` that belong to the separate Cardio area of the app: they never appear in the Exercises list, **`category_id` is always NULL** for them (repository rule), and exercise and cardio-activity names share one unique namespace (`name_key`).

A cardio entry lives in `entries` like any other (status, `performed_at`, offset, notes, draft rules, indexes). It has **no rows in `sets`**; its values are in `cardio_values`.

## 2. New tables for cardio fields and values

### `cardio_fields`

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

### `cardio_values`

| Column | Type | Notes |
|---|---|---|
| `entry_id` | TEXT NOT NULL | FK `entries(id)` ON DELETE CASCADE |
| `field_id` | TEXT NOT NULL | FK `cardio_fields(id)` ON DELETE RESTRICT |
| `value` | REAL NOT NULL | canonical units for presets (metres, km/h, percent, number, bpm, kcal); as typed for custom fields |

`PRIMARY KEY (entry_id, field_id)`. A missing row means "no value" (null). Fields are never deleted in the app (only hidden), which is why RESTRICT is safe.

## 3. New table for routine completions

### `routine_completions`

| Column | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `routine_id` | TEXT NULL | FK `routines(id)` ON DELETE SET NULL |
| `routine_name` | TEXT NOT NULL | name as typed when the workout was finished |
| `started_at` | INTEGER NOT NULL | UTC ms (the run's start) |
| `finished_at` | INTEGER NOT NULL | UTC ms (Finish workout) |
| `utc_offset_minutes` | INTEGER NOT NULL | offset at `finished_at` (used for the local date) |

`INDEX routine_completions_finished (finished_at)`.

## 4. Deprecated and removed

- `cardio_intervals` (added in v2, **never populated** because cardio was not built): the migration checks it is empty, then **drops it**. If it unexpectedly holds rows, the migration must not drop it silently; fail the migration test and report.
- `exercises.cardio_metrics` (added in v2): **left in place, unused** (always `NULL`). Avoid a table rebuild just to drop a column. Document it as deprecated in code.

## 5. Settings keys

| Key | Values | Default |
|---|---|---|
| `streakBannerWeek` | text `YYYY-MM-DD`, the start date of the week the streak banner was last shown | none |

Existing keys unchanged. The `distanceUnit` key (added in v2, previously hidden) is now used and visible.

## 6. Derived data added (nothing stored)

| Derived | Definition |
|---|---|
| **Week** | Local-date week starting on the `weekStart` setting. |
| **Workouts per week** | Workouts (HOME-1 groups) assigned to the week of their **last entry's local date**. |
| **Qualifying week** | At least `MIN_WORKOUTS_PER_WEEK` (1) workouts. |
| **Current / best streak** | STREAK-2 and STREAK-3 over the weekly counts. |
| **Statistics window** | Whole weeks, months or years ending with the current one (STATS-3). |
| **Totals** | Sum over strength and reps-only entries in the window (sets, reps, volume in kg converted for display); workouts from groups with at least one entry in the window. |
| **Ranking** | Count of finished entries per exercise (cardio activities included, by name) or per category (entries without a category, including all cardio, are left out) in the window. |
| **Completion for a workout** | The completion whose `[started_at, finished_at]` contains the workout's latest entry `finished_at`; most recent wins. |
| **Completions for a day** | Completions whose local finish date (`finished_at + offset`) is that day. |
| **Cardio entry rows** | Duration, then the exercise's fields in position order with their value (if any). |
| **Cardio last-session duration** | `duration_seconds` of the exercise's most recent finished entry. |

## 7. Queries to add or change

- Weekly workout counts for the whole history (streaks) and for a window (statistics chart); bucket counts by week, month or year.
- Totals and rankings for a window, in one or two queries each; avoid loading every set into memory.
- Latest completion matching a workout; completions for a day.
- Cardio: history by exercise (entries + values + fields), graph series per field, last session duration, prefill from the last finished session.
- Entries by exercise type now join `sets` or `cardio_values`.
- Export and import for the new columns and tables (`EXPORT_FORMAT_V3.md`).

## 8. Migration (v2 to v3)

Inside one migration step:
1. `ALTER TABLE entries ADD COLUMN duration_seconds INTEGER NULL ...`.
2. `CREATE TABLE cardio_fields`, `cardio_values`, `routine_completions` and their indexes.
3. Verify `cardio_intervals` is empty, then `DROP TABLE cardio_intervals`.
4. No data conversion; no settings rows written.

## 9. Migration tests (mandatory)

- A **v2 database fixture** (generate it with drift's schema tooling from the shipped v2 schema, or from a seeded database at the sprint 2 commit) migrates with every row of every v2 table unchanged; new columns `NULL`; new tables empty; `PRAGMA foreign_key_check` passes; the draft partial unique index and the type-immutability trigger still work.
- A **v1 fixture** migrates through v2 to v3 in one run.
- A fresh v3 database has the same schema as a migrated one.
- A v2 database with a (hypothetical) non-empty `cardio_intervals` makes the migration test fail loudly instead of dropping data.
- The seeded 3,000-entry database migrates in reasonable time.
- Sprint 1 and sprint 2 export files import into a v3 database (`EXPORT_FORMAT_V3.md`).
