/// All user-facing text lives here (English only for the MVP).
///
/// Grouped by screen or feature so it can later be moved to ARB files
/// without hunting through widgets.
abstract final class Strings {
  // App
  static const appName = 'Workout Tracker';
  static const appTagline = 'Stored on this device';

  // Navigation
  static const navHome = 'Home';
  static const navExercises = 'Exercises';
  static const navCategories = 'Categories';
  static const navTools = 'Tools';
  static const navRoutines = 'Routines';
  static const navSettings = 'Settings';
  static const navLater = 'Later';
  static const navSoon = 'Soon';

  // Screen titles
  static const titleHistory = 'History';
  static const titleCalendar = 'Calendar';
  static const titleWeight = 'Weight';
  static const titleHiddenItems = 'Hidden items';
  static const titleEditSession = 'Edit session';
  static const titleEditExercise = 'Edit exercise';
  static const titleExercise = 'Exercise';

  // Icon button semantics
  static const a11yOpenMenu = 'Open menu';
  static const a11yBack = 'Back';
  static const a11yClose = 'Close';
  static const a11yShare = 'Share';
  static const a11yEdit = 'Edit';

  // Settings
  static const settingsAppearance = 'Appearance';
  static const settingsTheme = 'Theme';
  static const settingsThemeHint = 'Dark is the default.';
  static const themeDark = 'Dark';
  static const themeLight = 'Light';
  static const themeSystem = 'System';

  // Placeholders (removed as each phase lands)
  static const placeholderTitle = 'Coming soon';
  static const placeholderBody = 'This screen is built in a later phase.';
}
