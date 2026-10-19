import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/services/streak_banner.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/features/home/streak_banner_card.dart';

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
