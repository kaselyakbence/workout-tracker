-- The exact schema created by the shipped v2 app (schemaVersion 2, sprint 2,
-- commit 1798ad2, unchanged up to 292f1b7), captured from sqlite_master of a
-- fresh database before the v3 change. Never edit: migration tests build a v2 database from it.
CREATE TABLE "body_measurement_values" ("id" TEXT NOT NULL, "measurement_id" TEXT NOT NULL REFERENCES body_measurements (id) ON DELETE CASCADE, "kind" TEXT NOT NULL, "name" TEXT NULL, "unit" TEXT NULL, "value" REAL NOT NULL, PRIMARY KEY ("id"));
CREATE TABLE "body_measurements" ("id" TEXT NOT NULL, "measured_at" INTEGER NOT NULL, "utc_offset_minutes" INTEGER NOT NULL, "weight_kg" REAL NOT NULL, "body_fat_percent" REAL NULL, "notes" TEXT NULL, PRIMARY KEY ("id"));
CREATE TABLE "cardio_intervals" ("id" TEXT NOT NULL, "entry_id" TEXT NOT NULL REFERENCES entries (id) ON DELETE CASCADE, "position" INTEGER NOT NULL, "duration_seconds" INTEGER NOT NULL CHECK("duration_seconds" >= 1), "distance_m" REAL NULL, "speed_kmh" REAL NULL, "incline_percent" REAL NULL, "level" REAL NULL, "heart_rate_bpm" INTEGER NULL, "calories_kcal" REAL NULL, PRIMARY KEY ("id"), UNIQUE ("entry_id", "position"));
CREATE TABLE "categories" ("id" TEXT NOT NULL, "name" TEXT NOT NULL, "name_key" TEXT NOT NULL UNIQUE, "hidden" INTEGER NOT NULL DEFAULT 0 CHECK ("hidden" IN (0, 1)), "created_at" INTEGER NOT NULL, PRIMARY KEY ("id"));
CREATE TABLE "entries" ("id" TEXT NOT NULL, "exercise_id" TEXT NOT NULL REFERENCES exercises (id) ON DELETE RESTRICT, "status" TEXT NOT NULL, "performed_at" INTEGER NOT NULL, "utc_offset_minutes" INTEGER NOT NULL, "notes" TEXT NULL, "created_at" INTEGER NOT NULL, "finished_at" INTEGER NULL, PRIMARY KEY ("id"));
CREATE TABLE "exercises" ("id" TEXT NOT NULL, "name" TEXT NOT NULL, "name_key" TEXT NOT NULL UNIQUE, "type" TEXT NOT NULL, "category_id" TEXT NULL REFERENCES categories (id) ON DELETE SET NULL, "hidden" INTEGER NOT NULL DEFAULT 0 CHECK ("hidden" IN (0, 1)), "created_at" INTEGER NOT NULL, "rest_seconds" INTEGER NULL CHECK("rest_seconds" BETWEEN 15 AND 600), "weight_unit" TEXT NULL, "cardio_metrics" TEXT NULL, PRIMARY KEY ("id"));
CREATE TABLE "routine_items" ("id" TEXT NOT NULL, "routine_id" TEXT NOT NULL REFERENCES routines (id) ON DELETE CASCADE, "position" INTEGER NOT NULL, "exercise_id" TEXT NOT NULL REFERENCES exercises (id) ON DELETE RESTRICT, PRIMARY KEY ("id"), UNIQUE ("routine_id", "position"), UNIQUE ("routine_id", "exercise_id"));
CREATE TABLE "routine_run_items" ("id" TEXT NOT NULL, "run_id" TEXT NOT NULL REFERENCES routine_runs (id) ON DELETE CASCADE, "position" INTEGER NOT NULL, "exercise_id" TEXT NOT NULL REFERENCES exercises (id) ON DELETE RESTRICT, "original_exercise_id" TEXT NULL REFERENCES exercises (id) ON DELETE RESTRICT, "source" TEXT NOT NULL, "skipped" INTEGER NOT NULL DEFAULT 0 CHECK ("skipped" IN (0, 1)), PRIMARY KEY ("id"), UNIQUE ("run_id", "position"), UNIQUE ("run_id", "exercise_id"));
CREATE TABLE "routine_runs" ("id" TEXT NOT NULL, "routine_id" TEXT NULL REFERENCES routines (id) ON DELETE SET NULL, "started_at" INTEGER NOT NULL, "utc_offset_minutes" INTEGER NOT NULL, PRIMARY KEY ("id"));
CREATE TABLE "routines" ("id" TEXT NOT NULL, "name" TEXT NOT NULL, "name_key" TEXT NOT NULL UNIQUE, "created_at" INTEGER NOT NULL, PRIMARY KEY ("id"));
CREATE TABLE "sets" ("id" TEXT NOT NULL, "entry_id" TEXT NOT NULL REFERENCES entries (id) ON DELETE CASCADE, "position" INTEGER NOT NULL, "reps" INTEGER NOT NULL CHECK("reps" >= 1), "weight_kg" REAL NULL, PRIMARY KEY ("id"), UNIQUE ("entry_id", "position"));
CREATE TABLE "settings" ("key" TEXT NOT NULL, "value" TEXT NOT NULL, PRIMARY KEY ("key"));
CREATE INDEX body_measured ON body_measurements (measured_at);
CREATE INDEX body_values_measurement ON body_measurement_values (measurement_id);
CREATE INDEX cardio_intervals_entry ON cardio_intervals (entry_id);
CREATE INDEX entries_exercise_performed ON entries (exercise_id, status, performed_at);
CREATE UNIQUE INDEX entries_one_draft_per_exercise ON entries (exercise_id) WHERE status = 'draft';
CREATE INDEX entries_status_performed ON entries (status, performed_at);
CREATE INDEX sets_entry ON sets (entry_id);
CREATE TRIGGER exercises_type_immutable
        BEFORE UPDATE OF type ON exercises
        WHEN NEW.type IS NOT OLD.type
        BEGIN
          SELECT RAISE(ABORT, 'exercise type is immutable');
        END;
