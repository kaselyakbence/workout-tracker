import 'package:drift/drift.dart';

import '../../core/ids.dart';
import '../../core/time.dart';
import '../../domain/errors.dart';
import '../../domain/models/models.dart';
import '../../domain/rating.dart';
import '../../domain/repositories.dart';
import '../database/app_database.dart';
import '../mappers.dart';

/// Drift implementation of [RoutineCompletionRepository].
final class DriftRoutineCompletionRepository
    implements RoutineCompletionRepository {
  DriftRoutineCompletionRepository(this._db);

  final AppDatabase _db;

  $RoutineCompletionsTable get _c => _db.routineCompletions;

  @override
  Future<RoutineCompletion> add({
    required String? routineId,
    required String routineName,
    required int startedAtMillis,
    required ZonedInstant finishedAt,
    String? runId,
  }) async {
    final row = await _db
        .into(_c)
        .insertReturning(
          RoutineCompletionsCompanion.insert(
            id: newId(),
            routineId: Value(routineId),
            routineName: routineName,
            startedAt: startedAtMillis,
            finishedAt: finishedAt.utcMillis,
            utcOffsetMinutes: finishedAt.offsetMinutes,
            runId: Value(runId),
          ),
        );
    return row.toModel();
  }

  @override
  Stream<RoutineCompletion?> watchById(String id) =>
      _db.watchTables([_c], () async {
        final row = await (_db.select(
          _c,
        )..where((c) => c.id.equals(id))).getSingleOrNull();
        return row?.toModel();
      });

  @override
  Future<void> rate(
    String id, {
    required int? rating,
    required String? note,
  }) async {
    RatingRules.check(rating);
    final changed = await (_db.update(_c)..where((c) => c.id.equals(id))).write(
      RoutineCompletionsCompanion(
        rating: Value(rating),
        note: Value(RatingRules.note(note)),
      ),
    );
    if (changed == 0) throw NotFoundException('completion', id);
  }
}
