// Sprint 3 paths on a real device or emulator (SPRINT3_PLAN T9, step 2):
//
//   flutter test integration_test/sprint3_paths_test.dart -d <device>
//
// Cardio: create an activity with a preset and a custom field, log it, a
// killed app keeps the draft, finish, and it shows on Home, History (all)
// and Statistics but never in Exercises. Statistics: totals, the streak,
// range chips, earlier/later and a soft swipe. Category filter: filter,
// search, rename and hide.
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:workoutlog/app/bootstrap.dart';
import 'package:workoutlog/core/clock.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/data/repositories/drift_category_repository.dart';
import 'package:workoutlog/data/repositories/drift_entry_repository.dart';
import 'package:workoutlog/data/repositories/drift_exercise_repository.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/features/exercises/category_filter.dart';
import 'package:workoutlog/shared/widgets/app_bottom_sheet.dart';

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.pumpAndSettle();
  // A long form or the keyboard can cover it: scroll to it, as a user does.
  if (!tester.any(find.text(text))) {
    await tester.scrollUntilVisible(
      find.text(text),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
  }
  if (!tester.any(find.text(text).hitTestable())) {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

Future<void> tapLabel(WidgetTester tester, String label) async {
  await tester.tap(find.bySemanticsLabel(label).first);
  await tester.pumpAndSettle();
}

Future<void> openPage(WidgetTester tester, String item) async {
  await tapLabel(tester, Strings.a11yOpenMenu);
  await tapText(tester, item);
}

/// The value shown above a Statistics totals label.
Finder total(String label, String value) => find.descendant(
  of: find
      .ancestor(of: find.text(label), matching: find.byType(MergeSemantics))
      .first,
  matching: find.text(value),
);

Finder inSheet(String text) =>
    find.descendant(of: find.byType(AppBottomSheet), matching: find.text(text));

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // The simulated restart opens a second connection to the same file.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late File dbFile;
  AppDatabase open() => AppDatabase(NativeDatabase(dbFile));

  setUp(() async {
    final dir = await getTemporaryDirectory();
    dbFile = File(
      '${dir.path}/integration_${DateTime.now().microsecondsSinceEpoch}.sqlite',
    );
  });

  tearDown(() async {
    if (dbFile.existsSync()) dbFile.deleteSync();
  });

  /// Writes data before the app starts, on its own connection.
  Future<void> seed(
    Future<void> Function(
      DriftCategoryRepository categories,
      DriftExerciseRepository exercises,
      DriftEntryRepository entries,
    )
    body,
  ) async {
    final db = open();
    const clock = SystemClock();
    await body(
      DriftCategoryRepository(db, clock),
      DriftExerciseRepository(db, clock),
      DriftEntryRepository(db, clock),
    );
    await db.close();
  }

  testWidgets('cardio: create with a custom field, log, a killed app keeps '
      'the draft, finish; Home, History and Statistics, never Exercises', (
    tester,
  ) async {
    await tester.pumpWidget(await bootstrap(open));
    await tester.pumpAndSettle();
    // A fresh install: skip the first-run flow (RUN-2).
    await tapText(tester, Strings.skip);

    // Create Stairmaster with Level and a custom field (CARDIO-2 to 4).
    await openPage(tester, Strings.navCardio);
    expect(find.text(Strings.cardioEmptyTitle), findsOneWidget);
    await tapText(tester, Strings.addCardioActivity);
    await tester.enterText(find.byType(EditableText).first, 'Stairmaster');
    await tapText(tester, 'Level');
    await tapText(tester, Strings.addCustomField);
    expect(find.text(Strings.customFieldTitle), findsOneWidget);
    final sheetFields = find.byType(EditableText);
    await tester.enterText(sheetFields.at(1), 'Floors');
    await tester.enterText(sheetFields.at(2), 'floors');
    await tapText(tester, Strings.save);
    expect(find.text('Floors'), findsOneWidget);
    await tapText(tester, Strings.save);
    expect(find.text('Stairmaster'), findsOneWidget);

    // Log: 3 minutes, Level 2, Floors 1 (CARDIO-5 to 7).
    await tapText(tester, 'Stairmaster');
    expect(find.text('00:00'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await tapLabel(tester, Strings.increaseDuration);
    }
    await tapLabel(tester, Strings.increaseField('Level'));
    await tapLabel(tester, Strings.increaseField('Level'));
    await tapLabel(tester, Strings.increaseField('Floors'));
    expect(find.text('03:00'), findsOneWidget);
    // Let the serialised draft writes land before the "kill".
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    // "Kill" the app: the draft survives (CARDIO-7).
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.pumpWidget(await bootstrap(open));
    await tester.pumpAndSettle();
    final banner = Strings.draftBannerTitle('Stairmaster · 03:00');
    expect(find.text(banner), findsOneWidget);
    await tapText(tester, banner);
    await tapText(tester, Strings.resume);
    expect(find.text('03:00'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    // Finish: Home shows the session's values (CARDIO-11).
    await tapText(tester, Strings.finishSession);
    expect(find.text(Strings.youLastWorkedOut), findsOneWidget);
    expect(find.text('Stairmaster'), findsOneWidget);
    expect(find.text('1 floors'), findsOneWidget);

    // Never in Exercises (CARDIO-1).
    await openPage(tester, Strings.navExercises);
    expect(find.text(Strings.exercisesEmptyTitle), findsOneWidget);
    expect(find.text('Stairmaster'), findsNothing);

    // History (all) and Statistics count it.
    await openPage(tester, Strings.navTools);
    await tapText(tester, 'All exercises');
    expect(find.text('Stairmaster'), findsOneWidget);
    await tapLabel(tester, Strings.backToTools);
    await tapText(tester, Strings.titleStatistics);
    expect(total(Strings.statsWorkouts, '1'), findsOneWidget);
    expect(find.text('Stairmaster'), findsOneWidget);
  });

  testWidgets('statistics: totals, streak, range chips, earlier and later, '
      'a soft swipe', (tester) async {
    // Workouts 7, 14 and 21 days ago (a 3-week streak, the current week
    // not yet counted) and 35 days ago, in the 4-week window before.
    final now = DateTime.now();
    await seed((categories, exercises, entries) async {
      final legs = await categories.create('Legs');
      final squat = await exercises.create(name: 'Squat', categoryId: legs.id);
      for (final daysAgo in [7, 14, 21, 35]) {
        final when = ZonedInstant.fromDateTime(
          DateTime(now.year, now.month, now.day - daysAgo, 9),
        );
        late EntryDetail draft;
        for (var i = 0; i < 2; i++) {
          draft = await entries.addDraftSet(
            exerciseId: squat.id,
            set: const SetData(reps: 10, weightKg: 50),
            performedAt: when,
          );
        }
        await entries.finishDraft(draft.entry.id);
      }
    });

    await tester.pumpWidget(await bootstrap(open));
    await tester.pumpAndSettle();
    await openPage(tester, Strings.navTools);
    // The streak is the header pill since sprint 4 (STREAK-10, STREAK-16:
    // no streak card on Statistics any more).
    expect(find.text(Strings.streakPill(3)), findsOneWidget);
    await tapText(tester, Strings.titleStatistics);

    // 3 months (the default) holds all four workouts.
    expect(total(Strings.statsWorkouts, '4'), findsOneWidget);
    expect(total(Strings.statsSets, '8'), findsOneWidget);
    expect(total(Strings.statsReps, '80'), findsOneWidget);
    expect(total('Lifted (kg)', '4,000'), findsOneWidget);
    expect(find.text(Strings.mostTrained), findsOneWidget);

    // 4 weeks: the last three; earlier holds the fourth; later comes back.
    await tester.ensureVisible(find.text('4 weeks'));
    await tapText(tester, '4 weeks');
    expect(total(Strings.statsWorkouts, '3'), findsOneWidget);
    await tapLabel(tester, Strings.earlierPeriod);
    expect(total(Strings.statsWorkouts, '1'), findsOneWidget);
    await tapLabel(tester, Strings.laterPeriod);
    expect(total(Strings.statsWorkouts, '3'), findsOneWidget);

    // A soft swipe right on the content goes to the earlier window.
    final y = tester.getCenter(find.text(Strings.statsSets)).dy;
    await tester.dragFrom(Offset(80, y), const Offset(260, 0));
    await tester.pumpAndSettle();
    expect(total(Strings.statsWorkouts, '1'), findsOneWidget);

    // All time.
    await tester.ensureVisible(find.text('All time'));
    await tapText(tester, 'All time');
    expect(total(Strings.statsWorkouts, '4'), findsOneWidget);
  });

  testWidgets('category filter: filter, combine with search, rename, hide', (
    tester,
  ) async {
    await seed((categories, exercises, entries) async {
      final abs = await categories.create('Abs');
      final back = await categories.create('Back');
      final legs = await categories.create('Legs');
      await exercises.create(name: 'Ab Machine', categoryId: abs.id);
      await exercises.create(name: 'Batwing Row', categoryId: back.id);
      await exercises.create(name: 'Squat', categoryId: legs.id);
      await exercises.create(name: 'Leg Press', categoryId: legs.id);
    });

    await tester.pumpWidget(await bootstrap(open));
    await tester.pumpAndSettle();
    await openPage(tester, Strings.navExercises);
    expect(find.text(Strings.categoryFilterAll), findsOneWidget);

    // Filter: two taps (CAT-2).
    await tester.tap(find.byType(CategoryFilterPill));
    await tester.pumpAndSettle();
    expect(inSheet('Legs'), findsOneWidget);
    await tester.tap(inSheet('Legs'));
    await tester.pumpAndSettle();
    expect(find.text('Squat'), findsOneWidget);
    expect(find.text('Leg Press'), findsOneWidget);
    expect(find.text('Ab Machine'), findsNothing);

    // Combined with search.
    await tester.enterText(find.byType(EditableText).first, 'press');
    await tester.pumpAndSettle();
    expect(find.text('Leg Press'), findsOneWidget);
    expect(find.text('Squat'), findsNothing);
    await tester.enterText(find.byType(EditableText).first, '');
    await tester.pumpAndSettle();

    // Rename Legs in Edit exercise (CAT-4).
    await tapText(tester, 'Squat');
    await tapLabel(tester, Strings.editExercise);
    expect(find.text(Strings.editExercise), findsOneWidget);
    await tapText(tester, Strings.rename);
    await tapLabel(tester, Strings.renameCategoryLabel('Legs'));
    expect(find.text(Strings.renameCategory), findsOneWidget);
    await tester.enterText(find.byType(EditableText).last, 'Lower body');
    await tapText(tester, Strings.save);
    expect(
      find.bySemanticsLabel(Strings.renameCategoryLabel('Lower body')),
      findsOneWidget,
    );
    await tapText(tester, Strings.done);
    await tapLabel(tester, Strings.closeWithoutSaving);
    await tapLabel(tester, Strings.backToExercises);

    // The filter resets to All when Exercises is opened again (CAT-2).
    await openPage(tester, Strings.navHome);
    await openPage(tester, Strings.navExercises);
    expect(find.text(Strings.categoryFilterAll), findsOneWidget);
    expect(find.text('Ab Machine'), findsOneWidget);

    // Hide Abs in Settings > Categories (CAT-5): gone from the filter, the
    // exercise stays under All.
    await openPage(tester, Strings.navSettings);
    // Below the fold on a 390 x 844 screen: scroll the page's own list,
    // not the main-page pager.
    await tester.scrollUntilVisible(
      find.text(Strings.titleCategories),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tapText(tester, Strings.titleCategories);
    expect(find.text('Lower body'), findsOneWidget);
    await tapLabel(tester, Strings.showCategory('Abs'));
    await tapLabel(tester, Strings.backToSettings);
    // Settings is a sub-screen (NAV-26): back to the pages for the menu.
    await tapLabel(tester, Strings.a11yBack);
    await openPage(tester, Strings.navExercises);
    expect(find.text('Ab Machine'), findsOneWidget);
    await tester.tap(find.byType(CategoryFilterPill));
    await tester.pumpAndSettle();
    expect(inSheet('Abs'), findsNothing);
    expect(inSheet('Lower body'), findsOneWidget);
    await tester.tap(inSheet('Lower body'));
    await tester.pumpAndSettle();
    expect(find.text('Squat'), findsOneWidget);
    expect(find.text('Batwing Row'), findsNothing);
  });
}
