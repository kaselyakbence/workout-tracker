// Performance pass (MVP_PLAN Phase 8) with the seed data: about 3,000
// sessions and 12,000 sets. Run in profile mode on a device or emulator:
//
//   flutter drive --profile --driver=test_driver/perf_driver.dart \
//     --target=integration_test/perf_test.dart -d <device>
//
// Frame timings per action land in build/perf/*.timeline_summary.json.
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:workoutlog/app/bootstrap.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/debug/perf_seed.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('scrolling and screen loads stay smooth with 3,000 sessions', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    final seeded = await seedDemoData(db, now: DateTime.now());
    expect(seeded.entries, 3000);
    await tester.pumpWidget(await bootstrap(() => db));
    await tester.pumpAndSettle();

    Future<void> open(String text) async {
      await tester.tap(find.bySemanticsLabel(Strings.a11yOpenMenu));
      await tester.pumpAndSettle();
      await tester.tap(find.text(text).last);
      await tester.pumpAndSettle();
    }

    final scroller = find.byType(Scrollable).first;

    await binding.traceAction(() async {
      await open(Strings.navExercises);
      for (var i = 0; i < 4; i++) {
        await tester.fling(scroller, const Offset(0, -1500), 3000);
        await tester.pumpAndSettle();
      }
    }, reportKey: 'exercises_scroll');

    // History (all) over the whole seeded range: 3,000 cards, lazy list.
    final today = DateTime.now();
    final to = LocalDate(today.year, today.month, today.day);
    await tester.pumpWidget(
      await bootstrap(
        () => db,
        initialLocation: Routes.toolsHistoryRange(LocalDate(2000, 1, 1), to),
      ),
    );
    await tester.pumpAndSettle();
    await binding.traceAction(() async {
      for (var i = 0; i < 6; i++) {
        await tester.fling(
          find.byType(Scrollable).last,
          const Offset(0, -2000),
          4000,
        );
        await tester.pumpAndSettle();
      }
    }, reportKey: 'history_all_scroll');

    await tester.pumpWidget(
      await bootstrap(() => db, initialLocation: Routes.toolsCalendar),
    );
    await tester.pumpAndSettle();
    await binding.traceAction(() async {
      final pills = find.byType(Scrollable).first;
      for (var i = 0; i < 4; i++) {
        await tester.fling(pills, const Offset(600, 0), 2000);
        await tester.pumpAndSettle();
      }
    }, reportKey: 'calendar');

    await binding.traceAction(() async {
      await open(Strings.navHome);
    }, reportKey: 'home_load');

    // Sprint 2 (S9): the routines list, then a run of 10 exercises whose
    // Done states are derived from the 3,000 entries (ROUT-5).
    await binding.traceAction(() async {
      await open(Strings.navRoutines);
      await tester.fling(
        find.byType(Scrollable).first,
        const Offset(0, -1500),
        3000,
      );
      await tester.pumpAndSettle();
    }, reportKey: 'routines_list');
    await tester.scrollUntilVisible(
      find.text('Seed routine 1'),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    await binding.traceAction(() async {
      await tester.tap(
        find.bySemanticsLabel(Strings.startRoutineNamed('Seed routine 1')),
      );
      await tester.pumpAndSettle();
      await tester.fling(
        find.byType(Scrollable).last,
        const Offset(0, -800),
        2000,
      );
      await tester.pumpAndSettle();
    }, reportKey: 'routine_run');
    expect(find.text(Strings.finishWorkout), findsOneWidget);
  });
}
