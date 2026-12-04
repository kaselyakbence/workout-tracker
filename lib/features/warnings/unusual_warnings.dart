import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatters.dart';
import '../../core/strings.dart';
import '../../core/units.dart';
import '../../data/providers.dart';
import '../../domain/unusual_values.dart';

/// Which reference: an exercise's (strength or cardio), with the session
/// being edited left out (WARN-4, WARN-8).
typedef UnusualReferenceKey = ({String exerciseId, String? excludeEntryId});

/// The reference of WARN-4 for one exercise, live: from its finished
/// sessions (the heaviest set, the most reps, or a cardio session's total
/// duration); `null` with fewer than 3.
final unusualReferenceProvider = StreamProvider.autoDispose
    .family<UnusualReference?, UnusualReferenceKey>(
      (ref, key) => ref
          .watch(entryRepositoryProvider)
          .watchFinishedForExercise(key.exerciseId)
          .map((sessions) {
            if (sessions.isEmpty) return null;
            final kind = UnusualValues.kindFor(sessions.first.exercise.type);
            return kind == null
                ? UnusualValues.cardioReference(
                    sessions,
                    excludeEntryId: key.excludeEntryId,
                  )
                : UnusualValues.strengthReference(
                    sessions,
                    kind,
                    excludeEntryId: key.excludeEntryId,
                  );
          }),
    );

/// The body weight reference (WARN-6), the entry being edited left out.
final bodyWeightReferenceProvider = StreamProvider.autoDispose
    .family<UnusualReference?, String?>(
      (ref, excludeId) => ref
          .watch(bodyMeasurementRepositoryProvider)
          .watchAll()
          .map(
            (all) =>
                UnusualValues.bodyWeightReference(all, excludeId: excludeId),
          ),
    );

/// The warning sentence of WARN-2: "That’s far above your usual 60 kg.
/// Check the weight.", or with [setNumber] "Set 3 is far above ..."
/// (WARN-8). Weights read in [unit], the unit the user sees (WARN-10).
String unusualMessage(
  UnusualWarning warning,
  UnusualKind kind, {
  required NumberFormatter numbers,
  required WeightUnit unit,
  int? setNumber,
}) {
  final usual = switch (kind) {
    UnusualKind.weight ||
    UnusualKind.bodyWeight => numbers.usualWeight(warning.usual, unit),
    UnusualKind.reps => Strings.usualReps(warning.usual.round()),
    UnusualKind.duration => Strings.usualMinutes(
      (warning.usual / 60).round().clamp(1, 1 << 30),
    ),
  };
  final check = switch (kind) {
    UnusualKind.weight || UnusualKind.bodyWeight => Strings.warnCheckWeight,
    UnusualKind.reps => Strings.warnCheckReps,
    UnusualKind.duration => Strings.warnCheckDuration,
  };
  final high = warning.direction == UnusualDirection.high;
  return setNumber == null
      ? Strings.warnLine(high: high, usual: usual, check: check)
      : Strings.warnSetLine(setNumber, high: high, usual: usual, check: check);
}
