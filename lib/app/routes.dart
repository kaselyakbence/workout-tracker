import '../core/time.dart';

/// Route paths (SCREENS.md inventory). Use these helpers instead of
/// string literals so paths change in one place.
abstract final class Routes {
  static const home = '/';
  static const exercises = '/exercises';
  static const categories = '/categories';
  static const tools = '/tools';
  static const toolsHistory = '/tools/history';
  static const toolsCalendar = '/tools/calendar';
  static const toolsWeight = '/tools/weight';
  static const settings = '/settings';
  static const settingsHidden = '/settings/hidden';

  static String exercise(String id) => '/exercises/$id';
  static String editExercise(String id) => '/exercises/$id/edit';
  static String editEntry(String id) => '/entries/$id/edit';

  /// History (all) limited to `[from, to]` (Calendar day card, CAL-4).
  static String toolsHistoryRange(LocalDate from, LocalDate to) =>
      '$toolsHistory?from=$from&to=$to';

  /// Weight entry in edit mode (BODY-6).
  static String editMeasurement(String id) => '$toolsWeight/$id/edit';
}
