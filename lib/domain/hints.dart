/// The one-time hints (PRODUCT_SPEC section 24, HINT-1 to HINT-4) and the
/// backup reminder (section 25, BKP-1 to BKP-7). Pure rules; the seen
/// flags and instants live in the settings table outside `AppSettings`
/// (DATA_MODEL "Sprint 4"), so they never reach a backup.
library;

/// The hints with a permanent seen flag (H1 to H5). The backup reminder
/// (H6) is snoozed instead, see [BackupReminderRules].
enum Hint {
  /// H1, Log (65): the first set is added.
  firstSet('H1'),

  /// H2, Log (68): a first set is added and H1 was already shown.
  dateButton('H2'),

  /// H3, Home (69): the unfinished banner shows for the first time.
  unfinished('H3'),

  /// H4, Home (66): after the first finished exercise.
  swipe('H4'),

  /// H5, Home (67): the first time the streak pill appears.
  streak('H5');

  const Hint(this.id);

  /// The stored id (`hintsSeen` is a comma-separated list of these).
  final String id;

  static Hint? byId(String id) {
    for (final h in values) {
      if (h.id == id) return h;
    }
    return null;
  }
}

/// What a Home visit can show, in the PROPOSED order H3, H4, H5, H6
/// (HINT-2).
sealed class HomeHint {
  const HomeHint();
}

final class HomeSeenHint extends HomeHint {
  const HomeSeenHint(this.hint);
  final Hint hint;

  @override
  bool operator ==(Object other) => other is HomeSeenHint && other.hint == hint;

  @override
  int get hashCode => hint.hashCode;

  @override
  String toString() => 'HomeSeenHint($hint)';
}

final class HomeBackupHint extends HomeHint {
  const HomeBackupHint(this.reminder);
  final BackupReminder reminder;

  @override
  bool operator ==(Object other) =>
      other is HomeBackupHint && other.reminder == reminder;

  @override
  int get hashCode => reminder.hashCode;

  @override
  String toString() => 'HomeBackupHint($reminder)';
}

/// The per-install state the hints read.
final class TutorialState {
  const TutorialState({
    this.seen = const {},
    this.firstLaunchAt,
    this.lastExportAt,
    this.backupSnoozedUntil,
  });

  /// H1 to H5 already shown (HINT-1).
  final Set<Hint> seen;

  /// UTC ms of the first launch (U8); `null` before `prepare` wrote it.
  final int? firstLaunchAt;

  /// UTC ms of the last completed export (BKP-5); `null` = never.
  final int? lastExportAt;

  /// UTC ms until which "Got it" hides the backup card (BKP-5).
  final int? backupSnoozedUntil;

  /// The stored `hintsSeen` value: ids in enum order, comma-separated.
  static String encodeSeen(Set<Hint> seen) => [
    for (final h in Hint.values)
      if (seen.contains(h)) h.id,
  ].join(',');

  /// Unknown ids are ignored, so a later build's hint never breaks this one.
  static Set<Hint> decodeSeen(String? value) => {
    for (final id in (value ?? '').split(',')) ?Hint.byId(id.trim()),
  };

  @override
  bool operator ==(Object other) =>
      other is TutorialState &&
      other.seen.length == seen.length &&
      other.seen.containsAll(seen) &&
      other.firstLaunchAt == firstLaunchAt &&
      other.lastExportAt == lastExportAt &&
      other.backupSnoozedUntil == backupSnoozedUntil;

  @override
  int get hashCode => Object.hash(
    encodeSeen(seen),
    firstLaunchAt,
    lastExportAt,
    backupSnoozedUntil,
  );
}

/// One screen visit's choice (HINT-2): the first due hint is picked when
/// the visit starts showing one and kept until the visit ends; once it
/// is dismissed, nothing else shows in that visit.
final class HintVisit<T> {
  const HintVisit({this.shown, this.dismissed = false});

  /// The hint this visit picked, if any.
  final T? shown;
  final bool dismissed;

  /// What the visit shows now, given the hints due in priority order.
  /// A picked hint stays even when it is no longer due (the user just
  /// read it; it goes with "Got it" or the end of the visit).
  T? current(List<T> due) {
    if (dismissed) return null;
    return shown ?? (due.isEmpty ? null : due.first);
  }

  /// The visit after showing [hint] (no change once a hint was picked).
  HintVisit<T> show(T hint) => shown == null ? HintVisit(shown: hint) : this;

  HintVisit<T> dismiss() => HintVisit(shown: shown, dismissed: true);
}

abstract final class HintRules {
  /// H1 and H2 on the Log tab: due once the session has a set. H2 waits
  /// until H1 was shown (in an earlier visit, since a visit shows one).
  static List<Hint> logDue({required Set<Hint> seen, required int setCount}) {
    if (setCount < 1) return const [];
    if (!seen.contains(Hint.firstSet)) return const [Hint.firstSet];
    if (!seen.contains(Hint.dateButton)) return const [Hint.dateButton];
    return const [];
  }

  /// Home's hints in the order H3, H4, H5, H6 (HINT-2). Only the Home
  /// with a workout has hints: the empty Home explains itself (HINT-4).
  static List<HomeHint> homeDue({
    required Set<Hint> seen,
    required bool hasWorkout,
    required bool bannerShown,
    required int streak,
    required BackupReminder? backup,
  }) {
    if (!hasWorkout) return const [];
    return [
      if (bannerShown && !seen.contains(Hint.unfinished))
        const HomeSeenHint(Hint.unfinished),
      if (!seen.contains(Hint.swipe)) const HomeSeenHint(Hint.swipe),
      if (streak > 0 && !seen.contains(Hint.streak))
        const HomeSeenHint(Hint.streak),
      if (backup != null) HomeBackupHint(backup),
    ];
  }
}

/// The backup card (H6): the first version (70) or the repeat (71).
final class BackupReminder {
  const BackupReminder.first() : weeksOld = null;
  const BackupReminder.repeat(int weeks) : weeksOld = weeks;

  /// The last export's age in whole weeks (BKP-3); `null` = never exported.
  final int? weeksOld;

  bool get isRepeat => weeksOld != null;

  @override
  bool operator ==(Object other) =>
      other is BackupReminder && other.weeksOld == weeksOld;

  @override
  int get hashCode => weeksOld.hashCode;

  @override
  String toString() => 'BackupReminder($weeksOld)';
}

abstract final class BackupReminderRules {
  static const _day = Duration.millisecondsPerDay;

  /// BKP-2: 10 finished exercises (cardio included) or 14 days.
  static const firstAfterFinished = 10;
  static const firstAfterDays = 14;

  /// BKP-3: more than 12 weeks.
  static const repeatAfterDays = 84;

  /// BKP-5: "Got it" hides it for 4 weeks.
  static const snoozeDays = 28;

  static BackupReminder? due(
    TutorialState state, {
    required int finishedCount,
    required int nowMillis,
  }) {
    final snoozed = state.backupSnoozedUntil;
    if (snoozed != null && nowMillis < snoozed) return null;
    final exported = state.lastExportAt;
    if (exported == null) {
      final launch = state.firstLaunchAt ?? nowMillis;
      final first =
          finishedCount >= firstAfterFinished ||
          nowMillis - launch >= firstAfterDays * _day;
      return first ? const BackupReminder.first() : null;
    }
    final age = nowMillis - exported;
    if (age <= repeatAfterDays * _day) return null;
    return BackupReminder.repeat(age ~/ (7 * _day));
  }

  /// The `backupHintSnoozedUntil` written by "Got it".
  static int snoozeUntil(int nowMillis) => nowMillis + snoozeDays * _day;
}

/// How long ago the last export was (BKP-6, PROPOSED): under 1 day
/// "today", 1 to 6 days, then whole weeks (rounded down). Elapsed time,
/// not calendar days.
sealed class ExportAge {
  const ExportAge();

  static ExportAge of(int exportedAtMillis, int nowMillis) {
    final days = (nowMillis - exportedAtMillis) ~/ Duration.millisecondsPerDay;
    if (days < 1) return const ExportToday();
    if (days < 7) return ExportDays(days);
    return ExportWeeks(days ~/ 7);
  }
}

final class ExportToday extends ExportAge {
  const ExportToday();

  @override
  bool operator ==(Object other) => other is ExportToday;

  @override
  int get hashCode => 0;
}

final class ExportDays extends ExportAge {
  const ExportDays(this.days);
  final int days;

  @override
  bool operator ==(Object other) => other is ExportDays && other.days == days;

  @override
  int get hashCode => days.hashCode;
}

final class ExportWeeks extends ExportAge {
  const ExportWeeks(this.weeks);
  final int weeks;

  @override
  bool operator ==(Object other) =>
      other is ExportWeeks && other.weeks == weeks;

  @override
  int get hashCode => weeks.hashCode;
}
