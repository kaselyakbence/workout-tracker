import '../models/models.dart';
import '../validation/names.dart';
import 'backup_codec.dart';

/// What the database already holds, as far as import matching needs it
/// (ids and name keys of every row, hidden included).
final class ExistingData {
  const ExistingData({
    this.categories = const [],
    this.exercises = const [],
    this.entryIds = const {},
    this.measurementIds = const {},
  });

  final List<({String id, String name})> categories;
  final List<({String id, String name, ExerciseType type})> exercises;
  final Set<String> entryIds;
  final Set<String> measurementIds;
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
  });

  final List<Category> categories;

  /// With `categoryId` remapped and, for type clashes, a suffixed name.
  final List<Exercise> exercises;

  /// With `exerciseId` remapped to the exercise the sessions belong to.
  final List<BackupEntry> entries;
  final List<BodyMeasurement> measurements;

  final ImportCount categoryCount;
  final ImportCount exerciseCount;
  final ImportCount entryCount;
  final ImportCount setCount;
  final ImportCount measurementCount;

  /// Exercises imported under a new name (D31): file name → stored name.
  final List<({String from, String to})> renamed;

  /// "Imported N new items, skipped M that were already there." Items are
  /// categories, exercises, sessions and body measurements (not sets).
  int get newItems =>
      categoryCount.fresh +
      exerciseCount.fresh +
      entryCount.fresh +
      measurementCount.fresh;

  int get skippedItems =>
      categoryCount.total +
      exerciseCount.total +
      entryCount.total +
      measurementCount.total -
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
abstract final class ImportPlanner {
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
        name = _suffixed(x.name, exerciseByKey.keys.toSet());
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
        ),
      );
    }

    // ---- entries and body measurements ----
    final newEntries = [
      for (final e in file.entries)
        if (!existing.entryIds.contains(e.id))
          e.withExercise(exerciseMap[e.exerciseId] ?? e.exerciseId),
    ];
    final newMeasurements = [
      for (final m in file.bodyMeasurements)
        if (!existing.measurementIds.contains(m.id)) m,
    ];

    int setsOf(Iterable<BackupEntry> es) =>
        es.fold(0, (sum, e) => sum + e.sets.length);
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
      entryCount: (total: file.entries.length, fresh: newEntries.length),
      setCount: (total: setsOf(file.entries), fresh: setsOf(newEntries)),
      measurementCount: (
        total: file.bodyMeasurements.length,
        fresh: newMeasurements.length,
      ),
      renamed: renamed,
    );
  }

  /// `Name (2)`, `Name (3)`… : the first whose key is free, trimmed so it
  /// stays within the 60-character limit.
  static String _suffixed(String name, Set<String> takenKeys) {
    for (var n = 2; ; n++) {
      final suffix = ' ($n)';
      final room = NameRules.exerciseMaxLength - suffix.length;
      final base = name.runes.length > room
          ? String.fromCharCodes(name.runes.take(room)).trimRight()
          : name;
      final candidate = '$base$suffix';
      if (!takenKeys.contains(NameRules.key(candidate))) return candidate;
    }
  }
}
