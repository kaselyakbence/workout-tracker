import '../../core/units.dart';
import '../../domain/draft_policy.dart';
import '../../domain/repositories.dart';
import '../../domain/settings/app_settings.dart';
import '../../domain/settings/appearance.dart';
import '../database/app_database.dart';

/// Typed access to the key/value `settings` table (DATA_MODEL). A missing
/// or unreadable value means "use the default".
final class DriftSettingsRepository implements SettingsRepository {
  DriftSettingsRepository(this._db);

  final AppDatabase _db;

  /// The Mode (THEME-2). The old key `theme` is read once, by
  /// [migrateLegacyMode], and kept for one version (DATA_MODEL, sprint 6).
  static const modeKey = 'modeSetting';
  static const legacyThemeKey = 'theme';
  static const _themeId = 'themeId';
  static const _weightUnit = 'weightUnit';
  static const _restSeconds = 'restSeconds';
  static const _draftRetentionDays = 'draftRetentionDays';
  static const _weekStart = 'weekStart';
  static const _autoStartRestTimer = 'autoStartRestTimer';
  static const _distanceUnit = 'distanceUnit';

  static T _enum<T extends Enum>(List<T> values, String? raw, T fallback) {
    for (final v in values) {
      if (v.name == raw) return v;
    }
    return fallback;
  }

  static AppSettings _parse(Map<String, String> m) {
    const d = AppSettings.defaults;
    final rest = int.tryParse(m[_restSeconds] ?? '');
    final retention = int.tryParse(m[_draftRetentionDays] ?? '');
    return AppSettings(
      mode: _enum(ModeSetting.values, m[modeKey], d.mode),
      themeId: _enum(ThemeId.values, m[_themeId], d.themeId),
      weightUnit: _enum(WeightUnit.values, m[_weightUnit], d.weightUnit),
      restSeconds: rest == null
          ? d.restSeconds
          : RestTimerLimits.normalize(rest),
      draftRetentionDays: retention == null
          ? d.draftRetentionDays
          : DraftPolicy.clampRetentionDays(retention),
      weekStart: _enum(WeekStart.values, m[_weekStart], d.weekStart),
      autoStartRestTimer: switch (m[_autoStartRestTimer]) {
        'true' => true,
        'false' => false,
        _ => d.autoStartRestTimer,
      },
      distanceUnit: _enum(
        DistanceUnit.values,
        m[_distanceUnit],
        d.distanceUnit,
      ),
    );
  }

  @override
  Stream<AppSettings> watch() =>
      _db.watchTables([_db.settings], load).distinct();

  @override
  Future<AppSettings> load() async {
    final rows = await _db.select(_db.settings).get();
    return _parse({for (final r in rows) r.key: r.value});
  }

  Future<void> _put(String key, String value) => _db
      .into(_db.settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));

  @override
  Future<void> setMode(ModeSetting value) => _put(modeKey, value.name);

  @override
  Future<void> setThemeId(ThemeId value) => _put(_themeId, value.name);

  /// Writes `modeSetting` from the old `theme` key when it is missing
  /// (THEME-2): runs at every start, does something once per install.
  Future<void> migrateLegacyMode() async {
    final rows = await (_db.select(
      _db.settings,
    )..where((r) => r.key.isIn([modeKey, legacyThemeKey]))).get();
    final m = {for (final r in rows) r.key: r.value};
    if (m.containsKey(modeKey)) return;
    await setMode(AppearanceRules.migrateMode(m[legacyThemeKey]));
  }

  @override
  Future<void> setWeightUnit(WeightUnit value) => _put(_weightUnit, value.name);

  @override
  Future<void> setRestSeconds(int value) =>
      _put(_restSeconds, '${RestTimerLimits.normalize(value)}');

  @override
  Future<void> setDraftRetentionDays(int value) =>
      _put(_draftRetentionDays, '${DraftPolicy.clampRetentionDays(value)}');

  @override
  Future<void> setWeekStart(WeekStart value) => _put(_weekStart, value.name);

  @override
  Future<void> setAutoStartRestTimer(bool value) =>
      _put(_autoStartRestTimer, '$value');

  @override
  Future<void> setDistanceUnit(DistanceUnit value) =>
      _put(_distanceUnit, value.name);
}
