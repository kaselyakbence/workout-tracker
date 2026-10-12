import '../domain/draft_policy.dart';
import '../domain/validation/names.dart';
import '../domain/validation/number_input.dart';
import 'relative_time.dart';
import 'units.dart';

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

  // Units and sets (FMT-2)
  static const times = '×';
  static String unitLabel(WeightUnit unit) => switch (unit) {
    WeightUnit.kg => 'kg',
    WeightUnit.lb => 'lb',
  };
  static String lengthLabel(LengthUnit unit) => switch (unit) {
    LengthUnit.cm => 'cm',
    LengthUnit.inch => 'in',
  };
  static String reps(int n) => n == 1 ? '1 rep' : '$n reps';

  // Relative time (FMT-1)
  static String relativeAge(RelativeUnit unit, int n) => switch (unit) {
    RelativeUnit.today => 'today',
    RelativeUnit.yesterday => 'yesterday',
    RelativeUnit.days => '$n days ago',
    RelativeUnit.months => n == 1 ? '1 month ago' : '$n months ago',
    RelativeUnit.years => n == 1 ? '1 year ago' : '$n years ago',
  };

  // Draft expiry (DRAFT-7)
  static String expiresIn(DraftExpiry expiry) => switch (expiry) {
    DraftExpiry(days: 0) => 'today',
    DraftExpiry(days: 1) => '1 day',
    DraftExpiry(:final days) => '$days days',
  };

  // Validation messages
  static String nameError(NameError error, int maxLength) => switch (error) {
    NameError.empty => 'Enter a name.',
    NameError.tooLong => 'Use at most $maxLength characters.',
  };
  static String duplicateName({required bool hidden}) => hidden
      ? 'A hidden item already uses this name. Restore it in '
            'Settings > Hidden items.'
      : 'This name is already in use.';
  static String numberError(NumberInputError error) => switch (error) {
    NumberInputError.empty => 'Enter a value.',
    NumberInputError.invalid => 'Enter a number.',
    NumberInputError.negative => 'Negative values are not allowed.',
    NumberInputError.notWhole => 'Enter a whole number.',
    NumberInputError.tooManyDecimals => 'Use at most 2 decimals.',
    NumberInputError.tooSmall => 'Value is too small.',
    NumberInputError.tooLarge => 'Value is too large.',
  };

  // Placeholders (removed as each phase lands)
  static const placeholderTitle = 'Coming soon';
  static const placeholderBody = 'This screen is built in a later phase.';
}
