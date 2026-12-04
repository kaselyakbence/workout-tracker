import 'models/models.dart';

/// Volume of one set in kg (UNIT-9): `reps × weightKg`, 0 without weight.
/// A time set adds nothing (PR-17).
double setVolumeKg(SetData set) {
  final w = set.weightKg;
  return w == null || set.isTimed ? 0 : set.reps * w;
}

/// Volume of an entry in kg (D12).
double volumeKg(Iterable<SetData> sets) =>
    sets.fold(0, (sum, s) => sum + setVolumeKg(s));

int totalReps(Iterable<SetData> sets) => sets.fold(0, (sum, s) => sum + s.reps);

/// The time of a session's time sets in seconds (TIME-14 (sprint 8)).
int totalHoldSeconds(Iterable<SetData> sets) =>
    sets.fold(0, (sum, s) => sum + (s.durationSeconds ?? 0));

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

/// The longest hold of [sets] in seconds (TIME-14 (sprint 8)), ignoring
/// reps sets; `null` without a time set.
int? longestHoldSeconds(Iterable<SetData> sets) {
  int? best;
  for (final s in sets) {
    final d = s.durationSeconds;
    if (d != null && (best == null || d > best)) best = d;
  }
  return best;
}

/// Top set (D12): with Use weight on ([useWeight]), the highest weight
/// (none reads as 0, TIME-3), ties broken by more reps; with it off, the
/// most reps. A timed exercise's top set is its longest hold, ties broken
/// by the heavier weight. On a full tie the earliest set wins.
SetData? topSet(Iterable<SetData> sets, Exercise exercise) {
  SetData? best;
  for (final s in sets) {
    if (best == null) {
      best = s;
      continue;
    }
    final w = s.weightKg ?? 0;
    final bw = best.weightKg ?? 0;
    final bool better;
    if (exercise.isTimed) {
      final d = s.durationSeconds ?? 0;
      final bd = best.durationSeconds ?? 0;
      better = d > bd || (d == bd && exercise.useWeight && w > bw);
    } else if (exercise.useWeight) {
      better = w > bw || (w == bw && s.reps > best.reps);
    } else {
      better = s.reps > best.reps;
    }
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
  totalReps,

  /// The longest hold of a session, in seconds (TIME-14 (sprint 8)).
  longestHold;

  /// The metrics offered for [exercise], in chip order: by Count and Use
  /// weight (TIME-14 (sprint 8)); Time and weight is Longest hold and Max
  /// weight (Q92, PROPOSED: a time set has no reps and no volume, PR-17).
  static List<GraphMetric> forExercise(Exercise exercise) {
    if (!exercise.type.isStrength) return const [];
    if (exercise.isTimed) {
      return exercise.useWeight
          ? const [longestHold, maxWeight]
          : const [longestHold];
    }
    return exercise.useWeight
        ? const [maxWeight, volume, maxReps]
        : const [maxReps, totalReps];
  }

  /// Whether values are weights (kg, converted for display).
  bool get isWeight => this == maxWeight || this == volume;

  /// Whether values are seconds (shown as m:ss).
  bool get isTime => this == longestHold;

  /// The metric's value for one entry; `null` when it has no data. A set
  /// without a weight is 0 kg (TIME-3: weight turned on later, the Graph
  /// starts at 0).
  double? valueOf(Iterable<SetData> sets) => switch (this) {
    maxWeight => sets.isEmpty ? null : maxWeightKg(sets) ?? 0,
    volume => sets.isEmpty ? null : volumeKg(sets),
    GraphMetric.maxReps => _maxRepsOf(sets)?.toDouble(),
    GraphMetric.totalReps =>
      sets.isEmpty ? null : _totalRepsOf(sets).toDouble(),
    longestHold => longestHoldSeconds(sets)?.toDouble(),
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
