import 'package:drift/drift.dart';

import '../../core/clock.dart';
import '../../core/ids.dart';
import '../../core/time.dart';
import '../../domain/errors.dart';
import '../../domain/metrics.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories.dart';
import '../../domain/validation/names.dart';
import '../database/app_database.dart';
import '../mappers.dart';
import 'query_helpers.dart';

final class DriftExerciseRepository implements ExerciseRepository {
  DriftExerciseRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  $ExercisesTable get _t => _db.exercises;

  @override
  Stream<List<ExerciseSummary>> watchSummaries() => _db.watchTables([
    _t,
    _db.categories,
    _db.entries,
    _db.workoutSets,
  ], () => _loadSummaries(hidden: false));

  @override
  Stream<List<ExerciseSummary>> watchHiddenSummaries() => _db.watchTables([
    _t,
    _db.categories,
    _db.entries,
    _db.workoutSets,
  ], () => _loadSummaries(hidden: true));

  /// EX-8 in three queries, independent of the number of exercises:
  /// visible exercises with categories, the latest finished entry id per
  /// exercise (an index seek each), and those entries' sets.
  Future<List<ExerciseSummary>> _loadSummaries({required bool hidden}) async {
    final rows = await (_db.select(_t).join([
      leftOuterJoin(_db.categories, _db.categories.id.equalsExp(_t.categoryId)),
    ])..where(_t.hidden.equals(hidden))).get();

    final latest = await _db
        .customSelect(
          '''
          SELECT x.id AS exercise_id,
            (SELECT e.id FROM entries e
              WHERE e.exercise_id = x.id AND e.status = 'finished'
              ORDER BY e.performed_at DESC, e.id DESC LIMIT 1) AS entry_id
          FROM exercises x WHERE x.hidden = ?
          ''',
          variables: [Variable.withBool(hidden)],
          readsFrom: {_t, _db.entries},
        )
        .get();
    final entryIdByExercise = {
      for (final r in latest)
        if (r.readNullable<String>('entry_id') != null)
          r.read<String>('exercise_id'): r.read<String>('entry_id'),
    };

    final entryIds = entryIdByExercise.values.toList();
    final entries = {
      for (final e in await selectInChunks(
        entryIds,
        (chunk) =>
            (_db.select(_db.entries)..where((e) => e.id.isIn(chunk))).get(),
      ))
        e.id: e,
    };
    final setsByEntry = await loadSetsByEntry(_db, entryIds);

    final summaries = <ExerciseSummary>[];
    for (final r in rows) {
      final exercise = r.readTable(_t).toModel();
      final categoryRow = r.readTableOrNull(_db.categories);
      final entry = entries[entryIdByExercise[exercise.id]];
      final sets = entry == null ? null : setsByEntry[entry.id];
      summaries.add(
        ExerciseSummary(
          exercise: exercise,
          category: categoryRow == null || categoryRow.hidden
              ? null
              : categoryRow.toModel(),
          lastCompleted: entry == null
              ? null
              : ZonedInstant(entry.performedAt, entry.utcOffsetMinutes),
          topSet: sets == null
              ? null
              : topSet([for (final s in sets) s.data], exercise.type),
        ),
      );
    }
    // Visible list: EX-8 order. Hidden list: alphabetical.
    summaries.sort(hidden ? _compareByName : _compareSummaries);
    return summaries;
  }

  static int _compareByName(ExerciseSummary a, ExerciseSummary b) =>
      NameRules.key(a.exercise.name).compareTo(NameRules.key(b.exercise.name));

  /// EX-8: most recent first; never-logged last, by name.
  static int _compareSummaries(ExerciseSummary a, ExerciseSummary b) {
    final la = a.lastCompleted;
    final lb = b.lastCompleted;
    if (la != null && lb != null) {
      final byTime = lb.utcMillis.compareTo(la.utcMillis);
      if (byTime != 0) return byTime;
    } else if (la != null) {
      return -1;
    } else if (lb != null) {
      return 1;
    }
    return NameRules.key(
      a.exercise.name,
    ).compareTo(NameRules.key(b.exercise.name));
  }

  @override
  Stream<List<Exercise>> watchHidden() {
    final q = _db.select(_t)
      ..where((x) => x.hidden.equals(true))
      ..orderBy([(x) => OrderingTerm.asc(x.nameKey)]);
    return _db.watchTables([
      _t,
    ], () async => [for (final r in await q.get()) r.toModel()]);
  }

  @override
  Stream<Exercise?> watchById(String id) =>
      _db.watchTables([_t], () => byId(id));

  @override
  Future<Exercise?> byId(String id) async => (await (_db.select(
    _t,
  )..where((x) => x.id.equals(id))).getSingleOrNull())?.toModel();

  Future<String> _checkName(String raw, {String? exceptId}) async {
    final error = NameRules.validate(
      raw,
      maxLength: NameRules.exerciseMaxLength,
    );
    if (error != null) throw InvalidNameException(error);
    final clash =
        await (_db.select(_t)..where(
              (x) =>
                  x.nameKey.equals(NameRules.key(raw)) &
                  (exceptId == null
                      ? const Constant(true)
                      : x.id.equals(exceptId).not()),
            ))
            .getSingleOrNull();
    if (clash != null) {
      throw DuplicateNameException(clashesWithHidden: clash.hidden);
    }
    return NameRules.normalize(raw);
  }

  Future<void> _checkCategory(String? categoryId) async {
    if (categoryId == null) return;
    final exists = await (_db.select(
      _db.categories,
    )..where((c) => c.id.equals(categoryId))).getSingleOrNull();
    if (exists == null) throw NotFoundException('category', categoryId);
  }

  @override
  Future<Exercise> create({
    required String name,
    ExerciseType type = ExerciseType.repsWeight,
    String? categoryId,
  }) => _db.transaction(() async {
    final normalized = await _checkName(name);
    await _checkCategory(categoryId);
    final row = ExercisesCompanion.insert(
      id: newId(),
      name: normalized,
      nameKey: NameRules.key(normalized),
      type: type,
      categoryId: Value(categoryId),
      createdAt: _clock.now().millisecondsSinceEpoch,
    );
    return (await _db.into(_t).insertReturning(row)).toModel();
  });

  @override
  Future<void> update(
    String id, {
    required String name,
    required String? categoryId,
  }) => _db.transaction(() async {
    final normalized = await _checkName(name, exceptId: id);
    await _checkCategory(categoryId);
    // The type column is deliberately not writable here (EX-3).
    final updated = await (_db.update(_t)..where((x) => x.id.equals(id))).write(
      ExercisesCompanion(
        name: Value(normalized),
        nameKey: Value(NameRules.key(normalized)),
        categoryId: Value(categoryId),
      ),
    );
    if (updated == 0) throw NotFoundException('exercise', id);
  });

  @override
  Future<void> setHidden(String id, {required bool hidden}) async {
    final updated = await (_db.update(_t)..where((x) => x.id.equals(id))).write(
      ExercisesCompanion(hidden: Value(hidden)),
    );
    if (updated == 0) throw NotFoundException('exercise', id);
  }
}
