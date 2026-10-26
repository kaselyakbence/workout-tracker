import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/hints.dart';

import '../domain/backup_v3_test.dart' show fixtureV3;
import '../helpers/fake_backup_files.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'home_test.dart' show s, seedDraft, seedSampleWorkout;

const _day = Duration(days: 1);

typedef Env = ({TestRepos r, FakeClock clock, ProviderContainer container});

Future<Env> _open(
  WidgetTester tester,
  String Function(TestRepos r) location, {
  Future<void> Function(TestRepos r)? seed,
  Set<Hint> seen = const {},
  FakeBackupFiles? files,
}) async {
  useTallView(tester);
  final clock = FakeClock(DateTime(2026, 10, 12, 17));
  final r = TestRepos.over(openTestDb(), clock);
  await tester.runAsync(() async {
    await r.settings.setWeightUnit(WeightUnit.lb);
    await r.install.prepare(
      freshDatabase: false,
      nowMillis: clock.now().millisecondsSinceEpoch,
      region: .of(null),
    );
    for (final h in seen) {
      await r.install.markHintSeen(h);
    }
    await seed?.call(r);
  });
  final container = await pumpApp(
    tester,
    db: r.db,
    clock: clock,
    files: files,
    location: location(r),
  );
  await settle(tester);
  return (r: r, clock: clock, container: container);
}

Future<TutorialState> _tutorial(WidgetTester tester, TestRepos r) async =>
    (await tester.runAsync(() => r.install.watchTutorial().first))!;

/// Leaves the page and comes back: a new visit (HINT-2).
Future<void> _revisit(WidgetTester tester, Env env, String location) async {
  env.container.read(routerProvider).go(Routes.settings);
  await settle(tester);
  env.container.read(routerProvider).go(location);
  await settle(tester);
}

void main() {
  group('Home hints (H3 to H6, HINT-1, HINT-2)', () {
    testWidgets('H4 shows once after the first finished exercise', (
      tester,
    ) async {
      final env = await _open(
        tester,
        (_) => Routes.home,
        seed: seedSampleWorkout,
      );
      expect(find.text(Strings.hintSwipeTitle), findsOneWidget);
      // Recorded as shown straight away ("shows once").
      expect((await _tutorial(tester, env.r)).seen, {Hint.swipe});

      await tester.tap(find.text(Strings.gotIt));
      await settle(tester);
      expect(find.text(Strings.hintSwipeTitle), findsNothing);

      // The next visit has the next due hint (H5: a streak exists).
      await _revisit(tester, env, Routes.home);
      expect(find.text(Strings.hintSwipeTitle), findsNothing);
      expect(find.text(Strings.hintStreakTitle), findsOneWidget);
    });

    testWidgets('one hint per visit, in the order H3, H4, H5', (tester) async {
      final env = await _open(
        tester,
        (_) => Routes.home,
        seed: (r) async {
          await seedSampleWorkout(r);
          await seedDraft(r, DateTime(2026, 10, 12, 9));
        },
      );
      expect(find.text(Strings.hintUnfinished), findsOneWidget);
      expect(find.text(Strings.hintSwipeTitle), findsNothing);
      expect(find.text(Strings.hintStreakTitle), findsNothing);
      // Without Got it, it stays for the rest of the visit.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
      await settle(tester);
      expect(find.text(Strings.hintUnfinished), findsOneWidget);

      await _revisit(tester, env, Routes.home);
      expect(find.text(Strings.hintUnfinished), findsNothing);
      expect(find.text(Strings.hintSwipeTitle), findsOneWidget);
    });

    testWidgets('the empty Home has no hint (HINT-4)', (tester) async {
      final env = await _open(
        tester,
        (_) => Routes.home,
        seed: (r) => seedDraft(r, DateTime(2026, 10, 12, 9)),
      );
      expect(find.text(Strings.hintUnfinished), findsNothing);
      expect((await _tutorial(tester, env.r)).seen, isEmpty);
    });

    testWidgets('no hint under a pushed page', (tester) async {
      final env = await _open(
        tester,
        (_) => Routes.settings,
        seed: seedSampleWorkout,
      );
      expect((await _tutorial(tester, env.r)).seen, isEmpty);
    });
  });

  group('Backup reminder (H6, BKP-2 to BKP-5)', () {
    Future<void> tenFinished(TestRepos r) async {
      await seedSampleWorkout(r);
      final ex = await r.exercises.create(name: 'Squat');
      for (var i = 0; i < 6; i++) {
        await r.entries.addDraftSet(
          exerciseId: ex.id,
          set: s(5, 100),
          performedAt: at(2026, 10, 1 + i, 9, 0, 120),
        );
        final d = await r.entries.draftFor(ex.id);
        await r.entries.finishDraft(d!.entry.id);
      }
    }

    testWidgets('after 10 finished exercises; Got it snoozes 28 days', (
      tester,
    ) async {
      final env = await _open(
        tester,
        (_) => Routes.home,
        seed: tenFinished,
        seen: Hint.values.toSet(),
      );
      expect(find.text(Strings.backupHintTitle), findsOneWidget);
      expect(find.text(Strings.backupHintBody), findsOneWidget);

      await tester.tap(find.text(Strings.gotIt));
      await settle(tester);
      expect(find.text(Strings.backupHintTitle), findsNothing);
      final now = env.clock.now().millisecondsSinceEpoch;
      expect(
        (await _tutorial(tester, env.r)).backupSnoozedUntil,
        now + 28 * _day.inMilliseconds,
      );
      // Not a permanent flag: due again once the snooze ends.
      env.clock.advance(const Duration(days: 28));
      await _revisit(tester, env, Routes.home);
      expect(find.text(Strings.backupHintTitle), findsOneWidget);
    });

    testWidgets('Open Import / Export opens the dialog; an export clears '
        'the card', (tester) async {
      final files = FakeBackupFiles();
      final env = await _open(
        tester,
        (_) => Routes.home,
        seed: tenFinished,
        seen: Hint.values.toSet(),
        files: files,
      );
      await tester.tap(find.text(Strings.openImportExport));
      await tester.pumpAndSettle();
      expect(find.text(Strings.lastExported), findsOneWidget);
      expect(find.text(Strings.neverExportedValue), findsOneWidget);
      await tester.tap(find.text(Strings.exportBackup));
      await settle(tester);
      expect(files.saved, hasLength(1));
      expect(
        (await _tutorial(tester, env.r)).lastExportAt,
        env.clock.now().millisecondsSinceEpoch,
      );
      await _revisit(tester, env, Routes.home);
      expect(find.text(Strings.backupHintTitle), findsNothing);
    });

    testWidgets('a cancelled export does not count', (tester) async {
      final env = await _open(
        tester,
        (_) => Routes.tools,
        files: FakeBackupFiles(saveResult: false),
      );
      await tester.tap(find.text(Strings.neverExported));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.exportBackup));
      await settle(tester);
      expect((await _tutorial(tester, env.r)).lastExportAt, isNull);
    });

    testWidgets('an import does not count (BKP-5)', (tester) async {
      final env = await _open(
        tester,
        (_) => Routes.tools,
        files: FakeBackupFiles(toPick: fixtureV3()),
      );
      await tester.tap(find.text(Strings.neverExported));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.chooseFile));
      await settle(tester);
      await tester.tap(find.text(Strings.import));
      await settle(tester);
      expect(find.textContaining('Imported'), findsOneWidget);
      expect((await _tutorial(tester, env.r)).lastExportAt, isNull);
      expect(find.text(Strings.neverExported), findsOneWidget);
    });

    testWidgets('repeat version with the real age (BKP-3)', (tester) async {
      await _open(
        tester,
        (_) => Routes.home,
        seen: Hint.values.toSet(),
        seed: (r) async {
          await seedSampleWorkout(r);
          await r.install.setLastExportAt(
            DateTime(2026, 7, 6, 17).millisecondsSinceEpoch,
          );
        },
      );
      expect(find.text(Strings.backupHintOldTitle(14)), findsOneWidget);
    });
  });

  group('Last exported (BKP-6, BKP-7)', () {
    testWidgets('Tools and the dialog read the age', (tester) async {
      await _open(
        tester,
        (_) => Routes.tools,
        seed: (r) => r.install.setLastExportAt(
          DateTime(2026, 9, 21, 17).millisecondsSinceEpoch,
        ),
      );
      expect(find.text('Last exported 3 weeks ago'), findsOneWidget);
      await tester.tap(find.text('Last exported 3 weeks ago'));
      await tester.pumpAndSettle();
      expect(find.text(Strings.lastExported), findsOneWidget);
      // en_GB writes "Sept" (intl), see CLAUDE.md.
      expect(find.text('21 Sept 2026 · 3 weeks ago'), findsOneWidget);
    });

    for (final (exported, age) in [
      (DateTime(2026, 10, 12, 9), 'today'),
      (DateTime(2026, 10, 11, 16), '1 day ago'),
      (DateTime(2026, 10, 9, 17), '3 days ago'),
    ]) {
      testWidgets('exported ${exported.day} Oct: "$age" on Tools and in the '
          'dialog', (tester) async {
        await _open(
          tester,
          (_) => Routes.tools,
          seed: (r) =>
              r.install.setLastExportAt(exported.millisecondsSinceEpoch),
        );
        await tester.tap(find.text('Last exported $age'));
        await tester.pumpAndSettle();
        expect(find.text('${exported.day} Oct 2026 · $age'), findsOneWidget);
      });
    }
  });

  group('Log hints (H1, H2)', () {
    late String benchId;
    Future<void> oneSet(TestRepos r) async {
      final ex = await r.exercises.create(name: 'Bench Press');
      benchId = ex.id;
      await r.entries.addDraftSet(
        exerciseId: ex.id,
        set: s(8, 88),
        performedAt: at(2026, 10, 12, 15, 0, 120),
      );
    }

    testWidgets('H1 with the first set, H2 on the next visit', (tester) async {
      final env = await _open(
        tester,
        (_) => Routes.exercise(benchId),
        seed: oneSet,
      );
      expect(find.text(Strings.hintFirstSet), findsOneWidget);
      expect(find.text(Strings.hintDateTitle), findsNothing);
      await tester.tap(find.text(Strings.gotIt));
      await settle(tester);
      expect(find.text(Strings.hintFirstSet), findsNothing);
      // One per visit: H2 waits.
      expect(find.text(Strings.hintDateTitle), findsNothing);

      await _revisit(tester, env, Routes.exercise(benchId));
      expect(find.text(Strings.hintDateTitle), findsOneWidget);
      await _revisit(tester, env, Routes.exercise(benchId));
      expect(find.text(Strings.hintDateTitle), findsNothing);
      expect((await _tutorial(tester, env.r)).seen, {
        Hint.firstSet,
        Hint.dateButton,
      });
    });

    testWidgets('no hint before the first set', (tester) async {
      final env = await _open(
        tester,
        (_) => Routes.exercise(benchId),
        seed: (r) async {
          benchId = (await r.exercises.create(name: 'Squat')).id;
        },
      );
      expect(find.text(Strings.hintFirstSet), findsNothing);
      expect((await _tutorial(tester, env.r)).seen, isEmpty);
    });

    testWidgets('Replay tutorial makes them due again (RUN-8)', (tester) async {
      final env = await _open(
        tester,
        (_) => Routes.exercise(benchId),
        seed: oneSet,
        seen: Hint.values.toSet(),
      );
      expect(find.text(Strings.hintFirstSet), findsNothing);
      await tester.runAsync(env.r.install.resetTutorial);
      await _revisit(tester, env, Routes.exercise(benchId));
      expect(find.text(Strings.hintFirstSet), findsOneWidget);
    });
  });
}
