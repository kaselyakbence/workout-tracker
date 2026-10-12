# Old app migration (context only, not part of the MVP)

The owner's current app is an unmaintained Android app ("Simple Workout Log"). Its backup (`workoutlog.bak`) was analysed. A **one-off script** will convert it into this app's backup format (`EXPORT_FORMAT.md`) after the MVP exists. The app itself never reads the old format.

Why this document exists: so the schema and export format are designed to receive this data cleanly, and so the later script session starts with the findings.

**Privacy:** the `.bak` file is personal health and training data. Never commit it, never put it in test fixtures. Add `*.bak` to `.gitignore`. Tests use synthetic fixtures.

## What the file is

A plain SQLite 3 database (about 360 KB). Android `locale` metadata table plus the tables below. No unit setting is stored in the file.

| Table | Rows | Meaning |
|---|---|---|
| `categories` | 8 | id, category name (Biceps, Triceps, Forearm, Shoulder, Back, Leg, Chest, Abs) |
| `exercises` | 104 | id, name, `type` (`strength` 102, `cardio` 1, `weight` 1), comment (unused) |
| `exercisetocategory` | 101 | category_id, exercise_id (each exercise has at most one category) |
| `workouts` | 2,545 | one **entry**: date `YYYY-MM-DD`, time `HH:MM`, exercise_id, type, comment, routine_id (always null) |
| `reps` | 11,294 | **sets**: `date_id` (= `workouts.id`), weight (double), rep (int) |
| `weight` | 3 | body weight rows: `date_id` (= `workouts.id`), weight as TEXT |
| `cardio` | 3 | `date_id` (= `workouts.id`), duration `HH:MM:SS`; distance/heart/calories empty |
| `routines`, `exercisetoroutine`, `prodate` | 0 | empty |

Date range: 2021-09-14 to 2026-10-12 (490 distinct days).

## Mapping to the new model

| Old | New | Notes |
|---|---|---|
| `categories` | `categories` | new UUIDs; keep names |
| `exercises` where type `strength` | `exercises` type `repsWeight` | 102 exercises; 5 were never logged, import anyway |
| `exercises` type `cardio` ("Stairmachine") | not supported in the MVP | skip and report, or import later when a duration type exists (3 entries of 10 to 12 minutes) |
| `exercises` type `weight` ("Weight") | not an exercise | its 3 entries become body measurements |
| `exercisetocategory` | `exercises.categoryId` | 3 exercises have none (Decline Pushup, Stairmachine, Weight) |
| `workouts` (strength) | `entries` | `performedAt` from date + time; `finishedAt` = `performedAt`; status finished |
| `reps` | `sets` | order by `reps.id` within the entry; verified contiguous; set `position` = order |
| `weight` + its workout row | `bodyMeasurements` | `weightKg` from the TEXT value |
| `workouts.comment` on the weight entries ("12%", "13%", "11%") | `bodyFatPercent` | the old app used the notes field for body fat: parse the number |

## Findings and quirks

- **Foreign keys are named misleadingly:** `reps.date_id`, `weight.date_id` and `cardio.date_id` all reference `workouts.id`.
- **Clean data:** no orphans, no exercise-name mismatches between tables, no duplicate exercise names, no zero or negative reps. All dates and times match their patterns.
- **Id gaps** in `workouts` and `reps` (deleted rows). Do not rely on id continuity.
- **274 sets have weight 0** (bodyweight exercises). Import as `weightKg = 0`.
- **Fractional weights** occur (e.g. 112.5, 122.5, 7.5, 102.5): 164 sets.
- **Four entries** are the same exercise logged twice on the same day; keep them as separate entries.
- **Time is local wall-clock text with no time zone.** The script needs a zone assumption (default: the owner's current zone) and must convert each date and time to an offset-aware ISO timestamp, handling DST. Make the zone a parameter. If the owner lived elsewhere for part of 2021 to 2026, allow date-range overrides.
- **Units are not stored.** Lifts appear to be in lb (the app labels "LB"). Body weight values (65.5, 64.2, 63.5) look like kg even though the screen label says lb. Make both unit assumptions explicit script arguments and **confirm with the owner** (Open question Q5).
- **Workout grouping:** with the 4-hour rule the 2,545 entries form 491 workouts over 490 days; none cross midnight.
- **Entries per year:** 2021: 120, 2022: 606, 2023: 258, 2024: 537, 2025: 451, 2026 (to October): 573.

## Validation targets for the script

After conversion, check against the old data:

1. Counts: 102 exercises converted (plus 1 skipped cardio and 1 pseudo-exercise), 8 categories, 2,539 strength entries, 11,294 sets (cardio and weight rows have no `reps`), 3 body measurements.
2. **12 Oct 2026 control:** 3 entries, 15 sets, 140 reps and a volume of 9,304 lb (`9304 x 0.45359237 = 4220.2 kg`, to within rounding). This matches what the old app's summary screen shows.
3. Spot-check a few entries and the three body measurements by eye.
4. Run the converted file through the app's importer preview and compare its counts.

## Suggested approach (for the later session)

- A small Python script using only the standard library (`sqlite3` opened read-only, `zoneinfo`, `json`, `uuid`).
- Deterministic ids (`uuid5` from a fixed namespace and the old table + id) so the script can be re-run and the result imported idempotently.
- Output exactly the format in `EXPORT_FORMAT.md`; include a short report of skipped items.
- Test it on the real file (kept private) and on a tiny synthetic `.bak` committed as a fixture.
