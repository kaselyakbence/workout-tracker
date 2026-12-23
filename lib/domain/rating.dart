import 'errors.dart';

/// The rating of one finished routine run (RATE-1 to RATE-6): 1 to 5 stars
/// or none, and an optional note. It belongs to the run, not the routine.
abstract final class RatingRules {
  static const stars = 5;

  /// 1 to 5, or `null` for unrated; 0 is never a score.
  static bool isValid(int? rating) =>
      rating == null || (rating >= 1 && rating <= stars);

  /// Throws [InvalidRatingException] when [rating] is not [isValid].
  static void check(int? rating) {
    if (!isValid(rating)) throw InvalidRatingException(rating);
  }

  /// The score after a tap on star [star] (RATE-3): that many stars, or
  /// none when it already was the score.
  static int? tap(int? current, int star) => current == star ? null : star;

  /// The note as stored: trimmed, and `null` when nothing is left (RATE-5).
  static String? note(String? raw) {
    final trimmed = raw?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Whether the page has something to save (RATE-4): a score or a note.
  /// Without it there is only Skip, and going back asks nothing.
  static bool hasInput(int? rating, String? rawNote) =>
      rating != null || note(rawNote) != null;

  /// Whether an editor differs from what is stored (RATE-10): only then it
  /// asks before closing. Spaces around the note don't count.
  static bool changed({
    required int? rating,
    required String? rawNote,
    required int? storedRating,
    required String? storedNote,
  }) => rating != storedRating || note(rawNote) != note(storedNote);

  /// How long the run took, in whole minutes and at least 1 (RATE-2).
  static int minutes({required int startedAt, required int finishedAt}) {
    final m = (finishedAt - startedAt) ~/ 60000;
    return m < 1 ? 1 : m;
  }
}
