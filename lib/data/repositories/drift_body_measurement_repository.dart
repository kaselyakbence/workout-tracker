import 'package:drift/drift.dart';

import '../../core/ids.dart';
import '../../core/time.dart';
import '../../domain/errors.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories.dart';
import '../../domain/validation/set_rules.dart';
import '../database/app_database.dart';
import '../mappers.dart';
import 'query_helpers.dart';

final class DriftBodyMeasurementRepository
    implements BodyMeasurementRepository {
  DriftBodyMeasurementRepository(this._db);

  final AppDatabase _db;

  $BodyMeasurementsTable get _m => _db.bodyMeasurements;
  $BodyMeasurementValuesTable get _v => _db.bodyMeasurementValues;

  Future<List<BodyMeasurement>> _withValues(
    List<BodyMeasurementRow> rows,
  ) async {
    final ids = [for (final r in rows) r.id];
    final values = await selectInChunks(
      ids,
      (chunk) =>
          (_db.select(_v)..where((v) => v.measurementId.isIn(chunk))).get(),
    );
    final byMeasurement = <String, List<MeasurementValue>>{};
    for (final v in values) {
      (byMeasurement[v.measurementId] ??= []).add(v.toModel());
    }
    return [
      for (final r in rows)
        BodyMeasurement(
          id: r.id,
          measuredAt: ZonedInstant(r.measuredAt, r.utcOffsetMinutes),
          weightKg: r.weightKg,
          bodyFatPercent: r.bodyFatPercent,
          notes: r.notes,
          values: byMeasurement[r.id] ?? const [],
        ),
    ];
  }

  SimpleSelectStatement<$BodyMeasurementsTable, BodyMeasurementRow>
  _newestFirst() => _db.select(_m)
    ..orderBy([
      (m) => OrderingTerm.desc(m.measuredAt),
      (m) => OrderingTerm.desc(m.id),
    ]);

  @override
  Stream<List<BodyMeasurement>> watchAll() => _db.watchTables([
    _m,
    _v,
  ], () async => _withValues(await _newestFirst().get()));

  @override
  Future<BodyMeasurement?> latest() async {
    final row = await (_newestFirst()..limit(1)).getSingleOrNull();
    return row == null ? null : (await _withValues([row])).single;
  }

  @override
  Future<BodyMeasurement?> byId(String id) async {
    final row = await (_db.select(
      _m,
    )..where((m) => m.id.equals(id))).getSingleOrNull();
    return row == null ? null : (await _withValues([row])).single;
  }

  BodyMeasurementsCompanion _companion(String id, BodyMeasurementInput i) {
    final notes = i.notes?.trim();
    return BodyMeasurementsCompanion.insert(
      id: id,
      measuredAt: i.measuredAt.utcMillis,
      utcOffsetMinutes: i.measuredAt.offsetMinutes,
      weightKg: i.weightKg,
      bodyFatPercent: Value(i.bodyFatPercent),
      notes: Value(notes == null || notes.isEmpty ? null : notes),
    );
  }

  Future<void> _insertValues(
    String id,
    List<MeasurementValue> values,
  ) => _db.batch((b) {
    b.insertAll(_v, [
      for (final v in values)
        BodyMeasurementValuesCompanion.insert(
          id: newId(),
          measurementId: id,
          kind: v.kind,
          name: Value(v.kind == MeasurementKind.custom ? v.name?.trim() : null),
          unit: Value(v.kind == MeasurementKind.custom ? v.unit?.trim() : null),
          value: v.value,
        ),
    ]);
  });

  @override
  Future<BodyMeasurement> add(BodyMeasurementInput input) async {
    MeasurementRules.check(input);
    final id = newId();
    await _db.transaction(() async {
      await _db.into(_m).insert(_companion(id, input));
      await _insertValues(id, input.values);
    });
    return (await byId(id))!;
  }

  @override
  Future<void> update(String id, BodyMeasurementInput input) async {
    MeasurementRules.check(input);
    await _db.transaction(() async {
      final updated = await (_db.update(
        _m,
      )..where((m) => m.id.equals(id))).write(_companion(id, input));
      if (updated == 0) throw NotFoundException('measurement', id);
      await (_db.delete(_v)..where((v) => v.measurementId.equals(id))).go();
      await _insertValues(id, input.values);
    });
  }

  @override
  Future<void> delete(String id) async {
    final deleted = await (_db.delete(_m)..where((m) => m.id.equals(id))).go();
    if (deleted == 0) throw NotFoundException('measurement', id);
  }
}
