import '../../core/units.dart';
import '../draft_policy.dart';
import 'appearance.dart';

/// First day of the calendar week (SET-5, STREAK-14): Monday or Sunday
/// (Q31: Saturday was cut; a stored `sat` reads as the default).
enum WeekStart {
  mon(DateTime.monday),
  sun(DateTime.sunday);

  const WeekStart(this.isoWeekday);

  /// The week's first day (1 = Monday … 7 = Sunday).
  final int isoWeekday;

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

  /// An exercise's own rest time (POP-2, POP-4, Q90 (a)): 0:00 (no rest)
  /// to 59:59, any second. The Settings default keeps 0:15..10:00 on the
  /// 15 s grid ([normalize]).
  static const exerciseMaxSeconds = 3599;

  static bool isExerciseRest(int seconds) =>
      seconds >= 0 && seconds <= exerciseMaxSeconds;

  /// Idle minus/plus on the rest timer (TIMER-3', EX-14): the rest time
  /// [steps] × 15 s further on the 15 s grid, within 0:15..10:00. Since
  /// sprint 8 a typed time is kept exactly (POP-4), so a value off the grid
  /// steps to the next grid point first (1:07 + is 1:15, − is 1:00), 0:00
  /// goes up to 0:15 and never below, and a value above 10:00 comes down
  /// to 10:00 and never goes up.
  static int adjust(int seconds, int steps) {
    if (steps == 0) return seconds;
    if (steps > 0) {
      if (seconds >= maxSeconds) return seconds;
      final next = (seconds ~/ stepSeconds + steps) * stepSeconds;
      return next.clamp(minSeconds, maxSeconds);
    }
    if (seconds <= minSeconds) return seconds;
    final up = (seconds + stepSeconds - 1) ~/ stepSeconds;
    return ((up + steps) * stepSeconds).clamp(minSeconds, maxSeconds);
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
    this.mode = ModeSetting.defaultValue,
    this.themeId = ThemeId.defaultValue,
    this.weightUnit = WeightUnit.defaultValue,
    this.restSeconds = RestTimerLimits.defaultSeconds,
    this.draftRetentionDays = DraftPolicy.defaultRetentionDays,
    this.weekStart = WeekStart.defaultValue,
    this.autoStartRestTimer = true,
    this.distanceUnit = DistanceUnit.defaultValue,
  });

  /// Light, Dark or System (THEME-2), key `modeSetting`.
  final ModeSetting mode;

  /// Cobalt, Blush or Forest (THEME-1), key `themeId`. Per install: the
  /// backup never writes it (THEME-8).
  final ThemeId themeId;
  final WeightUnit weightUnit;
  final int restSeconds;
  final int draftRetentionDays;
  final WeekStart weekStart;

  /// Add set starts the rest timer (TIMER-1', SET-9). Default on.
  final bool autoStartRestTimer;

  /// Distances and speeds for cardio (CARD-4). Default km.
  final DistanceUnit distanceUnit;

  static const defaults = AppSettings();

  AppSettings copyWith({
    ModeSetting? mode,
    ThemeId? themeId,
    WeightUnit? weightUnit,
    int? restSeconds,
    int? draftRetentionDays,
    WeekStart? weekStart,
    bool? autoStartRestTimer,
    DistanceUnit? distanceUnit,
  }) => AppSettings(
    mode: mode ?? this.mode,
    themeId: themeId ?? this.themeId,
    weightUnit: weightUnit ?? this.weightUnit,
    restSeconds: restSeconds ?? this.restSeconds,
    draftRetentionDays: draftRetentionDays ?? this.draftRetentionDays,
    weekStart: weekStart ?? this.weekStart,
    autoStartRestTimer: autoStartRestTimer ?? this.autoStartRestTimer,
    distanceUnit: distanceUnit ?? this.distanceUnit,
  );

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.mode == mode &&
      other.themeId == themeId &&
      other.weightUnit == weightUnit &&
      other.restSeconds == restSeconds &&
      other.draftRetentionDays == draftRetentionDays &&
      other.weekStart == weekStart &&
      other.autoStartRestTimer == autoStartRestTimer &&
      other.distanceUnit == distanceUnit;

  @override
  int get hashCode => Object.hash(
    mode,
    themeId,
    weightUnit,
    restSeconds,
    draftRetentionDays,
    weekStart,
    autoStartRestTimer,
    distanceUnit,
  );
}
