import 'models/models.dart';

/// Volume of one set in kg (UNIT-9): `reps × weightKg`, 0 without weight.
double setVolumeKg(SetData set) {
  final w = set.weightKg;
  return w == null ? 0 : set.reps * w;
}

/// Volume of an entry in kg (D12).
double volumeKg(Iterable<SetData> sets) =>
    sets.fold(0, (sum, s) => sum + setVolumeKg(s));

int totalReps(Iterable<SetData> sets) => sets.fold(0, (sum, s) => sum + s.reps);

int? maxReps(Iterable<SetData> sets) =>
    sets.isEmpty ? null : sets.map((s) => s.reps).reduce(_maxInt);

/// Highest set weight, ignoring sets without weight.
double? maxWeightKg(Iterable<SetData> sets) {
  double? best;
  for (final s in sets) {
    final w = s.weightKg;
    if (w != null && (best == null || w > best)) best = w;
  }
  return best;
}

/// Top set (D12): highest weight, ties broken by more reps; for `repsOnly`,
/// highest reps. On a full tie the earliest set wins.
SetData? topSet(Iterable<SetData> sets, ExerciseType type) {
  SetData? best;
  for (final s in sets) {
    if (best == null) {
      best = s;
      continue;
    }
    final better = switch (type) {
      // Cardio entries have no sets (CARD-3); its summaries come in S7.
      ExerciseType.repsOnly || ExerciseType.cardio => s.reps > best.reps,
      ExerciseType.repsWeight =>
        (s.weightKg ?? 0) > (best.weightKg ?? 0) ||
            ((s.weightKg ?? 0) == (best.weightKg ?? 0) && s.reps > best.reps),
    };
    if (better) best = s;
  }
  return best;
}

int _maxInt(int a, int b) => a > b ? a : b;

// Aliases: inside [GraphMetric] the names `maxReps`/`totalReps` are the
// enum values, which shadow the top-level functions.
int? _maxRepsOf(Iterable<SetData> sets) => maxReps(sets);
int _totalRepsOf(Iterable<SetData> sets) => totalReps(sets);

/// Graph metrics (GRAPH-1).
enum GraphMetric {
  maxWeight,
  volume,
  maxReps,
  totalReps;

  /// The metrics offered for an exercise type, in chip order.
  static List<GraphMetric> forType(ExerciseType type) => switch (type) {
    ExerciseType.repsWeight => const [maxWeight, volume, maxReps],
    ExerciseType.repsOnly => const [maxReps, totalReps],
    // Cardio graphs use their own metrics (CARD-10, phase S7).
    ExerciseType.cardio => const [],
  };

  /// Whether values are weights (kg, converted for display).
  bool get isWeight => this == maxWeight || this == volume;

  /// The metric's value for one entry; `null` when it has no data.
  double? valueOf(Iterable<SetData> sets) => switch (this) {
    maxWeight => maxWeightKg(sets),
    volume => sets.isEmpty ? null : volumeKg(sets),
    GraphMetric.maxReps => _maxRepsOf(sets)?.toDouble(),
    GraphMetric.totalReps =>
      sets.isEmpty ? null : _totalRepsOf(sets).toDouble(),
  };
}

/// Totals for a group of entries (Home stat tiles, HOME-3).
typedef WorkoutTotals = ({int exercises, int sets, int reps, double volumeKg});

WorkoutTotals workoutTotals(Iterable<EntryDetail> entries) {
  var sets = 0;
  var reps = 0;
  var volume = 0.0;
  var count = 0;
  for (final e in entries) {
    count++;
    sets += e.sets.length;
    reps += totalReps(e.setData);
    volume += volumeKg(e.setData);
  }
  return (exercises: count, sets: sets, reps: reps, volumeKg: volume);
}
