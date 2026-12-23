-- The exact schema created by the v7 app (schemaVersion 7, sprint 8 phase Y7,
-- unchanged up to 5b4a24f), captured from sqlite_master of a fresh database
-- before the v8 change. Never edit: migration tests build a v7 database from it.
CREATE TABLE "body_measurement_values" ("id" TEXT NOT NULL, "measurement_id" TEXT NOT NULL REFERENCES body_measurements (id) ON DELETE CASCADE, "kind" TEXT NOT NULL, "name" TEXT NULL, "unit" TEXT NULL, "value" REAL NOT NULL, PRIMARY KEY ("id"));
CREATE TABLE "body_measurements" ("id" TEXT NOT NULL, "measured_at" INTEGER NOT NULL, "utc_offset_minutes" INTEGER NOT NULL, "weight_kg" REAL NOT NULL, "body_fat_percent" REAL NULL, "notes" TEXT NULL, PRIMARY KEY ("id"));
CREATE TABLE "cardio_fields" ("id" TEXT NOT NULL, "exercise_id" TEXT NOT NULL REFERENCES exercises (id) ON DELETE RESTRICT, "kind" TEXT NOT NULL, "preset_key" TEXT NULL, "name" TEXT NULL, "name_key" TEXT NULL, "unit" TEXT NULL, "step" REAL NULL, "position" INTEGER NOT NULL, "hidden" INTEGER NOT NULL DEFAULT 0 CHECK ("hidden" IN (0, 1)), "scope" TEXT NULL, PRIMARY KEY ("id"), UNIQUE ("exercise_id", "preset_key"), UNIQUE ("exercise_id", "name_key"), CHECK ((kind = 'preset' AND preset_key IS NOT NULL AND name IS NULL AND name_key IS NULL AND unit IS NULL AND step IS NULL) OR (kind = 'custom' AND preset_key IS NULL AND name IS NOT NULL AND name_key IS NOT NULL AND step IS NOT NULL)));
CREATE TABLE "cardio_interval_values" ("interval_id" TEXT NOT NULL REFERENCES cardio_session_intervals (id) ON DELETE CASCADE, "field_id" TEXT NOT NULL REFERENCES cardio_fields (id) ON DELETE RESTRICT, "value" REAL NOT NULL, PRIMARY KEY ("interval_id", "field_id"));
CREATE TABLE "cardio_session_intervals" ("id" TEXT NOT NULL, "entry_id" TEXT NOT NULL REFERENCES entries (id) ON DELETE CASCADE, "position" INTEGER NOT NULL, "duration_seconds" INTEGER NOT NULL CHECK("duration_seconds" >= 1), PRIMARY KEY ("id"), UNIQUE ("entry_id", "position"));
CREATE TABLE "cardio_values" ("entry_id" TEXT NOT NULL REFERENCES entries (id) ON DELETE CASCADE, "field_id" TEXT NOT NULL REFERENCES cardio_fields (id) ON DELETE RESTRICT, "value" REAL NOT NULL, PRIMARY KEY ("entry_id", "field_id"));
CREATE TABLE "categories" ("id" TEXT NOT NULL, "name" TEXT NOT NULL, "name_key" TEXT NOT NULL UNIQUE, "hidden" INTEGER NOT NULL DEFAULT 0 CHECK ("hidden" IN (0, 1)), "created_at" INTEGER NOT NULL, PRIMARY KEY ("id"));
CREATE TABLE "entries" ("id" TEXT NOT NULL, "exercise_id" TEXT NOT NULL REFERENCES exercises (id) ON DELETE RESTRICT, "status" TEXT NOT NULL, "performed_at" INTEGER NOT NULL, "utc_offset_minutes" INTEGER NOT NULL, "notes" TEXT NULL, "created_at" INTEGER NOT NULL, "finished_at" INTEGER NULL, "duration_seconds" INTEGER NULL CHECK("duration_seconds" >= 1), "run_id" TEXT NULL, "superset_key" TEXT NULL, PRIMARY KEY ("id"));
CREATE TABLE "exercises" ("id" TEXT NOT NULL, "name" TEXT NOT NULL, "name_key" TEXT NOT NULL UNIQUE, "type" TEXT NOT NULL, "category_id" TEXT NULL REFERENCES categories (id) ON DELETE SET NULL, "hidden" INTEGER NOT NULL DEFAULT 0 CHECK ("hidden" IN (0, 1)), "created_at" INTEGER NOT NULL, "rest_seconds" INTEGER NULL CHECK("rest_seconds" BETWEEN 15 AND 600), "weight_unit" TEXT NULL, "cardio_metrics" TEXT NULL, "rest_seconds_v4" INTEGER NULL CHECK("rest_seconds_v4" BETWEEN 0 AND 3599), "use_weight" INTEGER NOT NULL DEFAULT 0 CHECK ("use_weight" IN (0, 1)), "time_goal_seconds" INTEGER NULL CHECK("time_goal_seconds" BETWEEN 0 AND 3599), PRIMARY KEY ("id"));
CREATE TABLE "routine_completions" ("id" TEXT NOT NULL, "routine_id" TEXT NULL REFERENCES routines (id) ON DELETE SET NULL, "routine_name" TEXT NOT NULL, "started_at" INTEGER NOT NULL, "finished_at" INTEGER NOT NULL, "utc_offset_minutes" INTEGER NOT NULL, "run_id" TEXT NULL, PRIMARY KEY ("id"));
CREATE TABLE "routine_items" ("id" TEXT NOT NULL, "routine_id" TEXT NOT NULL REFERENCES routines (id) ON DELETE CASCADE, "position" INTEGER NOT NULL, "exercise_id" TEXT NOT NULL REFERENCES exercises (id) ON DELETE RESTRICT, "linked_next" INTEGER NOT NULL DEFAULT 0 CHECK ("linked_next" IN (0, 1)), PRIMARY KEY ("id"), UNIQUE ("routine_id", "position"), UNIQUE ("routine_id", "exercise_id"));
CREATE TABLE "routine_run_items" ("id" TEXT NOT NULL, "run_id" TEXT NOT NULL REFERENCES routine_runs (id) ON DELETE CASCADE, "position" INTEGER NOT NULL, "exercise_id" TEXT NOT NULL REFERENCES exercises (id) ON DELETE RESTRICT, "original_exercise_id" TEXT NULL REFERENCES exercises (id) ON DELETE RESTRICT, "source" TEXT NOT NULL, "skipped" INTEGER NOT NULL DEFAULT 0 CHECK ("skipped" IN (0, 1)), "linked_next" INTEGER NOT NULL DEFAULT 0 CHECK ("linked_next" IN (0, 1)), PRIMARY KEY ("id"), UNIQUE ("run_id", "position"), UNIQUE ("run_id", "exercise_id"));
CREATE TABLE "routine_runs" ("id" TEXT NOT NULL, "routine_id" TEXT NULL REFERENCES routines (id) ON DELETE SET NULL, "started_at" INTEGER NOT NULL, "utc_offset_minutes" INTEGER NOT NULL, PRIMARY KEY ("id"));
CREATE TABLE "routines" ("id" TEXT NOT NULL, "name" TEXT NOT NULL, "name_key" TEXT NOT NULL UNIQUE, "created_at" INTEGER NOT NULL, PRIMARY KEY ("id"));
CREATE TABLE "sets" ("id" TEXT NOT NULL, "entry_id" TEXT NOT NULL REFERENCES entries (id) ON DELETE CASCADE, "position" INTEGER NOT NULL, "reps" INTEGER NULL CHECK("reps" >= 1), "weight_kg" REAL NULL, "duration_seconds" INTEGER NULL CHECK("duration_seconds" >= 1), PRIMARY KEY ("id"), UNIQUE ("entry_id", "position"), CHECK ((reps IS NULL) <> (duration_seconds IS NULL)));
CREATE TABLE "settings" ("key" TEXT NOT NULL, "value" TEXT NOT NULL, PRIMARY KEY ("key"));
CREATE INDEX body_measured ON body_measurements (measured_at);
CREATE INDEX body_values_measurement ON body_measurement_values (measurement_id);
CREATE INDEX cardio_fields_exercise ON cardio_fields (exercise_id, position);
CREATE INDEX cardio_session_intervals_entry ON cardio_session_intervals (entry_id);
CREATE INDEX entries_exercise_performed ON entries (exercise_id, status, performed_at);
CREATE UNIQUE INDEX entries_one_draft_per_exercise ON entries (exercise_id) WHERE status = 'draft';
CREATE INDEX entries_run ON entries (run_id);
CREATE INDEX entries_status_performed ON entries (status, performed_at);
CREATE INDEX routine_completions_finished ON routine_completions (finished_at);
CREATE INDEX sets_entry ON sets (entry_id);
CREATE TRIGGER exercises_type_immutable
        BEFORE UPDATE OF type ON exercises
        WHEN NEW.type IS NOT OLD.type
        BEGIN
          SELECT RAISE(ABORT, 'exercise type is immutable');
        END;
