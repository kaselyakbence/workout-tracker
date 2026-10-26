import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/hints.dart';

const day = Duration.millisecondsPerDay;
const now = 1000 * day;

void main() {
  group('seen flags', () {
    test('round-trip in enum order, unknown ids ignored', () {
      expect(TutorialState.encodeSeen({Hint.swipe, Hint.firstSet}), 'H1,H4');
      expect(TutorialState.encodeSeen({}), '');
      expect(TutorialState.decodeSeen('H4, H1,H9,,x'), {
        Hint.firstSet,
        Hint.swipe,
      });
      expect(TutorialState.decodeSeen(null), isEmpty);
    });
  });

  group('HintRules.logDue (H1, H2)', () {
    test('nothing before the first set', () {
      expect(HintRules.logDue(seen: {}, setCount: 0), isEmpty);
    });

    test('H1 first, then H2, then nothing', () {
      expect(HintRules.logDue(seen: {}, setCount: 1), [Hint.firstSet]);
      expect(HintRules.logDue(seen: {Hint.firstSet}, setCount: 3), [
        Hint.dateButton,
      ]);
      expect(
        HintRules.logDue(seen: {Hint.firstSet, Hint.dateButton}, setCount: 1),
        isEmpty,
      );
    });
  });

  group('HintRules.homeDue (HINT-2, HINT-4)', () {
    List<HomeHint> due({
      Set<Hint> seen = const {},
      bool hasWorkout = true,
      bool banner = false,
      int streak = 0,
      BackupReminder? backup,
    }) => HintRules.homeDue(
      seen: seen,
      hasWorkout: hasWorkout,
      bannerShown: banner,
      streak: streak,
      backup: backup,
    );

    test('the empty Home has no hint', () {
      expect(
        due(
          hasWorkout: false,
          banner: true,
          streak: 1,
          backup: const BackupReminder.first(),
        ),
        isEmpty,
      );
    });

    test('order H3, H4, H5, H6', () {
      expect(due(banner: true, streak: 2, backup: const .first()), [
        const HomeSeenHint(Hint.unfinished),
        const HomeSeenHint(Hint.swipe),
        const HomeSeenHint(Hint.streak),
        const HomeBackupHint(BackupReminder.first()),
      ]);
    });

    test('seen hints and absent triggers drop out', () {
      expect(due(seen: {Hint.swipe}), isEmpty);
      expect(due(seen: {Hint.swipe}, streak: 1), [
        const HomeSeenHint(Hint.streak),
      ]);
      expect(due(seen: {Hint.swipe, Hint.unfinished}, banner: true), isEmpty);
    });
  });

  group('HintVisit (one per visit)', () {
    test('picks the first due hint and keeps it', () {
      var v = const HintVisit<Hint>();
      expect(v.current([Hint.swipe, Hint.streak]), Hint.swipe);
      v = v.show(Hint.swipe);
      // Seen now (no longer due), but the visit keeps showing it.
      expect(v.current([Hint.streak]), Hint.swipe);
      expect(v.show(Hint.streak).shown, Hint.swipe);
    });

    test('after Got it nothing else shows in that visit', () {
      final v = const HintVisit<Hint>().show(Hint.swipe).dismiss();
      expect(v.current([Hint.streak]), isNull);
    });
  });

  group('BackupReminderRules (BKP-2, BKP-3, BKP-5)', () {
    BackupReminder? due(TutorialState s, {int finished = 0, int at = now}) =>
        BackupReminderRules.due(s, finishedCount: finished, nowMillis: at);

    const fresh = TutorialState(firstLaunchAt: now - 13 * day);

    test('first version after 10 finished exercises or 14 days', () {
      expect(due(fresh, finished: 9), isNull);
      expect(due(fresh, finished: 10), const BackupReminder.first());
      expect(due(fresh, at: now + day), const BackupReminder.first());
      expect(due(fresh, at: now + day - 1), isNull);
    });

    test('repeat version after more than 84 days, with the real age', () {
      const exported = TutorialState(
        firstLaunchAt: 0,
        lastExportAt: now - 84 * day,
      );
      expect(due(exported, finished: 500), isNull);
      expect(due(exported, at: now + 1), const BackupReminder.repeat(12));
      expect(
        due(exported, at: now + 14 * day),
        const BackupReminder.repeat(14),
      );
    });

    test('Got it snoozes it for 28 days', () {
      final until = BackupReminderRules.snoozeUntil(now);
      expect(until, now + 28 * day);
      final s = TutorialState(firstLaunchAt: 0, backupSnoozedUntil: until);
      expect(due(s, finished: 20), isNull);
      expect(due(s, finished: 20, at: until - 1), isNull);
      expect(due(s, finished: 20, at: until), const BackupReminder.first());
    });

    test('a recent export clears it', () {
      const s = TutorialState(firstLaunchAt: 0, lastExportAt: now - day);
      expect(due(s, finished: 50), isNull);
    });
  });

  group('ExportAge (BKP-6)', () {
    test('today, days, then whole weeks', () {
      expect(ExportAge.of(now, now), const ExportToday());
      expect(ExportAge.of(now - day + 1, now), const ExportToday());
      expect(ExportAge.of(now - day, now), const ExportDays(1));
      expect(ExportAge.of(now - 6 * day, now), const ExportDays(6));
      expect(ExportAge.of(now - 7 * day, now), const ExportWeeks(1));
      expect(ExportAge.of(now - 27 * day, now), const ExportWeeks(3));
    });

    test('an export in the future (clock change) reads as today', () {
      expect(ExportAge.of(now + day, now), const ExportToday());
    });
  });
}
