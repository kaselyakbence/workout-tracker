// Performance pass (MVP_PLAN Phase 8) with the seed data: about 3,000
// sessions and 12,000 sets, plus 300 cardio sessions (sprint 3, T9). Run in
// profile mode on a device or emulator:
//
//   flutter drive --profile --no-dds --driver=test_driver/perf_driver.dart \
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
    expect(seeded.cardioEntries, 300);
    await tester.pumpWidget(await bootstrap(() => db));
    await tester.pumpAndSettle();

    Future<void> open(String text) async {
      await tester.tap(find.bySemanticsLabel(Strings.a11yOpenMenu));
      await tester.pumpAndSettle();
      await tester.tap(find.text(text).last);
      await tester.pumpAndSettle();
    }

    // A fresh app on [location]. Pumping a new ProviderScope in place keeps
    // the old one (and its router), so unmount the tree first (T9).
    Future<void> restart(String location) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        await bootstrap(() => db, initialLocation: location),
      );
      await tester.pumpAndSettle();
    }

    // The page's own list, not the main-page pager (sprint 3, T4).
    Finder pageList() => find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;

    await binding.traceAction(() async {
      await open(Strings.navExercises);
      for (var i = 0; i < 4; i++) {
        await tester.fling(pageList(), const Offset(0, -1500), 3000);
        await tester.pumpAndSettle();
      }
    }, reportKey: 'exercises_scroll');

    // History (all) over the whole seeded range: 3,000 cards, lazy list.
    final today = DateTime.now();
    final to = LocalDate(today.year, today.month, today.day);
    await restart(Routes.toolsHistoryRange(LocalDate(2000, 1, 1), to));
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

    await restart(Routes.toolsCalendar);
    await binding.traceAction(() async {
      final pills = find.byType(Scrollable).first;
      for (var i = 0; i < 4; i++) {
        await tester.fling(pills, const Offset(600, 0), 2000);
        await tester.pumpAndSettle();
      }
    }, reportKey: 'calendar');
    await tester.tap(find.bySemanticsLabel(Strings.backToTools));
    await tester.pumpAndSettle();

    await binding.traceAction(() async {
      await open(Strings.navHome);
    }, reportKey: 'home_load');

    // Sprint 2 (S9): the routines list, then a run of 10 exercises whose
    // Done states are derived from the 3,000 entries (ROUT-5).
    await binding.traceAction(() async {
      await open(Strings.navRoutines);
      await tester.fling(pageList(), const Offset(0, -1500), 3000);
      await tester.pumpAndSettle();
    }, reportKey: 'routines_list');
    await tester.scrollUntilVisible(
      find.text('Seed routine 1'),
      -300,
      scrollable: pageList(),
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

    // Sprint 3 (T9): Home with a cardio session, the Cardio list, a cardio
    // activity's History over its ~100 sessions, and Statistics over all
    // time (streaks and SQL totals over 3,300 entries).
    await restart(Routes.cardio);
    await binding.traceAction(() async {
      await tester.tap(find.text('Seed cardio 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.tabHistory));
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        await tester.fling(
          find.byType(Scrollable).last,
          const Offset(0, -2000),
          4000,
        );
        await tester.pumpAndSettle();
      }
    }, reportKey: 'cardio_history');
    await restart(Routes.toolsStatistics);
    await binding.traceAction(() async {
      for (final range in Strings.statsRanges.reversed) {
        await tester.ensureVisible(find.text(range).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text(range).first);
        await tester.pumpAndSettle();
      }
      await tester.fling(pageList(), const Offset(0, -1500), 3000);
      await tester.pumpAndSettle();
    }, reportKey: 'statistics');
  });
}
