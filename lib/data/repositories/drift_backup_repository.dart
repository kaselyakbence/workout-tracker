import 'package:drift/drift.dart';

import '../../core/ids.dart';
import '../../core/time.dart';
import '../../domain/backup/backup_codec.dart';
import '../../domain/backup/import_plan.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories.dart';
import '../../domain/settings/app_settings.dart';
import '../../domain/validation/names.dart';
import '../database/app_database.dart';
import '../mappers.dart';
import 'query_helpers.dart';

/// Drift implementation of [BackupRepository].
class DriftBackupRepository implements BackupRepository {
  DriftBackupRepository(this._db);

  final AppDatabase _db;

  @override
  Future<BackupData> exportData({
    required AppSettings settings,
    required ZonedInstant exportedAt,
  }) => _db.transaction(() async {
    final categories = await (_db.select(
      _db.categories,
    )..orderBy([(c) => OrderingTerm.asc(c.createdAt)])).get();
    final exercises = await (_db.select(
      _db.exercises,
    )..orderBy([(x) => OrderingTerm.asc(x.createdAt)])).get();
    final entries =
        await (_db.select(_db.entries)
              ..where((e) => e.status.equalsValue(EntryStatus.finished))
              ..orderBy([
                (e) => OrderingTerm.asc(e.performedAt),
                (e) => OrderingTerm.asc(e.id),
              ]))
            .get();
    final sets =
        await (_db.select(_db.workoutSets)..orderBy([
              (s) => OrderingTerm.asc(s.entryId),
              (s) => OrderingTerm.asc(s.position),
            ]))
            .get();
    final setsByEntry = <String, List<SetData>>{};
    for (final s in sets) {
      setsByEntry.putIfAbsent(s.entryId, () => []).add(s.toModel().data);
    }
    final cardioIds = [
      for (final e in entries)
        if (e.durationSeconds != null) e.id,
    ];
    final valuesByEntry = await loadCardioValuesByEntry(_db, cardioIds);
    final intervalsByEntry = await loadCardioIntervalsByEntry(_db, cardioIds);
    final fields = await (_db.select(
      _db.cardioFields,
    )..orderBy([(f) => OrderingTerm.asc(f.position)])).get();
    final completions = await (_db.select(
      _db.routineCompletions,
    )..orderBy([(c) => OrderingTerm.asc(c.finishedAt)])).get();
    final routines = await (_db.select(
      _db.routines,
    )..orderBy([(r) => OrderingTerm.asc(r.createdAt)])).get();
    final routineItems = await (_db.select(
      _db.routineItems,
    )..orderBy([(i) => OrderingTerm.asc(i.position)])).get();
    final itemsByRoutine = <String, List<String>>{};
    final linksByRoutine = <String, Set<String>>{};
    for (final i in routineItems) {
      (itemsByRoutine[i.routineId] ??= []).add(i.exerciseId);
      if (i.linkedNext) (linksByRoutine[i.routineId] ??= {}).add(i.exerciseId);
    }
    final measurements = await (_db.select(
      _db.bodyMeasurements,
    )..orderBy([(m) => OrderingTerm.asc(m.measuredAt)])).get();
    final values = await _db.select(_db.bodyMeasurementValues).get();
    final valuesByMeasurement = <String, List<MeasurementValue>>{};
    for (final v in values) {
      valuesByMeasurement
          .putIfAbsent(v.measurementId, () => [])
          .add(
            MeasurementValue(
              kind: v.kind,
              value: v.value,
              name: v.name,
              unit: v.unit,
            ),
          );
    }
    return BackupData(
      settings: settings,
      exportedAt: exportedAt,
      categories: [
        for (final c in categories)
          Category(
            id: c.id,
            name: c.name,
            hidden: c.hidden,
            createdAtMillis: c.createdAt,
          ),
      ],
      exercises: [for (final x in exercises) x.toModel()],
      entries: [
        for (final e in entries)
          BackupEntry(
            id: e.id,
            exerciseId: e.exerciseId,
            performedAt: ZonedInstant(e.performedAt, e.utcOffsetMinutes),
            // finished_at has no offset of its own: use the entry's.
            finishedAt: ZonedInstant(
              e.finishedAt ?? e.performedAt,
              e.utcOffsetMinutes,
            ),
            notes: e.notes,
            sets: setsByEntry[e.id] ?? const [],
            durationSeconds: e.durationSeconds,
            values: valuesByEntry[e.id] ?? const {},
            runId: e.runId,
            intervals: intervalsByEntry[e.id] ?? const [],
            supersetKey: e.supersetKey,
          ),
      ],
      cardioFields: [for (final f in fields) f.toModel()],
      routineCompletions: [for (final c in completions) c.toModel()],
      routines: [
        for (final r in routines)
          Routine(
            id: r.id,
            name: r.name,
            createdAtMillis: r.createdAt,
            exerciseIds: itemsByRoutine[r.id] ?? const [],
            linkedNext: linksByRoutine[r.id] ?? const {},
          ),
      ],
      bodyMeasurements: [
        for (final m in measurements)
          BodyMeasurement(
            id: m.id,
            measuredAt: ZonedInstant(m.measuredAt, m.utcOffsetMinutes),
            weightKg: m.weightKg,
            bodyFatPercent: m.bodyFatPercent,
            notes: m.notes,
            values: valuesByMeasurement[m.id] ?? const [],
          ),
      ],
    );
  });

  @override
  Future<ExistingData> existing() => _db.transaction(() async {
    final categories = await _db.select(_db.categories).get();
    final exercises = await _db.select(_db.exercises).get();
    final entryIds = await (_db.selectOnly(
      _db.entries,
    )..addColumns([_db.entries.id])).map((r) => r.read(_db.entries.id)!).get();
    final measurementIds =
        await (_db.selectOnly(_db.bodyMeasurements)
              ..addColumns([_db.bodyMeasurements.id]))
            .map((r) => r.read(_db.bodyMeasurements.id)!)
            .get();
    final routines = await _db.select(_db.routines).get();
    final fields = await _db.select(_db.cardioFields).get();
    final completionIds =
        await (_db.selectOnly(_db.routineCompletions)
              ..addColumns([_db.routineCompletions.id]))
            .map((r) => r.read(_db.routineCompletions.id)!)
            .get();
    return ExistingData(
      categories: [for (final c in categories) (id: c.id, name: c.name)],
      exercises: [
        for (final x in exercises) (id: x.id, name: x.name, type: x.type),
      ],
      entryIds: entryIds.toSet(),
      measurementIds: measurementIds.toSet(),
      routines: [for (final r in routines) (id: r.id, name: r.name)],
      cardioFields: [
        for (final f in fields)
          (
            id: f.id,
            exerciseId: f.exerciseId,
            preset: f.presetKey,
            name: f.name,
            position: f.position,
          ),
      ],
      completionIds: completionIds.toSet(),
    );
  });

  @override
  Future<void> apply(ImportPlan plan) => _db.transaction(() async {
    await _db.batch((b) {
      b.insertAll(_db.categories, [
        for (final c in plan.categories)
          CategoriesCompanion.insert(
            id: c.id,
            name: c.name,
            nameKey: NameRules.key(c.name),
            hidden: Value(c.hidden),
            createdAt: c.createdAtMillis,
          ),
      ]);
      b.insertAll(_db.exercises, [
        for (final x in plan.exercises)
          ExercisesCompanion.insert(
            id: x.id,
            name: x.name,
            nameKey: NameRules.key(x.name),
            type: x.type,
            categoryId: Value(x.categoryId),
            hidden: Value(x.hidden),
            createdAt: x.createdAtMillis,
            restSecondsV4: Value(x.restSeconds),
            weightUnit: Value(x.weightUnit),
            useWeight: Value(x.useWeight),
            timeGoalSeconds: Value(x.timeGoalSeconds),
          ),
      ]);
      b.insertAll(_db.cardioFields, [
        for (final f in plan.cardioFields)
          CardioFieldsCompanion.insert(
            id: f.id,
            exerciseId: f.exerciseId,
            kind: f.kind,
            presetKey: Value(f.preset),
            name: Value(f.name),
            nameKey: Value(f.name == null ? null : NameRules.key(f.name!)),
            unit: Value(f.unit),
            step: Value(f.step),
            position: f.position,
            hidden: Value(f.hidden),
            scope: Value(f.isCustom ? f.scope : null),
          ),
      ]);
      b.insertAll(_db.entries, [
        for (final e in plan.entries)
          EntriesCompanion.insert(
            id: e.id,
            exerciseId: e.exerciseId,
            status: EntryStatus.finished,
            performedAt: e.performedAt.utcMillis,
            utcOffsetMinutes: e.performedAt.offsetMinutes,
            notes: Value(_notes(e.notes)),
            createdAt: e.finishedAt.utcMillis,
            finishedAt: Value(e.finishedAt.utcMillis),
            durationSeconds: Value(e.durationSeconds),
            runId: Value(e.runId),
            supersetKey: Value(e.supersetKey),
          ),
      ]);
      b.insertAll(_db.workoutSets, [
        for (final e in plan.entries)
          for (var i = 0; i < e.sets.length; i++)
            WorkoutSetsCompanion.insert(
              id: newId(),
              entryId: e.id,
              position: i + 1,
              reps: Value(setColumns(e.sets[i]).reps),
              weightKg: Value(e.sets[i].weightKg),
              durationSeconds: Value(e.sets[i].durationSeconds),
            ),
      ]);
      b.insertAll(_db.cardioValues, [
        for (final e in plan.entries)
          for (final v in e.values.entries)
            CardioValuesCompanion.insert(
              entryId: e.id,
              fieldId: v.key,
              value: v.value,
            ),
      ]);
      b.insertAll(_db.routines, [
        for (final r in plan.routines)
          RoutinesCompanion.insert(
            id: r.id,
            name: r.name,
            nameKey: NameRules.key(r.name),
            createdAt: r.createdAtMillis,
          ),
      ]);
      b.insertAll(_db.routineItems, [
        for (final r in plan.routines)
          for (var i = 0; i < r.exerciseIds.length; i++)
            RoutineItemsCompanion.insert(
              id: newId(),
              routineId: r.id,
              position: i + 1,
              exerciseId: r.exerciseIds[i],
              linkedNext: Value(
                i + 1 < r.exerciseIds.length &&
                    r.linkedNext.contains(r.exerciseIds[i]),
              ),
            ),
      ]);
      b.insertAll(_db.routineCompletions, [
        for (final c in plan.completions)
          RoutineCompletionsCompanion.insert(
            id: c.id,
            routineId: Value(c.routineId),
            routineName: c.routineName,
            startedAt: c.startedAtMillis,
            finishedAt: c.finishedAt.utcMillis,
            utcOffsetMinutes: c.finishedAt.offsetMinutes,
            runId: Value(c.runId),
            rating: Value(c.rating),
            note: Value(c.note),
          ),
      ]);
      b.insertAll(_db.bodyMeasurements, [
        for (final m in plan.measurements)
          BodyMeasurementsCompanion.insert(
            id: m.id,
            measuredAt: m.measuredAt.utcMillis,
            utcOffsetMinutes: m.measuredAt.offsetMinutes,
            weightKg: m.weightKg,
            bodyFatPercent: Value(m.bodyFatPercent),
            notes: Value(_notes(m.notes)),
          ),
      ]);
      b.insertAll(_db.bodyMeasurementValues, [
        for (final m in plan.measurements)
          for (final v in m.values)
            BodyMeasurementValuesCompanion.insert(
              id: newId(),
              measurementId: m.id,
              kind: v.kind,
              name: Value(v.name),
              unit: Value(v.unit),
              value: v.value,
            ),
      ]);
    });
    // Cardio intervals (version 6, INT-1), after their entries.
    for (final e in plan.entries) {
      if (e.intervals.isNotEmpty) {
        await writeCardioIntervals(_db, e.id, e.intervals, newId);
      }
    }
  });

  static String? _notes(String? notes) {
    final t = notes?.trim();
    return t == null || t.isEmpty ? null : t;
  }
}
