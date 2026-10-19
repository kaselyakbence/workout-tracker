import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/bootstrap.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/app/services/streak_banner.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/features/home/home_screen.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'history_test.dart' show finished;
import 'home_test.dart' show seedDraft, seedSampleWorkout;

/// Phase 8 audit: every screen at 360 and 412 dp, at 1.0× and 1.3× text,
/// with data, has no overflow. Phases 4 to 7 sweep their own screens in
/// more states; this adds the Phase 2 and 3 screens and the startup error.
void main() {
  Future<({String exercise, String entry})> seed(TestRepos r) async {
    await r.settings.setWeightUnit(WeightUnit.lb);
    await seedSampleWorkout(r);
    final chest = await r.categories.create('Shoulders and upper chest');
    final bench = await r.exercises.create(
      name: 'Incline Dumbbell Bench Press With A Long Name',
      categoryId: chest.id,
    );
    final entry = await finished(r, bench, at(2026, 10, 10, 16, 30, 120), [
      const SetData(reps: 12, weightKg: 102.5),
      const SetData(reps: 10, weightKg: 1000),
    ]);
    await seedDraft(r, DateTime(2026, 10, 11, 17));
    final hidden = await r.exercises.create(name: 'Decline Pushup');
    await r.exercises.setHidden(hidden.id, hidden: true);
    final forearm = await r.categories.create('Forearm');
    await r.categories.setHidden(forearm.id, hidden: true);
    return (exercise: bench.id, entry: entry);
  }

  for (final width in const [360.0, 412.0]) {
    for (final scale in const [1.0, 1.3]) {
      for (final screen in const [
        'Home',
        'Drawer',
        'Exercises',
        'New exercise sheet',
        'Category filter sheet',
        'Settings: Categories',
        'Settings',
        'Hidden items',
        'Exercise',
        'Date and time modal',
        'Edit exercise',
        'Edit session',
        'Tools',
        'Statistics',
        'Statistics by category',
        'Streak banner',
      ]) {
        testWidgets('$screen at ${width.toInt()} dp, ${scale}x text', (
          tester,
        ) async {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          tester.view.physicalSize = Size(width * 3, 780 * 3);
          tester.view.devicePixelRatio = 3;
          addTearDown(tester.view.reset);
          final clock = FakeClock(DateTime(2026, 10, 12, 17));
          final r = TestRepos.over(openTestDb(), clock);
          final ids = (await tester.runAsync(() => seed(r)))!;
          final route = switch (screen) {
            'Exercises' ||
            'New exercise sheet' ||
            'Category filter sheet' => Routes.exercises,
            'Settings: Categories' => Routes.settingsCategories,
            'Settings' => Routes.settings,
            'Hidden items' => Routes.settingsHidden,
            'Exercise' ||
            'Date and time modal' => Routes.exercise(ids.exercise),
            'Edit exercise' => Routes.editExercise(ids.exercise),
            'Edit session' => Routes.editEntry(ids.entry),
            'Tools' => Routes.tools,
            'Statistics' || 'Statistics by category' => Routes.toolsStatistics,
            _ => Routes.home,
          };
          await pumpApp(tester, db: r.db, clock: clock, location: route);
          await settle(tester);
          if (screen == 'Drawer') {
            await tester.tap(find.bySemanticsLabel(Strings.a11yOpenMenu));
            await settle(tester);
          }
          if (screen == 'Date and time modal') {
            // Sprint 3 (wireframe 41): fields, Reset and the buttons.
            await tester.tap(find.bySemanticsLabel(Strings.changeDateTime));
            await settle(tester);
            await tester.tap(
              find.bySemanticsLabel(Strings.dateChip('12/10/2026')),
            );
            await settle(tester);
            await tester.tap(find.text('10'));
            await tester.tap(find.text('OK'));
            await settle(tester);
            expect(find.text(Strings.resetToNow), findsOneWidget);
          }
          if (screen == 'New exercise sheet') {
            // Sprint 2: three-option Weight unit control (wireframe 4).
            await tester.tap(find.byTooltip(Strings.addExercise));
            await settle(tester);
            expect(find.text(Strings.fieldWeightUnit), findsOneWidget);
            // Sprint 3 (wireframe 4): the Rename mode of the chips.
            await tester.tap(find.text(Strings.rename));
            await settle(tester);
            expect(find.text(Strings.categoryRenameHint), findsOneWidget);
          }
          if (screen == 'Statistics by category') {
            await tester.tap(find.bySemanticsLabel(Strings.rankCategories));
            await settle(tester);
          }
          if (screen == 'Streak banner') {
            // Sprint 3 (wireframe 40).
            ProviderScope.containerOf(tester.element(find.byType(HomeScreen)))
                .read(streakBannerProvider.notifier)
                .raise((weeks: 12, week: LocalDate(2026, 10, 12)));
            await tester.pump();
            expect(find.text(Strings.streakTitle(12)), findsOneWidget);
            expect(tester.takeException(), isNull, reason: screen);
            await tester.pump(StreakBannerController.showFor);
            await tester.pumpAndSettle();
          }
          if (screen == 'Category filter sheet') {
            await tester.tap(
              find.bySemanticsLabel(
                Strings.categoryFilterLabel(Strings.categoryFilterAll),
              ),
            );
            await settle(tester);
            expect(find.text(Strings.allExercises), findsOneWidget);
          }
          expect(tester.takeException(), isNull, reason: screen);
        });
      }

      testWidgets('startup error at ${width.toInt()} dp, ${scale}x text', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        tester.view.physicalSize = Size(width * 3, 780 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final app = (await tester.runAsync(() async {
          final dir = await Directory.systemTemp.createTemp('robust');
          final file = File('${dir.path}/bad.sqlite')
            ..writeAsBytesSync(List.filled(4096, 7));
          addTearDown(() => dir.delete(recursive: true));
          return bootstrap(() => AppDatabase(NativeDatabase(file)));
        }))!;
        await tester.pumpWidget(app);
        await tester.pump();
        expect(find.text(Strings.startupErrorTitle), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
