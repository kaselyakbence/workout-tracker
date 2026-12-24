import '../core/time.dart';

/// Route paths (SCREENS.md inventory). Use these helpers instead of
/// string literals so paths change in one place.
abstract final class Routes {
  static const home = '/';
  static const exercises = '/exercises';

  /// The Cardio area (sprint 3, CARDIO-1).
  static const cardio = '/cardio';
  static const tools = '/tools';
  static const toolsHistory = '/tools/history';
  static const toolsCalendar = '/tools/calendar';
  static const toolsWeight = '/tools/weight';
  static const toolsStatistics = '/tools/statistics';

  /// The Records screen (106, PR-8).
  static const toolsRecords = '/tools/records';
  static const settings = '/settings';
  static const settingsHidden = '/settings/hidden';
  static const settingsCategories = '/settings/categories';

  /// The bundled legal notice (PRIV-3), behind `AppInfo.showLegalNotice`.
  static const settingsLegal = '/settings/legal';

  /// The mock's full-screen sample ad (SUP-2), pushed by the ads gateway;
  /// it pops with a `RewardedOutcome`.
  static const sampleAd = '/sample-ad';

  /// The full-screen stopwatch (TIME-6 (sprint 8)): one hold for the
  /// whole app, so no id.
  static const stopwatch = '/stopwatch';
  static const routines = '/routines';

  /// Load presets (63), from Settings > Data or an empty page (PRE-11).
  static const loadPresets = '/presets';

  /// The first-run flow (RUN-1): Welcome (59), Units (60), Start (61)
  /// and Choose presets (62, PRE-10). Each step is pushed on the last.
  static const firstRun = '/first-run';
  static const firstRunLook = '/first-run/look';
  static const firstRunUnits = '/first-run/units';
  static const firstRunStart = '/first-run/start';
  static const firstRunPresets = '/first-run/presets';
  static const newRoutine = '/routines/new';

  /// The active run (34).
  static const routineRun = '/routines/run';

  /// The combined Log of a superset in the run (SSET-4): its members still
  /// to do, in order, opened on [at] (else the one the round needs).
  static const supersetLogPath = '/routines/run/superset';
  static String supersetLog(List<String> ids, {String? at}) =>
      '$supersetLogPath?ids=${ids.join(',')}${at == null ? '' : '&at=$at'}';

  /// The members in a combined Log's [uri]; empty for any other page.
  static List<String> supersetIds(Uri uri) => uri.path == supersetLogPath
      ? [
          for (final id in (uri.queryParameters['ids'] ?? '').split(','))
            if (id.isNotEmpty) id,
        ]
      : const [];

  static String exercise(String id) => '/exercises/$id';

  /// An exercise opened from a routine or its run: the Log screen shows
  /// the previous/next strip and Finish follows the run (ROUT-5, ROUT-15).
  static String exerciseInRun(String id) => '/exercises/$id?run=1';

  /// An exercise's History tab scrolled to session [entryId] with set
  /// [setId] highlighted (the details sheet's rows, PR-9).
  static String exerciseRecord(String id, String entryId, String setId) =>
      '/exercises/$id?tab=history&entry=$entryId&set=$setId';

  /// An exercise's or a cardio activity's History tab (RATE-11).
  static String exerciseHistory(String id) => '/exercises/$id?tab=history';

  /// A cardio activity (29) and its edit screen (30). Opened from a run,
  /// a cardio activity uses [exerciseInRun] like any exercise.
  static String cardioActivity(String id) => '/cardio/$id';
  static String editCardio(String id) => '/cardio/$id/edit';
  static String routine(String id) => '/routines/$id';
  static String editRoutine(String id) => '/routines/$id/edit';

  /// The rating page of the finished run [completionId] (RATE-1).
  static String rateRoutine(String completionId) =>
      '/finished/$completionId/rate';

  /// The Finished Routine page of that run (RATE-7).
  static String finishedRoutine(String completionId) =>
      '/finished/$completionId';
  static String editExercise(String id) => '/exercises/$id/edit';
  static String editEntry(String id) => '/entries/$id/edit';

  /// History (all) limited to `[from, to]` (Calendar day card, CAL-9).
  static String toolsHistoryRange(LocalDate from, LocalDate to) =>
      '$toolsHistory?from=$from&to=$to';

  /// Weight entry in edit mode (BODY-6).
  static String editMeasurement(String id) => '$toolsWeight/$id/edit';
}
