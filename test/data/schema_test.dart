import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/common.dart' show SqliteException;
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/domain/models/models.dart';

import '../helpers/test_db.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = openTestDb();
    await db
        .into(db.exercises)
        .insert(
          ExercisesCompanion.insert(
            id: 'x1',
            name: 'Bench',
            nameKey: 'bench',
            type: ExerciseType.repsWeight,
            createdAt: 0,
          ),
        );
  });

  Future<void> insertEntry(String id, EntryStatus status, {String ex = 'x1'}) =>
      db
          .into(db.entries)
          .insert(
            EntriesCompanion.insert(
              id: id,
              exerciseId: ex,
              status: status,
              performedAt: 0,
              utcOffsetMinutes: 0,
              createdAt: 0,
            ),
          );

  Future<void> insertSet(
    String id,
    String entryId,
    int position, {
    int reps = 5,
  }) => db
      .into(db.workoutSets)
      .insert(
        WorkoutSetsCompanion.insert(
          id: id,
          entryId: entryId,
          position: position,
          reps: Value(reps),
          weightKg: const Value(40),
        ),
      );

  final throwsSqlite = throwsA(isA<SqliteException>());

  test('foreign keys are enabled', () async {
    final row = await db.customSelect('PRAGMA foreign_keys').getSingle();
    expect(row.read<int>('foreign_keys'), 1);
  });

  test('all indexes from DATA_MODEL exist', () async {
    final rows = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'index'")
        .get();
    final names = {for (final r in rows) r.read<String>('name')};
    expect(
      names,
      containsAll([
        'entries_status_performed',
        'entries_exercise_performed',
        'entries_one_draft_per_exercise',
        'sets_entry',
        'body_measured',
      ]),
    );
  });

  test(
    'at most one draft per exercise (DRAFT-1), any number finished',
    () async {
      await insertEntry('d1', EntryStatus.draft);
      await expectLater(insertEntry('d2', EntryStatus.draft), throwsSqlite);
      await insertEntry('f1', EntryStatus.finished);
      await insertEntry('f2', EntryStatus.finished);
    },
  );

  test('exercise type is immutable (EX-3)', () async {
    await expectLater(
      db.customStatement(
        "UPDATE exercises SET type = 'repsOnly' WHERE id = 'x1'",
      ),
      throwsSqlite,
    );
    // Other columns still update.
    await db.customStatement("UPDATE exercises SET name = 'B' WHERE id = 'x1'");
  });

  test('exercise and category names are unique by key', () async {
    await expectLater(
      db
          .into(db.exercises)
          .insert(
            ExercisesCompanion.insert(
              id: 'x2',
              name: 'BENCH',
              nameKey: 'bench',
              type: ExerciseType.repsOnly,
              createdAt: 0,
            ),
          ),
      throwsSqlite,
    );
  });

  test('deleting an entry cascades to its sets (HIST-4)', () async {
    await insertEntry('e1', EntryStatus.finished);
    await insertSet('s1', 'e1', 1);
    await insertSet('s2', 'e1', 2);
    await db.customStatement("DELETE FROM entries WHERE id = 'e1'");
    expect(await db.select(db.workoutSets).get(), isEmpty);
  });

  test('set positions are unique per entry and reps >= 1', () async {
    await insertEntry('e1', EntryStatus.finished);
    await insertSet('s1', 'e1', 1);
    await expectLater(insertSet('s2', 'e1', 1), throwsSqlite);
    await expectLater(insertSet('s3', 'e1', 2, reps: 0), throwsSqlite);
  });

  test('an exercise with entries cannot be deleted (RESTRICT)', () async {
    await insertEntry('e1', EntryStatus.finished);
    await expectLater(
      db.customStatement("DELETE FROM exercises WHERE id = 'x1'"),
      throwsSqlite,
    );
  });

  test('entries must reference an existing exercise', () async {
    await expectLater(
      insertEntry('e1', EntryStatus.finished, ex: 'missing'),
      throwsSqlite,
    );
  });
}
