import '../../core/time.dart';
import '../../domain/ads.dart';
import '../../domain/first_run.dart';
import '../../domain/hints.dart';
import '../../domain/repositories.dart';
import '../../domain/streak_reminders.dart';
import '../database/app_database.dart';
import 'drift_settings_repository.dart';

/// The per-install keys of the `settings` table (DATA_MODEL "Sprint 4";
/// U0 check 8): booleans as `true`/`false`, instants as UTC milliseconds.
/// They are not part of `AppSettings`, so a backup never carries them.
final class DriftInstallStateRepository implements InstallStateRepository {
  DriftInstallStateRepository(this._db);

  final AppDatabase _db;

  static const firstRunDoneKey = 'firstRunDone';
  static const firstLaunchAtKey = 'firstLaunchAt';

  /// Written by the hints (U9); cleared by Replay tutorial (RUN-8).
  static const hintsSeenKey = 'hintsSeen';
  static const backupHintSnoozedUntilKey = 'backupHintSnoozedUntil';

  /// A completed export (BKP-5); an import never writes it.
  static const lastExportAtKey = 'lastExportAt';

  /// The menu's Remove ads switch (RM-3, sprint 5). Replay tutorial
  /// leaves it alone.
  static const adsRemovedKey = 'adsRemoved';

  /// Completed sample ads on [rewardedCountDateKey]'s local day (SUP-4).
  static const rewardedCountKey = 'rewardedCount';
  static const rewardedCountDateKey = 'rewardedCountDate';

  /// The icon notice has been shown (ICON-6, sprint 6). Replay tutorial
  /// leaves it alone.
  static const iconNoticeSeenKey = 'iconNoticeSeen';

  /// The Streak saver switch (REM-11, sprint 7); missing means off.
  static const streakRemindersKey = 'streakReminders';

  /// The notification permission was refused from the switch (REM-7).
  static const remindersDeniedKey = 'streakRemindersDenied';

  /// The hold on the stopwatch (TIME-13, sprint 8); missing means none.
  static const runningHoldKey = 'runningHold';

  Future<String?> _get(String key) async => (await (_db.select(
    _db.settings,
  )..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Future<void> _put(String key, String value) => _db
      .into(_db.settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));

  @override
  Future<InstallState> prepare({
    required bool freshDatabase,
    required int nowMillis,
    required RegionDefaults region,
  }) => _db.transaction(() async {
    final stored = StoredInstallState(
      firstRunDone: switch (await _get(firstRunDoneKey)) {
        'true' => true,
        'false' => false,
        _ => null,
      },
      firstLaunchAt: int.tryParse(await _get(firstLaunchAtKey) ?? ''),
    );
    final r = InstallRules.resolve(
      stored,
      freshDatabase: freshDatabase,
      nowMillis: nowMillis,
    );
    if (r.writeFirstRunDone) {
      await _put(firstRunDoneKey, '${r.state.firstRunDone}');
    }
    if (r.writeFirstLaunchAt) {
      await _put(firstLaunchAtKey, '${r.state.firstLaunchAt}');
    }
    final settings = DriftSettingsRepository(_db);
    await settings.migrateLegacyMode();
    if (r.applyRegionDefaults) {
      await settings.setWeightUnit(region.weightUnit);
      await settings.setDistanceUnit(region.distanceUnit);
      await settings.setWeekStart(region.weekStart);
    }
    return r.state;
  });

  @override
  Future<void> setFirstRunDone() => _put(firstRunDoneKey, 'true');

  @override
  Future<void> resetTutorial() => (_db.delete(
    _db.settings,
  )..where((s) => s.key.isIn([hintsSeenKey, backupHintSnoozedUntilKey]))).go();

  @override
  Stream<TutorialState> watchTutorial() =>
      _db.watchTables([_db.settings], _tutorial).distinct();

  Future<TutorialState> _tutorial() async {
    final rows =
        await (_db.select(_db.settings)..where(
              (s) => s.key.isIn([
                hintsSeenKey,
                firstLaunchAtKey,
                lastExportAtKey,
                backupHintSnoozedUntilKey,
              ]),
            ))
            .get();
    final v = {for (final r in rows) r.key: r.value};
    int? ms(String key) => int.tryParse(v[key] ?? '');
    return TutorialState(
      seen: TutorialState.decodeSeen(v[hintsSeenKey]),
      firstLaunchAt: ms(firstLaunchAtKey),
      lastExportAt: ms(lastExportAtKey),
      backupSnoozedUntil: ms(backupHintSnoozedUntilKey),
    );
  }

  @override
  Future<void> markHintSeen(Hint hint) => _db.transaction(() async {
    final seen = TutorialState.decodeSeen(await _get(hintsSeenKey));
    if (seen.contains(hint)) return;
    await _put(hintsSeenKey, TutorialState.encodeSeen({...seen, hint}));
  });

  @override
  Future<void> snoozeBackupReminder({required int untilMillis}) =>
      _put(backupHintSnoozedUntilKey, '$untilMillis');

  @override
  Future<void> setLastExportAt(int millis) => _put(lastExportAtKey, '$millis');

  @override
  Stream<bool> watchAdsRemoved() => _db
      .watchTables([_db.settings], () => _get(adsRemovedKey))
      .map((v) => v == 'true')
      .distinct();

  @override
  Future<void> setAdsRemoved(bool value) => _put(adsRemovedKey, '$value');

  @override
  Future<bool> iconNoticeSeen() async =>
      await _get(iconNoticeSeenKey) == 'true';

  @override
  Future<void> setIconNoticeSeen() => _put(iconNoticeSeenKey, 'true');

  @override
  Future<String?> runningHold() => _get(runningHoldKey);

  @override
  Future<void> setRunningHold(String? encoded) async {
    if (encoded != null) return _put(runningHoldKey, encoded);
    await (_db.delete(
      _db.settings,
    )..where((s) => s.key.equals(runningHoldKey))).go();
  }

  Future<ReminderState> _reminders() async => (
    enabled: await _get(streakRemindersKey) == 'true',
    denied: await _get(remindersDeniedKey) == 'true',
  );

  @override
  Stream<ReminderState> watchStreakReminders() =>
      _db.watchTables([_db.settings], _reminders).distinct();

  @override
  Future<void> setStreakReminders(bool value) =>
      _put(streakRemindersKey, '$value');

  @override
  Future<void> setRemindersDenied(bool value) =>
      _put(remindersDeniedKey, '$value');

  Future<RewardedCount?> _rewardedCount() async {
    final count = int.tryParse(await _get(rewardedCountKey) ?? '');
    final date = LocalDate.tryParse(await _get(rewardedCountDateKey));
    return count == null || date == null ? null : (count: count, date: date);
  }

  @override
  Stream<RewardedCount?> watchRewardedCount() =>
      _db.watchTables([_db.settings], _rewardedCount).distinct();

  @override
  Future<void> recordRewardedCompletion(LocalDate today) => _db.transaction(
    () async {
      final next = SupportRules.afterCompletion(await _rewardedCount(), today);
      await _put(rewardedCountKey, '${next.count}');
      await _put(rewardedCountDateKey, '${next.date}');
    },
  );
}
