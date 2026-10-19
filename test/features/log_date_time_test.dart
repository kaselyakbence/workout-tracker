import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/shared/widgets/bottom_action_bar.dart';
import 'package:workoutlog/shared/widgets/set_row.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'log_test.dart' show openLog, stopTimer;

/// Sprint 3, phase T2: the Log screen's date/time button and modal
/// (LOG-1', LOG-11, LOG-12, N15) and the kg | lb switch (UNIT-13, N19).
void main() {
  final dot = find.byKey(const ValueKey('dateTimeChangedDot'));

  Future<void> openModal(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel(Strings.changeDateTime));
    await tester.pumpAndSettle();
  }

  /// Picks day [day] of the shown month in the platform date picker.
  Future<void> pickDay(WidgetTester tester, String dateLabel, int day) async {
    await tester.tap(find.bySemanticsLabel(Strings.dateChip(dateLabel)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('$day'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }

  /// Picks [hour]:[minute] (24 h) for the field showing [timeLabel], typed
  /// in the platform time picker's input mode. The picker follows the
  /// Material localizations, which may use a 12-hour clock with AM/PM.
  Future<void> pickTime(
    WidgetTester tester,
    String timeLabel,
    int hour,
    int minute,
  ) async {
    await tester.tap(find.bySemanticsLabel(Strings.timeChip(timeLabel)));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    final picker = find.byType(TimePickerDialog);
    final fields = find.descendant(
      of: picker,
      matching: find.byType(TextField),
    );
    final amPm = find.descendant(of: picker, matching: find.text('PM'));
    final twelve = amPm.evaluate().isNotEmpty;
    final shown = twelve ? (hour % 12 == 0 ? 12 : hour % 12) : hour;
    await tester.enterText(fields.at(0), '$shown');
    await tester.enterText(fields.at(1), '$minute'.padLeft(2, '0'));
    if (twelve) {
      await tester.tap(
        find.descendant(
          of: picker,
          matching: find.text(hour < 12 ? 'AM' : 'PM'),
        ),
      );
    }
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(picker, findsNothing, reason: 'the picker accepted the time');
  }

  Future<EntryDetail?> draftOf(WidgetTester tester, TestRepos r) async =>
      (await db(tester, () => r.entries.watchDrafts().first)).firstOrNull;

  Future<Exercise> bench(TestRepos r) => r.exercises.create(name: 'Bench');

  group('Date and time modal (LOG-11)', () {
    testWidgets('shows the time, no Reset while unchanged; Cancel keeps it', (
      tester,
    ) async {
      final env = await openLog(tester, setUp: bench);
      await openModal(tester);
      expect(find.text(Strings.dateTimeTitle), findsOneWidget);
      expect(find.text(Strings.dateTimeNote), findsOneWidget);
      expect(find.text('12/10/2026'), findsOneWidget);
      expect(find.text('17:00'), findsOneWidget);
      expect(find.text(Strings.resetToNow), findsNothing);

      await pickDay(tester, '12/10/2026', 10);
      expect(find.text('10/10/2026'), findsOneWidget);
      expect(find.text(Strings.resetToNow), findsOneWidget);
      await tester.tap(find.text(Strings.cancel));
      await tester.pumpAndSettle();
      expect(dot, findsNothing);
      expect(find.text('THIS SESSION'), findsOneWidget);
      expect(await draftOf(tester, env.r), isNull);
    });

    testWidgets('future days cannot be picked (TIME-5)', (tester) async {
      await openLog(tester, setUp: bench);
      await openModal(tester);
      await tester.tap(find.bySemanticsLabel(Strings.dateChip('12/10/2026')));
      await tester.pumpAndSettle();
      // 13 Oct is after "today": shown but disabled.
      await tester.tap(find.text('13'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('12/10/2026'), findsOneWidget);
    });

    testWidgets('a future time is refused; an earlier one marks the '
        'session (TIME-5, LOG-12)', (tester) async {
      await openLog(tester, setUp: bench);
      await openModal(tester);
      await pickTime(tester, '17:00', 18, 30);
      expect(find.text('17:00'), findsOneWidget);
      expect(find.text('18:30'), findsNothing);
      expect(find.text(Strings.noFutureTimes), findsOneWidget);
      expect(find.text(Strings.resetToNow), findsNothing);

      await pickTime(tester, '17:00', 9, 0);
      expect(find.text('09:00'), findsOneWidget);
      expect(find.text(Strings.resetToNow), findsOneWidget);
      await tester.tap(find.text(Strings.done));
      await tester.pumpAndSettle();
      expect(dot, findsOneWidget);
      expect(find.text('THIS SESSION · 12/10 09:00'), findsOneWidget);
    });
  });

  group('changed time (LOG-12)', () {
    testWidgets('a new session keeps the picked time for its first set, '
        'and the marker survives leaving and resuming', (tester) async {
      final env = await openLog(tester, setUp: bench);
      await openModal(tester);
      await pickDay(tester, '12/10/2026', 10);
      await tester.tap(find.text(Strings.done));
      await tester.pumpAndSettle();
      expect(dot, findsOneWidget);
      expect(find.text('THIS SESSION · 10/10 17:00'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel(Strings.increaseReps));
      await tester.tap(find.text(Strings.addSet));
      await settle(tester);
      final draft = (await draftOf(tester, env.r))!;
      expect(draft.entry.performedAt.localDate, LocalDate(2026, 10, 10));
      stopTimer(env.container);

      // Leave (Home) and resume from the banner.
      env.container.read(routerProvider).go(Routes.home);
      await settle(tester);
      expect(find.text('Unfinished: Bench'), findsOneWidget);
      env.container
          .read(routerProvider)
          .go(Routes.exercise(draft.entry.exerciseId));
      await settle(tester);
      expect(dot, findsOneWidget);
      expect(find.text('THIS SESSION · 10/10 17:00'), findsOneWidget);
    });

    testWidgets('an unchanged session is stamped at its first set, so a '
        'late first set is not marked (A58)', (tester) async {
      final env = await openLog(tester, setUp: bench);
      env.clock.advance(const Duration(minutes: 5)); // the screen stays open
      await tester.tap(find.bySemanticsLabel(Strings.increaseReps));
      await tester.tap(find.text(Strings.addSet));
      await settle(tester);
      final draft = (await draftOf(tester, env.r))!;
      expect(draft.entry.performedAt.utcMillis, draft.entry.createdAtMillis);
      expect(dot, findsNothing);
      expect(find.text('THIS SESSION'), findsOneWidget);
      stopTimer(env.container);
    });

    testWidgets('changing a draft saves at once; Reset goes back to its '
        'created time and removes the marker', (tester) async {
      final env = await openLog(
        tester,
        setUp: (r) async {
          final x = await bench(r);
          await r.entries.addDraftSet(
            exerciseId: x.id,
            set: const SetData(reps: 5, weightKg: 50),
            performedAt: ZonedInstant.fromDateTime(DateTime(2026, 10, 12, 17)),
          );
          return x;
        },
      );
      expect(dot, findsNothing);
      await openModal(tester);
      await pickDay(tester, '12/10/2026', 9);
      await tester.tap(find.text(Strings.done));
      await settle(tester);
      expect(dot, findsOneWidget);
      expect(
        (await draftOf(tester, env.r))!.entry.performedAt.localDate,
        LocalDate(2026, 10, 9),
      );

      await openModal(tester);
      expect(find.text('09/10/2026'), findsOneWidget);
      await tester.tap(find.text(Strings.resetToNow));
      await tester.pump();
      expect(find.text('12/10/2026'), findsOneWidget);
      expect(find.text(Strings.resetToNow), findsNothing);
      await tester.tap(find.text(Strings.done));
      await settle(tester);
      expect(dot, findsNothing);
      final draft = (await draftOf(tester, env.r))!;
      expect(draft.entry.performedAt.utcMillis, draft.entry.createdAtMillis);
    });

    testWidgets('a draft less than a minute from its created time is not '
        'marked (A58)', (tester) async {
      await openLog(
        tester,
        setUp: (r) async {
          final x = await bench(r);
          // Created at 17:00:00, performed 30 s earlier.
          await r.entries.addDraftSet(
            exerciseId: x.id,
            set: const SetData(reps: 5, weightKg: 50),
            performedAt: ZonedInstant.fromDateTime(
              DateTime(2026, 10, 12, 16, 59, 30),
            ),
          );
          return x;
        },
      );
      expect(dot, findsNothing);
      expect(find.text('THIS SESSION'), findsOneWidget);
      await openModal(tester);
      expect(find.text(Strings.resetToNow), findsNothing);
    });

    testWidgets('the button is labelled and says when the time is changed', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await openLog(
        tester,
        setUp: (r) async {
          final x = await bench(r);
          await r.entries.addDraftSet(
            exerciseId: x.id,
            set: const SetData(reps: 5, weightKg: 50),
            performedAt: ZonedInstant.fromDateTime(DateTime(2026, 10, 10, 9)),
          );
          return x;
        },
      );
      final button = find.bySemanticsLabel(Strings.changeDateTime);
      expect(tester.getSize(button), const Size(54, 54));
      expect(
        tester.getSemantics(button),
        isSemantics(
          label: Strings.changeDateTime,
          value: Strings.sessionTimeChanged('10/10 09:00'),
          isButton: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });
  });

  group('kg | lb switch (UNIT-13)', () {
    Future<Exercise> benchWithDraft(TestRepos r) async {
      final x = await bench(r);
      await r.entries.addDraftSet(
        exerciseId: x.id,
        set: SetData(
          reps: 8,
          weightKg: UnitConverter.displayToKg(88, WeightUnit.lb),
        ),
        performedAt: ZonedInstant.fromDateTime(DateTime(2026, 10, 12, 17)),
      );
      return x;
    }

    testWidgets('switching converts the number and sets the exercise unit; '
        'stored kg and the Settings unit stay', (tester) async {
      final env = await openLog(tester, setUp: benchWithDraft);
      // Settings is lb; the exercise follows it. Set 2 pre-fills from set 1.
      expect(find.text('88'), findsOneWidget);
      final before = (await draftOf(tester, env.r))!.sets.single.weightKg;

      await tester.tap(find.bySemanticsLabel(Strings.useKg));
      await settle(tester);
      expect(find.text('39.92'), findsOneWidget);
      expect(find.text('8 reps × 39.92 kg'), findsOneWidget);
      final x = await _bench(tester, env.r);
      expect(x.weightUnit, WeightUnit.kg);
      final settings = await db(tester, () => env.r.settings.load());
      expect(settings.weightUnit, WeightUnit.lb);
      expect((await draftOf(tester, env.r))!.sets.single.weightKg, before);

      // Steps are now in kg; switching back shows lb again, exactly.
      await tester.tap(find.bySemanticsLabel(Strings.increaseWeight));
      await tester.pump();
      expect(find.text('40.92'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(Strings.useLb));
      await settle(tester);
      expect(find.text('90.21'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(Strings.decreaseWeight));
      await tester.tap(find.bySemanticsLabel(Strings.useKg));
      await settle(tester);
      expect(find.text('40.46'), findsOneWidget);
    });

    testWidgets('the exercise then shows kg in History and Graph', (
      tester,
    ) async {
      await openLog(
        tester,
        setUp: (r) async {
          final x = await benchWithDraft(r);
          final d = (await r.entries.draftFor(x.id))!;
          await r.entries.finishDraft(d.entry.id);
          return x;
        },
      );
      await tester.tap(find.bySemanticsLabel(Strings.useKg));
      await settle(tester);
      await tester.tap(find.text(Strings.tabHistory));
      await settle(tester);
      expect(find.text('8 reps × 39.92 kg'), findsOneWidget);
      await tester.tap(find.text(Strings.tabGraph));
      await settle(tester);
      expect(find.textContaining('kg'), findsWidgets);
      expect(find.textContaining('lb'), findsNothing);
    });

    testWidgets('the chosen unit stays with the exercise only', (tester) async {
      final env = await openLog(
        tester,
        setUp: (r) async {
          await r.exercises.create(name: 'Squat');
          return benchWithDraft(r);
        },
      );
      final benchId = (await draftOf(tester, env.r))!.entry.exerciseId;
      await tester.tap(find.bySemanticsLabel(Strings.useKg));
      await settle(tester);

      final router = env.container.read(routerProvider);
      router.go(Routes.exercises);
      await settle(tester);
      router.go(Routes.exercise(benchId));
      await settle(tester);
      expect(
        tester.getSemantics(find.bySemanticsLabel(Strings.useKg)),
        isSemantics(isSelected: true),
      );
      expect(find.text('39.92'), findsOneWidget);

      final squat = (await db(
        tester,
        () => env.r.exercises.watchSummaries().first,
      )).singleWhere((s) => s.exercise.name == 'Squat').exercise;
      router.go(Routes.exercise(squat.id));
      await settle(tester);
      expect(
        tester.getSemantics(find.bySemanticsLabel(Strings.useLb)),
        isSemantics(isSelected: true),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel(Strings.useKg)),
        isSemantics(isSelected: false),
      );
    });

    testWidgets('switching a pre-filled weight keeps its exact kg', (
      tester,
    ) async {
      final env = await openLog(tester, setUp: benchWithDraft);
      final kg = UnitConverter.displayToKg(88, WeightUnit.lb);
      expect(find.text('88'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(Strings.useKg));
      await settle(tester);
      await tester.tap(find.text(Strings.addSet));
      await settle(tester);
      final sets = (await draftOf(tester, env.r))!.sets;
      expect(sets, hasLength(2));
      expect(sets.last.weightKg, kg);
      stopTimer(env.container);
    });

    testWidgets('tapping the unit in use changes nothing', (tester) async {
      final env = await openLog(tester, setUp: benchWithDraft);
      await tester.tap(find.bySemanticsLabel(Strings.useLb));
      await settle(tester);
      final x = await _bench(tester, env.r);
      expect(x.weightUnit, isNull); // still follows Settings
    });
  });

  testWidgets('six sets fit above the bottom bar at 390 x 844 (N15)', (
    tester,
  ) async {
    final clock = FakeClock(DateTime(2026, 10, 12, 17));
    final r = TestRepos.over(openTestDb(), clock);
    final x = (await tester.runAsync(() async {
      await r.settings.setWeightUnit(WeightUnit.lb);
      final x = await r.exercises.create(name: 'Bench');
      for (var i = 0; i < 6; i++) {
        await r.entries.addDraftSet(
          exerciseId: x.id,
          set: const SetData(reps: 8, weightKg: 40),
          performedAt: ZonedInstant.fromDateTime(DateTime(2026, 10, 12, 17)),
        );
      }
      return x;
    }))!;
    await pumpApp(
      tester,
      db: r.db,
      clock: clock,
      location: Routes.exercise(x.id),
    );
    await settle(tester);
    final barTop = tester.getRect(find.byType(BottomActionBar)).top;
    final rows = find.byType(SetRow);
    expect(rows, findsNWidgets(6));
    expect(tester.getRect(rows.at(5)).bottom, lessThanOrEqualTo(barTop));
  });
}

/// The only exercise in [r], as stored now.
Future<Exercise> _bench(WidgetTester tester, TestRepos r) async => (await db(
  tester,
  () => r.exercises.watchSummaries().first,
)).single.exercise;
