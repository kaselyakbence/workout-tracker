import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/debug/sample_data.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/features/cardio/cardio_detail_screen.dart';
import 'package:workoutlog/features/cardio/cardio_history_tab.dart';
import 'package:workoutlog/features/exercises/exercise_detail_screen.dart';
import 'package:workoutlog/features/history/exercise_history_tab.dart';
import 'package:workoutlog/features/records/record_widgets.dart';
import 'package:workoutlog/features/routines/finished_routine_screen.dart';
import 'package:workoutlog/shared/widgets/bottom_action_bar.dart';
import 'package:workoutlog/shared/widgets/finished_entry_card.dart';
import 'package:workoutlog/shared/widgets/rating_stars.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

/// The Finished Routine page (sprint 9, Z2; RATE-7 to RATE-12, boards 172
/// to 174).
void main() {
  final page = find.byType(FinishedRoutineScreen);
  Finder pencil() => find.bySemanticsLabel(Strings.editRating);
  final field = find.byType(TextField);

  Future<RoutineCompletionRow> stored(
    WidgetTester tester,
    TestRepos r,
    String id,
  ) => db(
    tester,
    () => (r.db.select(
      r.db.routineCompletions,
    )..where((c) => c.id.equals(id))).getSingle(),
  );

  /// The page of the sample's "Core day", pushed on [from].
  Future<({ProviderContainer c, TestRepos r, String id})> open(
    WidgetTester tester, {
    SampleProfile profile = SampleProfile.coreRated,
    String from = Routes.toolsCalendar,
    Future<void> Function(TestRepos r, String id)? change,
    bool tall = true,
  }) async {
    if (tall) useTallView(tester);
    final r = TestRepos.over(openTestDb(), FakeClock(coreDayNow));
    final id = (await tester.runAsync(() async {
      await seedSampleProfile(r.db, profile);
      final rows = await r.db.select(r.db.routineCompletions).get();
      final id = rows.singleWhere((c) => c.runId != null).id;
      await change?.call(r, id);
      return id;
    }))!;
    final c = await pumpApp(tester, db: r.db, clock: r.clock, location: from);
    await settle(tester);
    unawaited(c.read(routerProvider).push<void>(Routes.finishedRoutine(id)));
    await settle(tester);
    return (c: c, r: r, id: id);
  }

  String path(ProviderContainer c) => c.read(routerProvider).state.uri.path;

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await settle(tester);
  }

  List<String> names(WidgetTester tester) => [
    for (final card in tester.widgetList<FinishedEntryCard>(
      find.byType(FinishedEntryCard),
    ))
      card.entry.exercise.name,
  ];

  void expectTile(String value, String label) {
    final tile = find.ancestor(
      of: find.text(label),
      matching: find.byType(MergeSemantics),
    );
    expect(
      find.descendant(of: tile.first, matching: find.text(value)),
      findsOneWidget,
      reason: label,
    );
  }

  int filled(WidgetTester tester) => tester
      .widgetList<RatingStar>(find.byType(RatingStar))
      .where((s) => s.filled)
      .length;

  group('content (RATE-8, board 172)', () {
    testWidgets('header, rating, tiles, exercises and the RECORD mark', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('Core day'), findsOneWidget);
      expect(
        find.text('Mon, 12 Oct 2026 · 17:05 to 17:47 · 42 min'),
        findsOneWidget,
      );
      expect(find.text(Strings.yourRating), findsOneWidget);
      expect(find.bySemanticsLabel('Rated 4 out of 5'), findsOneWidget);
      expect(filled(tester), 4);
      expect(find.text('4 / 5'), findsOneWidget);
      expect(find.text(coreDayNote), findsOneWidget);
      expect(pencil(), findsOneWidget);
      expect(tester.getSize(pencil()), const Size(44, 44));
      for (final (value, label) in [
        ('3', 'exercises'),
        ('15', 'sets'),
        ('181', 'reps'),
        ('4,370', 'kg lifted'),
      ]) {
        expectTile(value, label);
      }
      expect(names(tester), ['Landmine 180', 'Kettlebell Halo', 'Ab Machine']);
      expect(find.byType(RecordMark), findsOneWidget);
    });

    testWidgets('the routine\'s name as it was when it was finished', (
      tester,
    ) async {
      final env = await open(tester);
      await db(tester, () async {
        final c = await env.r.completions.watchById(env.id).first;
        final routine = (await env.r.routines.byId(c!.routineId!))!;
        await env.r.routines.update(
          routine.id,
          name: 'Belly day',
          exerciseIds: routine.exerciseIds,
        );
      });
      await settle(tester);
      expect(find.text('Core day'), findsOneWidget);
    });

    testWidgets('a run over midnight: the day it started (A169)', (
      tester,
    ) async {
      await open(
        tester,
        change: (r, id) =>
            (r.db.update(
              r.db.routineCompletions,
            )..where((c) => c.id.equals(id))).write(
              RoutineCompletionsCompanion(
                startedAt: Value(at(2026, 10, 12, 21, 30, 120).utcMillis),
                finishedAt: Value(at(2026, 10, 12, 22, 15, 120).utcMillis),
                utcOffsetMinutes: const Value(120),
              ),
            ),
      );
      expect(
        find.text('Mon, 12 Oct 2026 · 23:30 to 00:15 · 45 min'),
        findsOneWidget,
      );
      expect(names(tester), hasLength(3), reason: 'the link decides');
    });

    testWidgets('a note without a score: the note, the pencil and stars to '
        'tap, no "x / 5"', (tester) async {
      await open(tester, profile: SampleProfile.coreNoteOnly);
      expect(find.text(coreDayNote), findsOneWidget);
      expect(pencil(), findsOneWidget);
      expect(find.textContaining('/ 5'), findsNothing);
      expect(find.text(Strings.addNote), findsNothing);
      await tap(tester, find.bySemanticsLabel(Strings.stars(2)));
      expect(filled(tester), 2);
      expect(tester.widget<TextField>(field).controller!.text, coreDayNote);
    });
  });

  group('not rated yet (RATE-9, board 173)', () {
    testWidgets('five empty stars, the line and "Add a note", no pencil', (
      tester,
    ) async {
      await open(tester, profile: SampleProfile.coreUnrated);
      expect(find.byType(RatingStar), findsNWidgets(5));
      expect(filled(tester), 0);
      expect(find.text(Strings.tapToRate), findsOneWidget);
      expect(find.text(Strings.addNote), findsOneWidget);
      expect(pencil(), findsNothing);
      expect(field, findsNothing);
    });

    testWidgets('a star opens the editor with that score and stores nothing '
        'yet (A147); Save does', (tester) async {
      final env = await open(tester, profile: SampleProfile.coreUnrated);
      await tap(tester, find.bySemanticsLabel(Strings.stars(3)));
      expect(field, findsOneWidget);
      expect(filled(tester), 3);
      expect(tester.testTextInput.isVisible, isFalse);
      expect((await stored(tester, env.r, env.id)).rating, isNull);
      await tap(tester, find.text(Strings.save));
      expect(field, findsNothing);
      expect(page, findsOneWidget);
      expect(find.text('3 / 5'), findsOneWidget);
      expect((await stored(tester, env.r, env.id)).rating, 3);
    });

    testWidgets('"Add a note" opens it with the note focused', (tester) async {
      final env = await open(tester, profile: SampleProfile.coreUnrated);
      await tap(tester, find.text(Strings.addNote));
      expect(tester.testTextInput.isVisible, isTrue);
      expect(find.text(Strings.clearRating), findsNothing);
      await tester.enterText(field, '  Fine. ');
      await tap(tester, find.text(Strings.save));
      final row = await stored(tester, env.r, env.id);
      expect((row.rating, row.note), (null, 'Fine.'));
      expect(find.text('Fine.'), findsOneWidget);
    });
  });

  group('editing (RATE-10, board 174)', () {
    testWidgets('the pencil: X, stars, Clear rating, note, Cancel and Save', (
      tester,
    ) async {
      final env = await open(tester);
      await tap(tester, pencil());
      expect(find.bySemanticsLabel(Strings.closeWithoutSaving), findsOneWidget);
      expect(find.bySemanticsLabel(Strings.a11yBack), findsNothing);
      expect(filled(tester), 4);
      expect(find.text(Strings.clearRating), findsOneWidget);
      expect(tester.widget<TextField>(field).controller!.text, coreDayNote);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(names(tester), hasLength(3));
      // Board 174: the note starts at the top of its box.
      expect(
        tester.getTopLeft(find.byType(EditableText)).dy -
            tester.getTopLeft(field).dy,
        closeTo(13, 1),
      );
      await tap(tester, find.bySemanticsLabel(Strings.stars(5)));
      await tap(tester, find.text(Strings.save));
      expect(find.text('5 / 5'), findsOneWidget);
      final row = await stored(tester, env.r, env.id);
      expect((row.rating, row.note), (5, coreDayNote));
    });

    testWidgets('Clear rating empties the stars and keeps the note', (
      tester,
    ) async {
      final env = await open(tester);
      await tap(tester, pencil());
      await tap(tester, find.text(Strings.clearRating));
      expect(filled(tester), 0);
      expect(tester.widget<TextField>(field).controller!.text, coreDayNote);
      await tap(tester, find.text(Strings.save));
      final row = await stored(tester, env.r, env.id);
      expect((row.rating, row.note), (null, coreDayNote));
      expect(find.text(coreDayNote), findsOneWidget);
    });

    testWidgets('no score and no note: unrated again', (tester) async {
      final env = await open(tester);
      await tap(tester, pencil());
      await tap(tester, find.text(Strings.clearRating));
      await tester.enterText(field, '  ');
      await tap(tester, find.text(Strings.save));
      final row = await stored(tester, env.r, env.id);
      expect((row.rating, row.note), (null, null));
      expect(find.text(Strings.tapToRate), findsOneWidget);
      expect(pencil(), findsNothing);
    });

    for (final (name, leave) in <(String, Future<void> Function(WidgetTester))>[
      (
        'the X',
        (t) => t.tap(find.bySemanticsLabel(Strings.closeWithoutSaving)),
      ),
      ('Cancel', (t) => t.tap(find.text(Strings.cancel))),
      ('system Back', (t) => t.binding.handlePopRoute()),
      (
        'a hard right',
        (t) => t.flingFrom(const Offset(4, 500), const Offset(300, 0), 1500),
      ),
    ]) {
      testWidgets('$name: silent without a change; with one it asks (DISC-1, '
          'DISC-2); either way the page stays', (tester) async {
        final env = await open(tester);
        await tap(tester, pencil());
        await leave(tester);
        await settle(tester);
        expect(find.text(Strings.discardChangesTitle), findsNothing);
        expect(field, findsNothing);
        expect(page, findsOneWidget);

        await tap(tester, pencil());
        await tap(tester, find.bySemanticsLabel(Strings.stars(1)));
        await leave(tester);
        await settle(tester);
        expect(find.text(Strings.discardChangesTitle), findsOneWidget);
        await tap(tester, find.text(Strings.keepEditing));
        expect(filled(tester), 1);
        await leave(tester);
        await settle(tester);
        await tap(tester, find.text(Strings.discard));
        expect(field, findsNothing);
        expect(page, findsOneWidget);
        expect(find.text('4 / 5'), findsOneWidget);
        expect((await stored(tester, env.r, env.id)).rating, 4);

        // Out of the editor the same Back leaves the page (RATE-7).
        await tester.binding.handlePopRoute();
        await settle(tester);
        expect(page, findsNothing);
        expect(path(env.c), Routes.toolsCalendar);
      });
    }
  });

  group('taps and leaving (RATE-7, RATE-11)', () {
    testWidgets('an exercise opens its History; Back returns', (tester) async {
      await open(tester);
      await tap(tester, find.text('Kettlebell Halo'));
      expect(find.byType(ExerciseDetailScreen), findsOneWidget);
      expect(find.byType(ExerciseHistoryTab), findsOneWidget);
      expect(find.text(Strings.addSet), findsNothing);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(page, findsOneWidget);
    });

    testWidgets("a cardio session opens the activity's History", (
      tester,
    ) async {
      await open(
        tester,
        change: (r, id) async {
          final c = (await r.completions.watchById(id).first)!;
          final row = await r.exercises.create(
            name: 'Rowing',
            type: ExerciseType.cardio,
          );
          final d = await r.entries.saveCardioDraft(
            exerciseId: row.id,
            data: const CardioData(durationSeconds: 600, values: {}),
            performedAt: c.startedAt,
          );
          await r.entries.finishDraft(d.entry.id);
          await (r.db.update(r.db.entries)
                ..where((e) => e.id.equals(d.entry.id)))
              .write(EntriesCompanion(runId: Value(c.runId)));
        },
      );
      expect(names(tester).last, 'Rowing');
      // Cardio counts as an exercise only (CARDIO-11).
      expectTile('4', 'exercises');
      expectTile('15', 'sets');
      await tap(tester, find.text('Rowing'));
      expect(find.byType(CardioDetailScreen), findsOneWidget);
      expect(find.byType(CardioHistoryTab), findsOneWidget);
      expect(find.text(Strings.finishSession), findsNothing);
    });

    testWidgets('a hard right goes back to where it was opened', (
      tester,
    ) async {
      final env = await open(tester);
      await tester.flingFrom(const Offset(4, 500), const Offset(300, 0), 1500);
      await settle(tester);
      expect(path(env.c), Routes.toolsCalendar);
    });
  });

  group('which sessions belong (RATE-12)', () {
    testWidgets('one saved late appears; the times and the rating stay', (
      tester,
    ) async {
      final env = await open(tester);
      await db(tester, () async {
        final c = (await env.r.completions.watchById(env.id).first)!;
        final late = await env.r.exercises.create(name: 'Plank walk');
        final d = await env.r.entries.addDraftSet(
          exerciseId: late.id,
          set: const SetData(reps: 5, weightKg: 0),
          performedAt: c.finishedAt,
        );
        await (env.r.db.update(env.r.db.entries)
              ..where((e) => e.id.equals(d.entry.id)))
            .write(EntriesCompanion(runId: Value(c.runId)));
      });
      await settle(tester);
      expect(names(tester), hasLength(3), reason: 'a draft never counts');
      await db(tester, () async {
        final d = (await env.r.entries.watchDrafts().first).single;
        await env.r.entries.finishDraft(d.entry.id);
      });
      await settle(tester);
      expect(names(tester), hasLength(4));
      expect(find.text('186'), findsOneWidget);
      expect(
        find.text('Mon, 12 Oct 2026 · 17:05 to 17:47 · 42 min'),
        findsOneWidget,
      );
      expect(find.text('4 / 5'), findsOneWidget);
    });

    testWidgets('a deleted session disappears', (tester) async {
      final env = await open(tester);
      await db(tester, () async {
        final list = await env.r.entries
            .watchFinishedOfCompletion(env.id)
            .first;
        await env.r.entries.deleteEntry(list.first.entry.id);
      });
      await settle(tester);
      expect(names(tester), ['Kettlebell Halo', 'Ab Machine']);
    });

    testWidgets('the last one deleted on a page above: going back skips this '
        'page', (tester) async {
      final env = await open(tester);
      await tap(tester, find.text('Ab Machine'));
      await db(tester, () async {
        final list = await env.r.entries
            .watchFinishedOfCompletion(env.id)
            .first;
        for (final e in list) {
          await env.r.entries.deleteEntry(e.entry.id);
        }
      });
      await settle(tester);
      expect(find.byType(ExerciseDetailScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(page, findsNothing);
      expect(path(env.c), Routes.toolsCalendar);
    });

    test('without a link: the unlinked sessions of its window, the newer run '
        'first (Q100)', () async {
      final r = TestRepos();
      addTearDown(r.db.close);
      final ids = [
        for (final n in ['A', 'B', 'C', 'D'])
          (await r.exercises.create(name: n)).id,
      ];
      Future<void> log(int i, int minute, {String? runId}) async {
        final d = await r.entries.addDraftSet(
          exerciseId: ids[i],
          set: const SetData(reps: 5, weightKg: 10),
          performedAt: at(2026, 10, 12, 9, minute),
        );
        await r.entries.finishDraft(d.entry.id);
        await (r.db.update(
          r.db.entries,
        )..where((e) => e.id.equals(d.entry.id))).write(
          EntriesCompanion(
            finishedAt: Value(at(2026, 10, 12, 9, minute).utcMillis),
            runId: Value(runId),
          ),
        );
      }

      await log(0, 10);
      await log(1, 25); // in both windows
      await log(2, 45); // after both
      await log(3, 12, runId: 'another'); // linked elsewhere
      Future<String> run(int from, int to) async => (await r.completions.add(
        routineId: null,
        routineName: 'Old',
        startedAtMillis: at(2026, 10, 12, 9, from).utcMillis,
        finishedAt: at(2026, 10, 12, 9, to),
      )).id;
      final first = await run(10, 30);
      final second = await run(20, 40);
      Future<List<String>> of(String id) async => [
        for (final e in await r.entries.watchFinishedOfCompletion(id).first)
          e.exercise.name,
      ];
      expect(await of(first), ['A']);
      expect(await of(second), ['B']);
      expect(await of('nowhere'), isEmpty);
    });
  });

  testWidgets('360 dp at 1.3x, the keyboard open: the note, Cancel and Save '
      'stay in reach', (tester) async {
    tester.view.physicalSize = const Size(360 * 3, 740 * 3);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final env = await open(tester, tall: false);
    expect(tester.takeException(), isNull);
    await tap(tester, pencil());
    await tester.tap(field);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 3);
    await tester.pumpAndSettle();
    await tester.enterText(field, 'one\ntwo\nthree\nfour');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final note = tester.getRect(find.byType(EditableText));
    final list = tester.getRect(find.byType(CustomScrollView).last);
    final panel = tester.getRect(find.byType(BottomActionBar));
    expect(note.top, greaterThanOrEqualTo(list.top));
    expect(note.bottom, lessThanOrEqualTo(panel.top));
    for (final label in [Strings.cancel, Strings.save]) {
      expect(tester.getRect(find.text(label)).bottom, lessThan(740 - 300));
    }
    await tap(tester, find.text(Strings.save));
    expect((await stored(tester, env.r, env.id)).note, contains('four'));
  });
}
