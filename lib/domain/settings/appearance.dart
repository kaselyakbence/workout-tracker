/// The Mode (THEME-2): Light, Dark or System. System follows the phone.
/// Stored per install as `modeSetting` (THEME-8). Replaces sprint 1's
/// dark/light setting (SET-1), whose stored values it keeps.
enum ModeSetting {
  dark,
  light,
  system;

  /// A fresh install, and an upgrade that never stored a choice (THEME-2).
  static const defaultValue = ModeSetting.system;
}

/// The four themes (THEME-1, THEME-14), each with a light and a dark
/// palette, in picker order. Stored per install as `themeId` (THEME-8).
enum ThemeId {
  cobalt,
  blush,
  forest,
  neon;

  static const defaultValue = ThemeId.cobalt;
}

/// Pure rules for the theme and the Mode (THEME-2, THEME-6).
abstract final class AppearanceRules {
  /// The Mode for an install that has no `modeSetting` yet, from the old
  /// setting's stored value (the key `theme`, W0 check 2): `dark` and
  /// `light` keep their value, `system` stays System, and nothing stored
  /// (or anything unreadable) becomes System (THEME-2, Q61 as written).
  static ModeSetting migrateMode(String? legacy) =>
      ModeSetting.values.where((m) => m.name == legacy).firstOrNull ??
      ModeSetting.defaultValue;

  /// Whether [mode] shows the dark palette when the phone is in dark mode
  /// ([phoneDark]) or not.
  static bool isDark(ModeSetting mode, {required bool phoneDark}) =>
      switch (mode) {
        ModeSetting.dark => true,
        ModeSetting.light => false,
        ModeSetting.system => phoneDark,
      };
}
