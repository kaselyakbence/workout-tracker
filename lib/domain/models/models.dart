import '../../core/time.dart';

/// Exercise type (EX-1). Stored by [name]; never rename the values.
enum ExerciseType {
  repsWeight,
  repsOnly;

  bool get hasWeight => this == repsWeight;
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
  });

  final String id;
  final String name;
  final ExerciseType type;
  final String? categoryId;
  final bool hidden;
  final int createdAtMillis;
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

/// An entry with its exercise and sets (ordered by position).
final class EntryDetail {
  const EntryDetail({
    required this.entry,
    required this.exercise,
    required this.sets,
  });

  final Entry entry;
  final Exercise exercise;
  final List<WorkoutSet> sets;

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
