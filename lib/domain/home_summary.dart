import '../core/relative_time.dart';
import '../core/time.dart';
import 'draft_policy.dart';
import 'metrics.dart';
import 'models/models.dart';

/// What Home shows for the latest workout (HOME-1 to HOME-4).
final class HomeSummary {
  const HomeSummary({
    required this.entries,
    required this.date,
    required this.age,
    required this.totals,
  });

  /// The workout's finished entries, newest first (HOME-4).
  final List<EntryDetail> entries;

  /// Local date of the workout's newest entry (TIME-3).
  final LocalDate date;

  /// Relative age of [date] for the day label ("Today", HOME-2).
  final RelativeAge age;

  /// Stat tiles (HOME-3); drafts never count (HOME-9).
  final WorkoutTotals totals;

  /// Builds the summary from the latest workout ([entries] as returned by
  /// `watchLatestWorkout`, newest first), or `null` when there is none
  /// (HOME-7, first-run variant). Drafts are ignored defensively.
  static HomeSummary? from(List<EntryDetail> entries, LocalDate today) {
    final finished = [
      for (final e in entries)
        if (!e.entry.isDraft) e,
    ]..sort(_newestFirst);
    if (finished.isEmpty) return null;
    final date = finished.first.entry.performedAt.localDate;
    return HomeSummary(
      entries: finished,
      date: date,
      age: relativeAge(date, today),
      totals: workoutTotals(finished),
    );
  }

  /// The latest finish time of the workout's entries: the instant a
  /// routine completion's window must contain for Home's routine line
  /// (HOME-2', A44).
  int? get latestFinishedAtMillis => latestFinishedAt(entries);

  /// [latestFinishedAtMillis] straight from the latest workout's entries
  /// (drafts ignored); `null` when none is finished.
  static int? latestFinishedAt(List<EntryDetail> entries) {
    int? latest;
    for (final e in entries) {
      final f = e.entry.finishedAtMillis;
      if (!e.entry.isDraft && f != null && (latest == null || f > latest)) {
        latest = f;
      }
    }
    return latest;
  }

  /// The routine runs the workout's finished entries belong to (HOME-1
  /// (sprint 8)); empty for entries saved before the run link.
  static Set<String> runIds(List<EntryDetail> entries) => {
    for (final e in entries)
      if (!e.entry.isDraft && e.entry.runId != null) e.entry.runId!,
  };

  static int _newestFirst(EntryDetail a, EntryDetail b) {
    final t = b.entry.performedAt.utcMillis.compareTo(
      a.entry.performedAt.utcMillis,
    );
    return t != 0 ? t : b.entry.id.compareTo(a.entry.id);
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
