import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/settings/app_settings.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'history_test.dart' show finished, lb;
import 'home_test.dart' show s, seedSampleWorkout;

/// The sample body measurements (entered in lb, +01:00).
Future<void> seedBody(TestRepos r) async {
  for (final (m, d, h, min, w, fat) in const [
    (2, 24, 18, 6, 65.5, 12.0),
    (3, 11, 11, 27, 64.2, 13.0),
    (3, 25, 15, 45, 63.5, 11.0),
  ]) {
    await r.body.add(
      BodyMeasurementInput(
        measuredAt: at(2026, m, d, h, min, 60),
        weightKg: lb(w),
        bodyFatPercent: fat,
      ),
    );
  }
}

Future<TestRepos> open(
  WidgetTester tester,
  String location, [
  Future<void> Function(TestRepos r)? seed,
]) async {
  useTallView(tester);
  final clock = FakeClock(DateTime(2026, 10, 12, 17));
  final r = TestRepos.over(openTestDb(), clock);
  await tester.runAsync(() async {
    await r.settings.setWeightUnit(WeightUnit.lb);
    await seed?.call(r);
  });
  await pumpApp(tester, db: r.db, clock: clock, location: location);
  await settle(tester);
  return r;
}

void main() {
  group('Tools (6)', () {
    testWidgets('four tiles; History opens History (all)', (tester) async {
      await open(tester, Routes.tools);
      for (final tool in Strings.tools) {
        expect(find.text(tool.title), findsOneWidget);
        if (tool.subtitle.isNotEmpty) {
          expect(find.text(tool.subtitle), findsOneWidget);
        }
      }
      // BKP-6: the Import / Export tile shows the last export's age.
      expect(find.text(Strings.neverExported), findsOneWidget);
      await tester.tap(find.text('All exercises'));
      await settle(tester);
      expect(find.text(Strings.historyEmptyTitle), findsOneWidget);
    });

    testWidgets('Import / Export opens the Import / Export dialog', (
      tester,
    ) async {
      await open(tester, Routes.tools);
      await tester.tap(find.text('Never exported'));
      await tester.pumpAndSettle();
      expect(find.text(Strings.exportBackup), findsOneWidget);
    });
  });

  group('History (all) (11, 21)', () {
    testWidgets('empty: No history yet; Log an exercise opens Exercises', (
      tester,
    ) async {
      await open(tester, Routes.toolsHistory);
      expect(find.text(Strings.historyAllEmptyBody), findsOneWidget);
      expect(find.text('05/10/2026'), findsOneWidget);
      expect(find.text('12/10/2026'), findsOneWidget);
      await tester.tap(find.text(Strings.logAnExercise));
      await settle(tester);
      expect(find.text(Strings.exercisesEmptyTitle), findsOneWidget);
    });

    testWidgets('last 7 days, newest first; older entries left out', (
      tester,
    ) async {
      await open(tester, Routes.toolsHistory, (r) async {
        await seedSampleWorkout(r);
        final old = await r.exercises.create(name: 'Batwing Row');
        await finished(r, old, at(2026, 10, 4, 16, 0, 120), [s(10, 60)]);
      });
      expect(find.text('Landmine 180'), findsOneWidget);
      expect(find.text('Kettlebell Halo'), findsOneWidget);
      // Today's and the 11 Oct evening entry.
      expect(find.text('Ab Machine'), findsNWidgets(2));
      expect(find.text('Batwing Row'), findsNothing);
      expect(
        tester.getTopLeft(find.text('Landmine 180')).dy,
        lessThan(tester.getTopLeft(find.text('Kettlebell Halo')).dy),
      );
      // The 11 Oct evening entry is in range too.
      expect(find.text('Sun, 11 Oct 2026'), findsOneWidget);
      expect(find.text('12 reps × 125 lb'), findsNWidgets(3));
    });

    testWidgets('entries only outside the range: Nothing in this date range', (
      tester,
    ) async {
      await open(tester, Routes.toolsHistory, (r) async {
        final x = await r.exercises.create(name: 'Squat');
        await finished(r, x, at(2026, 9, 1, 16, 0, 120), [s(5, 100)]);
      });
      expect(find.text(Strings.rangeEmptyTitle), findsOneWidget);
      expect(find.text(Strings.logAnExercise), findsNothing);
    });

    testWidgets('the edit button opens Edit session', (tester) async {
      await open(tester, Routes.toolsHistory, seedSampleWorkout);
      await tester.tap(
        find.bySemanticsLabel(Strings.editEntryOf('Ab Machine')).first,
      );
      await settle(tester);
      expect(find.text(Strings.titleEditSession), findsOneWidget);
      expect(find.text('Ab Machine'), findsOneWidget);
    });

    testWidgets('a given range shows that day only', (tester) async {
      final day = LocalDate(2026, 10, 11);
      await open(tester, Routes.toolsHistoryRange(day, day), seedSampleWorkout);
      expect(find.text('Sun, 11 Oct 2026'), findsOneWidget);
      expect(find.text('Landmine 180'), findsNothing);
    });
  });

  group('Calendar (10, 22)', () {
    testWidgets('empty: no markers, dashed No workouts yet card, months', (
      tester,
    ) async {
      await open(tester, Routes.toolsCalendar);
      expect(find.text(Strings.homeEmptyTitle), findsOneWidget);
      expect(find.text(Strings.calendarEmptyBody), findsOneWidget);
      expect(find.text(Strings.calendarLegend), findsOneWidget);
      for (final m in ['Oct 2026', 'Nov 2026', 'Dec 2026', 'Jan 2027']) {
        expect(find.text(m, skipOffstage: false), findsOneWidget);
      }
      expect(find.text('Sept 2026', skipOffstage: false), findsNothing);
      expect(find.bySemanticsLabel(RegExp('workout day')), findsNothing);
    });

    testWidgets('markers agree with History; the day card opens History', (
      tester,
    ) async {
      await open(tester, Routes.toolsCalendar, (r) async {
        await seedSampleWorkout(r);
        final ab = (await r.exercises.watchSummaries().first)
            .firstWhere((x) => x.exercise.name == 'Ab Machine')
            .exercise;
        // A dimmed adjacent-month day with a workout (CAL-3).
        await finished(r, ab, at(2026, 9, 28, 16, 0, 120), [s(12, 115)]);
      });
      expect(
        find.bySemanticsLabel(RegExp(r'workout day$')),
        findsNWidgets(3),
        reason: '28 Sep, 11 Oct, 12 Oct',
      );
      expect(find.text('Mon, 12 Oct 2026'), findsOneWidget);
      expect(
        find.text('Landmine 180, Kettlebell Halo, Ab Machine'),
        findsOneWidget,
      );
      expect(find.text('3 exercises · 15 sets'), findsOneWidget);
      await tester.tap(find.text('3 exercises · 15 sets'));
      await settle(tester);
      expect(find.text(Strings.titleHistory), findsOneWidget);
      expect(find.text('12/10/2026'), findsNWidgets(2));
      expect(find.text('Landmine 180'), findsOneWidget);
      expect(find.text('Sun, 11 Oct 2026'), findsNothing);
    });

    testWidgets('tapping a day without entries shows No workouts', (
      tester,
    ) async {
      await open(tester, Routes.toolsCalendar, seedSampleWorkout);
      await tester.tap(find.bySemanticsLabel('Thu, 8 Oct 2026'));
      await settle(tester);
      expect(find.text('Thu, 8 Oct 2026'), findsOneWidget);
      expect(find.text(Strings.noWorkouts), findsOneWidget);
    });

    testWidgets('week start Sunday reorders the grid (CAL-2)', (tester) async {
      await open(tester, Routes.toolsCalendar, (r) async {
        await r.settings.setWeekStart(WeekStart.sun);
        await seedSampleWorkout(r);
      });
      final su = tester.getTopLeft(find.text('Su')).dx;
      final mo = tester.getTopLeft(find.text('Mo')).dx;
      expect(su, lessThan(mo));
      // The grid starts on Sun 27 Sep.
      expect(find.bySemanticsLabel('Sun, 27 Sept 2026'), findsOneWidget);
    });

    testWidgets('month pills change the grid', (tester) async {
      await open(tester, Routes.toolsCalendar, seedSampleWorkout);
      await tester.tap(find.text('Nov 2026'));
      await tester.pump();
      await settle(tester);
      expect(find.bySemanticsLabel('Mon, 30 Nov 2026'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'^Mon, 12 Oct 2026, workout day$')),
        findsNothing,
      );
    });
  });

  group('Weight (12, 23)', () {
    testWidgets('empty: History and Graph empty states', (tester) async {
      await open(tester, Routes.toolsWeight);
      await tester.tap(find.text(Strings.tabHistory));
      await tester.pump();
      expect(find.text(Strings.weightHistoryEmptyTitle), findsOneWidget);
      await tester.tap(find.text(Strings.tabGraph));
      await tester.pump();
      expect(find.text(Strings.weightGraphEmptyBody), findsOneWidget);
      await tester.tap(find.text(Strings.addFirstEntry));
      await tester.pump();
      expect(find.text(Strings.saveEntry), findsOneWidget);
    });

    testWidgets('log a first entry: weight required, steppers, saved', (
      tester,
    ) async {
      final r = await open(tester, Routes.toolsWeight);
      expect(find.text(Strings.noValue), findsNothing, reason: 'only Weight');
      await tester.tap(find.text(Strings.saveEntry));
      await tester.pump();
      expect(find.text(Strings.weightRequired), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.bySemanticsLabel(Strings.increaseWeight));
      }
      await tester.tap(find.text(Strings.addMeasurementChip('Body fat')));
      await tester.pump();
      await tester.tap(
        find.bySemanticsLabel(Strings.increaseField('Body fat')),
      );
      await tester.pump();
      expect(find.text('3'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      await tester.tap(find.text(Strings.saveEntry));
      await settle(tester);
      final saved = await db(tester, () => r.body.watchAll().first);
      expect(saved.single.weightKg, lb(3));
      expect(saved.single.bodyFatPercent, 1);
      // Saving shows History.
      expect(find.text('3 lb'), findsOneWidget);
    });

    testWidgets('history deltas (BODY-4)', (tester) async {
      await open(tester, Routes.toolsWeight, seedBody);
      await tester.tap(find.text(Strings.tabHistory));
      await tester.pump();
      expect(find.text('Wed, 25 Mar 2026'), findsOneWidget);
      expect(find.text('63.5 lb'), findsOneWidget);
      expect(find.text('−0.7'), findsOneWidget);
      expect(find.text('−1.3'), findsOneWidget);
      expect(find.text('−2'), findsOneWidget);
      expect(find.text('+1'), findsOneWidget);
      expect(find.text('11 %'), findsOneWidget);
    });

    testWidgets('graph: Latest and Since (BODY-21)', (tester) async {
      await open(tester, Routes.toolsWeight, seedBody);
      await tester.tap(find.text(Strings.tabGraph));
      await tester.pump();
      // The entries of February and March are not in the last 3 months.
      expect(find.text(Strings.noEntriesInRange), findsOneWidget);
      await tester.tap(find.text('All'));
      await tester.pump();
      expect(find.text('63.5 lb'), findsOneWidget);
      expect(find.text('Since 24 Feb'), findsOneWidget);
      expect(find.text('−2.0 lb'), findsOneWidget);
      await tester.tap(find.text('Body fat'));
      await tester.pump();
      expect(find.text('11 %'), findsOneWidget);
      expect(find.text('−1 pt'), findsOneWidget);
    });

    testWidgets('the form starts from the latest weight; lengths in inches', (
      tester,
    ) async {
      final r = await open(tester, Routes.toolsWeight, seedBody);
      expect(find.text('63.5'), findsOneWidget);
      expect(find.text('Last 11'), findsOneWidget);
      await tester.tap(find.text(Strings.addMeasurementChip('Waist')));
      await tester.pump();
      expect(find.text(Strings.addMeasurementChip('Waist')), findsNothing);
      await tester.tap(find.bySemanticsLabel(RegExp(r'^Waist \(in\).*Tap')));
      await settle(tester);
      await tester.enterText(find.byType(TextField).last, '31.5');
      await tester.tap(find.text(Strings.save));
      await settle(tester);
      await tester.tap(find.text(Strings.saveEntry));
      await settle(tester);
      final all = await db(tester, () => r.body.watchAll().first);
      expect(all, hasLength(4));
      final waist = all.first.values.single;
      expect(waist.kind, MeasurementKind.waistCm);
      expect(waist.value, closeTo(80.01, 1e-9));
      expect(all.first.bodyFatPercent, isNull, reason: 'left at "–" (FIX-62)');
    });

    testWidgets('edit and delete an entry (BODY-6)', (tester) async {
      final r = await open(tester, Routes.toolsWeight, seedBody);
      await tester.tap(find.text(Strings.tabHistory));
      await tester.pump();
      await tester.tap(find.text('Wed, 25 Mar 2026'));
      await settle(tester);
      expect(find.text(Strings.titleEditEntry), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(Strings.increaseWeight));
      await tester.pump();
      expect(find.text('64.5'), findsOneWidget);
      await tester.tap(find.text(Strings.saveChanges));
      await settle(tester);
      expect(find.text('64.5 lb'), findsOneWidget);

      await tester.tap(find.text('Wed, 25 Mar 2026'));
      await settle(tester);
      await tester.tap(find.text(Strings.deleteEntry));
      await tester.pumpAndSettle();
      expect(find.text(Strings.deleteEntryTitle), findsOneWidget);
      await tester.tap(find.text(Strings.delete));
      await settle(tester);
      expect(await db(tester, () => r.body.watchAll().first), hasLength(2));
      expect(find.text('Wed, 25 Mar 2026'), findsNothing);
    });
  });
}
