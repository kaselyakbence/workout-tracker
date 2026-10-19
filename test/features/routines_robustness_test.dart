import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/settings/theme_preference.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'history_test.dart' show finished;

/// Phase S8 robustness (not fidelity): every routine screen, sheet and
/// dialog at 360 and 412 dp, 1.0× and 1.3× text, dark and light, with the
/// longest names, has no overflow.
void main() {
  const long = 'Single Arm Cable Crossover Fly High';
  const routineName = 'Upper body strength and hypertrophy A1';

  /// [fresh]: the run has nothing done (Discard, sprint 3 T6).
  Future<Map<String, String>> seed(TestRepos r, {bool fresh = false}) async {
    final chest = await r.categories.create('Shoulders and upper chest');
    final ids = <String>[];
    for (var i = 0; i < 6; i++) {
      ids.add(
        (await r.exercises.create(name: '$long $i', categoryId: chest.id)).id,
      );
    }
    final hidden = await r.exercises.create(name: '$long hidden');
    await r.exercises.setHidden(hidden.id, hidden: true);
    final routine = await r.routines.create(
      name: routineName,
      exerciseIds: [...ids.take(5), hidden.id],
    );
    final run = await r.runs.start(routine.id, at: at(2026, 10, 12, 14));
    if (fresh) return {'routine': routine.id, 'first': ids[0], 'last': ids[5]};
    await finished(
      r,
      (await r.exercises.byId(ids[0]))!,
      at(2026, 10, 12, 14, 5),
      [const SetData(reps: 12, weightKg: 1000)],
    );
    await r.runs.setSkipped(run.items[1].id, skipped: true);
    await r.runs.swap(run.items[3].id, ids[5]);
    return {'routine': routine.id, 'first': ids[0], 'last': ids[5]};
  }

  for (final theme in const [ThemePreference.dark, ThemePreference.light]) {
    for (final width in const [360.0, 412.0]) {
      for (final scale in const [1.0, 1.3]) {
        for (final screen in const [
          'Routines',
          'Routine',
          'Edit routine',
          'Picker',
          'Run',
          'Swap',
          'Finish dialog',
          'Conflict dialog',
          'Log strip',
          'Home card',
          // Sprint 3 (T9): Discard (43), the routine line on Calendar (10).
          'Run with Discard',
          'Discard dialog',
          'Calendar line',
        ]) {
          testWidgets(
            '$screen at ${width.toInt()} dp, ${scale}x text, ${theme.name}',
            (tester) async {
              tester.platformDispatcher.textScaleFactorTestValue = scale;
              addTearDown(
                tester.platformDispatcher.clearTextScaleFactorTestValue,
              );
              tester.view.physicalSize = Size(width * 3, 780 * 3);
              tester.view.devicePixelRatio = 3;
              addTearDown(tester.view.reset);
              final clock = FakeClock(DateTime(2026, 10, 12, 17));
              final r = TestRepos.over(openTestDb(), clock);
              final ids = (await tester.runAsync(() async {
                await r.settings.setTheme(theme);
                await r.settings.setAutoStartRestTimer(false);
                final ids = await seed(r, fresh: screen.contains('Discard'));
                if (screen == 'Calendar line') {
                  await r.runs.finish(at: at(2026, 10, 12, 15));
                }
                if (screen == 'Conflict dialog') {
                  await r.routines.create(
                    name: 'Other',
                    exerciseIds: [ids['first']!],
                  );
                }
                return ids;
              }))!;
              final route = switch (screen) {
                'Routine' => Routes.routine(ids['routine']!),
                'Edit routine' ||
                'Picker' => Routes.editRoutine(ids['routine']!),
                'Run' ||
                'Swap' ||
                'Finish dialog' ||
                'Run with Discard' ||
                'Discard dialog' => Routes.routineRun,
                'Calendar line' => Routes.toolsCalendar,
                'Log strip' => Routes.exerciseInRun(ids['last']!),
                'Home card' => Routes.home,
                _ => Routes.routines,
              };
              await pumpApp(tester, db: r.db, clock: clock, location: route);
              await settle(tester);
              switch (screen) {
                case 'Picker':
                  final add = find.text(
                    Strings.addExercises,
                    skipOffstage: false,
                  );
                  // It is the list's last item: scroll to the very end.
                  // ensureVisible alone left it under the bottom bar at
                  // 360 dp and 1.3x text (lazy extents), and the tap missed.
                  final list = tester
                      .state<ScrollableState>(
                        find
                            .descendant(
                              of: find.byType(CustomScrollView),
                              matching: find.byType(Scrollable),
                            )
                            .first,
                      )
                      .position;
                  for (var i = 0; i < 5; i++) {
                    if (list.pixels >= list.maxScrollExtent) break;
                    list.jumpTo(list.maxScrollExtent);
                    await tester.pump();
                  }
                  await settle(tester);
                  await tester.tap(add);
                case 'Swap':
                  // The item can sit below the fold at 1.3x text: scroll
                  // the run's own list (not the pager) until it is shown.
                  final swap = find.bySemanticsLabel(
                    Strings.swapNamed('$long 2'),
                  );
                  await tester.scrollUntilVisible(
                    swap,
                    200,
                    scrollable: pageList(),
                  );
                  await settle(tester);
                  await tester.tap(swap);
                case 'Finish dialog':
                  await tester.tap(find.text(Strings.finishWorkout));
                case 'Discard dialog':
                  await tester.tap(find.text(Strings.discardWorkout));
                case 'Conflict dialog':
                  await tester.scrollUntilVisible(
                    find.text('Other'),
                    200,
                    scrollable: pageList(),
                  );
                  await settle(tester);
                  await tester.tap(
                    find.bySemanticsLabel(Strings.startRoutineNamed('Other')),
                  );
              }
              await settle(tester);
              if (screen == 'Picker') {
                // The picker sheet really opened.
                expect(find.text(Strings.searchExercises), findsOneWidget);
              }
              if (screen == 'Run with Discard') {
                expect(find.text(Strings.discardWorkoutNote), findsOneWidget);
              }
              if (screen == 'Discard dialog') {
                expect(find.text(Strings.discardWorkoutTitle), findsOneWidget);
              }
              if (screen == 'Calendar line') {
                expect(
                  find.textContaining(routineName, findRichText: true),
                  findsOneWidget,
                );
              }
              if (screen == 'Swap') {
                // The Swap sheet really opened (its note is only there).
                expect(find.text(Strings.swapNote), findsOneWidget);
              }
              expect(tester.takeException(), isNull, reason: screen);
            },
          );
        }
      }
    }
  }
}
