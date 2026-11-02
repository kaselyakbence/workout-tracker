import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/app/services/backup_files.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/domain/backup/backup_codec.dart';
import 'package:workoutlog/domain/backup/import_plan.dart';

import '../domain/backup_test.dart' show fixture, fixtureJson;
import '../domain/backup_v3_test.dart' show fixtureV3;
import '../helpers/fake_backup_files.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'home_test.dart' show seedDraft, seedSampleWorkout;

typedef Env = ({TestRepos r, FakeBackupFiles files});

/// Opens Tools, then the Import / Export tile.
Future<Env> openModal(
  WidgetTester tester, {
  Future<void> Function(TestRepos r)? seed,
  FakeBackupFiles? files,
  BackgroundRunner? runner,
}) async {
  useTallView(tester);
  final clock = FakeClock(DateTime(2026, 10, 12, 17));
  final r = TestRepos.over(openTestDb(), clock);
  if (seed != null) await tester.runAsync(() => seed(r));
  final f = files ?? FakeBackupFiles();
  await pumpApp(
    tester,
    db: r.db,
    clock: clock,
    files: f,
    runner: runner,
    location: Routes.tools,
  );
  await settle(tester);
  await tester.tap(find.text('Never exported'));
  await tester.pumpAndSettle();
  expect(find.text(Strings.exportBackup), findsOneWidget);
  return (r: r, files: f);
}

Future<void> tapAndSettle(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await settle(tester);
}

void main() {
  group('entry points (IO-1)', () {
    testWidgets('idle modal content (24)', (tester) async {
      await openModal(tester);
      // The title, plus the Tools tile behind the modal.
      expect(find.text(Strings.importExport), findsNWidgets(2));
      for (final s in [
        Strings.exportLabel,
        Strings.exportBody,
        Strings.importLabel,
        Strings.importBody,
        Strings.chooseFile,
      ]) {
        expect(find.text(s), findsOneWidget, reason: s);
      }
      await tester.tap(find.bySemanticsLabel(Strings.a11yClose));
      await tester.pumpAndSettle();
      expect(find.text(Strings.exportBackup), findsNothing);
    });

    testWidgets('Settings > Import / Export opens the same modal', (
      tester,
    ) async {
      useTallView(tester);
      await pumpApp(tester, location: Routes.settings);
      await settle(tester);
      await reveal(tester, find.text(Strings.importExport));
      await tester.tap(find.text(Strings.importExport));
      await tester.pumpAndSettle();
      expect(find.text(Strings.exportBackup), findsOneWidget);
    });
  });

  group('export (IO-2)', () {
    testWidgets('saves the backup; drafts stay out', (tester) async {
      final env = await openModal(
        tester,
        seed: (r) async {
          await seedSampleWorkout(r);
          await seedDraft(r, DateTime(2026, 10, 12, 9));
        },
      );
      await tapAndSettle(tester, Strings.exportBackup);
      expect(env.files.saved, hasLength(1));
      final saved = env.files.saved.single;
      expect(saved.name, 'workoutlog-backup-20261012-1700.json');
      final json = jsonDecode(saved.text) as Map<String, Object?>;
      expect(json['format'], 'workoutlog-backup');
      expect(json['entries']! as List, hasLength(4));
      expect(json['exercises']! as List, hasLength(4));
      expect(find.text(Strings.backupSaved), findsOneWidget);
      expect(find.text(Strings.exportBackup), findsNothing);
    });

    testWidgets('cancelling "save as" keeps the modal open', (tester) async {
      final env = await openModal(
        tester,
        files: FakeBackupFiles(saveResult: false),
      );
      await tapAndSettle(tester, Strings.exportBackup);
      expect(env.files.saved, isEmpty);
      expect(find.text(Strings.exportBackup), findsOneWidget);
      expect(find.text(Strings.backupSaved), findsNothing);
    });

    testWidgets('without a save dialog the file is shared instead', (
      tester,
    ) async {
      final env = await openModal(
        tester,
        files: FakeBackupFiles(saveThrows: true),
      );
      await tapAndSettle(tester, Strings.exportBackup);
      expect(env.files.shared, hasLength(1));
      expect(env.files.shared.single.name, endsWith('.json'));
    });
  });

  group('import (IO-3..7)', () {
    testWidgets('a version 3 file previews cardio sessions, routines and '
        'completions', (tester) async {
      await openModal(tester, files: FakeBackupFiles(toPick: fixtureV3()));
      await tapAndSettle(tester, Strings.chooseFile);
      for (final (label, value) in [
        (Strings.previewEntries, '1'),
        (Strings.previewSets, '2'),
        (Strings.previewCardioSessions, '2'),
        (Strings.previewRoutines, '1'),
        (Strings.previewCompletions, '3'),
      ]) {
        expect(
          find.bySemanticsLabel('$label\n$value'),
          findsOneWidget,
          reason: label,
        );
      }
      await tapAndSettle(tester, Strings.import);
      // 2 categories, 4 exercises, 1 strength and 2 cardio sessions,
      // 1 measurement, 1 routine, 3 completions.
      expect(find.text(Strings.importDone(14, 0)), findsOneWidget);
    });

    testWidgets('a version 1 preview shows only the five drawn rows', (
      tester,
    ) async {
      await openModal(tester, files: FakeBackupFiles(toPick: fixture()));
      await tapAndSettle(tester, Strings.chooseFile);
      expect(find.text(Strings.previewCardioSessions), findsNothing);
      expect(find.text(Strings.previewRoutines), findsNothing);
      expect(find.text(Strings.previewCompletions), findsNothing);
      expect(find.text(Strings.previewMeasurements), findsOneWidget);
    });

    testWidgets('preview, then Import adds everything', (tester) async {
      final env = await openModal(
        tester,
        files: FakeBackupFiles(toPick: fixture()),
      );
      await tapAndSettle(tester, Strings.chooseFile);
      expect(find.text(Strings.importBackupTitle), findsOneWidget);
      expect(find.text(Strings.previewIntro), findsOneWidget);
      expect(find.text(Strings.previewNote), findsOneWidget);
      for (final (label, value) in [
        (Strings.previewExercises, '3'),
        (Strings.previewCategories, '2'),
        (Strings.previewEntries, '3'),
        (Strings.previewSets, '6'),
        (Strings.previewMeasurements, '2'),
      ]) {
        expect(
          find.bySemanticsLabel('$label\n$value'),
          findsOneWidget,
          reason: label,
        );
      }
      // Nothing changes before Import.
      expect(await db(tester, () => env.r.backup.existing()), isNotNull);
      expect(
        await db(tester, () => env.r.exercises.watchSummaries().first),
        isEmpty,
      );
      await tapAndSettle(tester, Strings.import);
      expect(find.text(Strings.importDone(10, 0)), findsOneWidget);
      final names = (await db(
        tester,
        () => env.r.exercises.watchSummaries().first,
      )).map((s) => s.exercise.name);
      expect(names, containsAll(['Bench Press', 'Pull-up']));
    });

    testWidgets('a second import shows nothing new and changes nothing', (
      tester,
    ) async {
      final env = await openModal(
        tester,
        seed: (r) async {
          final plan = await r.backup.existing();
          expect(plan.entryIds, isEmpty);
        },
        files: FakeBackupFiles(toPick: fixture()),
      );
      await tapAndSettle(tester, Strings.chooseFile);
      await tapAndSettle(tester, Strings.import);
      await tester.tap(find.text('Never exported'));
      await tester.pumpAndSettle();
      await tapAndSettle(tester, Strings.chooseFile);
      expect(
        find.bySemanticsLabel('${Strings.previewExercises}\n0 new · 3'),
        findsOneWidget,
      );
      await tapAndSettle(tester, Strings.import);
      expect(find.text(Strings.importDone(0, 10)), findsOneWidget);
      expect(await db(tester, () => env.r.body.watchAll().first), hasLength(2));
    });

    testWidgets('Back returns to the idle step', (tester) async {
      await openModal(tester, files: FakeBackupFiles(toPick: fixture()));
      await tapAndSettle(tester, Strings.chooseFile);
      await tapAndSettle(tester, Strings.back);
      expect(find.text(Strings.exportBackup), findsOneWidget);
    });

    testWidgets('cancelling the file chooser changes nothing', (tester) async {
      await openModal(tester);
      await tapAndSettle(tester, Strings.chooseFile);
      expect(find.text(Strings.exportBackup), findsOneWidget);
    });

    testWidgets('refused files say why; nothing is imported', (tester) async {
      final files = FakeBackupFiles(toPick: 'hello');
      final env = await openModal(tester, files: files);
      await tapAndSettle(tester, Strings.chooseFile);
      expect(find.textContaining(Strings.notABackup), findsOneWidget);

      files.toPick = jsonEncode(
        fixtureJson()..['schemaVersion'] = BackupCodec.schemaVersion + 1,
      );
      await tapAndSettle(tester, Strings.chooseFile);
      expect(find.textContaining(Strings.newerBackup), findsOneWidget);

      final broken = fixtureJson();
      ((broken['entries']! as List).first as Map)['sets'] = <Object>[];
      files.toPick = jsonEncode(broken);
      await tapAndSettle(tester, Strings.chooseFile);
      expect(find.textContaining(Strings.invalidBackup), findsOneWidget);
      expect(
        find.textContaining('entries[0].sets: must list at least one set'),
        findsOneWidget,
      );
      expect(
        await db(
          tester,
          () => env.r.backup.existing(),
        ).then((e) => e.exercises),
        isEmpty,
      );
    });

    testWidgets('a type clash is named in the preview (D31)', (tester) async {
      await openModal(
        tester,
        seed: (r) => r.exercises.create(name: 'Pull-up'),
        files: FakeBackupFiles(toPick: fixture()),
      );
      await tapAndSettle(tester, Strings.chooseFile);
      expect(
        find.text(Strings.previewRenamed(['Pull-up (2)'])),
        findsOneWidget,
      );
    });
  });

  group('robustness (Phase 8)', () {
    testWidgets('no space to save or share: a clear error, nothing lost', (
      tester,
    ) async {
      await openModal(
        tester,
        files: FakeBackupFiles(saveThrows: true, shareThrows: true),
      );
      await tapAndSettle(tester, Strings.exportBackup);
      expect(find.textContaining(Strings.exportFailed), findsOneWidget);
      expect(find.text(Strings.exportBackup), findsOneWidget);
    });

    testWidgets('a huge file is refused before it is read', (tester) async {
      await openModal(tester, files: FakeBackupFiles(tooLarge: true));
      await tapAndSettle(tester, Strings.chooseFile);
      expect(find.textContaining(Strings.backupTooLarge), findsOneWidget);
    });
  });

  // The other tests run backup work inline. These use a real isolate, as
  // the app does: a task closure that captures `this` or `ref` can't be
  // sent ("object is unsendable") and froze Import on a phone.
  group('in a real isolate', () {
    Future<T> isolate<T>(T Function() work) => Isolate.run(work);

    Future<void> tapAndWait(WidgetTester tester, String label) async {
      await tester.tap(find.text(label));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 2)),
      );
      await settle(tester);
    }

    testWidgets('Choose file shows the preview', (tester) async {
      await openModal(
        tester,
        files: FakeBackupFiles(toPick: fixture()),
        runner: isolate,
      );
      await tapAndWait(tester, Strings.chooseFile);
      expect(find.text(Strings.importBackupTitle), findsOneWidget);
      expect(find.text(Strings.importFailed), findsNothing);
    });

    testWidgets('Export backup saves the file', (tester) async {
      final env = await openModal(
        tester,
        seed: seedSampleWorkout,
        runner: isolate,
      );
      await tapAndWait(tester, Strings.exportBackup);
      expect(env.files.saved, hasLength(1));
      expect(find.text(Strings.exportFailed), findsNothing);
    });
  });

  group('version 3 preview rows (IO-3, T5)', () {
    /// The value shown in the preview row whose label is [label].
    Finder valueOf(String label, String value) => find.descendant(
      of: find.ancestor(of: find.text(label), matching: find.byType(Row)).first,
      matching: find.text(value),
    );

    testWidgets('backup_v3.json: the cardio session and routine completion '
        'rows show their counts', (tester) async {
      await openModal(tester, files: FakeBackupFiles(toPick: fixtureV3()));
      await tapAndSettle(tester, Strings.chooseFile);
      expect(find.text(Strings.previewCardioSessions), findsOneWidget);
      expect(find.text(Strings.previewCompletions), findsOneWidget);
      expect(valueOf(Strings.previewCardioSessions, '2'), findsOneWidget);
      expect(valueOf(Strings.previewCompletions, '3'), findsOneWidget);
      expect(valueOf(Strings.previewEntries, '1'), findsOneWidget);
      expect(valueOf(Strings.previewRoutines, '1'), findsOneWidget);
    });

    testWidgets('imported again: "0 new" for cardio sessions and '
        'completions', (tester) async {
      await openModal(
        tester,
        seed: (r) async => r.backup.apply(
          ImportPlanner.plan(
            BackupCodec.decode(fixtureV3()),
            await r.backup.existing(),
          ),
        ),
        files: FakeBackupFiles(toPick: fixtureV3()),
      );
      await tapAndSettle(tester, Strings.chooseFile);
      expect(
        valueOf(Strings.previewCardioSessions, '0 new · 2'),
        findsOneWidget,
      );
      expect(valueOf(Strings.previewCompletions, '0 new · 3'), findsOneWidget);
    });
  });
}
