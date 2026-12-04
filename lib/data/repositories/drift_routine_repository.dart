import 'package:drift/drift.dart';

import '../../core/clock.dart';
import '../../core/ids.dart';
import '../../domain/errors.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories.dart';
import '../../domain/validation/names.dart';
import '../database/app_database.dart';

/// Drift implementation of [RoutineRepository] (schema v2).
class DriftRoutineRepository implements RoutineRepository {
  DriftRoutineRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  $RoutinesTable get _r => _db.routines;
  $RoutineItemsTable get _i => _db.routineItems;

  @override
  Stream<List<Routine>> watchAll() => _db.watchTables([_r, _i], _loadAll);

  Future<List<Routine>> _loadAll() async {
    final rows = await (_db.select(
      _r,
    )..orderBy([(r) => OrderingTerm.asc(r.createdAt)])).get();
    final items = await (_db.select(
      _i,
    )..orderBy([(i) => OrderingTerm.asc(i.position)])).get();
    final byRoutine = <String, List<String>>{};
    final linked = <String, Set<String>>{};
    for (final i in items) {
      (byRoutine[i.routineId] ??= []).add(i.exerciseId);
      if (i.linkedNext) (linked[i.routineId] ??= {}).add(i.exerciseId);
    }
    return [
      for (final r in rows)
        Routine(
          id: r.id,
          name: r.name,
          createdAtMillis: r.createdAt,
          exerciseIds: byRoutine[r.id] ?? const [],
          linkedNext: linked[r.id] ?? const {},
        ),
    ];
  }

  @override
  Future<Routine?> byId(String id) async {
    final all = await _loadAll();
    return all.where((r) => r.id == id).firstOrNull;
  }

  Future<String> _checkName(String raw, {String? exceptId}) async {
    final error = NameRules.validate(
      raw,
      maxLength: NameRules.routineMaxLength,
    );
    if (error != null) throw InvalidNameException(error);
    final clash =
        await (_db.select(_r)..where(
              (r) =>
                  r.nameKey.equals(NameRules.key(raw)) &
                  (exceptId == null
                      ? const Constant(true)
                      : r.id.equals(exceptId).not()),
            ))
            .getSingleOrNull();
    if (clash != null) {
      throw const DuplicateNameException(clashesWithHidden: false);
    }
    return NameRules.normalize(raw);
  }

  Future<void> _checkExercises(List<String> ids) async {
    if (ids.isEmpty) {
      throw const InvalidRoutineException('a routine needs an exercise');
    }
    if (ids.toSet().length != ids.length) {
      throw const InvalidRoutineException('an exercise appears twice');
    }
    final found =
        await (_db.selectOnly(_db.exercises)
              ..addColumns([_db.exercises.id])
              ..where(_db.exercises.id.isIn(ids)))
            .get();
    if (found.length != ids.length) {
      throw NotFoundException('exercise', ids.join(','));
    }
  }

  Future<void> _writeItems(
    String routineId,
    List<String> exerciseIds,
    Set<String> linkedNext,
  ) async {
    await (_db.delete(_i)..where((i) => i.routineId.equals(routineId))).go();
    await _db.batch(
      (b) => b.insertAll(_i, [
        for (var k = 0; k < exerciseIds.length; k++)
          RoutineItemsCompanion.insert(
            id: newId(),
            routineId: routineId,
            position: k + 1,
            exerciseId: exerciseIds[k],
            // A flag on the last item links nothing (SSET-1).
            linkedNext: Value(
              k + 1 < exerciseIds.length &&
                  linkedNext.contains(exerciseIds[k]),
            ),
          ),
      ]),
    );
  }

  @override
  Future<Routine> create({
    required String name,
    required List<String> exerciseIds,
    Set<String> linkedNext = const {},
  }) => _db.transaction(() async {
    final normalized = await _checkName(name);
    await _checkExercises(exerciseIds);
    final id = newId();
    final createdAt = _clock.now().millisecondsSinceEpoch;
    await _db
        .into(_r)
        .insert(
          RoutinesCompanion.insert(
            id: id,
            name: normalized,
            nameKey: NameRules.key(normalized),
            createdAt: createdAt,
          ),
        );
    await _writeItems(id, exerciseIds, linkedNext);
    return Routine(
      id: id,
      name: normalized,
      createdAtMillis: createdAt,
      exerciseIds: List.unmodifiable(exerciseIds),
      linkedNext: {
        for (var k = 0; k + 1 < exerciseIds.length; k++)
          if (linkedNext.contains(exerciseIds[k])) exerciseIds[k],
      },
    );
  });

  @override
  Future<void> update(
    String id, {
    required String name,
    required List<String> exerciseIds,
    Set<String> linkedNext = const {},
  }) => _db.transaction(() async {
    final normalized = await _checkName(name, exceptId: id);
    await _checkExercises(exerciseIds);
    final updated = await (_db.update(_r)..where((r) => r.id.equals(id))).write(
      RoutinesCompanion(
        name: Value(normalized),
        nameKey: Value(NameRules.key(normalized)),
      ),
    );
    if (updated == 0) throw NotFoundException('routine', id);
    await _writeItems(id, exerciseIds, linkedNext);
  });

  @override
  Future<void> delete(String id) async {
    await (_db.delete(_r)..where((r) => r.id.equals(id))).go();
  }
}
