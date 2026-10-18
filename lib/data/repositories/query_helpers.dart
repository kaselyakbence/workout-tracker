import 'package:drift/drift.dart';

import '../../core/time.dart';
import '../../domain/models/models.dart';
import '../../domain/validation/cardio_rules.dart';
import '../database/app_database.dart';
import '../mappers.dart';

/// SQLite limits bound variables per statement; stay well below it.
const _chunkSize = 500;

/// Runs [query] for [ids] in chunks and concatenates the results.
Future<List<T>> selectInChunks<T>(
  List<String> ids,
  Future<List<T>> Function(List<String> chunk) query,
) async {
  final out = <T>[];
  for (var i = 0; i < ids.length; i += _chunkSize) {
    final end = i + _chunkSize < ids.length ? i + _chunkSize : ids.length;
    out.addAll(await query(ids.sublist(i, end)));
  }
  return out;
}

/// Sets of [entryIds], grouped by entry and ordered by position.
Future<Map<String, List<WorkoutSet>>> loadSetsByEntry(
  AppDatabase db,
  List<String> entryIds,
) async {
  final rows = await selectInChunks(
    entryIds,
    (chunk) =>
        (db.select(db.workoutSets)
              ..where((s) => s.entryId.isIn(chunk))
              ..orderBy([
                (s) => OrderingTerm.asc(s.entryId),
                (s) => OrderingTerm.asc(s.position),
              ]))
            .get(),
  );
  final map = <String, List<WorkoutSet>>{};
  for (final r in rows) {
    (map[r.entryId] ??= []).add(r.toModel());
  }
  return map;
}

/// Cardio values of [entryIds] (schema v3): entry id to field id to value.
Future<Map<String, Map<String, double>>> loadCardioValuesByEntry(
  AppDatabase db,
  List<String> entryIds,
) async {
  final rows = await selectInChunks(
    entryIds,
    (chunk) =>
        (db.select(db.cardioValues)..where((v) => v.entryId.isIn(chunk))).get(),
  );
  final map = <String, Map<String, double>>{};
  for (final r in rows) {
    (map[r.entryId] ??= {})[r.fieldId] = r.value;
  }
  return map;
}

/// Cardio fields of [exerciseIds], hidden included, grouped by exercise in
/// display order (`CardioFieldOrder`).
Future<Map<String, List<CardioField>>> loadCardioFieldsByExercise(
  AppDatabase db,
  List<String> exerciseIds,
) async {
  final rows = await selectInChunks(
    exerciseIds,
    (chunk) => (db.select(
      db.cardioFields,
    )..where((f) => f.exerciseId.isIn(chunk))).get(),
  );
  final map = <String, List<CardioField>>{};
  for (final r in rows) {
    (map[r.exerciseId] ??= []).add(r.toModel());
  }
  return {for (final e in map.entries) e.key: CardioFieldOrder.sorted(e.value)};
}

/// Wall-clock milliseconds of an entry (`performed_at + offset`), used to
/// filter by local date (TIME-3).
Expression<int> entryWallMillis($EntriesTable e) =>
    e.performedAt + e.utcOffsetMinutes * const Constant(60000);

/// UTC offsets never exceed ±14 h; a wider margin lets the
/// `(status, performed_at)` index pre-filter before the exact wall-clock
/// test.
const offsetMarginMillis = 18 * 60 * 60 * 1000;

/// A `where` clause for finished entries whose local date is in
/// `[from, to]`.
Expression<bool> finishedInLocalRange(
  $EntriesTable e,
  LocalDate from,
  LocalDate to,
) {
  final start = from.wallStartMillis;
  final end = to.addDays(1).wallStartMillis;
  final wall = entryWallMillis(e);
  return e.status.equalsValue(EntryStatus.finished) &
      e.performedAt.isBiggerOrEqualValue(start - offsetMarginMillis) &
      e.performedAt.isSmallerThanValue(end + offsetMarginMillis) &
      wall.isBiggerOrEqualValue(start) &
      wall.isSmallerThanValue(end);
}
