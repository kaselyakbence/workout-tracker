import '../core/time.dart';
import '../core/units.dart';
import 'log_rules.dart';
import 'models/models.dart';
import 'validation/number_input.dart';

/// One set row of the Edit session form (HIST-2) as the user typed it.
///
/// [original] is the stored set the row started from and [originalWeight]
/// the text it was first shown with. An untouched weight keeps its stored
/// kg value, so opening and saving a session never shifts weights entered
/// in the other unit (UNIT-6, UNIT-7).
final class SessionSetInput {
  const SessionSetInput({
    required this.reps,
    this.weight = '',
    this.original,
    this.originalWeight,
  });

  final String reps;
  final String weight;
  final SetData? original;
  final String? originalWeight;

  SessionSetInput copyWith({String? reps, String? weight}) => SessionSetInput(
    reps: reps ?? this.reps,
    weight: weight ?? this.weight,
    original: original,
    originalWeight: originalWeight,
  );
}

/// Per-row problems; both `null` when the row is valid.
typedef SetInputErrors = ({NumberInputError? reps, NumberInputError? weight});

/// Outcome of [SessionEdit.validate]: [sets] when everything is valid.
final class SessionEditResult {
  const SessionEditResult._({
    this.sets,
    this.rowErrors = const [],
    this.noSets = false,
  });

  /// The sets to save, in order; `null` when invalid.
  final List<SetData>? sets;

  /// One entry per row, in order (empty when [noSets]).
  final List<SetInputErrors> rowErrors;

  /// HIST-3: a session cannot be saved without sets.
  final bool noSets;

  bool get isValid => sets != null;
}

/// Rules of the Edit session form (HIST-2, HIST-3, HIST-5, UNIT-5).
abstract final class SessionEdit {
  /// Validates [rows] like the Log screen (LOG-2, LOG-4): reps are whole
  /// numbers ≥ 1, weights (for `repsWeight`) 0..9999 in the display [unit]
  /// with up to 2 decimals.
  static SessionEditResult validate(
    List<SessionSetInput> rows,
    ExerciseType type,
    WeightUnit unit,
  ) {
    if (rows.isEmpty) return const SessionEditResult._(noSets: true);
    final sets = <SetData>[];
    final errors = <SetInputErrors>[];
    var valid = true;
    for (final row in rows) {
      final reps = NumberInput.parseInt(row.reps, min: 1);
      NumberInputError? weightError;
      double? weightKg;
      if (type.hasWeight) {
        final original = row.original?.weightKg;
        if (original != null && row.weight.trim() == row.originalWeight) {
          weightKg = original;
        } else {
          final typed = NumberInput.parseDecimal(row.weight);
          weightError = typed.error;
          if (typed.value != null) {
            weightKg = LogRules.typedWeightKg(typed.value!, unit);
          }
        }
      }
      errors.add((reps: reps.error, weight: weightError));
      if (reps.error != null || weightError != null) {
        valid = false;
      } else {
        sets.add(SetData(reps: reps.value!, weightKg: weightKg));
      }
    }
    return valid
        ? SessionEditResult._(sets: sets, rowErrors: errors)
        : SessionEditResult._(rowErrors: errors);
  }

  /// The value each row is checked on for an unusual value (WARN-5,
  /// WARN-8): its weight in kg for a weighted exercise (an untouched row
  /// keeps its stored kg), its reps for a Reps only one; `null` for a
  /// field that is not a valid number yet.
  static List<double?> warnValues(
    List<SessionSetInput> rows,
    ExerciseType type,
    WeightUnit unit,
  ) => [
    for (final row in rows)
      if (!type.hasWeight)
        NumberInput.parseInt(row.reps, min: 1).value?.toDouble()
      else if (row.original?.weightKg != null &&
          row.weight.trim() == row.originalWeight)
        row.original!.weightKg
      else
        switch (NumberInput.parseDecimal(row.weight).value) {
          final typed? => LogRules.typedWeightKg(typed, unit),
          null => null,
        },
  ];

  /// A new row for "+ Add set": a copy of the last row's values, so a
  /// similar set is quick to add (as the Log steppers keep their values,
  /// LOG-3); empty when there are no rows.
  static SessionSetInput newRow(List<SessionSetInput> rows) => rows.isEmpty
      ? const SessionSetInput(reps: '')
      : SessionSetInput(reps: rows.last.reps, weight: rows.last.weight);

  /// Whether the form differs from what was loaded (HIST-5).
  static bool isDirty({
    required ZonedInstant initialAt,
    required ZonedInstant at,
    required List<SessionSetInput> initialRows,
    required List<SessionSetInput> rows,
  }) {
    if (initialAt.utcMillis != at.utcMillis ||
        initialAt.offsetMinutes != at.offsetMinutes) {
      return true;
    }
    if (initialRows.length != rows.length) return true;
    for (var i = 0; i < rows.length; i++) {
      if (rows[i].reps.trim() != initialRows[i].reps.trim() ||
          rows[i].weight.trim() != initialRows[i].weight.trim()) {
        return true;
      }
    }
    return false;
  }
}
