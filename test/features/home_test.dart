import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/shared/widgets/icon_square_button.dart';
import 'package:workoutlog/shared/widgets/routine_line.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'history_test.dart' show finished, lb;

SetData s(int reps, double lbs) => SetData(reps: reps, weightKg: lb(lbs));

/// The base profile's workout on Mon 12 Oct 2026 (+02:00), plus an Ab
/// Machine entry the evening before (a separate workout, gap > 4 h).
Future<void> seedSampleWorkout(TestRepos r) async {
  final ab = await r.exercises.create(name: 'Ab Machine');
  final halo = await r.exercises.create(name: 'Kettlebell Halo');
  final landmine = await r.exercises.create(name: 'Landmine 180');
  await finished(r, ab, at(2026, 10, 11, 16, 0, 120), [
    for (var i = 0; i < 3; i++) s(12, 115),
  ]);
  await finished(r, ab, at(2026, 10, 12, 7, 56, 120), [
    for (final w in [115.0, 115.0, 115.0, 125.0, 125.0, 125.0]) s(12, w),
  ]);
  await finished(r, halo, at(2026, 10, 12, 8, 12, 120), [
    for (var i = 0; i < 4; i++) s(8, 18),
  ]);
  await finished(r, landmine, at(2026, 10, 12, 8, 22, 120), [
    s(6, 0),
    s(6, 0),
    s(8, 0),
    s(8, 0),
    s(8, 11),
  ]);
}

/// A Bench Press draft created [createdAt] (local), performed Sun 11 Oct
/// 17:00 (+02:00), sets 8, 8, 6 × 88 lb.
Future<EntryDetail> seedDraft(
  TestRepos r,
  DateTime createdAt, {
  String name = 'Bench Press',
}) async {
  final now = r.clock.now();
  r.clock.set(createdAt);
  final ex = await r.exercises.create(name: name);
  late EntryDetail d;
  for (final set in [s(8, 88), s(8, 88), s(6, 88)]) {
    d = await r.entries.addDraftSet(
      exerciseId: ex.id,
      set: set,
      performedAt: at(2026, 10, 11, 15, 0, 120),
    );
  }
  r.clock.set(now);
  return d;
}

/// Any share control (HOME-5 was removed in sprint 3).
final _share = RegExp('share', caseSensitive: false);

typedef Env = ({TestRepos r, FakeClock clock});

Future<Env> openHome(
  WidgetTester tester,
  Future<void> Function(TestRepos r) seed,
) async {
  useTallView(tester);
  final clock = FakeClock(DateTime(2026, 10, 12, 17));
  final r = TestRepos.over(openTestDb(), clock);
  await tester.runAsync(() async {
    await r.settings.setWeightUnit(WeightUnit.lb);
    await seed(r);
  });
  await pumpApp(tester, db: r.db, clock: clock, location: Routes.home);
  await settle(tester);
  return (r: r, clock: clock);
}

void main() {
  group('first run (15, HOME-7)', () {
    testWidgets('no exercises: Add your first exercise opens New exercise', (
      tester,
    ) async {
      await openHome(tester, (_) async {});
      expect(find.text(Strings.homeEmptyTitle), findsOneWidget);
      expect(find.text(Strings.homeEmptyBody), findsOneWidget);
      expect(find.text(Strings.howItWorks), findsOneWidget);
      for (final step in Strings.howItWorksSteps) {
        expect(find.text(step.title), findsOneWidget);
      }
      expect(find.bySemanticsLabel(_share), findsNothing);
      // The shared + is faded out and inert on Home (NAV-24).
      expect(find.byType(FloatingActionButton).hitTestable(), findsNothing);
      await tester.tap(find.text(Strings.addFirstExercise));
      await tester.pumpAndSettle();
      expect(find.text(Strings.newExercise), findsOneWidget);
    });

    testWidgets('with exercises: Log an exercise opens Exercises', (
      tester,
    ) async {
      await openHome(tester, (r) => r.exercises.create(name: 'Squat'));
      await tester.tap(find.text(Strings.logAnExercise));
      await settle(tester);
      expect(find.text(Strings.searchExercises), findsOneWidget);
      expect(find.text('Squat'), findsOneWidget);
    });

    testWidgets('Import a backup opens Import / Export', (tester) async {
      await openHome(tester, (_) async {});
      await tester.tap(find.text(Strings.importBackup));
      await tester.pumpAndSettle();
      expect(find.text(Strings.exportBackup), findsOneWidget);
    });
  });

  group('latest workout (1, HOME-1..6)', () {
    testWidgets('day label, date, hand-computed totals, details', (
      tester,
    ) async {
      await openHome(tester, seedSampleWorkout);
      expect(find.text(Strings.youLastWorkedOut), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Mon, 12 Oct 2026'), findsOneWidget);
      for (final tile in [
        '3\nexercises',
        '15\nsets',
        '140\nreps',
        '9,304\nlb lifted',
      ]) {
        expect(find.bySemanticsLabel(tile), findsOneWidget, reason: tile);
      }
      // Newest first; the evening-before entry is another workout.
      final names = ['Landmine 180', 'Kettlebell Halo', 'Ab Machine'];
      final tops = [for (final n in names) tester.getTopLeft(find.text(n)).dy];
      expect(tops, orderedEquals([...tops]..sort()));
      expect(find.text('10:22'), findsOneWidget);
      expect(find.text('12 reps × 125 lb'), findsNWidgets(3));
    });

    testWidgets('no share button (HOME-5 removed, N14)', (tester) async {
      await openHome(tester, seedSampleWorkout);
      expect(find.text(Strings.youLastWorkedOut), findsOneWidget);
      expect(find.bySemanticsLabel(_share), findsNothing);
      // The app bar holds only the menu button and the title.
      final bar = find
          .ancestor(of: find.text(Strings.navHome), matching: find.byType(Row))
          .first;
      expect(
        find.descendant(of: bar, matching: find.byType(IconSquareButton)),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(Strings.a11yOpenMenu), findsOneWidget);
    });

    testWidgets('Home has no + button (HOME-6 removed, N1)', (tester) async {
      await openHome(tester, seedSampleWorkout);
      expect(find.byTooltip(Strings.logAnExercise), findsNothing);
      // The shared + is faded out and inert on Home (NAV-24).
      expect(find.byType(FloatingActionButton).hitTestable(), findsNothing);
    });

    testWidgets('drafts never change the totals (HOME-9)', (tester) async {
      await openHome(tester, (r) async {
        await seedSampleWorkout(r);
        await seedDraft(r, DateTime(2026, 10, 12, 16));
      });
      expect(find.text('15'), findsOneWidget);
      expect(find.text('9,304'), findsOneWidget);
    });
  });

  group('draft banner and Unfinished sheet (14, DRAFT-5..7)', () {
    Future<Env> openWithDraft(WidgetTester tester) =>
        openHome(tester, (r) async {
          await seedSampleWorkout(r);
          await seedDraft(r, DateTime(2026, 10, 11, 17));
        });

    testWidgets('banner text and the sheet', (tester) async {
      await openWithDraft(tester);
      expect(find.text('Unfinished: Bench Press'), findsOneWidget);
      expect(find.text('3 sets · expires in 2 days'), findsOneWidget);
      await tester.tap(find.text('Unfinished: Bench Press'));
      await tester.pumpAndSettle();
      expect(find.text(Strings.unfinishedExercise), findsOneWidget);
      expect(find.text('Started Sun 11 Oct · 17:00'), findsOneWidget);
      expect(find.text('8 reps × 88 lb'), findsNWidgets(2));
      expect(
        find.text(
          'Unfinished exercises are removed automatically after 3 days. '
          'This one goes on Wed 14 Oct. Saving keeps its original date and '
          'time.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('Resume opens the Log screen with the draft (DRAFT-6)', (
      tester,
    ) async {
      await openWithDraft(tester);
      await tester.tap(find.text('Unfinished: Bench Press'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.resume));
      await settle(tester);
      expect(find.text('6 reps × 88 lb'), findsOneWidget);
      // LOG-8: the draft's own time (unchanged, so no marker, LOG-12).
      expect(find.text('THIS SESSION'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(Strings.changeDateTime));
      await tester.pumpAndSettle();
      expect(find.text('11/10/2026'), findsOneWidget);
    });

    testWidgets('Save as finished keeps the original date and time', (
      tester,
    ) async {
      final env = await openWithDraft(tester);
      await tester.tap(find.text('Unfinished: Bench Press'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.saveAsFinished));
      await settle(tester);
      expect(find.text('Unfinished: Bench Press'), findsNothing);
      final bench = (await db(
        tester,
        () => env.r.exercises.watchSummaries().first,
      )).firstWhere((x) => x.exercise.name == 'Bench Press');
      final entries = await db(
        tester,
        () => env.r.entries.watchFinishedForExercise(bench.exercise.id).first,
      );
      expect(
        entries.single.entry.performedAt.utcMillis,
        at(2026, 10, 11, 15, 0, 120).utcMillis,
      );
      expect(entries.single.sets, hasLength(3));
    });

    testWidgets('Discard asks first, then deletes the draft', (tester) async {
      final env = await openWithDraft(tester);
      await tester.tap(find.text('Unfinished: Bench Press'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.discard));
      await tester.pumpAndSettle();
      expect(find.text(Strings.discardDraftTitle), findsOneWidget);
      expect(
        find.text(Strings.discardDraftBody('Bench Press', 3)),
        findsOneWidget,
      );
      await tester.tap(find.text(Strings.cancel));
      await settle(tester);
      expect(find.text('Unfinished: Bench Press'), findsOneWidget);

      await tester.tap(find.text('Unfinished: Bench Press'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.discard));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.discard).last);
      await settle(tester);
      expect(find.text('Unfinished: Bench Press'), findsNothing);
      expect(
        await db(tester, () => env.r.entries.watchDrafts().first),
        isEmpty,
      );
    });

    testWidgets('several drafts: soonest first, "+N more"', (tester) async {
      await openHome(tester, (r) async {
        await seedSampleWorkout(r);
        await seedDraft(r, DateTime(2026, 10, 12, 9), name: 'Squat');
        await seedDraft(r, DateTime(2026, 10, 10, 18), name: 'Row');
      });
      expect(find.text('Unfinished: Row'), findsOneWidget);
      // 25 hours left: "2 days" rounded up (DRAFT-7).
      expect(find.text('3 sets · expires in 2 days · +1 more'), findsOneWidget);
    });

    testWidgets('banner also shows on the first-run variant', (tester) async {
      await openHome(tester, (r) => seedDraft(r, DateTime(2026, 10, 12, 9)));
      expect(find.text(Strings.homeEmptyTitle), findsOneWidget);
      expect(find.text('Unfinished: Bench Press'), findsOneWidget);
      expect(find.text(Strings.logAnExercise), findsOneWidget);
    });
  });

  group('draft expiry (DRAFT-4)', () {
    testWidgets('an expired draft is gone on launch', (tester) async {
      final env = await openHome(tester, (r) async {
        await seedSampleWorkout(r);
        // Created exactly 3 days ago: expired at 17:00 today.
        await seedDraft(r, DateTime(2026, 10, 9, 17));
      });
      expect(find.text('Unfinished: Bench Press'), findsNothing);
      expect(
        await db(tester, () => env.r.entries.watchDrafts().first),
        isEmpty,
      );
    });

    testWidgets('a draft that expires while the app is away goes on resume', (
      tester,
    ) async {
      final env = await openHome(tester, (r) async {
        await seedSampleWorkout(r);
        await seedDraft(r, DateTime(2026, 10, 11, 17));
      });
      expect(find.text('Unfinished: Bench Press'), findsOneWidget);
      env.clock.advance(const Duration(days: 2, minutes: 1));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(
        await db(tester, () => env.r.entries.watchDrafts().first),
        isEmpty,
      );
      expect(find.text('Unfinished: Bench Press'), findsNothing);
    });

    testWidgets('retention follows the setting', (tester) async {
      final env = await openHome(tester, (r) async {
        await r.settings.setDraftRetentionDays(1);
        await seedSampleWorkout(r);
        await seedDraft(r, DateTime(2026, 10, 11, 16));
      });
      expect(
        await db(tester, () => env.r.entries.watchDrafts().first),
        isEmpty,
      );
    });
  });

  testWidgets('Log: Finish lands on Home with the new workout (LOG-6)', (
    tester,
  ) async {
    useTallView(tester);
    final clock = FakeClock(DateTime(2026, 10, 12, 17));
    final r = TestRepos.over(openTestDb(), clock);
    final ex = await db(tester, () => r.exercises.create(name: 'Squat'));
    await db(
      tester,
      () => r.entries.addDraftSet(
        exerciseId: ex.id,
        set: const SetData(reps: 5, weightKg: 100),
        performedAt: ZonedInstant.fromDateTime(DateTime(2026, 10, 12, 16)),
      ),
    );
    await pumpApp(
      tester,
      db: r.db,
      clock: clock,
      location: Routes.exercise(ex.id),
    );
    await settle(tester);
    await tester.tap(find.text(Strings.finishExercise));
    await settle(tester);
    expect(find.text(Strings.youLastWorkedOut), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Squat'), findsOneWidget);
    expect(find.text('5 reps × 220.46 lb'), findsNothing, reason: 'kg unit');
    expect(find.text('5 reps × 100 kg'), findsOneWidget);
  });

  group('no workout (HOME-7, HOME-13)', () {
    testWidgets('empty Home shows neither "DETAILS" nor a routine line', (
      tester,
    ) async {
      await openHome(tester, (_) async {});
      expect(find.text(Strings.homeEmptyTitle), findsOneWidget);
      expect(find.text(Strings.details), findsNothing);
      expect(find.byType(RoutineLine), findsNothing);
    });

    testWidgets('exercises, a draft and a stored completion but no finished '
        'entry: still neither', (tester) async {
      await openHome(tester, (r) async {
        final squat = await r.exercises.create(name: 'Squat');
        await r.entries.addDraftSet(
          exerciseId: squat.id,
          set: const SetData(reps: 5, weightKg: 100),
          performedAt: at(2026, 10, 12, 14, 0, 120),
        );
        await r.completions.add(
          routineId: null,
          routineName: 'Leg day',
          startedAtMillis: at(2026, 10, 12, 13, 0, 120).utcMillis,
          finishedAt: at(2026, 10, 12, 14, 30, 120),
        );
      });
      expect(find.text(Strings.logAnExercise), findsOneWidget);
      expect(find.text(Strings.details), findsNothing);
      expect(find.byType(RoutineLine), findsNothing);
    });
  });
}
