import 'settings/appearance.dart';

/// What confirming a theme does to the launcher icon (ICON-5, ICON-6).
enum IconChange {
  /// The enabled icon already matches, or the platform has none to switch.
  none,

  /// Switch now, without a word.
  switchIcon,

  /// Show the notice first (ICON-6), then switch.
  noticeThenSwitch,
}

/// Pure rules for the launcher icon per theme (ICON-1 to ICON-5).
abstract final class AppIconRules {
  /// The launcher alias of [theme] (ICON-4): an `activity-alias` named
  /// `.Launcher<Theme>` in the Android manifest. Never the mode (ICON-1).
  static String aliasFor(ThemeId theme) => switch (theme) {
    ThemeId.cobalt => 'LauncherCobalt',
    ThemeId.blush => 'LauncherBlush',
    ThemeId.forest => 'LauncherForest',
    ThemeId.neon => 'LauncherNeon',
  };

  /// The theme whose alias is [alias]; `null` for anything else.
  static ThemeId? themeOfAlias(String? alias) =>
      ThemeId.values.where((t) => aliasFor(t) == alias).firstOrNull;

  /// What happens when [theme] is confirmed (ICON-5): the end of the
  /// first-run flow ([inSettings] false, RUN-12, no notice) or leaving
  /// Settings ([inSettings] true; the notice before the first switch
  /// there, ICON-6). [enabled] is the icon shown now, `null` where the
  /// platform has no icons to switch (tests, iOS).
  static IconChange onConfirm({
    required ThemeId theme,
    required ThemeId? enabled,
    required bool inSettings,
    required bool noticeSeen,
  }) {
    if (enabled == null || enabled == theme) return IconChange.none;
    if (inSettings && !noticeSeen) return IconChange.noticeThenSwitch;
    return IconChange.switchIcon;
  }
}
