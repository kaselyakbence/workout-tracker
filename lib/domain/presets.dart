import 'models/models.dart';
import 'validation/names.dart';

/// The preset packs (PRE-1), in picker order (screens 62, 63).
enum PresetPack { gymBasics, bodyweight, cardioMachines, routines }

/// A preset strength exercise of [type] in [category] (PRE-5, PRE-15,
/// PRE-18): Gym basics are Reps & weight; Bodyweight is Reps only, plus
/// Plank and Dead Hang, Time only.
typedef PresetExercise = ({String name, String category, ExerciseType type});

/// A preset cardio activity: Duration plus [fields] (PRE-6).
typedef PresetActivity = ({String name, List<CardioPreset> fields});

/// A preset routine; [exercises] are names from Gym basics (PRE-2).
typedef PresetRoutine = ({String name, List<String> exercises});

/// The bundled preset data (`docs/sprint5/presets.json`). English only
/// (PRE-9). A test keeps it equal to the JSON file.
abstract final class PresetCatalog {
  static const List<PresetExercise> gymBasics = [
    (name: 'Bench Press', category: 'Chest', type: ExerciseType.repsWeight),
    (
      name: 'Incline Dumbbell Press',
      category: 'Chest',
      type: ExerciseType.repsWeight,
    ),
    (name: 'Cable Fly', category: 'Chest', type: ExerciseType.repsWeight),
    (
      name: 'Chest Press Machine',
      category: 'Chest',
      type: ExerciseType.repsWeight,
    ),
    (name: 'Lat Pulldown', category: 'Back', type: ExerciseType.repsWeight),
    (name: 'Seated Cable Row', category: 'Back', type: ExerciseType.repsWeight),
    (name: 'Barbell Row', category: 'Back', type: ExerciseType.repsWeight),
    (name: 'Deadlift', category: 'Back', type: ExerciseType.repsWeight),
    (
      name: 'Overhead Press',
      category: 'Shoulders',
      type: ExerciseType.repsWeight,
    ),
    (
      name: 'Dumbbell Shoulder Press',
      category: 'Shoulders',
      type: ExerciseType.repsWeight,
    ),
    (
      name: 'Lateral Raise',
      category: 'Shoulders',
      type: ExerciseType.repsWeight,
    ),
    (name: 'Face Pull', category: 'Shoulders', type: ExerciseType.repsWeight),
    (name: 'Barbell Curl', category: 'Biceps', type: ExerciseType.repsWeight),
    (name: 'Hammer Curl', category: 'Biceps', type: ExerciseType.repsWeight),
    (
      name: 'Triceps Pushdown',
      category: 'Triceps',
      type: ExerciseType.repsWeight,
    ),
    (name: 'Skull Crusher', category: 'Triceps', type: ExerciseType.repsWeight),
    (name: 'Back Squat', category: 'Legs', type: ExerciseType.repsWeight),
    (name: 'Leg Press', category: 'Legs', type: ExerciseType.repsWeight),
    (
      name: 'Romanian Deadlift',
      category: 'Legs',
      type: ExerciseType.repsWeight,
    ),
    (name: 'Leg Curl', category: 'Legs', type: ExerciseType.repsWeight),
    (name: 'Leg Extension', category: 'Legs', type: ExerciseType.repsWeight),
    (name: 'Calf Raise', category: 'Legs', type: ExerciseType.repsWeight),
    (name: 'Cable Crunch', category: 'Abs', type: ExerciseType.repsWeight),
    (name: 'Ab Machine', category: 'Abs', type: ExerciseType.repsWeight),
  ];

  static const List<PresetExercise> bodyweight = [
    (name: 'Push-Up', category: 'Chest', type: ExerciseType.repsOnly),
    (name: 'Pull-Up', category: 'Back', type: ExerciseType.repsOnly),
    (name: 'Chin-Up', category: 'Biceps', type: ExerciseType.repsOnly),
    (name: 'Dip', category: 'Triceps', type: ExerciseType.repsOnly),
    (name: 'Bodyweight Squat', category: 'Legs', type: ExerciseType.repsOnly),
    (name: 'Lunge', category: 'Legs', type: ExerciseType.repsOnly),
    (name: 'Sit-Up', category: 'Abs', type: ExerciseType.repsOnly),
    // PRE-18 (sprint 8; Q93: the categories of Sit-Up and Pull-Up).
    (name: 'Plank', category: 'Abs', type: ExerciseType.timed),
    (name: 'Dead Hang', category: 'Back', type: ExerciseType.timed),
  ];

  /// The timed presets' starting goals in seconds (PRE-18, A95, PROPOSED).
  static const goalSeconds = {'Plank': 60, 'Dead Hang': 30};

  static const List<PresetActivity> cardioMachines = [
    (
      name: 'Treadmill',
      fields: [CardioPreset.distance, CardioPreset.speed, CardioPreset.incline],
    ),
    (
      name: 'Rowing machine',
      fields: [
        CardioPreset.distance,
        CardioPreset.level,
        CardioPreset.calories,
      ],
    ),
    (name: 'Stairmaster', fields: [CardioPreset.level, CardioPreset.calories]),
    (
      name: 'Exercise bike',
      fields: [CardioPreset.distance, CardioPreset.level],
    ),
    (name: 'Elliptical', fields: [CardioPreset.level, CardioPreset.calories]),
    (name: 'Outdoor run', fields: [CardioPreset.distance, CardioPreset.heart]),
  ];

  static const List<PresetRoutine> routines = [
    (
      name: 'Push',
      exercises: [
        'Bench Press',
        'Overhead Press',
        'Incline Dumbbell Press',
        'Lateral Raise',
        'Triceps Pushdown',
      ],
    ),
    (
      name: 'Pull',
      exercises: [
        'Lat Pulldown',
        'Seated Cable Row',
        'Barbell Row',
        'Face Pull',
        'Barbell Curl',
      ],
    ),
    (
      name: 'Legs',
      exercises: [
        'Back Squat',
        'Leg Press',
        'Romanian Deadlift',
        'Leg Curl',
        'Calf Raise',
      ],
    ),
    (
      name: 'Full body',
      exercises: [
        'Back Squat',
        'Bench Press',
        'Barbell Row',
        'Overhead Press',
        'Cable Crunch',
      ],
    ),
  ];

  /// The names a pack adds (exercises, activities or routines).
  static List<String> namesOf(PresetPack pack) => switch (pack) {
    PresetPack.gymBasics => [for (final e in gymBasics) e.name],
    PresetPack.bodyweight => [for (final e in bodyweight) e.name],
    PresetPack.cardioMachines => [for (final a in cardioMachines) a.name],
    PresetPack.routines => [for (final r in routines) r.name],
  };
}

/// What exists now, by name key (`NameRules.key`), hidden items included:
/// presets are matched against it (PRE-4, PRE-5, PRE-8).
final class PresetInventory {
  const PresetInventory({
    this.exerciseIds = const {},
    this.categoryIds = const {},
    this.routineKeys = const {},
  });

  /// Exercises and cardio activities: one name space (PRE-4).
  final Map<String, String> exerciseIds;
  final Map<String, String> categoryIds;
  final Set<String> routineKeys;
}

/// A pack's row on the picker: its items and how many already exist.
final class PackCount {
  const PackCount({required this.total, required this.existing});

  final int total;
  final int existing;

  int get fresh => total - existing;
}

/// What loading the ticked packs adds (PRE-11 preview, PRE-12): only items
/// whose name does not exist yet, and the categories they need.
final class PresetPlan {
  const PresetPlan({
    required this.categories,
    required this.exercises,
    required this.activities,
    required this.routines,
    required this.skipped,
  });

  /// New category names, in catalog order (PRE-5).
  final List<String> categories;
  final List<PresetExercise> exercises;
  final List<PresetActivity> activities;
  final List<PresetRoutine> routines;

  /// Items of the ticked packs that already exist (PRE-4, PRE-8).
  final int skipped;

  /// Exercises, cardio activities and routines added ("Add N items").
  int get items => exercises.length + activities.length + routines.length;
}

/// The pack picker and the add-only loader's rules (PRE-1 to PRE-10).
abstract final class PresetRules {
  /// Ticked when the picker opens, as screens 62 and 63 draw it.
  static const defaultPacks = {
    PresetPack.gymBasics,
    PresetPack.cardioMachines,
    PresetPack.routines,
  };

  /// [defaultPacks] without packs that would add nothing (a "0 new" row
  /// starts unticked, SCREENS "Not wireframed"), keeping PRE-2.
  static Set<PresetPack> initial(PresetInventory inventory) => _withRequired({
    for (final p in defaultPacks)
      if (count(p, inventory).fresh > 0) p,
  });

  /// Gym basics cannot be unticked while Routines is ticked (PRE-2).
  static bool isLocked(Set<PresetPack> ticked, PresetPack pack) =>
      pack == PresetPack.gymBasics && ticked.contains(PresetPack.routines);

  /// Ticks or unticks [pack]; ticking Routines ticks Gym basics (PRE-2).
  static Set<PresetPack> toggle(Set<PresetPack> ticked, PresetPack pack) {
    if (!ticked.contains(pack)) return _withRequired({...ticked, pack});
    if (isLocked(ticked, pack)) return ticked;
    return {...ticked}..remove(pack);
  }

  static Set<PresetPack> _withRequired(Set<PresetPack> packs) => {
    ...packs,
    if (packs.contains(PresetPack.routines)) PresetPack.gymBasics,
  };

  /// A pack's items and how many of them exist by name (PRE-4, PRE-11).
  static PackCount count(PresetPack pack, PresetInventory inventory) {
    final existing = pack == PresetPack.routines
        ? inventory.routineKeys
        : inventory.exerciseIds.keys.toSet();
    final names = PresetCatalog.namesOf(pack);
    return PackCount(
      total: names.length,
      existing: names.where((n) => existing.contains(NameRules.key(n))).length,
    );
  }

  /// What loading [ticked] adds to [inventory] (PRE-3 to PRE-8).
  /// Routines always bring Gym basics (PRE-2), so every routine exercise
  /// either exists or is in the plan.
  static PresetPlan plan(Set<PresetPack> ticked, PresetInventory inventory) {
    final packs = _withRequired(ticked);
    final exerciseKeys = inventory.exerciseIds.keys.toSet();
    final categoryKeys = inventory.categoryIds.keys.toSet();
    final categories = <String>[];
    final exercises = <PresetExercise>[];
    final activities = <PresetActivity>[];
    final routines = <PresetRoutine>[];
    var skipped = 0;

    bool claim(Set<String> keys, String name) {
      if (keys.add(NameRules.key(name))) return true;
      skipped++;
      return false;
    }

    for (final pack in PresetPack.values.where(packs.contains)) {
      switch (pack) {
        case PresetPack.gymBasics || PresetPack.bodyweight:
          for (final e
              in pack == PresetPack.gymBasics
                  ? PresetCatalog.gymBasics
                  : PresetCatalog.bodyweight) {
            if (!claim(exerciseKeys, e.name)) continue;
            exercises.add(e);
            if (categoryKeys.add(NameRules.key(e.category))) {
              categories.add(e.category);
            }
          }
        case PresetPack.cardioMachines:
          for (final a in PresetCatalog.cardioMachines) {
            if (claim(exerciseKeys, a.name)) activities.add(a);
          }
        case PresetPack.routines:
          final routineKeys = {...inventory.routineKeys};
          for (final r in PresetCatalog.routines) {
            if (claim(routineKeys, r.name)) routines.add(r);
          }
      }
    }
    return PresetPlan(
      categories: categories,
      exercises: exercises,
      activities: activities,
      routines: routines,
      skipped: skipped,
    );
  }
}
