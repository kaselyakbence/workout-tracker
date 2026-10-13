import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/models/models.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'history_test.dart' show finished;

/// Phase 8 robustness: locale formats, 12/24-hour clocks and a device time
/// zone change (TIME-2, TIME-7).
void main() {
  Future<String> seed(TestRepos r) async {
    final x = await r.exercises.create(name: 'Squat');
    // 18:30 at +02:00 (Berlin summer time).
    await finished(r, x, at(2026, 10, 10, 16, 30, 120), [
      const SetData(reps: 5, weightKg: 100),
    ]);
    return x.id;
  }

  Future<void> openHistory(
    WidgetTester tester, {
    String locale = 'en_GB',
    TimeZoneRules? zone,
  }) async {
    useTallView(tester);
    final clock = FakeClock(DateTime(2026, 10, 12, 17));
    final r = TestRepos.over(openTestDb(), clock);
    final id = (await tester.runAsync(() => seed(r)))!;
    await pumpApp(
      tester,
      db: r.db,
      clock: clock,
      locale: locale,
      zone: zone,
      location: Routes.exercise(id),
    );
    await settle(tester);
    await tester.tap(find.text(Strings.tabHistory));
    await settle(tester);
  }

  testWidgets('en_GB: 24-hour times, day-month dates', (tester) async {
    await openHistory(tester);
    expect(find.text('Sat, 10 Oct 2026'), findsOneWidget);
    expect(find.text('18:30'), findsOneWidget);
  });

  testWidgets('en_US: 12-hour times, month-day dates', (tester) async {
    await openHistory(tester, locale: 'en_US');
    expect(find.text('Sat, Oct 10, 2026'), findsOneWidget);
    // CLDR uses a narrow no-break space before PM.
    expect(find.text('6:30 PM'), findsOneWidget);
  });

  testWidgets('en_US with the phone set to 24-hour', (tester) async {
    tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
    addTearDown(tester.platformDispatcher.clearAlwaysUse24HourTestValue);
    await openHistory(tester, locale: 'en_US');
    expect(find.text('18:30'), findsOneWidget);
  });

  testWidgets('Hungarian locale formats without errors', (tester) async {
    await openHistory(tester, locale: 'hu');
    expect(find.text('18:30'), findsOneWidget);
    expect(find.textContaining('2026'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('after travelling to New York, past entries read the same '
      '(TIME-2)', (tester) async {
    await openHistory(tester, zone: const FixedOffsetZone(-240));
    expect(find.text('Sat, 10 Oct 2026'), findsOneWidget);
    expect(find.text('18:30'), findsOneWidget);
  });
}
