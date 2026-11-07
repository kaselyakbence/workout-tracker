import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/providers.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/settings/app_settings.dart';
import 'package:workoutlog/domain/streak_reminders.dart';
import 'package:workoutlog/features/settings/reminders_card.dart';
import 'package:workoutlog/shared/widgets/app_switch.dart';

import '../helpers/a11y.dart';
import '../helpers/fake_clock.dart';
import '../helpers/fake_streak_reminders.dart';
import '../helpers/fake_timer_notifier.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'history_test.dart' show finished;
import 'home_test.dart' show s;
import 'streak_test.dart' show seedStreak;

typedef Opened = ({
  TestRepos repos,
  ProviderContainer container,
  FakeTimerNotifier notifier,
  FakeStreakReminderNotifier reminders,
  FakeSystemSettingsOpener system,
});

/// Settings over the 4-week streak profile (today Mon 12 Oct 2026 17:00,
/// Monday weeks, nothing this week yet).
Future<Opened> openSettings(
  WidgetTester tester, {
  bool allowed = false,
  bool grant = true,
  bool streak = true,
  Future<void> Function(TestRepos r)? seed,
}) async {
  final clock = FakeClock(DateTime(2026, 10, 12, 17));
  final r = TestRepos.over(openTestDb(), clock);
  await tester.runAsync(() async {
    if (streak) await seedStreak(r);
    await seed?.call(r);
  });
  final notifier = FakeTimerNotifier(
    allowed: allowed,
    grantNotifications: grant,
  );
  final reminders = FakeStreakReminderNotifier();
  final system = FakeSystemSettingsOpener();
  final container = await pumpApp(
    tester,
    db: r.db,
    clock: clock,
    location: Routes.settings,
    notifier: notifier,
    reminders: reminders,
    systemSettings: system,
  );
  await settle(tester);
  await reveal(tester, find.text(Strings.streakSaver));
  return (
    repos: r,
    container: container,
    notifier: notifier,
    reminders: reminders,
    system: system,
  );
}

AppSwitch saverSwitch(WidgetTester tester) => tester.widget<AppSwitch>(
  find.descendant(
    of: find.byType(RemindersCard),
    matching: find.byType(AppSwitch),
  ),
);

Future<void> tapSaver(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(RemindersCard),
      matching: find.byType(AppSwitch),
    ),
  );
  await settle(tester);
}

/// The stored switch and refusal flag.
Future<ReminderState> stored(WidgetTester tester, Opened o) =>
    db(tester, () => o.repos.install.watchStreakReminders().first);

int local(int m, int d, int h) =>
    DateTime(2026, m, d, h).millisecondsSinceEpoch;

void main() {
  testWidgets('the card: off by default, nothing scheduled (REM-2)', (
    tester,
  ) async {
    final o = await openSettings(tester);
    expect(find.text(Strings.settingsReminders.toUpperCase()), findsOneWidget);
    expect(find.text(Strings.streakSaverHint), findsOneWidget);
    expect(saverSwitch(tester).value, isFalse);
    expect(saverSwitch(tester).onChanged, isNotNull);
    expect(o.reminders.scheduled, isEmpty);
    expect(await stored(tester, o), (enabled: false, denied: false));
  });

  testWidgets('Not now leaves the switch off and asks nothing (REM-7)', (
    tester,
  ) async {
    final o = await openSettings(tester);
    await tapSaver(tester);
    expect(find.text(Strings.allowRemindersTitle), findsOneWidget);
    expect(find.text(Strings.allowRemindersBody), findsOneWidget);
    await tester.tap(find.text(Strings.notNow));
    await settle(tester);
    expect(find.text(Strings.allowRemindersTitle), findsNothing);
    expect(o.notifier.requests, 0);
    expect(saverSwitch(tester).value, isFalse);
    expect(o.reminders.scheduled, isEmpty);
  });

  testWidgets('Continue and allowed: on, and the week planned (REM-3 to 5)', (
    tester,
  ) async {
    final o = await openSettings(tester);
    await tapSaver(tester);
    await tester.tap(find.text(Strings.continueLabel));
    await settle(tester);
    expect(o.notifier.requests, 1);
    expect(saverSwitch(tester).value, isTrue);
    expect(await stored(tester, o), (enabled: true, denied: false));
    expect(o.reminders.scheduled, [
      (
        id: ReminderRules.idFor(LocalDate(2026, 10, 15)),
        atMillis: local(10, 15, 18),
        title: 'Your 4-week streak is at risk',
        body: 'No workout yet this week. Train by Sunday to keep it going.',
      ),
      (
        id: ReminderRules.idFor(LocalDate(2026, 10, 17)),
        atMillis: local(10, 17, 18),
        title: 'Your streak ends tomorrow night',
        body: 'One workout keeps all 4 weeks. Even a short one counts.',
      ),
    ]);
  });

  testWidgets('already allowed: on at once, no question (A-row X6)', (
    tester,
  ) async {
    final o = await openSettings(tester, allowed: true);
    await tapSaver(tester);
    expect(find.text(Strings.allowRemindersTitle), findsNothing);
    expect(saverSwitch(tester).value, isTrue);
    expect(o.reminders.scheduled, hasLength(2));
    // Off again: everything cancelled.
    await tapSaver(tester);
    expect(saverSwitch(tester).value, isFalse);
    expect(o.reminders.scheduled, isEmpty);
  });

  testWidgets('refused: disabled, the notice and Android settings (REM-7)', (
    tester,
  ) async {
    final o = await openSettings(tester, grant: false);
    await tapSaver(tester);
    await tester.tap(find.text(Strings.continueLabel));
    await settle(tester);
    expect(saverSwitch(tester).value, isFalse);
    expect(saverSwitch(tester).onChanged, isNull);
    expect(find.text(Strings.notificationsOffNotice), findsOneWidget);
    expect(o.reminders.scheduled, isEmpty);
    expect(await stored(tester, o), (enabled: false, denied: true));
    // The disabled switch does nothing.
    await tapSaver(tester);
    expect(find.text(Strings.allowRemindersTitle), findsNothing);

    await tester.tap(find.text(Strings.openAndroidSettings));
    await settle(tester);
    expect(o.system.opened, 1);

    // Allowed in Android, then back in the app: the plain switch again.
    o.notifier.allowed = true;
    o.container.read(resumeCountProvider.notifier).bump();
    await settle(tester);
    expect(find.text(Strings.notificationsOffNotice), findsNothing);
    expect(saverSwitch(tester).onChanged, isNotNull);
    expect(saverSwitch(tester).value, isFalse);
    expect((await stored(tester, o)).denied, isFalse);
  });

  testWidgets('revoked in Android while on: blocked, nothing scheduled', (
    tester,
  ) async {
    final o = await openSettings(
      tester,
      allowed: true,
      seed: (r) => r.install.setStreakReminders(true),
    );
    expect(saverSwitch(tester).value, isTrue);
    expect(o.reminders.scheduled, hasLength(2));
    o.notifier.allowed = false;
    o.container.read(resumeCountProvider.notifier).bump();
    await settle(tester);
    expect(saverSwitch(tester).onChanged, isNull);
    expect(find.text(Strings.notificationsOffNotice), findsOneWidget);
    expect(o.reminders.scheduled, isEmpty);
  });

  testWidgets('a workout this week cancels the rest of the week (REM-4)', (
    tester,
  ) async {
    final o = await openSettings(
      tester,
      allowed: true,
      seed: (r) => r.install.setStreakReminders(true),
    );
    expect(o.reminders.scheduled, hasLength(2));
    await tester.runAsync(() async {
      final squat = (await o.repos.exercises.watchSummaries().first).single;
      await finished(o.repos, squat.exercise, at(2026, 10, 12, 9), [s(5, 100)]);
    });
    await settle(tester);
    // This week is safe; next week protects the 5-week streak.
    expect(o.reminders.scheduled.map((r) => r.atMillis), [
      local(10, 22, 18),
      local(10, 24, 18),
    ]);
    expect(o.reminders.scheduled.first.title, 'Your 5-week streak is at risk');
  });

  testWidgets('Sunday weeks: Wednesday and Friday, "by Saturday" (REM-3)', (
    tester,
  ) async {
    final o = await openSettings(
      tester,
      allowed: true,
      seed: (r) async {
        await r.install.setStreakReminders(true);
        await r.settings.setWeekStart(WeekStart.sun);
      },
    );
    expect(o.reminders.scheduled.map((r) => r.atMillis), [
      local(10, 14, 18),
      local(10, 16, 18),
    ]);
    expect(
      o.reminders.scheduled.first.body,
      'No workout yet this week. Train by Saturday to keep it going.',
    );
    // Changing the week start re-plans.
    await db(tester, () => o.repos.settings.setWeekStart(WeekStart.mon));
    await settle(tester);
    expect(o.reminders.scheduled.map((r) => r.atMillis), [
      local(10, 15, 18),
      local(10, 17, 18),
    ]);
  });

  testWidgets('no streak of 2 weeks: on, but nothing to send (REM-4)', (
    tester,
  ) async {
    final o = await openSettings(tester, allowed: true, streak: false);
    await tapSaver(tester);
    expect(saverSwitch(tester).value, isTrue);
    expect(o.reminders.scheduled, isEmpty);
  });

  testWidgets('the texts read the real last day of the week (REM-5)', (
    tester,
  ) async {
    expect(Strings.reminderAtRiskBody(DateTime.sunday), contains('Sunday'));
    expect(Strings.reminderAtRiskBody(DateTime.saturday), contains('Saturday'));
    expect(Strings.reminderAtRiskTitle(12), 'Your 12-week streak is at risk');
    expect(
      Strings.reminderEndsBody(12),
      'One workout keeps all 12 weeks. Even a short one counts.',
    );
  });

  testWidgets('a11y: the card, the notice and the question', (tester) async {
    final handle = tester.ensureSemantics();
    await openSettings(tester, grant: false);
    expect(find.bySemanticsLabel(Strings.streakSaver), findsOneWidget);
    await tapSaver(tester);
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(activatableButtonGuideline));
    await tester.tap(find.text(Strings.continueLabel));
    await settle(tester);
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(activatableButtonGuideline));
    handle.dispose();
  });
}
