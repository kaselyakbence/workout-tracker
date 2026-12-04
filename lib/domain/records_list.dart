import '../core/time.dart';
import 'models/models.dart';
import 'records.dart';

/// The Records screen's chips (PR-8).
enum RecordsRange { all, last30Days }

/// One card on the Records screen (PR-8, board 106).
final class RecordsCard {
  const RecordsCard({
    required this.exercise,
    required this.records,
    required this.headline,
    required this.latest,
    required this.isNew,
  });

  final Exercise exercise;
  final ExerciseRecords records;

  /// The card's line: Heaviest, or Most reps for a Reps only exercise.
  final PersonalRecord headline;

  /// When the exercise's newest record was set: the card's date, its sort
  /// key and the NEW tag's test.
  final ZonedInstant latest;

  /// The newest record is from the last 7 days (today included).
  final bool isNew;
}

/// The Records screen's list (PR-8): one card per visible exercise with
/// records, sorted by the newest record, filtered by the search and the
/// chip. Hidden exercises are left out (A89).
abstract final class RecordsListRules {
  /// NEW marks a record from this many days, today included.
  static const newDays = 7;

  /// The "Last 30 days" chip.
  static const recentDays = 30;

  /// The card's line: Most reps (Reps only), else the longest hold (timed,
  /// PR-15), else the heaviest weight, else the best set volume, else the
  /// one-rep max.
  static PersonalRecord? headline(ExerciseRecords r) =>
      r[RecordKind.mostReps] ??
      r[RecordKind.longestHold] ??
      r[RecordKind.heaviest] ??
      r[RecordKind.volume] ??
      r[RecordKind.oneRepMax];

  /// When the newest of the exercise's records was set.
  static ZonedInstant? latest(ExerciseRecords r) {
    ZonedInstant? newest;
    for (final k in r.kinds) {
      final at = r[k]!.best.set.performedAt;
      if (newest == null || at.compareTo(newest) > 0) newest = at;
    }
    return newest;
  }

  static List<RecordsCard> cards(
    List<(Exercise, ExerciseRecords)> items, {
    required LocalDate today,
    String query = '',
    RecordsRange range = RecordsRange.all,
  }) {
    final needle = query.trim().toLowerCase();
    final newFrom = today.addDays(-(newDays - 1));
    final recentFrom = today.addDays(-(recentDays - 1));
    final cards = <RecordsCard>[];
    for (final (exercise, records) in items) {
      if (exercise.hidden) continue;
      final line = headline(records);
      final at = latest(records);
      if (line == null || at == null) continue;
      final day = at.localDate;
      if (range == RecordsRange.last30Days && day.isBefore(recentFrom)) {
        continue;
      }
      if (needle.isNotEmpty && !exercise.name.toLowerCase().contains(needle)) {
        continue;
      }
      cards.add(
        RecordsCard(
          exercise: exercise,
          records: records,
          headline: line,
          latest: at,
          isNew: !day.isBefore(newFrom),
        ),
      );
    }
    cards.sort((a, b) {
      final at = b.latest.compareTo(a.latest);
      if (at != 0) return at;
      return a.exercise.name.toLowerCase().compareTo(
        b.exercise.name.toLowerCase(),
      );
    });
    return cards;
  }
}
