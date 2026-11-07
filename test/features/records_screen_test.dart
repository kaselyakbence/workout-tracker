import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/motion.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/features/logging/rest_timer_controller.dart';
import 'package:workoutlog/features/records/record_details_sheet.dart';
import 'package:workoutlog/features/records/records_screen.dart';
import 'package:workoutlog/shared/widgets/app_bottom_sheet.dart';
import 'package:workoutlog/shared/widgets/app_button.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'history_test.dart' show finished;

/// Sprint 7, X5: the Tools tile (PR-10), the Records screen (PR-8) and
/// the details sheet with its History jump (PR-9).
void main() {
  SetData kg(int reps, double w) => SetData(reps: reps, weightKg: w);

  /// Opens [location] (Records by default; read after [seed]); kg
  /// throughout.
  Future<ProviderContainer> open(
    WidgetTester tester, {
    Future<void> Function(TestRepos r)? seed,
    String Function()? location,
    bool tall = true,
  }) async {
    if (tall) useTallView(tester);
    final clock = FakeClock(DateTime(2026, 10, 12, 17));
    final r = TestRepos.over(openTestDb(), clock);
    await tester.runAsync(() async {
      await r.settings.setWeightUnit(WeightUnit.kg);
      await r.seeAllHints();
      await seed?.call(r);
    });
    final c = await pumpApp(
      tester,
      db: r.db,
      clock: clock,
      location: location?.call() ?? Routes.toolsRecords,
    );
    await settle(tester);
    return c;
  }

  /// [name] with a first session of [first] kg and a second, heavier one
  /// of [best] kg on [bestAt] (8 reps each).
  Future<Exercise> withRecord(
    TestRepos r,
    String name, {
    required double first,
    required double best,
    required ZonedInstant bestAt,
    bool hidden = false,
  }) async {
    final x = await r.exercises.create(name: name);
    await finished(r, x, at(2026, 8, 1, 16), [kg(8, first)]);
    await finished(r, x, bestAt, [kg(8, best)]);
    if (hidden) await r.exercises.setHidden(x.id, hidden: true);
    return x;
  }

  Finder card(String name) => find.byWidgetPredicate(
    (w) =>
        w is Semantics &&
        (w.properties.label?.startsWith('$name records.') ?? false),
  );

  group('the Tools tile (PR-10)', () {
    testWidgets('Records sits between Statistics and History and opens '
        'the Records screen', (tester) async {
      await open(tester, location: () => Routes.tools);
      final stats = tester.getCenter(find.text('Statistics'));
      final records = tester.getCenter(find.text(Strings.titleRecords));
      final history = tester.getCenter(find.text('History'));
      // Statistics is row 2 left, Records row 2 right, History row 3 left.
      expect((records.dy - stats.dy).abs(), lessThan(40));
      expect(records.dx, greaterThan(stats.dx));
      expect(history.dy, greaterThan(records.dy));
      expect(find.text('Personal bests'), findsOneWidget);
      await tester.tap(find.text(Strings.titleRecords));
      await settle(tester);
      expect(find.byType(RecordsScreen), findsOneWidget);
    });
  });

  group('the Records screen (PR-8)', () {
    testWidgets('empty: no records yet', (tester) async {
      await open(
        tester,
        seed: (r) async {
          // One session alone holds no record.
          final x = await r.exercises.create(name: 'Squat');
          await finished(r, x, at(2026, 10, 1, 16), [kg(5, 100)]);
        },
      );
      expect(find.text(Strings.recordsEmptyTitle), findsOneWidget);
      expect(find.text(Strings.recordsEmptyBody), findsOneWidget);
      expect(find.text(Strings.searchRecords), findsNothing);
    });

    testWidgets('one card per exercise, newest first, NEW for the last 7 '
        'days, hidden ones left out', (tester) async {
      await open(
        tester,
        seed: (r) async {
          await withRecord(
            r,
            'Squat',
            first: 95,
            best: 100,
            bestAt: at(2026, 10, 6, 16),
          );
          await withRecord(
            r,
            'Bench Press',
            first: 60,
            best: 62.5,
            bestAt: at(2026, 10, 11, 16),
          );
          await withRecord(
            r,
            'Triceps Press',
            first: 55,
            best: 59,
            bestAt: at(2026, 9, 26, 16),
          );
          await withRecord(
            r,
            'Leg Press',
            first: 100,
            best: 110,
            bestAt: at(2026, 10, 8, 16),
            hidden: true,
          );
        },
      );
      expect(find.text(Strings.searchRecords), findsOneWidget);
      final ys = [
        for (final n in ['Bench Press', 'Squat', 'Triceps Press'])
          tester.getTopLeft(find.text(n)).dy,
      ];
      expect(ys, orderedEquals([...ys]..sort()));
      expect(find.text('Leg Press'), findsNothing);
      expect(
        find.text(Strings.recordCardLine('Heaviest', '62.5 kg × 8')),
        findsOneWidget,
      );
      expect(find.text(Strings.recordNew), findsNWidgets(2));
      expect(
        card('Triceps Press'),
        findsOneWidget,
        reason: 'the card is one labelled button',
      );
    });

    testWidgets('the search and Last 30 days filter the cards', (tester) async {
      await open(
        tester,
        seed: (r) async {
          await withRecord(
            r,
            'Bench Press',
            first: 60,
            best: 62.5,
            bestAt: at(2026, 10, 11, 16),
          );
          await withRecord(
            r,
            'Squat',
            first: 95,
            best: 100,
            bestAt: at(2026, 8, 20, 16),
          );
        },
      );
      await tester.tap(find.text(Strings.recordsRanges[1]));
      await tester.pump();
      expect(find.text('Bench Press'), findsOneWidget);
      expect(find.text('Squat'), findsNothing);
      await tester.tap(find.text(Strings.recordsRanges[0]));
      await tester.pump();
      expect(find.text('Squat'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'squ');
      await tester.pump();
      expect(find.text('Bench Press'), findsNothing);
      expect(find.text('Squat'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'xyz');
      await tester.pump();
      expect(find.text(Strings.recordsNoMatch), findsOneWidget);
    });
  });

  group('the details sheet (PR-9)', () {
    testWidgets('a card opens it: three types with dates and was values, '
        'the note, no buttons', (tester) async {
      await open(
        tester,
        seed: (r) async {
          final x = await r.exercises.create(name: 'Bench Press');
          await finished(r, x, at(2026, 9, 27, 16), [
            kg(8, 60),
            kg(8, 60),
            kg(7, 57.5),
          ]);
          await finished(r, x, at(2026, 10, 11, 16), [
            kg(8, 62.5),
            kg(6, 62.5),
          ]);
        },
      );
      await tester.tap(find.text('Bench Press'));
      await settle(tester);
      final sheet = find.byType(RecordDetailsSheet);
      expect(sheet, findsOneWidget);
      Finder inSheet(String text) =>
          find.descendant(of: sheet, matching: find.text(text));
      expect(inSheet(Strings.personalRecords), findsOneWidget);
      expect(inSheet(Strings.recordHeaviestWeight), findsOneWidget);
      expect(inSheet(Strings.recordBestVolume), findsOneWidget);
      expect(inSheet(Strings.recordOneRepMax), findsOneWidget);
      expect(inSheet(Strings.oneRepMaxNote), findsOneWidget);
      expect(inSheet('62.5 kg × 8'), findsOneWidget);
      expect(inSheet(Strings.recordWasValue('60 kg × 8')), findsOneWidget);
      expect(inSheet('500 kg'), findsOneWidget);
      expect(inSheet(Strings.recordWasValue('480 kg')), findsOneWidget);
      // Epley: 62.5 × (1 + 8/30) = 79.2, 60 × (1 + 8/30) = 76.
      expect(inSheet('79 kg'), findsOneWidget);
      expect(inSheet(Strings.recordWasValue('76 kg')), findsOneWidget);
      expect(
        find.descendant(of: sheet, matching: find.byType(AppButton)),
        findsNothing,
      );
      expect(
        find.descendant(of: sheet, matching: find.byType(TextButton)),
        findsNothing,
      );
      // It closes with Back.
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(sheet, findsNothing);
      expect(find.byType(RecordsScreen), findsOneWidget);
    });

    testWidgets('Reps only: Most reps only', (tester) async {
      await open(
        tester,
        seed: (r) async {
          final x = await r.exercises.create(
            name: 'Pull-Up',
            type: ExerciseType.repsOnly,
          );
          await finished(r, x, at(2026, 9, 14, 16), [
            const SetData(reps: 10, weightKg: null),
          ]);
          await finished(r, x, at(2026, 9, 28, 16), [
            const SetData(reps: 12, weightKg: null),
          ]);
        },
      );
      expect(
        find.text(Strings.recordCardLine('Most reps', '12')),
        findsOneWidget,
      );
      await tester.tap(find.text('Pull-Up'));
      await settle(tester);
      final sheet = find.byType(RecordDetailsSheet);
      expect(
        find.descendant(of: sheet, matching: find.text(Strings.recordMostReps)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.text(Strings.recordHeaviestWeight),
        ),
        findsNothing,
      );
    });

    testWidgets('a row opens History at an old session and lights the set', (
      tester,
    ) async {
      await open(
        tester,
        tall: false,
        seed: (r) async {
          final x = await r.exercises.create(name: 'Bench Press');
          // The record is the oldest of 30 sessions: far below the fold.
          await finished(r, x, at(2026, 1, 5, 16), [kg(8, 50), kg(8, 100)]);
          for (var i = 0; i < 29; i++) {
            await finished(r, x, at(2026, 2, 1 + i, 16), [
              kg(8, 50),
              kg(8, 50),
            ]);
          }
        },
      );
      await tester.tap(find.text('Bench Press'));
      await settle(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(RecordDetailsSheet),
          matching: find.text(Strings.recordHeaviestWeight),
        ),
      );
      // The jump steps through a few frames; the flash lasts 1.8 s.
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        if (find.byKey(const ValueKey('setFlash')).evaluate().isNotEmpty) {
          break;
        }
      }
      final flash = find.byKey(const ValueKey('setFlash'));
      expect(flash, findsOneWidget);
      final rect = tester.getRect(flash);
      final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
      expect(rect.top, greaterThan(0));
      expect(rect.bottom, lessThan(screen.height));
      // The lit set is the oldest session's 100 kg set.
      expect(
        find.descendant(
          of: find.ancestor(of: flash, matching: find.byType(Stack)).first,
          matching: find.textContaining('100'),
        ),
        findsOneWidget,
      );
      // Still lit just before the end of the fade; gone after it.
      await tester.pump(
        AppMotion.recordFlash - const Duration(milliseconds: 100),
      );
      expect(find.byKey(const ValueKey('setFlash')), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();
      expect(find.byKey(const ValueKey('setFlash')), findsNothing);
      expect(find.byType(RecordDetailsSheet), findsNothing);
      expect(find.text(Strings.tabHistory), findsOneWidget);
    });

    testWidgets('a row of the new-record sheet opens the details sheet', (
      tester,
    ) async {
      late String benchId;
      final c = await open(
        tester,
        seed: (r) async {
          final x = await r.exercises.create(name: 'Bench Press');
          benchId = x.id;
          await finished(r, x, at(2026, 10, 5, 16), [kg(8, 60)]);
        },
        location: () => Routes.exercise(benchId),
      );
      await tester.tap(find.bySemanticsLabel(Strings.increaseWeight));
      await tester.pump();
      await tester.tap(find.text(Strings.addSet));
      await settle(tester);
      await tester.tap(find.text(Strings.finishExercise));
      await settle(tester);
      expect(find.text(Strings.newRecord), findsOneWidget);
      await tester.tap(find.text(Strings.recordHeaviestWeight));
      await settle(tester);
      expect(find.text(Strings.newRecord), findsNothing);
      expect(find.byType(RecordDetailsSheet), findsOneWidget);
      expect(find.byType(AppBottomSheet), findsOneWidget);
      c.read(restTimerProvider.notifier).reset();
    });
  });
}
