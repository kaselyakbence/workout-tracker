import 'validation/names.dart';

/// Rule violations raised by repositories. The UI maps them to messages
/// via `Strings`.
sealed class DomainException implements Exception {
  const DomainException();
}

/// The name breaks EX-1 / EX-10 length rules.
final class InvalidNameException extends DomainException {
  const InvalidNameException(this.error);
  final NameError error;

  @override
  String toString() => 'InvalidNameException($error)';
}

/// The name clashes case-insensitively with another item (EX-2, EX-10).
final class DuplicateNameException extends DomainException {
  const DuplicateNameException({required this.clashesWithHidden});

  /// The clash is with a hidden item (the message points to Hidden items).
  final bool clashesWithHidden;

  @override
  String toString() => 'DuplicateNameException(hidden: $clashesWithHidden)';
}

/// A routine's exercise list breaks ROUT-1: empty, or an exercise twice.
final class InvalidRoutineException extends DomainException {
  const InvalidRoutineException(this.reason);
  final String reason;

  @override
  String toString() => 'InvalidRoutineException($reason)';
}

/// A routine run is already active (ROUT-4: at most one).
final class RunActiveException extends DomainException {
  const RunActiveException();

  @override
  String toString() => 'RunActiveException()';
}

/// A run change breaks ROUT-7/8: the exercise is already in the run, or
/// a done item would be swapped.
final class InvalidRunException extends DomainException {
  const InvalidRunException(this.reason);
  final String reason;

  @override
  String toString() => 'InvalidRunException($reason)';
}

/// A referenced row does not exist.
final class NotFoundException extends DomainException {
  const NotFoundException(this.what, this.id);
  final String what;
  final String id;

  @override
  String toString() => 'NotFoundException($what $id)';
}

/// A set breaks LOG-4 / UNIT-5 (reps < 1, weight missing for a
/// reps-and-weight exercise, weight given for reps-only, out of range).
final class InvalidSetException extends DomainException {
  const InvalidSetException(this.reason);
  final String reason;

  @override
  String toString() => 'InvalidSetException($reason)';
}

/// An entry would have zero sets (LOG-10, HIST-3).
final class EmptyEntryException extends DomainException {
  const EmptyEntryException();
}

/// A routine rating outside 1 to 5 (RATE-5); unrated is `null`, never 0.
final class InvalidRatingException extends DomainException {
  const InvalidRatingException(this.rating);
  final int? rating;

  @override
  String toString() => 'InvalidRatingException($rating)';
}

/// The operation needs a draft (or a finished entry) but got the other.
final class WrongEntryStatusException extends DomainException {
  const WrongEntryStatusException(this.entryId);
  final String entryId;
}

/// Invalid body measurement input (BODY-2, BODY-3).
final class InvalidMeasurementException extends DomainException {
  const InvalidMeasurementException(this.reason);
  final String reason;

  @override
  String toString() => 'InvalidMeasurementException($reason)';
}

/// A cardio field breaks CARDIO-3: [reason] is `name` (1 to 30
/// characters), `duplicate` (name used in the activity), `unit` (over 12
/// characters), `step` (not 0.1, 1, 5 or 10) or `kind` (a preset given
/// custom values, or the reverse).
final class InvalidCardioFieldException extends DomainException {
  const InvalidCardioFieldException(this.reason);
  final String reason;

  @override
  String toString() => 'InvalidCardioFieldException($reason)';
}

/// A cardio session breaks CARDIO-6: [reason] is `duration` (1 s to 24 h),
/// `range` (negative, not finite or over the limit), `whole` (heart rate
/// with decimals), `field` (a field of another activity) or `type` (cardio
/// values for a strength exercise, or the reverse).
final class InvalidCardioValueException extends DomainException {
  const InvalidCardioValueException(this.reason);
  final String reason;

  @override
  String toString() => 'InvalidCardioValueException($reason)';
}
