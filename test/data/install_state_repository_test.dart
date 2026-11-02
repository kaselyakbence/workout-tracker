import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/data/repositories/drift_install_state_repository.dart';
import 'package:workoutlog/data/repositories/drift_settings_repository.dart';
import 'package:workoutlog/domain/first_run.dart';
import 'package:workoutlog/domain/hints.dart';
import 'package:workoutlog/domain/settings/app_settings.dart';
import 'package:workoutlog/domain/settings/appearance.dart';

import '../helpers/fake_clock.dart';
import '../helpers/test_db.dart';
import 'backup_repository_test.dart' show counts;

void main() {
  const now = 1760281200000;
  final us = RegionDefaults.of('US');

  Future<Map<String, String>> keys(AppDatabase db) async => {
    for (final r in await db.select(db.settings).get()) r.key: r.value,
  };

  test('a fresh database: flow due, first launch stamped, region settings '
      'written (RUN-4, RUN-7)', () async {
    final r = TestRepos();
    await r.settings.load(); // opens the database
    expect(r.db.wasCreated, isTrue);
    final state = await r.install.prepare(
      freshDatabase: true,
      nowMillis: now,
      region: us,
    );
    expect(state, const InstallState(firstRunDone: false, firstLaunchAt: now));
    final s = await r.settings.load();
    expect(
      (s.weightUnit, s.distanceUnit, s.weekStart),
      (WeightUnit.lb, DistanceUnit.mi, WeekStart.sun),
    );
    expect(await keys(r.db), containsPair('firstRunDone', 'false'));
    expect(await keys(r.db), containsPair('firstLaunchAt', '$now'));
  });

  group('the Mode migration (THEME-2, sprint 6)', () {
    Future<TestRepos> upgradeWith(String? legacy) async {
      final r = TestRepos();
      if (legacy != null) {
        await r.db
            .into(r.db.settings)
            .insert(SettingsCompanion.insert(key: 'theme', value: legacy));
      }
      await r.install.prepare(freshDatabase: false, nowMillis: now, region: us);
      return r;
    }

    for (final (legacy, mode) in [
      ('dark', ModeSetting.dark),
      ('light', ModeSetting.light),
      ('system', ModeSetting.system),
      (null, ModeSetting.system),
    ]) {
      test('an upgrade with theme=$legacy comes up as Cobalt, $mode', () async {
        final r = await upgradeWith(legacy);
        final s = await r.settings.load();
        expect((s.themeId, s.mode), (ThemeId.cobalt, mode));
        expect(await keys(r.db), containsPair('modeSetting', mode.name));
        // The old key stays readable for one version (DATA_MODEL).
        if (legacy != null) {
          expect(await keys(r.db), containsPair('theme', legacy));
        }
      });
    }

    test('a fresh install is Cobalt and System', () async {
      final r = TestRepos();
      await r.install.prepare(freshDatabase: true, nowMillis: now, region: us);
      final s = await r.settings.load();
      expect((s.themeId, s.mode), (ThemeId.cobalt, ModeSetting.system));
    });

    test('runs once: a later Mode choice is never overwritten', () async {
      final r = await upgradeWith('dark');
      await r.settings.setMode(ModeSetting.light);
      await r.install.prepare(freshDatabase: false, nowMillis: now, region: us);
      expect((await r.settings.load()).mode, ModeSetting.light);
    });
  });

  test(
    'a later launch keeps the stored values and the user\'s settings',
    () async {
      final r = TestRepos();
      await r.install.prepare(freshDatabase: true, nowMillis: now, region: us);
      await r.settings.setWeightUnit(WeightUnit.kg);
      final state = await r.install.prepare(
        freshDatabase: true, // even if asked again, stored values win
        nowMillis: now + 1000,
        region: us,
      );
      expect(
        state,
        const InstallState(firstRunDone: false, firstLaunchAt: now),
      );
      expect((await r.settings.load()).weightUnit, WeightUnit.kg);

      await r.install.setFirstRunDone();
      final after = await r.install.prepare(
        freshDatabase: false,
        nowMillis: now + 2000,
        region: us,
      );
      expect(after.firstRunDone, isTrue);
    },
  );

  test('an upgraded install never sees the flow and keeps its settings '
      '(A63)', () async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final dir = await Directory.systemTemp.createTemp('wt_install');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/db.sqlite');

    // An earlier build: the database exists, without the sprint 4 keys.
    final old = AppDatabase(NativeDatabase(file));
    await DriftSettingsRepository(old).setWeekStart(WeekStart.mon);
    expect(old.wasCreated, isTrue);
    await old.close();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    await DriftSettingsRepository(db).load();
    expect(db.wasCreated, isFalse);
    final state = await DriftInstallStateRepository(
      db,
    ).prepare(freshDatabase: db.wasCreated, nowMillis: now, region: us);
    expect(state, const InstallState(firstRunDone: true, firstLaunchAt: now));
    final s = await DriftSettingsRepository(db).load();
    expect(
      (s.weightUnit, s.distanceUnit, s.weekStart),
      (WeightUnit.kg, DistanceUnit.km, WeekStart.mon),
    );
  });

  test('Replay tutorial clears the hints and the backup snooze only '
      '(RUN-8)', () async {
    final r = TestRepos();
    await r.install.prepare(freshDatabase: true, nowMillis: now, region: us);
    await r.install.setFirstRunDone();
    Future<void> put(String k, String v) => r.db
        .into(r.db.settings)
        .insertOnConflictUpdate(SettingsCompanion.insert(key: k, value: v));
    await put(DriftInstallStateRepository.hintsSeenKey, 'H1,H2');
    await put(DriftInstallStateRepository.backupHintSnoozedUntilKey, '9');
    await put('lastExportAt', '7');
    final category = await r.categories.create('Legs');
    await r.exercises.create(name: 'Squat', categoryId: category.id);
    final before = await counts(r.db);

    await r.install.resetTutorial();

    final k = await keys(r.db);
    expect(k.containsKey(DriftInstallStateRepository.hintsSeenKey), isFalse);
    expect(
      k.containsKey(DriftInstallStateRepository.backupHintSnoozedUntilKey),
      isFalse,
    );
    expect(k['lastExportAt'], '7');
    expect(k['firstRunDone'], 'true');
    expect(k['weightUnit'], 'lb');
    expect(await counts(r.db), before);
  });

  test('hint flags, the backup snooze and the last export (U9)', () async {
    final r = TestRepos();
    await r.install.prepare(freshDatabase: true, nowMillis: now, region: us);
    expect(
      await r.install.watchTutorial().first,
      const TutorialState(firstLaunchAt: now),
    );

    await r.install.markHintSeen(Hint.swipe);
    await r.install.markHintSeen(Hint.firstSet);
    await r.install.markHintSeen(Hint.swipe);
    await r.install.snoozeBackupReminder(untilMillis: 42);
    await r.install.setLastExportAt(7);

    expect(
      await r.install.watchTutorial().first,
      const TutorialState(
        seen: {Hint.firstSet, Hint.swipe},
        firstLaunchAt: now,
        lastExportAt: 7,
        backupSnoozedUntil: 42,
      ),
    );
    expect(await keys(r.db), containsPair('hintsSeen', 'H1,H4'));

    await r.install.resetTutorial();
    expect(
      await r.install.watchTutorial().first,
      const TutorialState(firstLaunchAt: now, lastExportAt: 7),
    );
  });

  test('Remove ads: off by default, kept on reopen, untouched by Replay '
      'tutorial (RM-2, RM-3)', () async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final dir = await Directory.systemTemp.createTemp('ads_removed');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    final clock = FakeClock(DateTime.utc(2026, 10, 12, 17));
    final first = TestRepos.over(AppDatabase(NativeDatabase(file)), clock);
    await first.install.prepare(
      freshDatabase: true,
      nowMillis: now,
      region: us,
    );
    final seen = <bool>[];
    final sub = first.install.watchAdsRemoved().listen(seen.add);
    await pumpEventQueue();
    expect(seen, [false]);

    await first.install.setAdsRemoved(true);
    await pumpEventQueue();
    expect(seen, [false, true]);
    await first.install.resetTutorial();
    await pumpEventQueue();
    expect(seen, [false, true]);
    await sub.cancel();
    await first.db.close();

    final again = TestRepos.over(AppDatabase(NativeDatabase(file)), clock);
    addTearDown(again.db.close);
    expect(await again.install.watchAdsRemoved().first, isTrue);
    await again.install.setAdsRemoved(false);
    expect(await again.install.watchAdsRemoved().first, isFalse);
  });

  test('the sample-ad counter: per local day, kept on reopen, untouched by '
      'Replay tutorial (SUP-4)', () async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final dir = await Directory.systemTemp.createTemp('rewarded');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/app.sqlite');
    final clock = FakeClock(DateTime.utc(2026, 10, 12, 17));
    final today = LocalDate(2026, 10, 12);

    final first = TestRepos.over(AppDatabase(NativeDatabase(file)), clock);
    expect(await first.install.watchRewardedCount().first, isNull);
    await first.install.recordRewardedCompletion(today);
    await first.install.recordRewardedCompletion(today);
    await first.install.resetTutorial();
    expect(await first.install.watchRewardedCount().first, (
      count: 2,
      date: today,
    ));
    await first.db.close();

    final again = TestRepos.over(AppDatabase(NativeDatabase(file)), clock);
    addTearDown(again.db.close);
    expect(await again.install.watchRewardedCount().first, (
      count: 2,
      date: today,
    ));
    // The next local day starts again at 1.
    await again.install.recordRewardedCompletion(today.addDays(1));
    expect(await again.install.watchRewardedCount().first, (
      count: 1,
      date: today.addDays(1),
    ));
  });

  test('the icon notice: unseen by default, then seen for good, untouched '
      'by Replay tutorial (ICON-6)', () async {
    final r = TestRepos();
    addTearDown(r.db.close);
    expect(await r.install.iconNoticeSeen(), isFalse);
    await r.install.setIconNoticeSeen();
    await r.install.resetTutorial();
    expect(await r.install.iconNoticeSeen(), isTrue);
    expect(
      (await keys(r.db))[DriftInstallStateRepository.iconNoticeSeenKey],
      'true',
    );
  });
}
