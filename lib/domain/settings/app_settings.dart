import '../../core/units.dart';
import '../draft_policy.dart';
import 'theme_preference.dart';

/// First day of the calendar week (SET-5).
enum WeekStart {
  mon,
  sun;

  static const defaultValue = WeekStart.mon;
}

/// Rest timer limits (SET-3, TIMER-3).
abstract final class RestTimerLimits {
  static const minSeconds = 15;
  static const maxSeconds = 600;
  static const stepSeconds = 15;
  static const defaultSeconds = 105;

  /// One stepper step (±15 s) for the Settings default, or `null` when it
  /// would leave 0:15..10:00 (the button is disabled).
  static int? step(int seconds, int direction) {
    final next = normalize(seconds) + direction.sign * stepSeconds;
    return next < minSeconds || next > maxSeconds ? null : next;
  }

  /// Clamps to the range and snaps to the 15 s grid.
  static int normalize(int seconds) {
    final clamped = seconds.clamp(minSeconds, maxSeconds);
    return (clamped / stepSeconds).round() * stepSeconds;
  }
}

/// All user settings with their defaults (PRODUCT_SPEC section 13).
final class AppSettings {
  const AppSettings({
    this.theme = ThemePreference.defaultValue,
    this.weightUnit = WeightUnit.defaultValue,
    this.restSeconds = RestTimerLimits.defaultSeconds,
    this.draftRetentionDays = DraftPolicy.defaultRetentionDays,
    this.weekStart = WeekStart.defaultValue,
  });

  final ThemePreference theme;
  final WeightUnit weightUnit;
  final int restSeconds;
  final int draftRetentionDays;
  final WeekStart weekStart;

  static const defaults = AppSettings();

  AppSettings copyWith({
    ThemePreference? theme,
    WeightUnit? weightUnit,
    int? restSeconds,
    int? draftRetentionDays,
    WeekStart? weekStart,
  }) => AppSettings(
    theme: theme ?? this.theme,
    weightUnit: weightUnit ?? this.weightUnit,
    restSeconds: restSeconds ?? this.restSeconds,
    draftRetentionDays: draftRetentionDays ?? this.draftRetentionDays,
    weekStart: weekStart ?? this.weekStart,
  );

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.theme == theme &&
      other.weightUnit == weightUnit &&
      other.restSeconds == restSeconds &&
      other.draftRetentionDays == draftRetentionDays &&
      other.weekStart == weekStart;

  @override
  int get hashCode => Object.hash(
    theme,
    weightUnit,
    restSeconds,
    draftRetentionDays,
    weekStart,
  );
}
