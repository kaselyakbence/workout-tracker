import '../core/time.dart';
import 'draft_policy.dart';
import 'hold.dart';
import 'models/models.dart';

/// An exercise or cardio activity in progress (LIVE-1).
final class RunningItem {
  const RunningItem({
    required this.startedAtMillis,
    required this.startedOn,
    this.setCount = 0,
    this.durationSeconds,
  });

  /// When its draft was created or its stopwatch started (A154).
  final int startedAtMillis;

  /// The local date of [startedAtMillis] ("yesterday", LIVE-3).
  final LocalDate startedOn;

  /// The draft's sets; 0 while only the stopwatch runs.
  final int setCount;

  /// A cardio session's time so far.
  final int? durationSeconds;
}

/// Which items are in progress and their place in the Exercises, Cardio
/// and Routines lists (LIVE-1 to LIVE-6). Only those three screens apply
/// it: the repositories, pickers and Home keep their own order.
abstract final class RunningItems {
  /// The running exercises and activities by exercise id (LIVE-1): the
  /// [drafts] with a set or a cardio duration, and the exercise of a
  /// [hold] before its first set. Drafts past their expiry that are not
  /// purged yet are left out, as in the Home banner (A154).
  static Map<String, RunningItem> of({
    required List<EntryDetail> drafts,
    required Hold? hold,
    required ZonedInstant now,
    required int retentionDays,
  }) {
    LocalDate dayOf(int millis) =>
        ZonedInstant(millis, now.offsetMinutes).localDate;
    final out = <String, RunningItem>{
      if (hold != null)
        hold.exerciseId: RunningItem(
          startedAtMillis: hold.startedAtMillis,
          startedOn: dayOf(hold.startedAtMillis),
        ),
    };
    for (final d in drafts) {
      final e = d.entry;
      if (!e.isDraft || (d.sets.isEmpty && e.durationSeconds == null)) continue;
      if (DraftPolicy.isExpired(
        createdAtMillis: e.createdAtMillis,
        retentionDays: retentionDays,
        nowMillis: now.utcMillis,
      )) {
        continue;
      }
      out[e.exerciseId] = RunningItem(
        startedAtMillis: e.createdAtMillis,
        startedOn: dayOf(e.createdAtMillis),
        setCount: d.sets.length,
        durationSeconds: e.durationSeconds,
      );
    }
    return out;
  }

  /// [items] with the running ones first, the most recently started on top
  /// (LIVE-2); the rest, and running items started together, keep their
  /// order.
  static List<ExerciseSummary> onTop(
    List<ExerciseSummary> items,
    Map<String, RunningItem> running,
  ) {
    int? startOf(int i) => running[items[i].exercise.id]?.startedAtMillis;
    final top = [
      for (var i = 0; i < items.length; i++)
        if (startOf(i) != null) i,
    ];
    if (top.isEmpty) return items;
    top.sort((a, b) {
      final c = startOf(b)!.compareTo(startOf(a)!);
      return c != 0 ? c : a.compareTo(b);
    });
    return [
      for (final i in top) items[i],
      for (var i = 0; i < items.length; i++)
        if (startOf(i) == null) items[i],
    ];
  }

  /// [routines] with the one of the active run first (LIVE-2).
  static List<Routine> routineOnTop(
    List<Routine> routines,
    String? activeRoutineId,
  ) => [
    for (final r in routines)
      if (r.id == activeRoutineId) r,
    for (final r in routines)
      if (r.id != activeRoutineId) r,
  ];
}
