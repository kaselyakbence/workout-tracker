import '../../domain/models/models.dart';
import '../../domain/presets.dart';
import '../../domain/repositories.dart';
import '../../domain/validation/names.dart';
import '../database/app_database.dart';

/// Loads presets through the same repositories (and so the same name rules)
/// as the UI, inside one outer transaction (DATA_MODEL "Preset loader").
final class DriftPresetRepository implements PresetRepository {
  DriftPresetRepository(
    this._db,
    this._categories,
    this._exercises,
    this._routines,
  );

  final AppDatabase _db;
  final CategoryRepository _categories;
  final ExerciseRepository _exercises;
  final RoutineRepository _routines;

  Future<PresetInventory> _inventory() async {
    final exercises = await _db.select(_db.exercises).get();
    final categories = await _db.select(_db.categories).get();
    final routines = await _db.select(_db.routines).get();
    return PresetInventory(
      exerciseIds: {for (final e in exercises) e.nameKey: e.id},
      categoryIds: {for (final c in categories) c.nameKey: c.id},
      routineKeys: {for (final r in routines) r.nameKey},
    );
  }

  @override
  Stream<PresetInventory> watchInventory() => _db.watchTables([
    _db.exercises,
    _db.categories,
    _db.routines,
  ], _inventory);

  @override
  Future<PresetPlan> load(Set<PresetPack> packs) => _db.transaction(() async {
    final inventory = await _inventory();
    final plan = PresetRules.plan(packs, inventory);
    final categoryIds = {...inventory.categoryIds};
    for (final name in plan.categories) {
      categoryIds[NameRules.key(name)] = (await _categories.create(name)).id;
    }
    final exerciseIds = {...inventory.exerciseIds};
    for (final e in plan.exercises) {
      final created = await _exercises.create(
        name: e.name,
        type: e.type,
        categoryId: categoryIds[NameRules.key(e.category)],
        timeGoalSeconds: PresetCatalog.goalSeconds[e.name],
      );
      exerciseIds[NameRules.key(e.name)] = created.id;
    }
    for (final a in plan.activities) {
      await _exercises.create(
        name: a.name,
        type: ExerciseType.cardio,
        cardioFields: [for (final f in a.fields) CardioFieldSpec.preset(f)],
      );
    }
    for (final r in plan.routines) {
      // An exercise that already existed keeps its id (PRE-4).
      await _routines.create(
        name: r.name,
        exerciseIds: [
          for (final n in r.exercises) exerciseIds[NameRules.key(n)]!,
        ],
      );
    }
    return plan;
  });
}
