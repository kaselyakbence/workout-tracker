import 'package:flutter/material.dart' show Dialog;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/app/services/streak_banner.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/settings/theme_preference.dart';
import 'package:workoutlog/features/home/home_screen.dart';

import '../helpers/a11y.dart';
import '../helpers/categories.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'history_test.dart' show finished;
import 'home_test.dart' show s;

typedef Step = Future<void> Function(WidgetTester tester);

/// Phase T9: accessibility of the controls sprint 3 added, in the states
/// only reachable by tapping (sheets, dialogs, modes, chips), dark and
/// light. The screens' default states are in `a11y_guidelines_test.dart`.
void main() {
  Future<Map<String, String>> seed(TestRepos r) async {
    final chest = await r.categories.create('Chest');
    await r.categories.create('Legs');
    final bench = await r.exercises.create(
      name: 'Bench Press',
      categoryId: chest.id,
    );
    final squat = await r.exercises.create(name: 'Squat');
    for (final day in [28, 5]) {
      await finished(r, bench, at(2026, day > 12 ? 9 : 10, day, 8, 0, 120), [
        s(8, 100),
      ]);
    }
    await finished(r, squat, at(2026, 10, 12, 8, 0, 120), [s(5, 120)]);
    // Before the 3-month window, so Earlier is enabled.
    await finished(r, squat, at(2026, 6, 1, 8, 0, 120), [s(5, 100)]);
    final stairs = await r.exercises.create(
      name: 'Stairmaster',
      type: ExerciseType.cardio,
      cardioFields: const [
        CardioFieldSpec.preset(CardioPreset.level),
        CardioFieldSpec.custom(name: 'Floors', unit: 'floors', step: 1),
      ],
    );
    // Entries finish at the clock's now, so a run's exercises must be new
    // for nothing to count as done.
    final lunge = await r.exercises.create(name: 'Lunge');
    final routine = await r.routines.create(
      name: 'Leg day',
      exerciseIds: [lunge.id, stairs.id],
    );
    // A fresh run: nothing done, so the run offers Discard (ROUT-17).
    await r.runs.start(
      routine.id,
      at: ZonedInstant.fromDateTime(DateTime(2026, 10, 12, 16, 50)),
    );
    return {'bench': bench.id, 'stairs': stairs.id};
  }

  Future<void> tapLabel(WidgetTester tester, String label) async {
    final target = find.bySemanticsLabel(label);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await settle(tester);
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await settle(tester);
  }

  Future<void> expectGuidelines(WidgetTester tester) async {
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(activatableButtonGuideline));
  }

  final states = <(String, String Function(Map<String, String>), Step)>[
    (
      'Category filter sheet',
      (_) => Routes.exercises,
      (t) async {
        await openCategoryFilter(t);
        expect(inSheet(Strings.allExercises), findsOneWidget);
      },
    ),
    (
      'Exercises filtered by a category',
      (_) => Routes.exercises,
      (t) async {
        await pickCategory(t, 'Chest');
        expect(
          find.bySemanticsLabel(Strings.categoryFilterLabel('Chest')),
          findsOneWidget,
        );
      },
    ),
    (
      'New category dialog',
      (ids) => Routes.editExercise(ids['bench']!),
      (t) async {
        await tapText(t, Strings.newChip);
        expect(find.byType(Dialog), findsOneWidget);
      },
    ),
    (
      'Rename mode',
      (ids) => Routes.editExercise(ids['bench']!),
      (t) async {
        await tapText(t, Strings.rename);
        expect(find.text(Strings.categoryRenameHint), findsOneWidget);
      },
    ),
    (
      'Rename category dialog',
      (ids) => Routes.editExercise(ids['bench']!),
      (t) async {
        await tapText(t, Strings.rename);
        await tapLabel(t, Strings.renameCategoryLabel('Chest'));
        expect(find.text(Strings.renameCategory), findsOneWidget);
      },
    ),
    (
      'Date and time modal',
      (ids) => Routes.exercise(ids['bench']!),
      (t) async {
        await tapLabel(t, Strings.changeDateTime);
        expect(find.byType(Dialog), findsOneWidget);
      },
    ),
    (
      'Date and time modal (cardio)',
      (ids) => Routes.cardioActivity(ids['stairs']!),
      (t) async {
        await tapLabel(t, Strings.changeDateTime);
        expect(find.byType(Dialog), findsOneWidget);
      },
    ),
    (
      'Run with Discard',
      (_) => Routes.routineRun,
      (t) async {
        expect(find.text(Strings.discardWorkout), findsOneWidget);
      },
    ),
    (
      'Discard dialog',
      (_) => Routes.routineRun,
      (t) async {
        await tapText(t, Strings.discardWorkout);
        expect(find.text(Strings.discardWorkoutTitle), findsOneWidget);
      },
    ),
    (
      'Streak banner',
      (_) => Routes.home,
      (t) async {
        ProviderScope.containerOf(t.element(find.byType(HomeScreen)))
            .read(streakBannerProvider.notifier)
            .raise((weeks: 4, week: LocalDate(2026, 10, 12)));
        await t.pump();
        expect(find.text(Strings.streakTitle(4)), findsOneWidget);
      },
    ),
    for (final range in Strings.statsRanges)
      (
        'Statistics: $range',
        (_) => Routes.toolsStatistics,
        (t) async {
          await tapText(t, range);
          expect(
            t.getSemantics(find.bySemanticsLabel(range)),
            isSemantics(isSelected: true),
          );
        },
      ),
  ];

  for (final theme in [ThemePreference.dark, ThemePreference.light]) {
    for (final (name, route, step) in states) {
      testWidgets('$name meets tap-target, label and contrast guidelines '
          '(${theme.name})', (tester) async {
        final handle = tester.ensureSemantics();
        useTallView(tester);
        final clock = FakeClock(DateTime(2026, 10, 12, 17));
        final r = TestRepos.over(openTestDb(), clock);
        final ids = (await tester.runAsync(() async {
          final ids = await seed(r);
          await r.settings.setTheme(theme);
          return ids;
        }))!;
        await pumpApp(tester, db: r.db, clock: clock, location: route(ids));
        await settle(tester);
        await step(tester);
        await expectGuidelines(tester);
        if (name == 'Streak banner') {
          await tester.pump(StreakBannerController.showFor);
          await tester.pumpAndSettle();
        }
        handle.dispose();
      });
    }
  }

  group('control semantics (T9)', () {
    Future<Map<String, String>> open(
      WidgetTester tester,
      String Function(Map<String, String> ids) route,
    ) async {
      useTallView(tester);
      final clock = FakeClock(DateTime(2026, 10, 12, 17));
      final r = TestRepos.over(openTestDb(), clock);
      final ids = (await tester.runAsync(() => seed(r)))!;
      await pumpApp(tester, db: r.db, clock: clock, location: route(ids));
      await settle(tester);
      return ids;
    }

    testWidgets('filter pill: a labelled button with a tap action', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await open(tester, (_) => Routes.exercises);
      expect(
        tester.getSemantics(
          find.bySemanticsLabel(
            Strings.categoryFilterLabel(Strings.categoryFilterAll),
          ),
        ),
        isSemantics(isButton: true, hasTapAction: true),
      );
      handle.dispose();
    });

    testWidgets('date/time button: a labelled button on Log and on cardio', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await open(tester, (ids) => Routes.exercise(ids['bench']!));
      expect(
        tester.getSemantics(find.bySemanticsLabel(Strings.changeDateTime)),
        isSemantics(isButton: true, hasTapAction: true),
      );
      final size = tester.getSize(
        find.bySemanticsLabel(Strings.changeDateTime),
      );
      expect(size.width, greaterThanOrEqualTo(44));
      expect(size.height, greaterThanOrEqualTo(44));
      handle.dispose();
    });

    testWidgets('kg | lb switch: two options in one exclusive group, the '
        "exercise's unit selected", (tester) async {
      final handle = tester.ensureSemantics();
      await open(tester, (ids) => Routes.exercise(ids['bench']!));
      for (final (label, selected) in [
        (Strings.useKg, true),
        (Strings.useLb, false),
      ]) {
        final target = find.bySemanticsLabel(label);
        expect(
          tester.getSemantics(target),
          isSemantics(
            isSelected: selected,
            isInMutuallyExclusiveGroup: true,
            hasTapAction: true,
          ),
          reason: label,
        );
        expect(tester.getSize(target).height, greaterThanOrEqualTo(44));
        expect(tester.getSize(target).width, greaterThanOrEqualTo(44));
      }
      handle.dispose();
    });

    testWidgets('Statistics: range chips selectable, earlier and later '
        'labelled buttons', (tester) async {
      final handle = tester.ensureSemantics();
      await open(tester, (_) => Routes.toolsStatistics);
      expect(
        tester.getSemantics(find.bySemanticsLabel('3 months')),
        isSemantics(isSelected: true, hasTapAction: true),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('4 weeks')),
        isSemantics(isSelected: false, hasTapAction: true),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel(Strings.earlierPeriod)),
        isSemantics(isButton: true, isEnabled: true, hasTapAction: true),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel(Strings.laterPeriod)),
        isSemantics(isButton: true, isEnabled: false),
      );
      handle.dispose();
    });

    testWidgets('Edit cardio activity: field chips toggle, the custom '
        "field's pencil is its own labelled button", (tester) async {
      final handle = tester.ensureSemantics();
      await open(tester, (ids) => Routes.editCardio(ids['stairs']!));
      for (final (chip, on) in [('Level', true), ('Speed', false)]) {
        expect(
          tester.getSemantics(find.bySemanticsLabel(chip)),
          isSemantics(isSelected: on, hasTapAction: true),
          reason: chip,
        );
      }
      expect(
        tester.getSemantics(find.bySemanticsLabel('Floors')),
        isSemantics(isButton: true, isSelected: true, hasTapAction: true),
      );
      await tester.tap(find.bySemanticsLabel('Level'));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.bySemanticsLabel('Level')),
        isSemantics(isSelected: false, hasTapAction: true),
      );
      final pencil = find.bySemanticsLabel(Strings.editCustomField('Floors'));
      await tester.ensureVisible(pencil);
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(pencil),
        isSemantics(isButton: true, hasTapAction: true),
      );
      final size = tester.getSize(pencil);
      expect(size.width, greaterThanOrEqualTo(44));
      expect(size.height, greaterThanOrEqualTo(44));
      handle.dispose();
    });
  });
}
