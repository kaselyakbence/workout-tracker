import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/services/streak_banner.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/features/home/streak_banner_card.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'history_test.dart' show finished;
import 'home_test.dart' show s;
import 'statistics_test.dart' show open;

/// The streak banner (STREAK-4, wireframe 40). Today: Mon 12 Oct 2026.
void main() {
  late Exercise bench;

  /// Bench Press in the weeks of 28 Sep and 5 Oct: finishing one today
  /// makes a 3-week streak.
  Future<void> twoWeeks(TestRepos r) async {
    bench = await r.exercises.create(name: 'Bench Press');
    await finished(r, bench, at(2026, 9, 28, 8, 0, 120), [s(8, 100)]);
    await finished(r, bench, at(2026, 10, 5, 8, 0, 120), [s(8, 100)]);
  }

  Future<void> finishOne(WidgetTester tester) async {
    await tester.tap(find.text(Strings.addSet));
    await settle(tester);
    await tester.tap(find.text(Strings.finishExercise));
    await settle(tester);
    await settle(tester);
  }

  final title = find.text('3-week streak');

  testWidgets('the first exercise of the week shows it on Home; it goes '
      'after 5 seconds and is remembered for the week', (tester) async {
    final r = await open(tester, '/exercises', twoWeeks);
    await tester.tap(find.text('Bench Press'));
    await settle(tester);
    await finishOne(tester);
    expect(find.text(Strings.navHome), findsWidgets);
    expect(title, findsOneWidget);
    expect(
      find.text("You've trained at least once a week for 3 weeks."),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(Strings.streakBannerSemantics(3)),
      findsOneWidget,
    );
    // Floating at the bottom, 20 dp from the sides and 28 dp above the
    // bottom of the content.
    final card = tester.getRect(find.byType(StreakBannerCard));
    expect(card.left, 20);
    expect(tester.view.physicalSize.width / 3 - card.right, 20);

    await tester.pump(const Duration(seconds: 4));
    expect(title, findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(title, findsNothing);
    expect(
      await db(tester, r.settings.streakBannerWeek),
      LocalDate(2026, 10, 12),
    );
  });

  testWidgets('tapping it dismisses it at once', (tester) async {
    await open(tester, '/exercises', twoWeeks);
    await tester.tap(find.text('Bench Press'));
    await settle(tester);
    await finishOne(tester);
    expect(title, findsOneWidget);
    await tester.tap(title);
    await tester.pumpAndSettle();
    expect(title, findsNothing);
  });

  testWidgets('already shown this week: not again', (tester) async {
    await open(tester, '/exercises', (r) async {
      await twoWeeks(r);
      await r.settings.setStreakBannerWeek(LocalDate(2026, 10, 12));
    });
    await tester.tap(find.text('Bench Press'));
    await settle(tester);
    await finishOne(tester);
    expect(find.byType(StreakBannerCard), findsNothing);
  });

  testWidgets('a 1-week streak shows nothing', (tester) async {
    await open(tester, '/exercises', (r) async {
      bench = await r.exercises.create(name: 'Bench Press');
      await finished(r, bench, at(2026, 9, 21, 8, 0, 120), [s(8, 100)]);
    });
    await tester.tap(find.text('Bench Press'));
    await settle(tester);
    await finishOne(tester);
    expect(find.byType(StreakBannerCard), findsNothing);
  });

  testWidgets('it floats 28 dp above the content bottom, outside the list; '
      'scrolling Home does not move it', (tester) async {
    // 390 x 844 with a 48 dp navigation bar: the content ends at 796.
    const height = 844.0;
    const inset = 48.0;
    tester.view.physicalSize = const Size(390 * 3, height * 3);
    tester.view.devicePixelRatio = 3;
    const padding = FakeViewPadding(top: 24 * 3, bottom: inset * 3);
    tester.view.padding = padding;
    tester.view.viewPadding = padding;
    addTearDown(tester.view.reset);
    final clock = FakeClock(DateTime(2026, 10, 12, 17));
    final r = TestRepos.over(openTestDb(), clock);
    await tester.runAsync(() async {
      // A long latest workout, so Home's list scrolls.
      for (var i = 0; i < 8; i++) {
        final ex = await r.exercises.create(name: 'Exercise $i');
        await finished(r, ex, at(2026, 10, 12, 8, i * 5, 120), [
          for (var k = 0; k < 4; k++) s(8, 100),
        ]);
      }
    });
    final c = await pumpApp(tester, db: r.db, clock: clock, location: '/');
    await settle(tester);
    c.read(streakBannerProvider.notifier).raise((
      weeks: 3,
      week: LocalDate(2026, 10, 12),
    ));
    await settle(tester);

    final card = find.byType(StreakBannerCard);
    expect(card, findsOneWidget);
    final rect = tester.getRect(card);
    expect(rect.bottom, moreOrLessEquals(height - inset - 28));
    final vertical = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    expect(
      find.ancestor(of: card, matching: vertical),
      findsNothing,
      reason: 'not inside a vertical list',
    );

    final list = vertical.first;
    final position = tester.state<ScrollableState>(list).position;
    await tester.drag(list, const Offset(0, -300));
    await tester.pump();
    expect(position.pixels, greaterThan(0), reason: 'the list scrolled');
    expect(tester.getRect(card), rect);

    await tester.pump(StreakBannerController.showFor);
    await tester.pumpAndSettle();
    expect(card, findsNothing);
  });

  testWidgets('a second exercise finished the same week shows no banner', (
    tester,
  ) async {
    late Exercise squat;
    await open(tester, '/exercises', (r) async {
      await twoWeeks(r);
      squat = await r.exercises.create(name: 'Squat');
      await finished(r, squat, at(2026, 9, 28, 9, 0, 120), [s(5, 100)]);
    });
    await tester.tap(find.text('Bench Press'));
    await settle(tester);
    await finishOne(tester);
    expect(title, findsOneWidget);
    await tester.pump(StreakBannerController.showFor);
    await tester.pumpAndSettle();
    expect(title, findsNothing);

    await tester.tap(find.bySemanticsLabel(Strings.a11yOpenMenu));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.navExercises).last);
    await settle(tester);
    await tester.tap(find.text(squat.name));
    await settle(tester);
    await finishOne(tester);
    expect(find.text(Strings.navHome), findsWidgets);
    expect(find.byType(StreakBannerCard), findsNothing);
  });

  testWidgets('"Save as finished" on Home raises it too (DRAFT-6)', (
    tester,
  ) async {
    await open(tester, '/', (r) async {
      await twoWeeks(r);
      await r.entries.addDraftSet(
        exerciseId: bench.id,
        set: s(8, 100),
        performedAt: at(2026, 10, 12, 8, 0, 120),
      );
    });
    await tester.tap(find.textContaining('Bench Press').first);
    await settle(tester);
    await tester.tap(find.text(Strings.saveAsFinished));
    await settle(tester);
    await settle(tester);
    expect(title, findsOneWidget);
    await tester.pump(StreakBannerController.showFor);
    await tester.pumpAndSettle();
    expect(title, findsNothing);
  });
}
