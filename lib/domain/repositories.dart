import '../core/time.dart';
import '../core/units.dart';
import 'backup/backup_codec.dart';
import 'backup/import_plan.dart';
import 'models/models.dart';
import 'settings/app_settings.dart';
import 'settings/theme_preference.dart';

// Repository contracts. The UI depends on these; `data/` implements them
// with drift. All list reads are streams that re-emit when data changes.
// Writes throw DomainException subclasses (domain/errors.dart) on rule
// violations.

abstract interface class CategoryRepository {
  /// Visible categories, alphabetical (EX-9 chips, pickers).
  Stream<List<Category>> watchVisible();

  /// Visible categories with their visible-exercise counts (EX-13).
  Stream<List<CategoryWithCount>> watchVisibleWithCounts();

  /// Hidden categories, alphabetical (SET-7).
  Stream<List<Category>> watchHidden();

  /// Hidden categories with the number of (visible) exercises that still
  /// reference them (Hidden items: "2 exercises").
  Stream<List<CategoryWithCount>> watchHiddenWithCounts();

  Future<Category?> byId(String id);

  /// Creates a category (EX-10). Throws [InvalidNameException] or
  /// [DuplicateNameException].
  Future<Category> create(String name);

  Future<void> rename(String id, String name);

  /// Hide or restore (EX-11). Exercises keep their `categoryId`.
  Future<void> setHidden(String id, {required bool hidden});
}

abstract interface class ExerciseRepository {
  /// Visible exercises for the Exercises list, ordered per EX-8.
  Stream<List<ExerciseSummary>> watchSummaries();

  /// Hidden exercises, alphabetical (SET-7).
  Stream<List<Exercise>> watchHidden();

  /// Hidden exercises with category and last finished entry, alphabetical
  /// (Hidden items: "Chest · last logged 14 Mar 2023").
  Stream<List<ExerciseSummary>> watchHiddenSummaries();

  Stream<Exercise?> watchById(String id);

  Future<Exercise?> byId(String id);

  /// Creates an exercise (EX-1, EX-2). Sprint 2: optional own rest time
  /// and weight unit (strength), tracked metrics (cardio); checked by
  /// `ExerciseRules` (throws `InvalidExerciseSettingsException`).
  Future<Exercise> create({
    required String name,
    ExerciseType type = ExerciseType.repsWeight,
    String? categoryId,
    int? restSeconds,
    WeightUnit? weightUnit,
    List<CardioMetric>? cardioMetrics,
  });

  /// Renames and/or re-categorises (EX-4). The type cannot change (EX-3).
  Future<void> update(
    String id, {
    required String name,
    required String? categoryId,
  });

  /// Hide or restore (EX-5, EX-6).
  Future<void> setHidden(String id, {required bool hidden});

  /// Own rest time, or `null` for the Settings default (EX-14).
  Future<void> setRestSeconds(String id, int? seconds);

  /// Own weight unit, or `null` to follow Settings (UNIT-10).
  Future<void> setWeightUnit(String id, WeightUnit? unit);

  /// Tracked metrics of a cardio exercise (CARD-2). Values already saved
  /// for a metric that is turned off are kept (CARD-9).
  Future<void> setCardioMetrics(String id, List<CardioMetric> metrics);
}

abstract interface class EntryRepository {
  // ---- Drafts (LOG and DRAFT rules) ----

  Future<EntryDetail?> draftFor(String exerciseId);

  Stream<EntryDetail?> watchDraftFor(String exerciseId);

  /// All drafts, oldest `createdAt` first (soonest to expire first).
  Stream<List<EntryDetail>> watchDrafts();

  /// Appends a set to the exercise's draft, creating the draft with
  /// [performedAt] and [notes] if none exists (LOG-4, DRAFT-2).
  Future<EntryDetail> addDraftSet({
    required String exerciseId,
    required SetData set,
    required ZonedInstant performedAt,
    String? notes,
  });

  /// Removes one draft set and renumbers the rest; removing the last set
  /// deletes the draft (LOG-5, LOG-10).
  Future<void> removeDraftSet(String setId);

  Future<void> setDraftPerformedAt(String entryId, ZonedInstant performedAt);

  Future<void> setDraftNotes(String entryId, String? notes);

  /// Marks the draft finished with `finishedAt = now`, keeping
  /// `performedAt` (LOG-6, DRAFT-6 "Save as finished").
  Future<void> finishDraft(String entryId);

  /// Deletes a draft and its sets (DRAFT-6 "Discard").
  Future<void> discardDraft(String entryId);

  /// Deletes drafts whose expiry has passed (DRAFT-4). Returns how many.
  Future<int> purgeExpiredDrafts({required int retentionDays});

  /// The sets of the exercise's most recent finished entry, in order
  /// (empty if it was never finished). Drafts never count (LOG-3').
  Future<List<SetData>> lastFinishedSets(String exerciseId);

  // ---- Finished entries ----

  Future<EntryDetail?> byId(String entryId);

  Stream<bool> watchHasFinishedEntries();

  /// The latest workout's entries, newest first (HOME-1, HOME-4).
  Stream<List<EntryDetail>> watchLatestWorkout();

  /// Finished entries of one exercise, newest first, optionally limited to
  /// local dates `[from, to]` (HIST-1, GRAPH-2).
  Stream<List<EntryDetail>> watchFinishedForExercise(
    String exerciseId, {
    LocalDate? from,
    LocalDate? to,
  });

  /// Finished entries of all exercises with local dates in `[from, to]`,
  /// newest first (History all).
  Stream<List<EntryDetail>> watchFinishedInRange(LocalDate from, LocalDate to);

  /// Distinct local dates with finished entries in `[from, to]` (CAL-3).
  Stream<Set<LocalDate>> watchWorkoutDays(LocalDate from, LocalDate to);

  /// Local date of the earliest finished entry (CAL-1).
  Future<LocalDate?> firstFinishedDate();

  /// Replaces a finished entry's time, notes and sets (HIST-2, HIST-3).
  Future<void> updateFinished(
    String entryId, {
    required ZonedInstant performedAt,
    required String? notes,
    required List<SetData> sets,
  });

  /// Hard-deletes an entry and its sets (HIST-4). Confirmation is the UI's
  /// job.
  Future<void> deleteEntry(String entryId);
}

abstract interface class BodyMeasurementRepository {
  /// Newest first (BODY-4).
  Stream<List<BodyMeasurement>> watchAll();

  Future<BodyMeasurement?> latest();

  Future<BodyMeasurement?> byId(String id);

  Future<BodyMeasurement> add(BodyMeasurementInput input);

  Future<void> update(String id, BodyMeasurementInput input);

  Future<void> delete(String id);
}

abstract interface class SettingsRepository {
  Stream<AppSettings> watch();

  Future<AppSettings> load();

  Future<void> setTheme(ThemePreference value);
  Future<void> setWeightUnit(WeightUnit value);

  /// Clamped to 0:15..10:00 and snapped to 15 s (SET-3).
  Future<void> setRestSeconds(int value);

  /// Clamped to 1..14 (SET-4).
  Future<void> setDraftRetentionDays(int value);
  Future<void> setWeekStart(WeekStart value);

  /// SET-9 (TIMER-1').
  Future<void> setAutoStartRestTimer(bool value);

  /// CARD-4.
  Future<void> setDistanceUnit(DistanceUnit value);
}

/// Backup export and import (IO-2..7, EXPORT_FORMAT).
abstract interface class BackupRepository {
  /// Everything a backup holds: all categories and exercises (hidden
  /// included), finished entries with their sets, body measurements.
  /// Drafts are never included (IO-2).
  Future<BackupData> exportData({
    required AppSettings settings,
    required ZonedInstant exportedAt,
  });

  /// Ids and names already present, for `ImportPlanner`.
  Future<ExistingData> existing();

  /// Inserts the plan's rows in one transaction (IO-5): on any failure
  /// nothing is written. Entries are stored as finished with
  /// `createdAt = finishedAt` (D24).
  Future<void> apply(ImportPlan plan);
}

/// Routines (ROUT-1 to ROUT-3, sprint 2). Runs (ROUT-4 and later) get their
/// own repository in phase S8.
abstract interface class RoutineRepository {
  /// All routines, oldest first, live.
  Stream<List<Routine>> watchAll();

  Future<Routine?> byId(String id);

  /// Creates a routine (ROUT-1): a unique name (1 to 40 characters,
  /// case-insensitive) and at least one exercise, each at most once.
  Future<Routine> create({
    required String name,
    required List<String> exerciseIds,
  });

  /// Renames and replaces the ordered exercise list.
  Future<void> update(
    String id, {
    required String name,
    required List<String> exerciseIds,
  });

  /// Hard delete (ROUT-3, A26): exercises and history are untouched.
  Future<void> delete(String id);
}
