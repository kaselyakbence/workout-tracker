import '../../core/time.dart';
import '../../core/units.dart';

/// Exercise type (EX-1). Stored by [name]; never rename the values.
enum ExerciseType {
  repsWeight,
  repsOnly,

  /// Duration plus optional metrics, logged as intervals (CARD-1, sprint 2).
  cardio;

  bool get hasWeight => this == repsWeight;

  /// Logged as sets (reps, maybe weight); cardio is logged as intervals.
  bool get isStrength => this != cardio;
}

/// The cardio metric catalog in its fixed order (CARD-2). Stored and
/// exported by [name]; never rename the values. Duration is always logged
/// and is not part of the catalog.
enum CardioMetric {
  distance,
  speed,
  incline,
  level,
  heart,
  calories;

  /// [keys] parsed and put in catalog order; unknown keys and repeats are
  /// dropped.
  static List<CardioMetric> ordered(Iterable<String> keys) {
    final set = keys.toSet();
    return [
      for (final m in values)
        if (set.contains(m.name)) m,
    ];
  }
}

/// Entry lifecycle (glossary). Stored by [name]; never rename the values.
enum EntryStatus { draft, finished }

final class Category {
  const Category({
    required this.id,
    required this.name,
    required this.hidden,
    required this.createdAtMillis,
  });

  final String id;
  final String name;
  final bool hidden;
  final int createdAtMillis;
}

/// A visible category with its number of visible exercises (EX-13).
typedef CategoryWithCount = ({Category category, int exerciseCount});

final class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.type,
    required this.categoryId,
    required this.hidden,
    required this.createdAtMillis,
    this.restSeconds,
    this.weightUnit,
    this.cardioMetrics,
  });

  final String id;
  final String name;
  final ExerciseType type;
  final String? categoryId;
  final bool hidden;
  final int createdAtMillis;

  /// Own rest time in seconds (15..600), or `null` for the Settings default
  /// (EX-14). Always `null` for cardio.
  final int? restSeconds;

  /// Own weight unit, or `null` to follow Settings (UNIT-10). Always `null`
  /// for cardio.
  final WeightUnit? weightUnit;

  /// Tracked metrics in catalog order (CARD-2); non-null only for cardio.
  final List<CardioMetric>? cardioMetrics;
}

/// Reps and weight of one set, without identity. `weightKg` is null for
/// `repsOnly` exercises; 0 is a valid bodyweight set.
final class SetData {
  const SetData({required this.reps, this.weightKg});

  final int reps;
  final double? weightKg;

  @override
  bool operator ==(Object other) =>
      other is SetData && other.reps == reps && other.weightKg == weightKg;

  @override
  int get hashCode => Object.hash(reps, weightKg);

  @override
  String toString() => 'SetData($reps x $weightKg)';
}

/// A stored set.
final class WorkoutSet {
  const WorkoutSet({
    required this.id,
    required this.entryId,
    required this.position,
    required this.data,
  });

  final String id;
  final String entryId;

  /// 1-based, contiguous within the entry.
  final int position;
  final SetData data;

  int get reps => data.reps;
  double? get weightKg => data.weightKg;
}

/// Duration and metric values of one cardio interval, without identity
/// (CARD-3). Metric values are optional; stored metric (metres, km/h).
final class IntervalData {
  const IntervalData({
    required this.durationSeconds,
    this.distanceM,
    this.speedKmh,
    this.inclinePercent,
    this.level,
    this.heartRateBpm,
    this.caloriesKcal,
  });

  final int durationSeconds;
  final double? distanceM;
  final double? speedKmh;
  final double? inclinePercent;
  final double? level;
  final int? heartRateBpm;
  final double? caloriesKcal;

  @override
  bool operator ==(Object other) =>
      other is IntervalData &&
      other.durationSeconds == durationSeconds &&
      other.distanceM == distanceM &&
      other.speedKmh == speedKmh &&
      other.inclinePercent == inclinePercent &&
      other.level == level &&
      other.heartRateBpm == heartRateBpm &&
      other.caloriesKcal == caloriesKcal;

  @override
  int get hashCode => Object.hash(
    durationSeconds,
    distanceM,
    speedKmh,
    inclinePercent,
    level,
    heartRateBpm,
    caloriesKcal,
  );

  @override
  String toString() => 'IntervalData(${durationSeconds}s)';
}

/// A stored cardio interval.
final class CardioInterval {
  const CardioInterval({
    required this.id,
    required this.entryId,
    required this.position,
    required this.data,
  });

  final String id;
  final String entryId;

  /// 1-based, contiguous within the entry.
  final int position;
  final IntervalData data;
}

/// One exercise performed once (a "session" in the UI).
final class Entry {
  const Entry({
    required this.id,
    required this.exerciseId,
    required this.status,
    required this.performedAt,
    required this.notes,
    required this.createdAtMillis,
    required this.finishedAtMillis,
  });

  final String id;
  final String exerciseId;
  final EntryStatus status;
  final ZonedInstant performedAt;
  final String? notes;

  /// When the draft was created; drives expiry (DRAFT-4).
  final int createdAtMillis;
  final int? finishedAtMillis;

  bool get isDraft => status == EntryStatus.draft;
}

/// An entry with its exercise and sets (ordered by position). A cardio
/// entry has [intervals] instead and no sets.
final class EntryDetail {
  const EntryDetail({
    required this.entry,
    required this.exercise,
    required this.sets,
    this.intervals = const [],
  });

  final Entry entry;
  final Exercise exercise;
  final List<WorkoutSet> sets;
  final List<CardioInterval> intervals;

  List<SetData> get setData => [for (final s in sets) s.data];
}

/// One row of the Exercises list (EX-8).
final class ExerciseSummary {
  const ExerciseSummary({
    required this.exercise,
    required this.category,
    required this.lastCompleted,
    required this.topSet,
  });

  final Exercise exercise;

  /// `null` when the exercise has no category or its category is hidden
  /// (EX-11).
  final Category? category;

  /// `performedAt` of the most recent finished entry.
  final ZonedInstant? lastCompleted;

  /// Top set of the most recent finished entry.
  final SetData? topSet;
}

/// Extra body measurement kinds (BODY-3), with their stored names.
enum MeasurementKind {
  muscleMassPercent('muscle_mass_percent'),
  waterPercent('water_percent'),
  waistCm('waist_cm'),
  chestCm('chest_cm'),
  custom('custom');

  const MeasurementKind(this.wire);

  /// Stable stored/exported value.
  final String wire;

  bool get isLength => this == waistCm || this == chestCm;
  bool get isPercent => this == muscleMassPercent || this == waterPercent;

  static MeasurementKind fromWire(String wire) =>
      values.firstWhere((k) => k.wire == wire);
}

final class MeasurementValue {
  const MeasurementValue({
    required this.kind,
    required this.value,
    this.name,
    this.unit,
  });

  final MeasurementKind kind;

  /// Stored in cm for length kinds; as typed for custom.
  final double value;

  /// Custom kind only.
  final String? name;
  final String? unit;
}

final class BodyMeasurement {
  const BodyMeasurement({
    required this.id,
    required this.measuredAt,
    required this.weightKg,
    required this.bodyFatPercent,
    required this.notes,
    required this.values,
  });

  final String id;
  final ZonedInstant measuredAt;
  final double weightKg;
  final double? bodyFatPercent;
  final String? notes;
  final List<MeasurementValue> values;
}

/// What a caller supplies to create or update a body measurement.
final class BodyMeasurementInput {
  const BodyMeasurementInput({
    required this.measuredAt,
    required this.weightKg,
    this.bodyFatPercent,
    this.notes,
    this.values = const [],
  });

  final ZonedInstant measuredAt;
  final double weightKg;
  final double? bodyFatPercent;
  final String? notes;
  final List<MeasurementValue> values;
}

/// A named, ordered list of exercises with no targets (ROUT-1, sprint 2).
final class Routine {
  const Routine({
    required this.id,
    required this.name,
    required this.createdAtMillis,
    required this.exerciseIds,
  });

  final String id;
  final String name;
  final int createdAtMillis;

  /// In routine order; each exercise at most once; at least one.
  final List<String> exerciseIds;
}

/// Where a run item came from (ROUT-8).
enum RunItemSource { routine, added }

/// One item of a routine run (ROUT-5). Done is derived from finished
/// entries, never stored (`RunRules.state`).
final class RunItem {
  const RunItem({
    required this.id,
    required this.position,
    required this.exerciseId,
    required this.originalExerciseId,
    required this.source,
    required this.skipped,
  });

  final String id;
  final int position;

  /// The exercise planned now: the substitute after a swap (ROUT-7).
  final String exerciseId;

  /// The routine's exercise this one replaces, when swapped.
  final String? originalExerciseId;
  final RunItemSource source;
  final bool skipped;

  bool get swapped => originalExerciseId != null;
}

/// The active workout started from a routine (ROUT-4). At most one.
final class RoutineRun {
  const RoutineRun({
    required this.id,
    required this.routineId,
    required this.startedAt,
    required this.items,
  });

  final String id;

  /// `null` once the routine was deleted during the run.
  final String? routineId;
  final ZonedInstant startedAt;

  /// In run order.
  final List<RunItem> items;
}

/// The active run with what the run screen derives from the entries
/// (ROUT-5, ROUT-10).
final class ActiveRun {
  const ActiveRun({
    required this.run,
    required this.routineName,
    required this.done,
    required this.draftSets,
    required this.lastFinishedAtMillis,
    this.doneSets = const {},
  });

  final RoutineRun run;

  /// `null` once the routine was deleted during the run.
  final String? routineName;

  /// Exercise ids of the run with a finished entry since it started.
  final Set<String> done;

  /// Exercise id to set count, for the run's exercises with a draft
  /// ("In progress · {n} sets").
  final Map<String, int> draftSets;

  /// The latest `finishedAt` of those entries (ROUT-10 expiry).
  final int? lastFinishedAtMillis;

  /// For each done exercise, the sets of its latest entry finished since
  /// the start ("5 sets · top 8 × 88 lb").
  final Map<String, List<SetData>> doneSets;
}
