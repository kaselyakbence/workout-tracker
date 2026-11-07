import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/app/theme/app_tokens.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/ads.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/records.dart';
import 'package:workoutlog/features/logging/rest_timer_controller.dart';
import 'package:workoutlog/features/records/new_record_sheet.dart';
import 'package:workoutlog/features/records/record_providers.dart';
import 'package:workoutlog/shared/widgets/app_bottom_sheet.dart';
import 'package:workoutlog/shared/widgets/app_button.dart';

import '../helpers/fake_ads_gateway.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'history_test.dart' show finished;

/// Sprint 7, X4: the new-record sheet (PR-5, ANIM-11), the History strip
/// and mark (PR-6) and the Home mark (PR-7).
typedef Env = ({TestRepos r, Exercise bench, ProviderContainer c});

void main() {
  /// Bench Press in kg with finished sessions of [sessions] (one list of
  /// sets each, one day apart from 5 Oct 2026), opened at [location].
  Future<Env> open(
    WidgetTester tester, {
    required List<List<SetData>> sessions,
    String Function(Exercise bench)? location,
    FakeAdsGateway? ads,
  }) async {
    useTallView(tester);
    final clock = FakeClock(DateTime(2026, 10, 12, 17));
    final r = TestRepos.over(openTestDb(), clock);
    final bench = (await tester.runAsync(() async {
      await r.settings.setWeightUnit(WeightUnit.kg);
      await r.seeAllHints();
      final bench = await r.exercises.create(name: 'Bench Press');
      for (var i = 0; i < sessions.length; i++) {
        await finished(r, bench, at(2026, 10, 5 + i, 16), sessions[i]);
      }
      return bench;
    }))!;
    final c = await pumpApp(
      tester,
      db: r.db,
      clock: clock,
      ads: ads,
      location: (location ?? (b) => Routes.exercise(b.id))(bench),
    );
    await settle(tester);
    return (r: r, bench: bench, c: c);
  }

  /// Logs one set of the prefilled reps, [heavier] steps heavier, and
  /// finishes; settles through the finish animation.
  Future<void> logAndFinish(WidgetTester tester, {int heavier = 0}) async {
    for (var i = 0; i < heavier; i++) {
      await tester.tap(find.bySemanticsLabel(Strings.increaseWeight));
      await tester.pump();
    }
    await tester.tap(find.text(Strings.addSet));
    await settle(tester);
    await tester.tap(find.text(Strings.finishExercise));
    await settle(tester);
  }

  Finder sheet() => find.byType(NewRecordSheet);

  const s60 = SetData(reps: 8, weightKg: 60);

  group('the new-record sheet (PR-5)', () {
    testWidgets('a heavier set shows it after the finish, with the old '
        'values and no buttons', (tester) async {
      final e = await open(
        tester,
        sessions: [
          [s60],
        ],
      );
      await logAndFinish(tester, heavier: 1);
      expect(sheet(), findsOneWidget);
      expect(find.text(Strings.newRecord), findsOneWidget);
      expect(find.text(Strings.recordHeaviestWeight), findsOneWidget);
      expect(find.text(Strings.recordBestVolume), findsOneWidget);
      // One weight step is 1 kg here.
      expect(find.text('61 kg × 8'), findsOneWidget);
      expect(find.text('488 kg'), findsOneWidget);
      expect(find.text('${Strings.recordWas}\n60 kg × 8'), findsOneWidget);
      expect(find.text('${Strings.recordWas}\n480 kg'), findsOneWidget);
      expect(
        find.textContaining(Strings.recordSubtitle('Bench Press', '')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet(), matching: find.byType(AppButton)),
        findsNothing,
      );
      expect(
        find.descendant(of: sheet(), matching: find.byType(TextButton)),
        findsNothing,
      );
      // At most one sheet per finish.
      expect(e.c.read(newRecordsProvider), isNull);
      e.c.read(restTimerProvider.notifier).reset();
    });

    for (final how in ['Back', 'a tap outside']) {
      testWidgets('it closes with $how', (tester) async {
        final e = await open(
          tester,
          sessions: [
            [s60],
          ],
        );
        await logAndFinish(tester, heavier: 1);
        expect(sheet(), findsOneWidget);
        final behind = e.c.read(routerProvider).state.uri.toString();
        if (how == 'Back') {
          await tester.binding.handlePopRoute();
        } else {
          await tester.tapAt(const Offset(195, 40));
        }
        await settle(tester);
        expect(sheet(), findsNothing);
        // Only the sheet closed: the screen behind it stays.
        expect(e.c.read(routerProvider).state.uri.toString(), behind);
        e.c.read(restTimerProvider.notifier).reset();
      });
    }

    testWidgets('a tie and a first session show nothing (PR-3)', (
      tester,
    ) async {
      final e = await open(
        tester,
        sessions: [
          [s60],
        ],
      );
      await logAndFinish(tester); // 8 × 60 again: a tie
      expect(sheet(), findsNothing);
      e.c.read(restTimerProvider.notifier).reset();
    });

    testWidgets('the first-ever session shows nothing', (tester) async {
      final e = await open(tester, sessions: []);
      await tester.tap(find.bySemanticsLabel(Strings.increaseReps));
      await tester.tap(find.bySemanticsLabel(Strings.increaseWeight));
      await logAndFinish(tester);
      expect(sheet(), findsNothing);
      e.c.read(restTimerProvider.notifier).reset();
    });

    testWidgets('it waits for the finish animation', (tester) async {
      final e = await open(
        tester,
        sessions: [
          [s60],
        ],
      );
      await tester.tap(find.bySemanticsLabel(Strings.increaseWeight));
      await tester.tap(find.text(Strings.addSet));
      await settle(tester);
      await tester.tap(find.text(Strings.finishExercise));
      // Long enough for the records, short of the 800 ms streak.
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(sheet(), findsNothing);
      await settle(tester);
      expect(sheet(), findsOneWidget);
      e.c.read(restTimerProvider.notifier).reset();
    });

    testWidgets('it slides up with a trophy pop', (tester) async {
      final e = await open(
        tester,
        sessions: [
          [s60],
        ],
      );
      await logAndFinish(tester, heavier: 1);
      expect(find.byKey(const ValueKey('recordTrophyPop')), findsOneWidget);
      e.c.read(restTimerProvider.notifier).reset();
    });

    testWidgets('with reduced motion it fades in, no pop (ANIM-11)', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final e = await open(
        tester,
        sessions: [
          [s60],
        ],
      );
      await logAndFinish(tester, heavier: 1);
      expect(sheet(), findsOneWidget);
      expect(find.byKey(const ValueKey('recordTrophyPop')), findsNothing);
      expect(
        find.descendant(of: sheet(), matching: find.byType(Opacity)),
        findsWidgets,
      );
      e.c.read(restTimerProvider.notifier).reset();
    });

    testWidgets('it sits above the banner with 24 dp under its rows', (
      tester,
    ) async {
      final e = await open(
        tester,
        sessions: [
          [s60],
        ],
        ads: FakeAdsGateway(
          banners: [
            const BannerReady(heightDp: 56, creative: AdCreative.first),
          ],
        ),
      );
      await logAndFinish(tester, heavier: 1);
      expect(sheet(), findsOneWidget);
      final slot = tester.getTopLeft(find.byKey(const ValueKey('bannerSlot')));
      final frame = tester.getRect(find.byType(AppBottomSheet));
      expect(frame.bottom, lessThanOrEqualTo(slot.dy));
      expect(frame.bottom - tester.getRect(sheet()).bottom, AppSpace.xxl);
      e.c.read(restTimerProvider.notifier).reset();
    });
  });

  group('announced once in a run (RUN-15)', () {
    PersonalRecord record(double value) => PersonalRecord(
      kind: RecordKind.heaviest,
      best: (value: value, set: _set),
      was: (value: 60, set: _set),
    );

    test('a reopened exercise finished again repeats nothing', () {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final records = c.read(newRecordsProvider.notifier);
      records.offer(_detail, [record(62.5)], 'run1');
      expect(records.take(), isNotNull);
      records.offer(_detail, [record(62.5)], 'run1');
      expect(c.read(newRecordsProvider), isNull);
      // A better value after the reopen is announced.
      records.offer(_detail, [record(65)], 'run1');
      expect(records.take()!.records.single.best.value, 65);
      // Outside a run each finish announces again.
      records.offer(_detail, [record(65)], null);
      expect(records.take(), isNotNull);
      records.offer(_detail, [record(65)], null);
      expect(records.take(), isNotNull);
    });
  });

  group('marks (PR-6, PR-7)', () {
    const s62 = SetData(reps: 8, weightKg: 62.5);

    testWidgets('History: the strip and the RECORD mark on the holder', (
      tester,
    ) async {
      await open(
        tester,
        sessions: [
          [s60],
          [s62, s62, const SetData(reps: 6, weightKg: 62.5)],
        ],
      );
      await tester.tap(find.text(Strings.tabHistory));
      await settle(tester);
      expect(find.text(Strings.recordStripHeaviest), findsOneWidget);
      expect(find.text(Strings.recordBestVolume), findsOneWidget);
      expect(find.text('62.5 kg × 8'), findsOneWidget);
      expect(find.text('500 kg'), findsOneWidget);
      // One mark: the first of the tied sets holds both records.
      expect(find.text(Strings.recordMark), findsOneWidget);
      final markRow = find.ancestor(
        of: find.text(Strings.recordMark),
        matching: find.byType(Row),
      );
      expect(
        find.descendant(of: markRow, matching: find.text('8 reps × 62.5 kg')),
        findsOneWidget,
      );
      final text = tester.widget<Text>(
        find.descendant(of: markRow, matching: find.text('8 reps × 62.5 kg')),
      );
      expect(text.style!.color, AppTokens.cobaltDark.primaryText);
    });

    testWidgets('History: no strip and no mark with one session', (
      tester,
    ) async {
      await open(
        tester,
        sessions: [
          [s62],
        ],
      );
      await tester.tap(find.text(Strings.tabHistory));
      await settle(tester);
      expect(find.text(Strings.recordStripHeaviest), findsNothing);
      expect(find.text(Strings.recordMark), findsNothing);
    });

    testWidgets('Reps only: one Most reps column', (tester) async {
      useTallView(tester);
      final clock = FakeClock(DateTime(2026, 10, 12, 17));
      final r = TestRepos.over(openTestDb(), clock);
      final pull = (await tester.runAsync(() async {
        await r.seeAllHints();
        final pull = await r.exercises.create(
          name: 'Pull-Up',
          type: ExerciseType.repsOnly,
        );
        await finished(r, pull, at(2026, 10, 5, 16), [const SetData(reps: 10)]);
        await finished(r, pull, at(2026, 10, 6, 16), [const SetData(reps: 12)]);
        return pull;
      }))!;
      await pumpApp(
        tester,
        db: r.db,
        clock: clock,
        location: Routes.exercise(pull.id),
      );
      await settle(tester);
      await tester.tap(find.text(Strings.tabHistory));
      await settle(tester);
      expect(find.text(Strings.recordMostReps), findsOneWidget);
      expect(find.text(Strings.recordStripHeaviest), findsNothing);
      expect(find.text(Strings.recordMark), findsOneWidget);
    });

    testWidgets('Home: the latest workout marks the record set, no card', (
      tester,
    ) async {
      await open(
        tester,
        sessions: [
          [s60],
          [s62, s62],
        ],
        location: (_) => Routes.home,
      );
      expect(find.text(Strings.recordMark), findsOneWidget);
      expect(find.text(Strings.recordStripHeaviest), findsNothing);
    });
  });
}

const _set = RecordSet(
  entryId: 'e',
  setId: 's',
  position: 1,
  performedAt: ZonedInstant(0, 0),
  reps: 8,
  weightKg: 62.5,
);

const _detail = EntryDetail(
  entry: Entry(
    id: 'e',
    exerciseId: 'x',
    status: EntryStatus.finished,
    performedAt: ZonedInstant(0, 0),
    notes: null,
    createdAtMillis: 0,
    finishedAtMillis: 0,
  ),
  exercise: Exercise(
    id: 'x',
    name: 'Bench Press',
    type: ExerciseType.repsWeight,
    categoryId: null,
    hidden: false,
    createdAtMillis: 0,
  ),
  sets: [],
);
