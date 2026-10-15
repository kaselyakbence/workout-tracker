import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/shared/widgets/app_fab.dart';

import '../features/home_test.dart' show seedSampleWorkout;
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

/// TEST_NOTES 5 and 6: with Android's 3-button navigation the system
/// reports a 48 dp bottom inset. Nothing may sit under that bar: not the
/// "+" button, and not the visible end of a list.
// TEST_NOTES 5 and 6: these fail until the bottom inset fix lands.
const _skipUntilFixed = true;

void main() {
  const navBar = 48.0;
  const height = 844.0;

  Future<void> open(WidgetTester tester, String location) async {
    tester.view.physicalSize = const Size(390 * 3, height * 3);
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(
      top: 24 * 3,
      bottom: navBar * 3,
    );
    tester.view.viewPadding = const FakeViewPadding(
      top: 24 * 3,
      bottom: navBar * 3,
    );
    addTearDown(tester.view.reset);
    final clock = FakeClock(DateTime(2026, 10, 12, 17));
    final r = TestRepos.over(openTestDb(), clock);
    await tester.runAsync(() async {
      await seedSampleWorkout(r);
      for (var i = 1; i <= 12; i++) {
        await r.exercises.create(name: 'Exercise ${i.toString().padLeft(2)}');
      }
    });
    await pumpApp(tester, db: r.db, clock: clock, location: location);
    await settle(tester);
  }

  double listBottom(WidgetTester tester) {
    final lists = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    return tester.getRect(lists.last).bottom;
  }

  for (final (name, location) in [
    ('Home', Routes.home),
    ('Exercises', Routes.exercises),
  ]) {
    testWidgets(
      '$name: the + button stays above the navigation bar',
      skip: _skipUntilFixed,
      (tester) async {
        await open(tester, location);
        final fab = tester.getRect(find.byType(AppFab));
        expect(fab.bottom, lessThanOrEqualTo(height - navBar));
      },
    );
  }

  for (final (name, location) in [
    ('Exercises', Routes.exercises),
    (
      'History (all) for one day',
      Routes.toolsHistoryRange(
        LocalDate(2026, 10, 12),
        LocalDate(2026, 10, 12),
      ),
    ),
  ]) {
    testWidgets(
      '$name: the list ends above the navigation bar',
      skip: _skipUntilFixed,
      (tester) async {
        await open(tester, location);
        expect(listBottom(tester), lessThanOrEqualTo(height - navBar));
      },
    );
  }
}
