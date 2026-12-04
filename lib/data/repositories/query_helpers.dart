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

/// Cardio intervals of [entryIds] (schema v6, INT-1): entry id to its
/// intervals in position order. A session without any is absent (INT-12).
Future<Map<String, List<CardioInterval>>> loadCardioIntervalsByEntry(
  AppDatabase db,
  List<String> entryIds,
) async {
  final rows = await selectInChunks(
    entryIds,
    (chunk) =>
        (db.select(db.cardioSessionIntervals)
              ..where((i) => i.entryId.isIn(chunk))
              ..orderBy([
                (i) => OrderingTerm.asc(i.entryId),
                (i) => OrderingTerm.asc(i.position),
              ]))
            .get(),
  );
  if (rows.isEmpty) return const {};
  final values = await selectInChunks(
    [for (final r in rows) r.id],
    (chunk) => (db.select(
      db.cardioIntervalValues,
    )..where((v) => v.intervalId.isIn(chunk))).get(),
  );
  final valuesById = <String, Map<String, double>>{};
  for (final v in values) {
    (valuesById[v.intervalId] ??= {})[v.fieldId] = v.value;
  }
  final map = <String, List<CardioInterval>>{};
  for (final r in rows) {
    (map[r.entryId] ??= []).add(
      CardioInterval(
        durationSeconds: r.durationSeconds,
        values: valuesById[r.id] ?? const {},
      ),
    );
  }
  return map;
}

/// Replaces the intervals of [entryId] with [intervals] (schema v6);
/// runs inside the caller's transaction.
Future<void> writeCardioIntervals(
  AppDatabase db,
  String entryId,
  List<CardioInterval> intervals,
  String Function() newId,
) async {
  await (db.delete(
    db.cardioSessionIntervals,
  )..where((i) => i.entryId.equals(entryId))).go();
  if (intervals.isEmpty) return;
  final ids = [for (final _ in intervals) newId()];
  await db.batch((b) {
    b.insertAll(db.cardioSessionIntervals, [
      for (var i = 0; i < intervals.length; i++)
        CardioSessionIntervalsCompanion.insert(
          id: ids[i],
          entryId: entryId,
          position: i + 1,
          durationSeconds: intervals[i].durationSeconds,
        ),
    ]);
    b.insertAll(db.cardioIntervalValues, [
      for (var i = 0; i < intervals.length; i++)
        for (final v in intervals[i].values.entries)
          CardioIntervalValuesCompanion.insert(
            intervalId: ids[i],
            fieldId: v.key,
            value: v.value,
          ),
    ]);
  });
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
