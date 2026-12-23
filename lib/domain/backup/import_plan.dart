import '../models/models.dart';
import '../validation/names.dart';
import 'backup_codec.dart';

/// A stored cardio field as import matching needs it (schema v3).
typedef ExistingField = ({
  String id,
  String exerciseId,
  CardioPreset? preset,
  String? name,
  int position,
});

/// What the database already holds, as far as import matching needs it
/// (ids and name keys of every row, hidden included).
final class ExistingData {
  const ExistingData({
    this.categories = const [],
    this.exercises = const [],
    this.entryIds = const {},
    this.measurementIds = const {},
    this.routines = const [],
    this.cardioFields = const [],
    this.completionIds = const {},
  });

  final List<({String id, String name})> categories;
  final List<({String id, String name, ExerciseType type})> exercises;
  final Set<String> entryIds;
  final Set<String> measurementIds;

  /// Routines (schema v2): id and name.
  final List<({String id, String name})> routines;

  /// Every cardio field (schema v3).
  final List<ExistingField> cardioFields;

  /// Routine completion ids (schema v3).
  final Set<String> completionIds;
}

/// Preview numbers for one collection (IO-3): how many the file holds and
/// how many of them are new.
typedef ImportCount = ({int total, int fresh});

/// The result of planning an import (IO-3..6): what to insert, already
/// remapped, plus the preview counts. Nothing is written until applied.
final class ImportPlan {
  const ImportPlan({
    required this.categories,
    required this.exercises,
    required this.entries,
    required this.measurements,
    required this.categoryCount,
    required this.exerciseCount,
    required this.entryCount,
    required this.setCount,
    required this.measurementCount,
    required this.renamed,
    this.routines = const [],
    this.cardioFields = const [],
    this.completions = const [],
    this.cardioCount = (total: 0, fresh: 0),
    this.routineCount = (total: 0, fresh: 0),
    this.completionCount = (total: 0, fresh: 0),
  });

  final List<Category> categories;

  /// With `categoryId` remapped and, for type clashes, a suffixed name.
  final List<Exercise> exercises;

  /// With `exerciseId` (and cardio value field ids) remapped to where the
  /// sessions belong.
  final List<BackupEntry> entries;
  final List<BodyMeasurement> measurements;

  /// New routines, renamed on a name clash and with exercise ids remapped
  /// through the merge (ROUT-13).
  final List<Routine> routines;

  /// New cardio fields: those of new activities as in the file, plus the
  /// fields a merged activity lacked, added hidden (EXPORT_FORMAT v3).
  final List<CardioField> cardioFields;

  /// New routine completions, `routineId` remapped (or `null`).
  final List<RoutineCompletion> completions;

  final ImportCount categoryCount;
  final ImportCount exerciseCount;

  /// Strength and reps-only sessions ("Logged exercises").
  final ImportCount entryCount;
  final ImportCount setCount;
  final ImportCount measurementCount;

  /// Cardio sessions, routines and routine completions (EXPORT_FORMAT v3
  /// import step 4).
  final ImportCount cardioCount;
  final ImportCount routineCount;
  final ImportCount completionCount;

  /// Exercises imported under a new name (D31): file name → stored name.
  final List<({String from, String to})> renamed;

  /// "Imported N new items, skipped M that were already there." Items are
  /// categories, exercises, sessions (strength and cardio), body
  /// measurements, routines and routine completions (not sets or fields).
  int get newItems =>
      categoryCount.fresh +
      exerciseCount.fresh +
      entryCount.fresh +
      cardioCount.fresh +
      measurementCount.fresh +
      routineCount.fresh +
      completionCount.fresh;

  int get skippedItems =>
      categoryCount.total +
      exerciseCount.total +
      entryCount.total +
      cardioCount.total +
      measurementCount.total +
      routineCount.total +
      completionCount.total -
      newItems;

  bool get isEmpty => newItems == 0;
}

/// Plans an import (EXPORT_FORMAT steps 4–5 with IO-6 as decided):
///
/// - Rows whose id already exists are skipped, never updated (IO-4).
/// - A new category or exercise whose name matches an existing one
///   (case-insensitive, hidden included) is merged: its exercises or
///   sessions attach to the existing row (D23).
/// - A new exercise whose name matches one of a different type is
///   imported with a ` (2)`, ` (3)`… suffix instead (D31).
/// - Matching also applies between new rows of the same file.
/// - A merged exercise keeps its own rest time, unit and fields; a new one
///   brings the file's (EXPORT_FORMAT v2, v3).
/// - Cardio fields of a merged activity map by id, then by preset key, then
///   by custom name (case-insensitive); a field it lacks is added hidden,
///   so no value is lost (EXPORT_FORMAT v3).
/// - Routines: skipped by id; a name clash with a different id gets
///   ` (2)`, ` (3)`…; their exercises go through the exercise merge.
/// - Routine completions: skipped by id; a `routineId` that is neither in
///   the file nor in the app becomes `null`.
abstract final class ImportPlanner {
  /// Throws [InvalidBackupException] when a cardio field id of the file is
  /// already used by another activity in the app (only a hand-edited file
  /// can do that).
  static ImportPlan plan(BackupData file, ExistingData existing) {
    // ---- categories ----
    final categoryIds = {for (final c in existing.categories) c.id};
    final categoryByKey = {
      for (final c in existing.categories) NameRules.key(c.name): c.id,
    };
    final categoryMap = <String, String>{};
    final newCategories = <Category>[];
    for (final c in file.categories) {
      if (categoryIds.contains(c.id)) {
        categoryMap[c.id] = c.id;
        continue;
      }
      final key = NameRules.key(c.name);
      final match = categoryByKey[key];
      if (match != null) {
        categoryMap[c.id] = match;
        continue;
      }
      categoryMap[c.id] = c.id;
      categoryIds.add(c.id);
      categoryByKey[key] = c.id;
      newCategories.add(c);
    }

    // ---- exercises ----
    final exerciseIds = {for (final x in existing.exercises) x.id};
    final exerciseByKey = {
      for (final x in existing.exercises)
        NameRules.key(x.name): (id: x.id, type: x.type),
    };
    final exerciseMap = <String, String>{};
    final newExercises = <Exercise>[];
    final renamed = <({String from, String to})>[];
    for (final x in file.exercises) {
      if (exerciseIds.contains(x.id)) {
        exerciseMap[x.id] = x.id;
        continue;
      }
      var name = x.name;
      final match = exerciseByKey[NameRules.key(name)];
      if (match != null && match.type == x.type) {
        exerciseMap[x.id] = match.id;
        continue;
      }
      if (match != null) {
        name = _suffixed(
          x.name,
          exerciseByKey.keys.toSet(),
          NameRules.exerciseMaxLength,
        );
        renamed.add((from: x.name, to: name));
      }
      exerciseMap[x.id] = x.id;
      exerciseIds.add(x.id);
      exerciseByKey[NameRules.key(name)] = (id: x.id, type: x.type);
      newExercises.add(
        Exercise(
          id: x.id,
          name: name,
          type: x.type,
          categoryId: x.categoryId == null ? null : categoryMap[x.categoryId],
          hidden: x.hidden,
          createdAtMillis: x.createdAtMillis,
          restSeconds: x.restSeconds,
          weightUnit: x.weightUnit,
          useWeight: x.useWeight,
          timeGoalSeconds: x.timeGoalSeconds,
        ),
      );
    }

    // ---- cardio fields ----
    final fieldMap = _planFields(file, existing, exerciseMap);

    // ---- entries and body measurements ----
    final newEntries = [
      for (final e in file.entries)
        if (!existing.entryIds.contains(e.id))
          e.withExercise(
            exerciseMap[e.exerciseId] ?? e.exerciseId,
            fieldIds: fieldMap.ids,
          ),
    ];
    final newMeasurements = [
      for (final m in file.bodyMeasurements)
        if (!existing.measurementIds.contains(m.id)) m,
    ];

    // ---- routines ----
    final routineIds = {for (final r in existing.routines) r.id};
    final routineKeys = {
      for (final r in existing.routines) NameRules.key(r.name),
    };
    final newRoutines = <Routine>[];
    for (final r in file.routines) {
      if (routineIds.contains(r.id)) continue;
      var name = r.name;
      if (routineKeys.contains(NameRules.key(name))) {
        name = _suffixed(name, routineKeys, NameRules.routineMaxLength);
      }
      // Two file exercises can merge into one existing exercise; a routine
      // lists each exercise once (ROUT-1).
      final exerciseIds = <String>[];
      for (final id in r.exerciseIds) {
        final mapped = exerciseMap[id] ?? id;
        if (!exerciseIds.contains(mapped)) exerciseIds.add(mapped);
      }
      routineIds.add(r.id);
      routineKeys.add(NameRules.key(name));
      newRoutines.add(
        Routine(
          id: r.id,
          name: name,
          createdAtMillis: r.createdAtMillis,
          exerciseIds: exerciseIds,
          linkedNext: {
            for (final id in r.linkedNext)
              if (exerciseIds.contains(exerciseMap[id] ?? id))
                exerciseMap[id] ?? id,
          },
        ),
      );
    }

    // ---- routine completions ----
    // Routines keep their ids (new or skipped), so the "merge map" is the
    // identity for every routine in the file or the app (routineIds now
    // holds both); any other id is stored as null.
    final newCompletions = [
      for (final c in file.routineCompletions)
        if (!existing.completionIds.contains(c.id))
          RoutineCompletion(
            id: c.id,
            routineId: routineIds.contains(c.routineId) ? c.routineId : null,
            routineName: c.routineName,
            startedAtMillis: c.startedAtMillis,
            finishedAt: c.finishedAt,
            runId: c.runId,
            rating: c.rating,
            note: c.note,
          ),
    ];

    int setsOf(Iterable<BackupEntry> es) =>
        es.fold(0, (sum, e) => sum + e.sets.length);
    int strength(Iterable<BackupEntry> es) =>
        es.where((e) => !e.isCardio).length;
    int cardio(Iterable<BackupEntry> es) => es.where((e) => e.isCardio).length;
    return ImportPlan(
      categories: newCategories,
      exercises: newExercises,
      entries: newEntries,
      measurements: newMeasurements,
      categoryCount: (
        total: file.categories.length,
        fresh: newCategories.length,
      ),
      exerciseCount: (total: file.exercises.length, fresh: newExercises.length),
      entryCount: (total: strength(file.entries), fresh: strength(newEntries)),
      setCount: (total: setsOf(file.entries), fresh: setsOf(newEntries)),
      measurementCount: (
        total: file.bodyMeasurements.length,
        fresh: newMeasurements.length,
      ),
      renamed: renamed,
      routines: newRoutines,
      cardioFields: fieldMap.added,
      completions: newCompletions,
      cardioCount: (total: cardio(file.entries), fresh: cardio(newEntries)),
      routineCount: (total: file.routines.length, fresh: newRoutines.length),
      completionCount: (
        total: file.routineCompletions.length,
        fresh: newCompletions.length,
      ),
    );
  }

  /// Maps every file field to the field its values go to, and lists the
  /// fields to add. A new activity brings its fields as they are; a merged
  /// one (by id or name) gets only the fields it lacks, hidden, after its
  /// own.
  static ({Map<String, String> ids, List<CardioField> added}) _planFields(
    BackupData file,
    ExistingData existing,
    Map<String, String> exerciseMap,
  ) {
    // Known fields per activity: the app's, then the ones planned here
    // (two file activities can merge into one).
    final byExercise = <String, List<ExistingField>>{};
    final exerciseOfField = <String, String>{};
    for (final f in existing.cardioFields) {
      (byExercise[f.exerciseId] ??= []).add(f);
      exerciseOfField[f.id] = f.exerciseId;
    }
    final ids = <String, String>{};
    final added = <CardioField>[];
    final existingExercises = {for (final x in existing.exercises) x.id};
    for (final f in file.cardioFields) {
      final target = exerciseMap[f.exerciseId] ?? f.exerciseId;
      final owner = exerciseOfField[f.id];
      if (owner != null) {
        if (owner != target) {
          throw const InvalidBackupException([
            'exercises: a cardio field id is already used by another '
                'activity',
          ]);
        }
        ids[f.id] = f.id;
        continue;
      }
      final known = byExercise[target] ?? const <ExistingField>[];
      final match = known.where(
        (k) => f.isCustom
            ? k.preset == null &&
                  k.name != null &&
                  NameRules.key(k.name!) == NameRules.key(f.name!)
            : k.preset == f.preset,
      );
      if (match.isNotEmpty) {
        ids[f.id] = match.first.id;
        continue;
      }
      // Merged into an activity of the app, or into one planned earlier
      // from this file: add the field hidden after the others.
      final merged =
          existingExercises.contains(target) || target != f.exerciseId;
      final position = merged
          ? known.fold(0, (m, k) => k.position > m ? k.position : m) + 1
          : f.position;
      final field = CardioField(
        id: f.id,
        exerciseId: target,
        preset: f.preset,
        name: f.name,
        unit: f.unit,
        step: f.step,
        position: position,
        hidden: merged || f.hidden,
        customScope: f.customScope,
      );
      added.add(field);
      ids[f.id] = f.id;
      exerciseOfField[f.id] = target;
      (byExercise[target] ??= []).add((
        id: f.id,
        exerciseId: target,
        preset: f.preset,
        name: f.name,
        position: position,
      ));
    }
    return (ids: ids, added: added);
  }

  /// `Name (2)`, `Name (3)`… : the first whose key is free, trimmed so it
  /// stays within [maxLength] (60 for exercises, 40 for routines).
  static String _suffixed(String name, Set<String> takenKeys, int maxLength) {
    for (var n = 2; ; n++) {
      final suffix = ' ($n)';
      final room = maxLength - suffix.length;
      final base = name.runes.length > room
          ? String.fromCharCodes(name.runes.take(room)).trimRight()
          : name;
      final candidate = '$base$suffix';
      if (!takenKeys.contains(NameRules.key(candidate))) return candidate;
    }
  }
}
