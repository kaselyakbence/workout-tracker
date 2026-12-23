import '../core/relative_time.dart';
import '../core/time.dart';
import 'draft_policy.dart';
import 'metrics.dart';
import 'models/models.dart';
import 'run_sessions.dart';

/// What Home shows for the latest workout (HOME-1 to HOME-4, HOME-14).
final class HomeSummary {
  const HomeSummary({
    required this.workout,
    required this.date,
    required this.age,
    required this.totals,
  });

  /// The workout's sessions by routine run (HOME-15, HOME-16).
  final SessionsByRun workout;

  /// Local date of the workout's newest entry (TIME-3).
  final LocalDate date;

  /// Relative age of [date] for the day label ("Today", HOME-2).
  final RelativeAge age;

  /// Stat tiles of the whole workout (HOME-3, HOME-14); drafts never count
  /// (HOME-9).
  final WorkoutTotals totals;

  /// Builds the summary from the latest workout (`watchLatestWorkout`), or
  /// `null` when there is none (HOME-7, first-run variant).
  static HomeSummary? from(SessionsByRun workout, LocalDate today) {
    if (workout.isEmpty) return null;
    final date = workout.sessions.first.entry.performedAt.localDate;
    return HomeSummary(
      workout: workout,
      date: date,
      age: relativeAge(date, today),
      totals: workoutTotals(workout.sessions),
    );
  }
}

/// The Home draft banner (DRAFT-5): the draft that expires soonest, how
/// many others exist, and its remaining lifetime (DRAFT-7).
final class DraftBanner {
  const DraftBanner({
    required this.draft,
    required this.others,
    required this.expiresAtMillis,
    required this.expiresIn,
  });

  final EntryDetail draft;
  final int others;
  final int expiresAtMillis;
  final DraftExpiry expiresIn;

  /// `null` when no live draft exists. Drafts already past their expiry
  /// (not yet purged) are left out, so the banner never shows one.
  static DraftBanner? from(
    List<EntryDetail> drafts, {
    required int nowMillis,
    required int retentionDays,
  }) {
    final live = [
      for (final d in drafts)
        if (d.entry.isDraft &&
            !DraftPolicy.isExpired(
              createdAtMillis: d.entry.createdAtMillis,
              retentionDays: retentionDays,
              nowMillis: nowMillis,
            ))
          d,
    ];
    if (live.isEmpty) return null;
    live.sort((a, b) {
      final c = a.entry.createdAtMillis.compareTo(b.entry.createdAtMillis);
      return c != 0 ? c : a.entry.id.compareTo(b.entry.id);
    });
    final first = live.first;
    final expiresAt = DraftPolicy.expiresAtMillis(
      first.entry.createdAtMillis,
      retentionDays,
    );
    return DraftBanner(
      draft: first,
      others: live.length - 1,
      expiresAtMillis: expiresAt,
      expiresIn: DraftPolicy.expiresIn(
        expiresAtMillis: expiresAt,
        nowMillis: nowMillis,
      ),
    );
  }
}
