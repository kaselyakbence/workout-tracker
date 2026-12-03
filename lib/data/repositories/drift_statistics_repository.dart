import 'package:drift/drift.dart';

import '../../core/time.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories.dart';
import '../../domain/statistics.dart';
import '../../domain/streaks.dart';
import '../database/app_database.dart';
import 'query_helpers.dart';

final class DriftStatisticsRepository implements StatisticsRepository {
  DriftStatisticsRepository(this._db);

  final AppDatabase _db;

  $EntriesTable get _e => _db.entries;

  @override
  Future<List<EntryInstant>> finishedInstants() async {
    final q = _db.selectOnly(_e)
      ..addColumns([_e.id, _e.performedAt, _e.utcOffsetMinutes, _e.runId])
      ..where(_e.status.equalsValue(EntryStatus.finished))
      ..orderBy([OrderingTerm.asc(_e.performedAt)]);
    return [
      for (final r in await q.get())
        (
          id: r.read(_e.id)!,
          at: ZonedInstant(
            r.read(_e.performedAt)!,
            r.read(_e.utcOffsetMinutes)!,
          ),
          runId: r.read(_e.runId),
        ),
    ];
  }

  @override
  Stream<List<EntryInstant>> watchFinishedInstants() =>
      _db.watchTables([_e], finishedInstants);

  @override
  Stream<WindowStats> watchWindow(LocalDate from, LocalDate to) =>
      _db.watchTables([
        _e,
        _db.workoutSets,
        _db.exercises,
        _db.categories,
      ], () => _window(from, to));

  Future<WindowStats> _window(LocalDate from, LocalDate to) async {
    final s = _db.workoutSets;
    final x = _db.exercises;
    final c = _db.categories;
    final inRange = finishedInLocalRange(_e, from, to);

    final setCount = s.id.count();
    final reps = s.reps.sum();
    final volume = (s.reps.cast<double>() * s.weightKg).sum();
    final totals =
        await (_db.selectOnly(s).join([
                innerJoin(_e, _e.id.equalsExp(s.entryId), useColumns: false),
              ])
              ..addColumns([setCount, reps, volume])
              ..where(inRange))
            .getSingle();

    final perExercise = _e.id.count();
    final exercises =
        await (_db.selectOnly(_e).join([
                innerJoin(x, x.id.equalsExp(_e.exerciseId), useColumns: false),
              ])
              ..addColumns([x.name, perExercise])
              ..where(inRange)
              ..groupBy([x.id]))
            .get();

    final categories =
        await (_db.selectOnly(_e).join([
                innerJoin(x, x.id.equalsExp(_e.exerciseId), useColumns: false),
                innerJoin(c, c.id.equalsExp(x.categoryId), useColumns: false),
              ])
              ..addColumns([c.name, perExercise])
              ..where(inRange)
              ..groupBy([c.id]))
            .get();

    return (
      sets: totals.read(setCount) ?? 0,
      reps: totals.read(reps) ?? 0,
      volumeKg: totals.read(volume) ?? 0,
      exercises: [
        for (final r in exercises)
          (name: r.read(x.name)!, count: r.read(perExercise)!),
      ],
      categories: [
        for (final r in categories)
          (name: r.read(c.name)!, count: r.read(perExercise)!),
      ],
    );
  }
}
