import '../core/time.dart';
import '../core/units.dart';
import 'ads.dart';
import 'backup/backup_codec.dart';
import 'backup/import_plan.dart';
import 'cardio.dart';
import 'first_run.dart';
import 'hints.dart';
import 'models/models.dart';
import 'presets.dart';
import 'records.dart';
import 'settings/app_settings.dart';
import 'settings/appearance.dart';
import 'statistics.dart';
import 'streak_reminders.dart';
import 'streaks.dart';

// Repository contracts. The UI depends on these; `data/` implements them
// with drift. All list reads are streams that re-emit when data changes.
// Writes throw DomainException subclasses (domain/errors.dart) on rule
// violations.

abstract interface class CategoryRepository {
  /// Visible categories, alphabetical (EX-9 chips, pickers).
  Stream<List<Category>> watchVisible();

  /// Visible categories with their visible-exercise counts (the Rename
  /// category dialog, CAT-4).
  Stream<List<CategoryWithCount>> watchVisibleWithCounts();

  /// Hidden categories, alphabetical (SET-7).
  Stream<List<Category>> watchHidden();

  /// Every category, shown and hidden, alphabetical, with the number of
  /// visible exercises that reference it (Settings > Categories, CAT-5).
  Stream<List<CategoryWithCount>> watchAllWithCounts();

  Future<Category?> byId(String id);

  /// Creates a category (EX-10). Throws [InvalidNameException] or
  /// [DuplicateNameException].
  Future<Category> create(String name);

  Future<void> rename(String id, String name);

  /// Hide or restore (EX-11). Exercises keep their `categoryId`.
  Future<void> setHidden(String id, {required bool hidden});
}

abstract interface class ExerciseRepository {
  /// Visible exercises for the Exercises list, ordered per EX-8. Never
  /// cardio activities (CARDIO-1), here and in [watchHiddenSummaries].
  Stream<List<ExerciseSummary>> watchSummaries();

  /// Cardio activities (CARDIO-2): visible ones ordered like EX-8 (most
  /// recent finished session first, never-logged by name), hidden ones
  /// alphabetical. Each has `lastCompleted` and `lastDurationSeconds` of
  /// its most recent finished session; no category or top set.
  Stream<List<ExerciseSummary>> watchCardioSummaries({required bool hidden});

  /// Hidden exercises, alphabetical (SET-7).
  Stream<List<Exercise>> watchHidden();

  /// Hidden exercises with category and last finished entry, alphabetical
  /// (Hidden items: "Chest · last logged 14 Mar 2023").
  Stream<List<ExerciseSummary>> watchHiddenSummaries();

  Stream<Exercise?> watchById(String id);

  Future<Exercise?> byId(String id);

  /// Creates an exercise (EX-1, EX-2). Sprint 2: optional own rest time
  /// and weight unit (strength); checked by `ExerciseRules` (throws
  /// `InvalidExerciseSettingsException`). Sprint 3: a cardio activity
  /// (CARDIO-1) has no category and is created with its [cardioFields]
  /// (CARDIO-3; presets in catalog order, then custom fields in the given
  /// order); strength exercises take none. Sprint 8: [type] is the Count
  /// (`timed` = Time), [useWeight] defaults to `true` for `repsWeight` and
  /// `false` otherwise, and a timed exercise may start with a
  /// [timeGoalSeconds] (TIME-1, TIME-4 (sprint 8)).
  Future<Exercise> create({
    required String name,
    ExerciseType type = ExerciseType.repsWeight,
    String? categoryId,
    int? restSeconds,
    WeightUnit? weightUnit,
    List<CardioFieldSpec> cardioFields = const [],
    bool? useWeight,
    int? timeGoalSeconds,
  });

  /// Renames and/or re-categorises (EX-4). The type cannot change (EX-3).
  /// A cardio activity's category must stay `null` (CARDIO-1).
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

  /// Use weight on or off (TIME-1, TIME-3 (sprint 8)); no set is rewritten.
  /// A strength exercise only.
  Future<void> setUseWeight(String id, {required bool useWeight});

  /// A timed exercise's goal, 0 (no target) to 3599 s (TIME-4 (sprint 8)).
  Future<void> setTimeGoal(String id, int seconds);
}

/// A cardio activity's fields (CARDIO-3, CARDIO-4, CARDIO-10; schema v3).
/// Fields are never deleted: turning one off hides it and keeps its values.
abstract interface class CardioFieldRepository {
  /// The activity's fields, hidden included, in display order
  /// (`CardioFieldOrder`), live.
  Stream<List<CardioField>> watchFields(String exerciseId);

  Future<List<CardioField>> fields(String exerciseId);

  /// Turns a preset on (adds it, or shows it again) or off (hides it).
  Future<void> setPresetEnabled(
    String exerciseId,
    CardioPreset preset, {
    required bool enabled,
  });

  /// Adds a custom field after the existing ones. Throws
  /// [InvalidCardioFieldException].
  Future<CardioField> addCustom(
    String exerciseId, {
    required String name,
    String? unit,
    required double step,
    CardioScope scope = CardioScope.interval,
  });

  /// Changes a custom field's name, unit, step and (when given) scope (the
  /// Custom field sheet). Saved values are kept as they are (never
  /// converted or moved, INT-6).
  Future<void> updateCustom(
    String fieldId, {
    required String name,
    String? unit,
    required double step,
    CardioScope? scope,
  });

  /// Hide or show any field (CARDIO-4).
  Future<void> setHidden(String fieldId, {required bool hidden});

  /// Applies the field changes of one Edit cardio activity save
  /// (`CardioFieldEdits.changes`) in one transaction: all or nothing.
  /// Custom names are checked against the result, so names may be swapped
  /// between fields in one save. Throws [InvalidCardioFieldException].
  Future<void> applyChanges(String exerciseId, List<CardioFieldOp> ops);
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

  /// Replaces one draft set's reps and weight, keeping its position and
  /// the draft's time (FIX-33b, FIX-33d).
  Future<void> updateDraftSet(String setId, SetData set);

  Future<void> setDraftPerformedAt(String entryId, ZonedInstant performedAt);

  Future<void> setDraftNotes(String entryId, String? notes);

  /// Marks the draft finished with `finishedAt = now`, keeping
  /// `performedAt` (LOG-6, DRAFT-6 "Save as finished").
  Future<void> finishDraft(String entryId);

  /// Finish superset (SSET-7): finishes the drafts [entryIds] in one
  /// transaction, each as [finishDraft] does; with two or more they share
  /// a new superset key (SSET-8).
  Future<void> finishSupersetDrafts(List<String> entryIds);

  /// For each finished session of [exerciseId] done as a superset, the
  /// names of the other exercises with the same key (SSET-8), in the
  /// order they were done. Re-emits after writes to the entries.
  Stream<Map<String, List<String>>> watchSupersetPartners(String exerciseId);

  /// Turns the finished entry [entryId] back into a draft with its sets
  /// (sprint 7, RUN-14): `finishedAt` is cleared and `createdAt` moves to
  /// now, so draft expiry counts from the reopen (Q78b); `performedAt` is
  /// kept. Returns `false` and changes nothing when the exercise already
  /// has a draft (one draft per exercise, Q78a). Throws
  /// `NotFoundException` or `WrongEntryStatusException` unless the entry
  /// exists and is finished.
  Future<bool> reopen(String entryId);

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

  /// The finished entries of the finished run [completionId], newest first
  /// (RATE-2, RATE-12: `RunSessions`); empty when there is no such run.
  Stream<List<EntryDetail>> watchFinishedOfCompletion(String completionId);

  /// Finished entries of one exercise, newest first, optionally limited to
  /// local dates `[from, to]` (HIST-1, GRAPH-2).
  Stream<List<EntryDetail>> watchFinishedForExercise(
    String exerciseId, {
    LocalDate? from,
    LocalDate? to,
  });

  /// Every finished entry of one exercise, newest first, once (the new
  /// record at finish, PR-5).
  Future<List<EntryDetail>> finishedForExercise(String exerciseId);

  /// Every finished set of the strength exercises (cardio left out) as
  /// light rows with their exercise id: the Records screen derives each
  /// exercise's records from them (PR-8, PR-13).
  Stream<List<ExerciseRecordSet>> watchFinishedStrengthSets();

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

  /// Hard-deletes an entry and its sets or cardio values (HIST-4).
  /// Confirmation is the UI's job.
  Future<void> deleteEntry(String entryId);

  // ---- Cardio sessions (CARDIO-6 to CARDIO-8, schema v3) ----

  /// Creates or replaces the activity's draft values (CARDIO-7: a draft
  /// exists once the duration is at least 1 s). A new draft gets
  /// [performedAt] and [notes]; an existing one keeps its own. Throws
  /// [InvalidCardioValueException] (`type` for a strength exercise).
  Future<EntryDetail> saveCardioDraft({
    required String exerciseId,
    required CardioData data,
    required ZonedInstant performedAt,
    String? notes,
  });

  /// Duration and values of the activity's most recent finished session,
  /// for the prefill (CARDIO-6); `null` if it has none. Drafts never count.
  Future<CardioData?> lastFinishedCardio(String exerciseId);

  /// Replaces a finished cardio session's time, notes, duration and values
  /// (CARDIO-8, Edit session).
  Future<void> updateFinishedCardio(
    String entryId, {
    required ZonedInstant performedAt,
    required String? notes,
    required CardioData data,
  });
}

/// Streaks and Statistics (STREAK-1 to STREAK-3, STATS-3 to STATS-6).
/// Aggregates run in SQL; no sets are loaded into memory.
abstract interface class StatisticsRepository {
  /// Id and `performedAt` of every finished entry, oldest first (workouts
  /// for streaks and the chart).
  Future<List<EntryInstant>> finishedInstants();

  /// [finishedInstants], live.
  Stream<List<EntryInstant>> watchFinishedInstants();

  /// Sets, reps and volume of strength and reps-only entries, and finished
  /// sessions per exercise (cardio included) and per category (entries
  /// without a category left out), for local dates in `[from, to]`, live.
  /// Hidden exercises and categories count (STATS-6, A43).
  Stream<WindowStats> watchWindow(LocalDate from, LocalDate to);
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

  Future<void> setMode(ModeSetting value);
  Future<void> setThemeId(ThemeId value);
  Future<void> setWeightUnit(WeightUnit value);

  /// Clamped to 0:15..10:00 and snapped to 15 s (SET-3).
  Future<void> setRestSeconds(int value);

  /// Clamped to 1..14 (SET-4).
  Future<void> setDraftRetentionDays(int value);
  Future<void> setWeekStart(WeekStart value);

  /// SET-9 (TIMER-1').
  Future<void> setAutoStartRestTimer(bool value);

  /// CARDIO-14.
  Future<void> setDistanceUnit(DistanceUnit value);
}

/// Per-install state (DATA_MODEL "Sprint 4"): keys in the settings table
/// outside `AppSettings`, so never exported.
abstract interface class InstallStateRepository {
  /// Reads the keys and writes the missing ones ([InstallRules.resolve]).
  /// On the first launch of a fresh install it also writes [region]'s
  /// units and week start (RUN-4). One transaction.
  Future<InstallState> prepare({
    required bool freshDatabase,
    required int nowMillis,
    required RegionDefaults region,
  });

  /// RUN-7: the flow ended or was skipped.
  Future<void> setFirstRunDone();

  /// RUN-8: every hint is unseen again and the backup reminder's snooze
  /// ends. Never touches data, settings or `lastExportAt`.
  Future<void> resetTutorial();

  /// The hints' seen flags, the first launch, the last export and the
  /// backup reminder's snooze (U9), live.
  Stream<TutorialState> watchTutorial();

  /// HINT-1: [hint] has been shown; it never shows again (until RUN-8).
  Future<void> markHintSeen(Hint hint);

  /// BKP-5: "Got it" on the backup card.
  Future<void> snoozeBackupReminder({required int untilMillis});

  /// BKP-5: a completed export (UTC ms). An import never calls this.
  Future<void> setLastExportAt(int millis);

  /// RM-3: the Remove ads switch, live (false until it is first set).
  Stream<bool> watchAdsRemoved();

  /// RM-2: the menu's Remove ads switch. Per install, never exported.
  Future<void> setAdsRemoved(bool value);

  /// ICON-6: whether the icon notice was shown (per install).
  Future<bool> iconNoticeSeen();

  /// ICON-6: the notice has been shown; it never shows again.
  Future<void> setIconNoticeSeen();

  /// REM-11: the streak saver switch (off until first set) and REM-7's
  /// "notifications were refused" flag, live. Per install, never exported.
  Stream<ReminderState> watchStreakReminders();

  /// REM-2: the Streak saver switch.
  Future<void> setStreakReminders(bool value);

  /// REM-7: the notification permission was refused from the switch
  /// (cleared once notifications are allowed again).
  Future<void> setRemindersDenied(bool value);

  /// SUP-4: the sample-ad counter, live (`null` until the first one).
  Stream<RewardedCount?> watchRewardedCount();

  /// SUP-4: one sample ad completed [today] (one transaction).
  Future<void> recordRewardedCompletion(LocalDate today);

  /// TIME-13 (sprint 8, A97): the hold on the stopwatch, encoded
  /// (`Hold.encode`), so a killed app shows it again; null when none.
  Future<String?> runningHold();

  /// Stores the hold (null clears it). Per install, never exported.
  Future<void> setRunningHold(String? encoded);
}

/// Backup export and import (IO-2..7, EXPORT_FORMAT).
abstract interface class BackupRepository {
  /// Everything a backup holds: all categories and exercises (hidden
  /// included) with cardio fields, finished entries with their sets or
  /// cardio values, body measurements, routines and routine completions.
  /// Drafts and runs are never included (IO-2).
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

/// Routines (ROUT-1 to ROUT-3, sprint 2). Runs are in [RunRepository].
abstract interface class RoutineRepository {
  /// All routines, oldest first, live.
  Stream<List<Routine>> watchAll();

  Future<Routine?> byId(String id);

  /// Creates a routine (ROUT-1): a unique name (1 to 40 characters,
  /// case-insensitive) and at least one exercise, each at most once.
  /// [linkedNext]: the exercises linked with the next one (SSET-1).
  Future<Routine> create({
    required String name,
    required List<String> exerciseIds,
    Set<String> linkedNext = const {},
  });

  /// Renames and replaces the ordered exercise list.
  Future<void> update(
    String id, {
    required String name,
    required List<String> exerciseIds,
    Set<String> linkedNext = const {},
  });

  /// Hard delete (ROUT-3, A26): exercises and history are untouched.
  Future<void> delete(String id);
}

/// The active routine run (ROUT-4 to ROUT-10, sprint 2). At most one.
abstract interface class RunRepository {
  /// The active run and its derived states, live; `null` when none.
  Stream<ActiveRun?> watchActive();

  Future<ActiveRun?> active();

  /// Starts a run of [routineId] at [at] with its visible exercises
  /// (ROUT-3, ROUT-4). Throws [RunActiveException] if a run exists, and
  /// [InvalidRoutineException] if every exercise is hidden.
  Future<RoutineRun> start(String routineId, {required ZonedInstant at});

  /// Skip or undo a skip (ROUT-6).
  Future<void> setSkipped(String itemId, {required bool skipped});

  /// Replaces the item's exercise for this run (ROUT-7). The original is
  /// kept; swapping back to it clears the swap. Throws
  /// [InvalidRunException] for an exercise already in the run or a done
  /// item.
  Future<void> swap(String itemId, String exerciseId);

  /// Appends a run-only item (ROUT-8).
  Future<void> add(String exerciseId);

  /// Ends the run (ROUT-9) at [at]. With [updateRoutineTo], the routine's
  /// list is replaced in the same transaction (if the routine still
  /// exists). When at least one exercise is done, a routine completion is
  /// recorded with the routine's current name (ROUT-16) and returned.
  /// [updateLinks]: the superset links of the updated list (SSET-1).
  Future<RoutineCompletion?> finish({
    required ZonedInstant at,
    List<String>? updateRoutineTo,
    Set<String> updateLinks = const {},
  });

  /// Discard workout (ROUT-17): deletes the run only if nothing in it is
  /// done or in progress (`RunRules.canDiscard`), checked in the same
  /// transaction. Records nothing. Returns whether it did.
  Future<bool> discard();

  /// Deletes the run if it had no activity for 12 hours (ROUT-10); its
  /// entries stay. With a finished exercise it first records a completion
  /// dated at the last one (RC-1, RC-2). Returns whether it did.
  Future<bool> discardIfExpired({required int nowMillis});
}

/// Routine completions (ROUT-16, schema v3): the record of a finished run
/// with at least one exercise done.
abstract interface class RoutineCompletionRepository {
  Future<RoutineCompletion> add({
    required String? routineId,
    required String routineName,
    required int startedAtMillis,
    required ZonedInstant finishedAt,
    String? runId,
  });

  /// One completion, live; `null` when there is none (the rating page).
  Stream<RoutineCompletion?> watchById(String id);

  /// Stores the score (1 to 5 or `null`) and the note of one finished run
  /// (RATE-5), both at once: `null` clears. The note is trimmed and an
  /// empty one is stored as `null`. Throws [InvalidRatingException] for a
  /// score out of range and [NotFoundException] for an unknown [id].
  Future<void> rate(String id, {required int? rating, required String? note});

  /// Completions whose local finish date is in `[from, to]`, newest first
  /// (CAL-4'), live.
  Stream<List<RoutineCompletion>> watchForLocalDates(
    LocalDate from,
    LocalDate to,
  );

  /// The most recent completion whose window `[startedAt, finishedAt]`
  /// contains [millis] (HOME-2', A44); `null` if none.
  Future<RoutineCompletion?> latestContaining(int millis);

  /// [latestContaining], live.
  Stream<RoutineCompletion?> watchLatestContaining(int millis);

  /// The routine a workout belongs to (Home's routine line): with run
  /// links ([runIds] not empty, HOME-1 (sprint 8)), the newest completion
  /// of one of those runs, never matched by time; without (entries saved
  /// before schema v4, HOME-5 (sprint 8)), [latestContaining] the
  /// workout's latest finish time [millis]. `null` if none.
  Future<RoutineCompletion?> forWorkout({
    required Set<String> runIds,
    required int millis,
  });

  /// [forWorkout], live.
  Stream<RoutineCompletion?> watchForWorkout({
    required Set<String> runIds,
    required int millis,
  });
}

/// The add-only preset loader (PRE-3 to PRE-8; PRE-13: not the backup
/// import, whose rename rules differ).
abstract interface class PresetRepository {
  /// What exists now, by name, hidden items included; live.
  Stream<PresetInventory> watchInventory();

  /// Adds what [packs] add to the current data (`PresetRules.plan`) in one
  /// transaction: categories, exercises and cardio activities, then the
  /// routines pointing at the final exercise ids. Returns what was added.
  /// A failure rolls back everything.
  Future<PresetPlan> load(Set<PresetPack> packs);
}
