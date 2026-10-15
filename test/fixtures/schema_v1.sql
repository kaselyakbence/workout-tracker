-- The exact schema created by the shipped v1 app (schemaVersion 1, sprint 1,
-- commit 9a95465), captured from sqlite_master before the v2 change.
-- Never edit: migration tests build a v1 database from it (DATA_MODEL.md).
CREATE TABLE "body_measurement_values" ("id" TEXT NOT NULL, "measurement_id" TEXT NOT NULL REFERENCES body_measurements (id) ON DELETE CASCADE, "kind" TEXT NOT NULL, "name" TEXT NULL, "unit" TEXT NULL, "value" REAL NOT NULL, PRIMARY KEY ("id"));
CREATE TABLE "body_measurements" ("id" TEXT NOT NULL, "measured_at" INTEGER NOT NULL, "utc_offset_minutes" INTEGER NOT NULL, "weight_kg" REAL NOT NULL, "body_fat_percent" REAL NULL, "notes" TEXT NULL, PRIMARY KEY ("id"));
CREATE TABLE "categories" ("id" TEXT NOT NULL, "name" TEXT NOT NULL, "name_key" TEXT NOT NULL UNIQUE, "hidden" INTEGER NOT NULL DEFAULT 0 CHECK ("hidden" IN (0, 1)), "created_at" INTEGER NOT NULL, PRIMARY KEY ("id"));
CREATE TABLE "entries" ("id" TEXT NOT NULL, "exercise_id" TEXT NOT NULL REFERENCES exercises (id) ON DELETE RESTRICT, "status" TEXT NOT NULL, "performed_at" INTEGER NOT NULL, "utc_offset_minutes" INTEGER NOT NULL, "notes" TEXT NULL, "created_at" INTEGER NOT NULL, "finished_at" INTEGER NULL, PRIMARY KEY ("id"));
CREATE TABLE "exercises" ("id" TEXT NOT NULL, "name" TEXT NOT NULL, "name_key" TEXT NOT NULL UNIQUE, "type" TEXT NOT NULL, "category_id" TEXT NULL REFERENCES categories (id) ON DELETE SET NULL, "hidden" INTEGER NOT NULL DEFAULT 0 CHECK ("hidden" IN (0, 1)), "created_at" INTEGER NOT NULL, PRIMARY KEY ("id"));
CREATE TABLE "sets" ("id" TEXT NOT NULL, "entry_id" TEXT NOT NULL REFERENCES entries (id) ON DELETE CASCADE, "position" INTEGER NOT NULL, "reps" INTEGER NOT NULL CHECK("reps" >= 1), "weight_kg" REAL NULL, PRIMARY KEY ("id"), UNIQUE ("entry_id", "position"));
CREATE TABLE "settings" ("key" TEXT NOT NULL, "value" TEXT NOT NULL, PRIMARY KEY ("key"));
CREATE INDEX body_measured ON body_measurements (measured_at);
CREATE INDEX body_values_measurement ON body_measurement_values (measurement_id);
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
