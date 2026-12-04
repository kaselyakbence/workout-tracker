import 'package:drift/drift.dart';

import '../../core/ids.dart';
import '../../domain/cardio.dart';
import '../../domain/errors.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories.dart';
import '../../domain/validation/cardio_rules.dart';
import '../../domain/validation/exercise_rules.dart';
import '../../domain/validation/names.dart';
import '../database/app_database.dart';
import '../mappers.dart';

/// Inserts [specs] as the new activity [exerciseId]'s fields (CARDIO-4):
/// presets in catalog order (each once), then custom fields in the given
/// order. Runs inside the caller's transaction.
Future<void> insertCardioFields(
  AppDatabase db,
  String exerciseId,
  List<CardioFieldSpec> specs,
) async {
  final presets = {
    for (final s in specs)
      if (s.preset != null) s.preset!,
  }.toList()..sort((a, b) => a.index.compareTo(b.index));
  final taken = <String>{};
  final customs = <CardioFieldSpec>[];
  for (final s in specs.where((s) => s.preset == null)) {
    final checked = CardioRules.custom(
      name: s.name ?? '',
      unit: s.unit,
      step: s.step ?? 0,
      takenNameKeys: taken,
      scope: s.scope ?? CardioScope.interval,
    );
    taken.add(NameRules.key(checked.name!));
    customs.add(checked);
  }
  var position = 0;
  await db.batch((b) {
    b.insertAll(db.cardioFields, [
      for (final p in presets)
        CardioFieldsCompanion.insert(
          id: newId(),
          exerciseId: exerciseId,
          kind: CardioFieldKind.preset,
          presetKey: Value(p),
          position: ++position,
        ),
      for (final c in customs)
        CardioFieldsCompanion.insert(
          id: newId(),
          exerciseId: exerciseId,
          kind: CardioFieldKind.custom,
          name: Value(c.name),
          nameKey: Value(NameRules.key(c.name!)),
          unit: Value(c.unit),
          step: Value(c.step),
          position: ++position,
          scope: Value(c.scope),
        ),
    ]);
  });
}

/// Drift implementation of [CardioFieldRepository].
final class DriftCardioFieldRepository implements CardioFieldRepository {
  DriftCardioFieldRepository(this._db);

  final AppDatabase _db;

  $CardioFieldsTable get _f => _db.cardioFields;

  @override
  Stream<List<CardioField>> watchFields(String exerciseId) =>
      _db.watchTables([_f], () => fields(exerciseId));

  @override
  Future<List<CardioField>> fields(String exerciseId) async {
    final rows = await (_db.select(
      _f,
    )..where((f) => f.exerciseId.equals(exerciseId))).get();
    return CardioFieldOrder.sorted([for (final r in rows) r.toModel()]);
  }

  Future<void> _requireCardio(String exerciseId) async {
    final row = await (_db.select(
      _db.exercises,
    )..where((x) => x.id.equals(exerciseId))).getSingleOrNull();
    if (row == null) throw NotFoundException('exercise', exerciseId);
    if (row.type != ExerciseType.cardio) {
      throw const InvalidExerciseSettingsException(
        'only cardio activities have fields',
      );
    }
  }

  Future<int> _nextPosition(String exerciseId) async {
    final max = _f.position.max();
    final last =
        await (_db.selectOnly(_f)
              ..addColumns([max])
              ..where(_f.exerciseId.equals(exerciseId)))
            .map((r) => r.read(max))
            .getSingle();
    return (last ?? 0) + 1;
  }

  Future<CardioFieldRow> _requireField(String fieldId) async {
    final row = await (_db.select(
      _f,
    )..where((f) => f.id.equals(fieldId))).getSingleOrNull();
    if (row == null) throw NotFoundException('cardio field', fieldId);
    return row;
  }

  /// Custom name keys of the activity, except [exceptId]'s.
  Future<Set<String>> _takenNameKeys(
    String exerciseId, {
    String? exceptId,
  }) async {
    final rows =
        await (_db.select(_f)..where(
              (f) =>
                  f.exerciseId.equals(exerciseId) &
                  f.nameKey.isNotNull() &
                  (exceptId == null
                      ? const Constant(true)
                      : f.id.equals(exceptId).not()),
            ))
            .get();
    return {for (final r in rows) r.nameKey!};
  }

  @override
  Future<void> setPresetEnabled(
    String exerciseId,
    CardioPreset preset, {
    required bool enabled,
  }) => _db.transaction(() async {
    await _requireCardio(exerciseId);
    final existing =
        await (_db.select(_f)..where(
              (f) =>
                  f.exerciseId.equals(exerciseId) &
                  f.presetKey.equalsValue(preset),
            ))
            .getSingleOrNull();
    if (existing != null) {
      await (_db.update(_f)..where((f) => f.id.equals(existing.id))).write(
        CardioFieldsCompanion(hidden: Value(!enabled)),
      );
    } else if (enabled) {
      await _db
          .into(_f)
          .insert(
            CardioFieldsCompanion.insert(
              id: newId(),
              exerciseId: exerciseId,
              kind: CardioFieldKind.preset,
              presetKey: Value(preset),
              position: await _nextPosition(exerciseId),
            ),
          );
    }
  });

  @override
  Future<CardioField> addCustom(
    String exerciseId, {
    required String name,
    String? unit,
    required double step,
    CardioScope scope = CardioScope.interval,
  }) => _db.transaction(() async {
    await _requireCardio(exerciseId);
    final spec = CardioRules.custom(
      name: name,
      unit: unit,
      step: step,
      takenNameKeys: await _takenNameKeys(exerciseId),
      scope: scope,
    );
    final row = await _db
        .into(_f)
        .insertReturning(
          CardioFieldsCompanion.insert(
            id: newId(),
            exerciseId: exerciseId,
            kind: CardioFieldKind.custom,
            name: Value(spec.name),
            nameKey: Value(NameRules.key(spec.name!)),
            unit: Value(spec.unit),
            step: Value(spec.step),
            position: await _nextPosition(exerciseId),
            scope: Value(spec.scope),
          ),
        );
    return row.toModel();
  });

  @override
  Future<void> updateCustom(
    String fieldId, {
    required String name,
    String? unit,
    required double step,
    CardioScope? scope,
  }) => _db.transaction(() async {
    final field = await _requireField(fieldId);
    if (field.kind != CardioFieldKind.custom) {
      throw const InvalidCardioFieldException('kind');
    }
    final spec = CardioRules.custom(
      name: name,
      unit: unit,
      step: step,
      takenNameKeys: await _takenNameKeys(field.exerciseId, exceptId: fieldId),
    );
    await (_db.update(_f)..where((f) => f.id.equals(fieldId))).write(
      CardioFieldsCompanion(
        name: Value(spec.name),
        nameKey: Value(NameRules.key(spec.name!)),
        unit: Value(spec.unit),
        step: Value(spec.step),
        scope: scope == null ? const Value.absent() : Value(scope),
      ),
    );
  });

  @override
  Future<void> applyChanges(String exerciseId, List<CardioFieldOp> ops) =>
      _db.transaction(() async {
        await _requireCardio(exerciseId);
        // Release the renamed fields' old names first, so a later op may
        // take one of them; every op then checks against the names as they
        // will be. A custom field's key may not be NULL (the table's CHECK),
        // so each gets a placeholder no typed name can produce (a NUL
        // prefix); its update below replaces it.
        for (final op in ops) {
          if (op is! UpdateCustomField) continue;
          await (_db.update(_f)..where(
                (f) =>
                    f.exerciseId.equals(exerciseId) &
                    f.id.equals(op.fieldId) &
                    f.kind.equalsValue(CardioFieldKind.custom),
              ))
              .write(
                CardioFieldsCompanion(nameKey: Value('\u0000${op.fieldId}')),
              );
        }
        for (final op in ops) {
          switch (op) {
            case SetPresetEnabled(:final preset, :final enabled):
              await setPresetEnabled(exerciseId, preset, enabled: enabled);
            case AddCustomField(
              :final name,
              :final unit,
              :final step,
              :final scope,
            ):
              await addCustom(
                exerciseId,
                name: name,
                unit: unit,
                step: step,
                scope: scope,
              );
            case UpdateCustomField(
              :final fieldId,
              :final name,
              :final unit,
              :final step,
              :final scope,
            ):
              final field = await _requireField(fieldId);
              if (field.exerciseId != exerciseId) {
                throw NotFoundException('cardio field', fieldId);
              }
              await updateCustom(
                fieldId,
                name: name,
                unit: unit,
                step: step,
                scope: scope,
              );
            case SetFieldHidden(:final fieldId, :final hidden):
              await setHidden(fieldId, hidden: hidden);
          }
        }
      });

  @override
  Future<void> setHidden(String fieldId, {required bool hidden}) async {
    final updated = await (_db.update(_f)..where((f) => f.id.equals(fieldId)))
        .write(CardioFieldsCompanion(hidden: Value(hidden)));
    if (updated == 0) throw NotFoundException('cardio field', fieldId);
  }
}
