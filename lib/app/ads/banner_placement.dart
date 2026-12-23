import '../routes.dart';

/// ADS-12: the one placement list for the banner (screen 77). Every
/// screen shows it except the ones in [hidden]; dropping a screen later is
/// one line here. ADS-19: the screens with an action at the bottom are
/// flagged in [bottomAction]; this list alone decides the gap above the ad.
///
/// Entries are route templates (go_router's `fullPath`, `:id` for a
/// parameter), so a flag covers every id.
abstract final class BannerPlacement {
  /// The first-run flow (Welcome, Units, Start, preset packs in first
  /// run), the full-screen sample ad (SUP-2) and the stopwatch (TIME-6
  /// (sprint 8)).
  static const hidden = {
    Routes.firstRun,
    Routes.firstRunLook,
    Routes.firstRunUnits,
    Routes.firstRunStart,
    Routes.firstRunPresets,
    Routes.sampleAd,
    Routes.stopwatch,
  };

  static const _id = ':id';

  /// ADS-19: "has bottom action": a 24 dp gap with a plain line above the
  /// ad, and the panel above drops its bottom padding. The routes of the
  /// list (exercise Log, cardio Log, routine in progress, weight entry,
  /// Edit exercise, Edit routine, Edit session) plus the same screens under
  /// another route (Edit cardio activity, New routine; cardio Edit session
  /// is Edit session's route) and Edit measurement (Q77). The list's sheets
  /// and dialog (Add to routine, New exercise, New cardio activity,
  /// Unfinished exercise, Import / Export) keep their own 24 dp bottom
  /// padding instead (Q77).
  static final bottomAction = {
    Routes.exercise(_id),
    Routes.cardioActivity(_id),
    Routes.routineRun,
    Routes.supersetLogPath,
    Routes.toolsWeight,
    Routes.editExercise(_id),
    Routes.editCardio(_id),
    Routes.newRoutine,
    Routes.editRoutine(_id),
    Routes.editEntry(_id),
    Routes.editMeasurement(_id),
    // The rating page's Save and Skip (sprint 9, Z1).
    Routes.rateRoutine(_id),
    // The rating editor's Cancel and Save (sprint 9, Z2, A166).
    Routes.finishedRoutine(_id),
  };

  /// [route] is the top route's template (or its path, for routes without
  /// parameters).
  static bool showsBanner(String route) => !hidden.contains(route);

  static bool hasBottomAction(String route) => bottomAction.contains(route);
}
