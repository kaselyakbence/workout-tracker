import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../core/ids.dart';
import '../data/database/app_database.dart';
import '../domain/models/models.dart';

/// Counts written by [seedDemoData].
typedef SeedResult = ({
  int categories,
  int exercises,
  int entries,
  int sets,
  int drafts,
  int routines,
  int cardioEntries,
});

/// **Debug only.** Fills [db] with synthetic data for performance checks
/// (CLAUDE.md "Seed tool"): about [entryCount] finished entries with ~4
/// sets each across [exerciseCount] exercises, grouped into workouts of
/// ~5 entries on distinct days before [now], plus one draft and
/// [routineCount] routines of 10 exercises each (sprint 2). Since sprint 3
/// (T9) also three cardio activities (presets and a custom field) with
/// [cardioEntryCount] finished sessions, one after every other workout.
///
/// Names are generic ("Seed exercise 001"); no sample data from the
/// wireframes is used. Deterministic for a given [seed]. Refuses to run in
/// release builds.
Future<SeedResult> seedDemoData(
  AppDatabase db, {
  required DateTime now,
  int exerciseCount = 100,
  int categoryCount = 8,
  int entryCount = 3000,
  int routineCount = 10,
  int cardioEntryCount = 300,
  int seed = 42,
}) async {
  if (kReleaseMode) throw StateError('The seed tool is debug-only.');
  final rnd = Random(seed);
  final nowMs = now.millisecondsSinceEpoch;
  const minute = 60 * 1000;
  const day = 24 * 60 * minute;

  final categoryIds = [for (var i = 0; i < categoryCount; i++) newId()];
  final exercises = [
    for (var i = 0; i < exerciseCount; i++)
      (
        id: newId(),
        type: i % 10 == 9 ? ExerciseType.repsOnly : ExerciseType.repsWeight,
        baseKg: 10.0 + rnd.nextInt(90),
      ),
  ];

  final cardio = [
    for (var i = 0; i < 3; i++)
      (id: newId(), fields: <String>[newId(), newId()]),
  ];

  var sets = 0;
  var cardioWritten = 0;
  await db.batch((b) {
    b.insertAll(db.categories, [
      for (var i = 0; i < categoryCount; i++)
        CategoriesCompanion.insert(
          id: categoryIds[i],
          name: 'Seed category ${i + 1}',
          nameKey: 'seed category ${i + 1}',
          createdAt: nowMs - 2000 * day,
        ),
    ]);
    b.insertAll(db.exercises, [
      for (var i = 0; i < exerciseCount; i++)
        ExercisesCompanion.insert(
          id: exercises[i].id,
          name: 'Seed exercise ${(i + 1).toString().padLeft(3, '0')}',
          nameKey: 'seed exercise ${(i + 1).toString().padLeft(3, '0')}',
          type: exercises[i].type,
          categoryId: Value(i % 7 == 6 ? null : categoryIds[i % categoryCount]),
          createdAt: nowMs - 2000 * day,
        ),
    ]);

    for (var i = 0; i < cardio.length; i++) {
      final name = 'Seed cardio ${i + 1}';
      b.insert(
        db.exercises,
        ExercisesCompanion.insert(
          id: cardio[i].id,
          name: name,
          nameKey: name.toLowerCase(),
          type: ExerciseType.cardio,
          createdAt: nowMs - 2000 * day,
        ),
      );
      b.insertAll(db.cardioFields, [
        CardioFieldsCompanion.insert(
          id: cardio[i].fields[0],
          exerciseId: cardio[i].id,
          kind: CardioFieldKind.preset,
          presetKey: Value(CardioPreset.values[i * 2]),
          position: 1,
        ),
        CardioFieldsCompanion.insert(
          id: cardio[i].fields[1],
          exerciseId: cardio[i].id,
          kind: CardioFieldKind.custom,
          name: const Value('Floors'),
          nameKey: const Value('floors'),
          unit: const Value('floors'),
          step: const Value(1),
          position: 2,
        ),
      ]);
    }

    const perWorkout = 5;
    final workouts = (entryCount / perWorkout).ceil();
    var written = 0;
    for (var w = 0; w < workouts && written < entryCount; w++) {
      // One workout every ~3 days, going back from yesterday at 17:00.
      final start = nowMs - (w * 3 + 1) * day - 7 * 60 * minute;
      for (var k = 0; k < perWorkout && written < entryCount; k++) {
        final x = exercises[rnd.nextInt(exerciseCount)];
        final entryId = newId();
        final at = start + k * 12 * minute;
        b.insert(
          db.entries,
          EntriesCompanion.insert(
            id: entryId,
            exerciseId: x.id,
            status: EntryStatus.finished,
            performedAt: at,
            utcOffsetMinutes: 120,
            createdAt: at,
            finishedAt: Value(at + 10 * minute),
          ),
        );
        final setCount = 3 + rnd.nextInt(3); // 3..5, ~4 on average
        for (var p = 1; p <= setCount; p++) {
          b.insert(
            db.workoutSets,
            WorkoutSetsCompanion.insert(
              id: newId(),
              entryId: entryId,
              position: p,
              reps: Value(5 + rnd.nextInt(8)),
              weightKg: Value(
                x.type == ExerciseType.repsWeight
                    ? x.baseKg + rnd.nextInt(5) * 2.5
                    : null,
              ),
            ),
          );
          sets++;
        }
        written++;
      }
      // A cardio session after every other workout (T9).
      if (cardioWritten < cardioEntryCount && w.isEven) {
        final c = cardio[rnd.nextInt(cardio.length)];
        final entryId = newId();
        final at = start + perWorkout * 12 * minute;
        b.insert(
          db.entries,
          EntriesCompanion.insert(
            id: entryId,
            exerciseId: c.id,
            status: EntryStatus.finished,
            performedAt: at,
            utcOffsetMinutes: 120,
            createdAt: at,
            finishedAt: Value(at + 20 * minute),
            durationSeconds: Value(600 + rnd.nextInt(1800)),
          ),
        );
        b.insertAll(db.cardioValues, [
          for (final f in c.fields)
            CardioValuesCompanion.insert(
              entryId: entryId,
              fieldId: f,
              value: 1.0 + rnd.nextInt(20),
            ),
        ]);
        cardioWritten++;
      }
    }

    // One draft for the banner.
    final draftId = newId();
    final draftExercise = exercises.firstWhere(
      (x) => x.type == ExerciseType.repsWeight,
    );
    b.insert(
      db.entries,
      EntriesCompanion.insert(
        id: draftId,
        exerciseId: draftExercise.id,
        status: EntryStatus.draft,
        performedAt: nowMs - 60 * minute,
        utcOffsetMinutes: 120,
        createdAt: nowMs - 60 * minute,
      ),
    );
    b.insert(
      db.workoutSets,
      WorkoutSetsCompanion.insert(
        id: newId(),
        entryId: draftId,
        position: 1,
        reps: const Value(8),
        weightKg: Value(draftExercise.baseKg),
      ),
    );
  });

  await db.batch((b) {
    for (var r = 0; r < routineCount; r++) {
      final id = newId();
      b.insert(
        db.routines,
        RoutinesCompanion.insert(
          id: id,
          name: 'Seed routine ${r + 1}',
          nameKey: 'seed routine ${r + 1}',
          createdAt: nowMs - 100 * day + r,
        ),
      );
      b.insertAll(db.routineItems, [
        for (var k = 0; k < 10; k++)
          RoutineItemsCompanion.insert(
            id: newId(),
            routineId: id,
            position: k + 1,
            exerciseId: exercises[(r * 10 + k) % exerciseCount].id,
          ),
      ]);
    }
  });

  return (
    categories: categoryCount,
    exercises: exerciseCount,
    entries: entryCount,
    sets: sets,
    drafts: 1,
    routines: routineCount,
    cardioEntries: cardioWritten,
  );
}
