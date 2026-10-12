# Data model

SQLite via drift. This is the logical schema; translate it to drift `Table` classes. Behavioural rules live in `PRODUCT_SPEC.md`; this file only describes storage.

## Conventions

- **Primary keys:** `TEXT` UUID v4, generated client-side (`uuid`). They make export/import idempotent.
- **Instants:** `INTEGER` UTC epoch milliseconds, always paired with `utc_offset_minutes INTEGER` (see PRODUCT_SPEC TIME-1/2).
- **Weights:** `REAL` kilograms. **Lengths:** `REAL` centimetres.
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
| `type` | TEXT NOT NULL | `repsWeight` or `repsOnly`. Immutable after insert (enforce in the repository). |
| `category_id` | TEXT NULL | FK `categories(id)` ON DELETE SET NULL (categories are never deleted in the app; this is a safety net) |
| `hidden` | INTEGER NOT NULL DEFAULT 0 | |
| `created_at` | INTEGER NOT NULL | |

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

### `settings`

Key/value store: `key TEXT PK`, `value TEXT NOT NULL`. Keys: `theme` (`dark|light|system`), `weightUnit` (`kg|lb`), `restSeconds`, `draftRetentionDays`, `weekStart` (`mon|sun`). Wrap in a typed `SettingsRepository` with defaults; a missing key means "use the default".

## Relationships

```
categories 1 ── 0..n exercises 1 ── 0..n entries 1 ── 1..n sets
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

## Queries to implement (repository level)

- Exercises list: visible exercises + category + last finished entry + that entry's top set, ordered per EX-8. Avoid N+1; use one query plus in-memory assembly or a join.
- Latest workout entries (with sets) for Home.
- Finished entries by exercise in a date range (History, Graph).
- Finished entries in a date range across exercises (History all, Calendar).
- Drafts: list all, get by exercise, purge expired.
- Body measurements: list newest first, latest, range.
- Counts for import preview and export.

All list queries should be streams (`watch`) so screens update when data changes.

## Migrations

- `schemaVersion = 1` for the first release. Never edit a shipped migration; add a new version with a step.
- When version 2 is introduced, add drift schema-migration tests (drift's `schema` tooling and generated test helpers).
- The export format has its own `schemaVersion` (see `EXPORT_FORMAT.md`); the two evolve independently.

## Size and performance expectations

The owner's real data is about 2,500 entries and 11,000 sets over five years. Target: Home renders in well under a second on a mid-range phone with 3,000 entries and 12,000 sets; lists use `ListView.builder`; History (all) and Graph load by date range, not the entire table.
