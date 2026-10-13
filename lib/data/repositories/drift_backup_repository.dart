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
      setsByEntry
          .putIfAbsent(s.entryId, () => [])
          .add(SetData(reps: s.reps, weightKg: s.weightKg));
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
      exercises: [
        for (final x in exercises)
          Exercise(
            id: x.id,
            name: x.name,
            type: x.type,
            categoryId: x.categoryId,
            hidden: x.hidden,
            createdAtMillis: x.createdAt,
          ),
      ],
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
    return ExistingData(
      categories: [for (final c in categories) (id: c.id, name: c.name)],
      exercises: [
        for (final x in exercises) (id: x.id, name: x.name, type: x.type),
      ],
      entryIds: entryIds.toSet(),
      measurementIds: measurementIds.toSet(),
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
          ),
      ]);
      b.insertAll(_db.workoutSets, [
        for (final e in plan.entries)
          for (var i = 0; i < e.sets.length; i++)
            WorkoutSetsCompanion.insert(
              id: newId(),
              entryId: e.id,
              position: i + 1,
              reps: e.sets[i].reps,
              weightKg: Value(e.sets[i].weightKg),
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
  });

  static String? _notes(String? notes) {
    final t = notes?.trim();
    return t == null || t.isEmpty ? null : t;
  }
}
