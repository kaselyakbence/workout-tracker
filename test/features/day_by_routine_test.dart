import 'package:drift/drift.dart' show BooleanExpressionOperators, Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/app/theme/app_tokens.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/debug/sample_data.dart';
import 'package:workoutlog/domain/ads.dart';
import 'package:workoutlog/domain/settings/appearance.dart';
import 'package:workoutlog/features/routines/finished_routine_screen.dart';
import 'package:workoutlog/shared/widgets/app_icon.dart';
import 'package:workoutlog/shared/widgets/finished_entry_card.dart';
import 'package:workoutlog/shared/widgets/rating_stars.dart';
import 'package:workoutlog/shared/widgets/routine_line.dart';

import '../helpers/a11y.dart';
import '../helpers/fake_ads_gateway.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

/// The Calendar and Home by routine (sprint 9, Z3; CAL-6 to CAL-10, HOME-14
/// to HOME-18, RATE-13; boards 175 to 180).
void main() {
  Future<({ProviderContainer c, TestRepos r})> open(
    WidgetTester tester,
    SampleProfile profile,
    String location, {
    Future<void> Function(TestRepos r)? change,
    ThemeId theme = ThemeId.cobalt,
    ModeSetting mode = ModeSetting.dark,
    bool tall = true,
  }) async {
    if (tall) useTallView(tester);
    final r = TestRepos.over(openTestDb(), FakeClock(profileNow(profile)));
    await tester.runAsync(() async {
      await seedSampleProfile(r.db, profile);
      await r.settings.setThemeId(theme);
      await r.settings.setMode(mode);
      await change?.call(r);
    });
    final c = await pumpApp(
      tester,
      db: r.db,
      clock: r.clock,
      location: location,
    );
    await settle(tester);
    return (c: c, r: r);
  }

  String path(ProviderContainer c) => c.read(routerProvider).state.uri.path;

  /// "Core day · 17:05 (4)" per line, top to bottom.
  List<String> lines(WidgetTester tester) => [
    for (final l in tester.widgetList<RoutineLine>(find.byType(RoutineLine)))
      [
        l.name,
        if (l.startTime case final t?) '· $t',
        if (l.rating case final n?) '($n)',
      ].join(' '),
  ];

  List<String> cards(WidgetTester tester) => [
    for (final c in tester.widgetList<FinishedEntryCard>(
      find.byType(FinishedEntryCard),
    ))
      c.entry.exercise.name,
  ];

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await settle(tester);
  }

  const core = ['Landmine 180', 'Kettlebell Halo', 'Ab Machine'];

  group('Calendar', () {
    testWidgets('one routine: the date as a heading, one card with stars and '
        'no start time (175)', (tester) async {
      await open(tester, SampleProfile.coreRated, Routes.toolsCalendar);
      expect(find.text('Mon, 12 Oct 2026'), findsOneWidget);
      expect(lines(tester), ['Core day (4)']);
      expect(find.text(core.join(', ')), findsOneWidget);
      expect(find.text(Strings.exercisesAndSets(3, 15)), findsOneWidget);
      // The note stays on its page (RATE-13).
      expect(find.textContaining('Landmine felt strong'), findsNothing);
    });

    testWidgets('two routines and loose exercises: earliest first, with '
        'start times, the loose last (178)', (tester) async {
      await open(tester, SampleProfile.dayTwoRoutines, Routes.toolsCalendar);
      expect(lines(tester), [
        'Core day · 17:05 (4)',
        'Push day · 19:10',
        Strings.otherExercises,
      ]);
      // An unrated run has no stars.
      expect(find.byType(RatingDisplay), findsOneWidget);
      expect(find.text('Overhead Press, Bench Press'), findsOneWidget);
      expect(find.text('Pull-Up, Biceps Curl'), findsOneWidget);
      expect(find.text(Strings.exercisesAndSets(2, 6)), findsOneWidget);
    });

    testWidgets('one routine and loose exercises: no start time (177)', (
      tester,
    ) async {
      await open(tester, SampleProfile.dayRoutineOther, Routes.toolsCalendar);
      expect(lines(tester), ['Core day (4)', Strings.otherExercises]);
    });

    testWidgets('a day without a routine: "Exercises" opens History on that '
        'day (179, CAL-9)', (tester) async {
      final env = await open(
        tester,
        SampleProfile.dayOtherOnly,
        Routes.toolsCalendar,
      );
      expect(lines(tester), [Strings.dayExercises]);
      expect(find.text(Strings.routineLine), findsNothing);
      await tap(tester, find.text('Pull-Up, Biceps Curl'));
      final uri = env.c.read(routerProvider).state.uri.toString();
      final day = LocalDate(2026, 10, 12);
      expect(uri, Routes.toolsHistoryRange(day, day));
    });

    testWidgets('two runs of the same routine: two cards, each opens its own '
        'run', (tester) async {
      final env = await open(
        tester,
        SampleProfile.daySameTwice,
        Routes.toolsCalendar,
      );
      expect(lines(tester), ['Core day · 17:05 (4)', 'Core day · 19:10']);
      final rows = await db(
        tester,
        () => env.r.db.select(env.r.db.routineCompletions).get(),
      );
      String idOf(int? rating) =>
          rows.singleWhere((c) => c.runId != null && c.rating == rating).id;
      for (final (i, rating) in [(0, 4), (1, null)]) {
        await tap(tester, find.byType(RoutineLine).at(i));
        expect(path(env.c), Routes.finishedRoutine(idOf(rating)));
        await tap(tester, find.bySemanticsLabel(Strings.back).last);
        expect(path(env.c), Routes.toolsCalendar);
      }
    });

    testWidgets('routines far apart: two cards here, only the newest on '
        'Home (HOME-14)', (tester) async {
      final env = await open(
        tester,
        SampleProfile.dayFarApart,
        Routes.toolsCalendar,
      );
      expect(lines(tester), ['Push day · 07:00', 'Core day · 18:00 (4)']);
      env.c.read(routerProvider).go(Routes.home);
      await settle(tester);
      expect(lines(tester), ['Core day (4)']);
      expect(cards(tester), core);
    });

    testWidgets('cardio inside a routine stays in its card, alone it is '
        'loose (CAL-7, CAL-8)', (tester) async {
      await open(tester, SampleProfile.dayCardio, Routes.toolsCalendar);
      expect(lines(tester), ['Core day (4)', Strings.otherExercises]);
      expect(
        find.text('Landmine 180, Rowing machine, Kettlebell Halo, Ab Machine'),
        findsOneWidget,
      );
      expect(find.text('Treadmill'), findsOneWidget);
    });

    testWidgets('a run with sessions on two days has a card on each, with '
        'that day\'s sessions only; both open the same run (Q99)', (
      tester,
    ) async {
      final env = await open(
        tester,
        SampleProfile.coreRated,
        Routes.toolsCalendar,
        change: (r) async {
          final machine = await (r.db.select(
            r.db.exercises,
          )..where((x) => x.name.equals('Ab Machine'))).getSingle();
          await (r.db.update(r.db.entries)..where(
                (e) => e.exerciseId.equals(machine.id) & e.runId.isNotNull(),
              ))
              .write(
                EntriesCompanion(
                  performedAt: Value(at(2026, 10, 11, 20).utcMillis),
                ),
              );
        },
      );
      expect(lines(tester), ['Core day (4)']);
      expect(find.text(Strings.exercisesAndSets(2, 10)), findsOneWidget);
      await tap(tester, find.byType(RoutineLine));
      final page = path(env.c);
      await tap(tester, find.bySemanticsLabel(Strings.back).last);
      await tap(
        tester,
        find.bySemanticsLabel(RegExp('^Sun, 11 Oct 2026')).first,
      );
      expect(find.text('Sun, 11 Oct 2026'), findsOneWidget);
      expect(lines(tester), ['Core day (4)']);
      expect(find.text(Strings.exercisesAndSets(1, 5)), findsOneWidget);
      await tap(tester, find.byType(RoutineLine));
      expect(path(env.c), page);
    });

    testWidgets('a run trained before midnight and finished after it: a '
        'card on the training day, "No workouts" on the finish day (Q99)', (
      tester,
    ) async {
      await open(
        tester,
        SampleProfile.coreRated,
        Routes.toolsCalendar,
        change: (r) async {
          await (r.db.update(
            r.db.entries,
          )..where((e) => e.runId.isNotNull())).write(
            EntriesCompanion(
              performedAt: Value(at(2026, 10, 11, 21).utcMillis),
            ),
          );
        },
      );
      expect(find.text(Strings.noWorkouts), findsOneWidget);
      expect(lines(tester), isEmpty);
      await tap(
        tester,
        find.bySemanticsLabel(RegExp('^Sun, 11 Oct 2026')).first,
      );
      expect(lines(tester), ['Core day (4)']);
    });

    testWidgets('three cards 10 dp apart; with the 90 dp banner the page '
        'scrolls to the last one (CAL-6)', (tester) async {
      const profile = SampleProfile.dayTwoRoutines;
      final r = TestRepos.over(openTestDb(), FakeClock(profileNow(profile)));
      await tester.runAsync(() => seedSampleProfile(r.db, profile));
      await pumpApp(
        tester,
        db: r.db,
        clock: r.clock,
        location: Routes.toolsCalendar,
        ads: FakeAdsGateway(
          banners: const [
            BannerReady(heightDp: 90, creative: AdCreative.first),
          ],
        ),
      );
      await settle(tester);
      await tester.drag(find.byType(ListView).last, const Offset(0, -900));
      await settle(tester);
      final rects = [
        for (final e in find.byType(RoutineLine).evaluate())
          tester.getRect(
            find
                .ancestor(
                  of: find.byWidget(e.widget),
                  matching: find.byType(Material),
                )
                .first,
          ),
      ];
      expect(rects, hasLength(3));
      expect(rects[1].top - rects[0].bottom, closeTo(10, 0.5));
      expect(rects[2].top - rects[1].bottom, closeTo(10, 0.5));
      final slot = tester.getRect(find.byKey(const ValueKey('bannerSlot')));
      expect(rects.last.bottom, lessThanOrEqualTo(slot.top));
    });

    testWidgets('an old run without a link: its card on its day opens it, '
        'and rating it shows the stars (RATE-12)', (tester) async {
      await open(tester, SampleProfile.coreRated, Routes.toolsCalendar);
      await tap(tester, find.bySemanticsLabel(RegExp('^Mon, 5 Oct 2026')));
      expect(lines(tester), ['Core day']);
      await tap(tester, find.byType(RoutineLine));
      expect(find.byType(FinishedRoutineScreen), findsOneWidget);
      await tap(tester, find.bySemanticsLabel(Strings.stars(3)));
      await tap(tester, find.text(Strings.save));
      await tap(tester, find.bySemanticsLabel(Strings.back).last);
      expect(find.text('Mon, 5 Oct 2026'), findsOneWidget);
      expect(lines(tester), ['Core day (3)']);
    });

    testWidgets('a day with nothing logged keeps the date; "No workouts" '
        'opens nothing (CAL-10)', (tester) async {
      final semantics = tester.ensureSemantics();
      final env = await open(
        tester,
        SampleProfile.coreRated,
        Routes.toolsCalendar,
      );
      await tap(tester, find.bySemanticsLabel(RegExp('^Fri, 9 Oct 2026')));
      expect(find.text('Fri, 9 Oct 2026'), findsOneWidget);
      expect(lines(tester), isEmpty);
      expect(
        tester.getSemantics(find.text(Strings.noWorkouts)),
        isSemantics(isButton: false, hasTapAction: false),
      );
      await tester.tap(find.text(Strings.noWorkouts));
      await settle(tester);
      expect(path(env.c), Routes.toolsCalendar);
      semantics.dispose();
    });

    testWidgets('the exercises of a routine in progress are loose until it '
        'is finished, on Home too (CAL-10)', (tester) async {
      final env = await open(
        tester,
        SampleProfile.dayOtherOnly,
        Routes.toolsCalendar,
        change: (r) async {
          final curl = await (r.db.select(
            r.db.exercises,
          )..where((x) => x.name.equals('Biceps Curl'))).getSingle();
          final arms = await r.routines.create(
            name: 'Arms',
            exerciseIds: [curl.id],
          );
          final run = await r.runs.start(
            arms.id,
            at: at(2026, 10, 12, 16, 0, 120),
          );
          await (r.db.update(r.db.entries)
                ..where((e) => e.exerciseId.equals(curl.id)))
              .write(EntriesCompanion(runId: Value(run.id)));
        },
      );
      expect(lines(tester), [Strings.dayExercises]);
      await db(
        tester,
        () => env.r.runs.finish(at: at(2026, 10, 12, 16, 10, 120)),
      );
      await settle(tester);
      expect(lines(tester), ['Arms', Strings.otherExercises]);
      env.c.read(routerProvider).go(Routes.home);
      await settle(tester);
      expect(lines(tester), ['Arms', Strings.otherExercises]);
      expect(cards(tester), ['Biceps Curl', 'Pull-Up']);
    });
  });

  group('Home', () {
    testWidgets('two routines and loose exercises: newest first with start '
        'times, the loose last, the totals of all (180)', (tester) async {
      await open(tester, SampleProfile.dayTwoRoutines, Routes.home);
      expect(lines(tester), [
        'Push day · 19:10',
        'Core day · 17:05 (4)',
        Strings.otherExercises,
      ]);
      expect(cards(tester), [
        'Overhead Press',
        'Bench Press',
        ...core,
        'Pull-Up',
      ]);
      expect(find.text(Strings.details), findsNothing);
      for (final total in ['7', '28', '301', '7,622']) {
        expect(find.text(total), findsWidgets, reason: total);
      }
      expect(find.textContaining('Landmine felt strong'), findsNothing);
      // The list is lazy: the last card is below the tall view.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
      await settle(tester);
      expect(cards(tester).last, 'Biceps Curl');
    });

    testWidgets('the routine line is a 44 dp button that opens its run, and '
        'back returns (176, HOME-17)', (tester) async {
      final semantics = tester.ensureSemantics();
      final env = await open(tester, SampleProfile.coreRated, Routes.home);
      final line = find.ancestor(
        of: find.byType(RoutineLine),
        matching: find.byType(InkWell),
      );
      expect(tester.getSize(line), const Size(350, 44));
      final node = tester.getSemantics(find.byType(RoutineLine));
      expect(node, isSemantics(isButton: true, hasTapAction: true));
      expect(
        node.getSemanticsData().label.replaceAll('\uFFFC', '').split('\n'),
        [Strings.routineLine, 'Core day', Strings.ratedOutOfFive(4)],
      );
      expect(
        find.descendant(
          of: line,
          matching: find.byWidgetPredicate(
            (w) => w is AppIcon && w.icon == AppIcons.chevronRight,
          ),
        ),
        findsNothing,
      );
      await tap(tester, find.byType(RoutineLine));
      expect(find.byType(FinishedRoutineScreen), findsOneWidget);
      await tap(tester, find.bySemanticsLabel(Strings.back).last);
      expect(path(env.c), Routes.home);
      semantics.dispose();
    });

    testWidgets('"Other exercises" opens nothing (HOME-16)', (tester) async {
      final semantics = tester.ensureSemantics();
      final env = await open(
        tester,
        SampleProfile.dayRoutineOther,
        Routes.home,
      );
      expect(lines(tester), ['Core day (4)', Strings.otherExercises]);
      expect(
        tester.getSemantics(find.byType(RoutineLine).last),
        isSemantics(isButton: false, hasTapAction: false),
      );
      await tap(tester, find.byType(RoutineLine).last);
      expect(path(env.c), Routes.home);
      semantics.dispose();
    });

    testWidgets('no routine: DETAILS and no line (HOME-16)', (tester) async {
      await open(tester, SampleProfile.dayOtherOnly, Routes.home);
      expect(find.text(Strings.details), findsOneWidget);
      expect(lines(tester), isEmpty);
      expect(cards(tester), ['Pull-Up', 'Biceps Curl']);
    });

    testWidgets('the routine was deleted afterwards: the line stays and '
        'opens its run', (tester) async {
      await open(
        tester,
        SampleProfile.coreRated,
        Routes.home,
        change: (r) async {
          final core = await r.db.select(r.db.routines).getSingle();
          await r.routines.delete(core.id);
        },
      );
      expect(lines(tester), ['Core day (4)']);
      await tap(tester, find.byType(RoutineLine));
      expect(find.byType(FinishedRoutineScreen), findsOneWidget);
    });
  });

  group('accessibility and themes', () {
    for (final theme in ThemeId.values) {
      for (final mode in [ModeSetting.dark, ModeSetting.light]) {
        testWidgets('${theme.name} ${mode.name}: both screens meet the '
            'guidelines; small stars are the mark, empty ones border2', (
          tester,
        ) async {
          final semantics = tester.ensureSemantics();
          for (final route in [Routes.toolsCalendar, Routes.home]) {
            await open(
              tester,
              SampleProfile.dayTwoRoutines,
              route,
              theme: theme,
              mode: mode,
              tall: false,
            );
            await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
            await expectLater(
              tester,
              meetsGuideline(activatableButtonGuideline),
            );
            await expectLater(tester, meetsGuideline(textContrastGuideline));
            final t = AppTokens.of(theme, dark: mode == ModeSetting.dark);
            await tester.scrollUntilVisible(
              find.byType(RatingDisplay),
              200,
              scrollable: find
                  .descendant(
                    of: find
                        .byType(
                          route == Routes.home ? CustomScrollView : ListView,
                        )
                        .last,
                    matching: find.byType(Scrollable),
                  )
                  .first,
            );
            final stars = tester
                .widgetList<RatingStar>(find.byType(RatingStar))
                .toList();
            expect(
              [for (final s in stars) s.filled],
              [true, true, true, true, false],
            );
            expect({for (final s in stars) s.emptyColor}, {t.border2});
            final filled = find.byWidgetPredicate(
              (w) => w is RatingStar && w.filled,
            );
            expect(
              {
                for (final i in tester.widgetList<AppIcon>(
                  find.descendant(of: filled, matching: find.byType(AppIcon)),
                ))
                  i.color,
              },
              {t.mark},
            );
            await tester.pumpWidget(const SizedBox());
            await tester.pump();
          }
          semantics.dispose();
        });
      }
    }
  });

  group('the Calendar left open overnight', () {
    FontWeight? weight(WidgetTester tester, String day) =>
        tester.widget<Text>(find.text(day).first).style?.fontWeight;

    testWidgets('shows the new today, selected', (tester) async {
      final env = await open(
        tester,
        SampleProfile.coreRated,
        Routes.toolsCalendar,
      );
      expect(weight(tester, '12'), FontWeight.w700);
      env.r.clock.set(DateTime(2026, 10, 13, 7));
      await comeBack(tester);
      expect(weight(tester, '13'), FontWeight.w700);
      expect(weight(tester, '12'), isNot(FontWeight.w700));
      expect(find.text('Tue, 13 Oct 2026'), findsOneWidget);
      expect(lines(tester), isEmpty);
    });

    testWidgets('a day picked before stays selected', (tester) async {
      final env = await open(
        tester,
        SampleProfile.coreRated,
        Routes.toolsCalendar,
      );
      await tester.tap(find.text('5').first);
      await settle(tester);
      expect(find.text('Mon, 5 Oct 2026'), findsOneWidget);
      env.r.clock.set(DateTime(2026, 10, 13, 7));
      await comeBack(tester);
      expect(find.text('Mon, 5 Oct 2026'), findsOneWidget);
      expect(weight(tester, '13'), FontWeight.w700);
    });

    testWidgets('just after midnight a tap on yesterday selects it', (
      tester,
    ) async {
      final env = await open(
        tester,
        SampleProfile.coreRated,
        Routes.toolsCalendar,
      );
      await tester.tap(find.text('5').first);
      await settle(tester);
      env.r.clock.set(DateTime(2026, 10, 13, 0, 3));
      await tester.tap(find.text('12').first);
      await settle(tester);
      expect(find.text('Mon, 12 Oct 2026'), findsOneWidget);
      expect(weight(tester, '13'), FontWeight.w700);
    });
  });
}
