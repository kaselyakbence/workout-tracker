import '../domain/body_metrics.dart';
import '../domain/body_trend.dart';
import '../domain/cardio.dart';
import '../domain/draft_policy.dart';
import '../domain/hints.dart';
import '../domain/metrics.dart';
import '../domain/models/models.dart';
import '../domain/presets.dart';
import '../domain/settings/appearance.dart';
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
  static const startupErrorTitle = "Your data couldn't be opened";
  static const startupErrorBody =
      'Nothing has been deleted. Try again, or close the app and open it '
      "again. Please don't uninstall the app: your data is only on this "
      'device.';
  static const tryAgain = 'Try again';
  static const appName = 'Workout Tracker';
  static const appTagline = 'Stored on this device';

  // Navigation
  static const navHome = 'Home';
  static const navExercises = 'Exercises';
  static const navCardio = 'Cardio';
  static const navTools = 'Tools';
  static const navRoutines = 'Routines';
  static const navSettings = 'Settings';

  // Remove ads, the menu's last row (RM-1, RM-2; screens 85, 86).
  static const removeAds = 'Remove ads';
  static const removeAdsSubtitle = 'Free while testing';
  static const adsOff = 'Ads are off';
  static const adsOffSubtitle = 'Tap to show ads again';

  // The banner slot (ADS-5, ADS-6).
  static const sampleAdSlot = 'Sample ad';

  // The mock banner's placeholder creative (ADS-4, ADS-5). Its corner badge
  // reads "Sample ad" (FIX-41c); a real ad's reads "Ad".
  static const exampleAd = 'Example ad';
  static const adInstall = 'Install';
  static const bannerBadge = 'Sample ad';
  static const adBadge = 'Ad';

  // Support the developer, a mock rewarded ad (SUP-1 to SUP-5; the dialog,
  // thank-you and no-ad copy is PROPOSED, A70). Never say it earns money
  // (ADS-13).
  static const settingsSupport = 'Support';
  static const supportDeveloper = 'Support the developer';
  static const supportHint = 'Watch a sample ad. Nothing is earned yet.';
  static String supportCapped(int times) =>
      'You have tried it $times times today. Thank you!';
  static const supportDialogBody =
      'This is a sample ad, so nothing is earned yet. Watch it to try the '
      'flow.';
  static const watchSampleAd = 'Watch sample ad';
  static const notNow = 'Not now';
  static const supportThanks = 'Thanks for trying it!';
  static const noSampleAd = 'No sample ad this time. Try again in a minute.';

  // The full-screen sample ad (SUP-2, not wireframed).
  static const sampleAdTitle = 'Sample ad';
  static const closeSampleAd = 'Close sample ad';
  static String sampleAdSecondsLeft(int seconds) =>
      'Sample ad ends in $seconds ${seconds == 1 ? 'second' : 'seconds'}';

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

  /// The main pages' page bar (NAV-23, screen 54).
  static String a11yPageOf(int page, int count) => 'Page $page of $count';
  static String a11yStepOf(int step, int count) => 'Step $step of $count';
  static const a11yBack = 'Back';
  static const a11yClose = 'Close';
  static const a11yEdit = 'Edit';

  // Common actions
  static const cancel = 'Cancel';
  static const save = 'Save';
  static const saveChanges = 'Save changes';
  static const restore = 'Restore';
  static const restored = 'Restored';
  static const newChip = '+ New';
  static const none = 'None';
  static const ok = 'OK';

  // Settings (13)
  static const settingsAppearance = 'Appearance';
  static const settingsTheme = 'Theme';

  // The icon notice (ICON-6, PROPOSED copy; the title is not specified).
  static const iconNoticeTitle = 'App icon';
  static const iconNoticeBody =
      'Your home screen icon will change to match. The app may close and '
      'the icon can take a moment to update.';

  /// The Mode (THEME-2, THEME-7; board 87's wording).
  static const settingsMode = 'Mode';
  static const modeHint = "System follows your phone's light or dark setting.";

  /// The Mode row's note with System selected (THEME-13, board 100).
  static const modeFollowsPhone = 'Follows your phone';
  static const modeDark = 'Dark';
  static const modeLight = 'Light';
  static const modeSystem = 'System';

  /// The theme cards (THEME-1, board 87).
  static String themeName(ThemeId id) => switch (id) {
    ThemeId.cobalt => 'Cobalt',
    ThemeId.blush => 'Blush',
    ThemeId.forest => 'Forest',
    ThemeId.neon => 'Neon',
  };
  static String themeTagline(ThemeId id) => switch (id) {
    ThemeId.cobalt => 'Clear and cool',
    ThemeId.blush => 'Soft and warm',
    ThemeId.forest => 'Calm and natural',
    ThemeId.neon => 'Bright and bold',
  };
  static String themeCardLabel(ThemeId id) => '${themeName(id)} theme';
  static const themeDefaultTag = 'Default';
  static const settingsUnits = 'Units';
  static const settingsWeight = 'Weight';
  static const settingsWeightHint =
      'Default for lifts and body weight. An exercise can use its own unit.';
  static const unitPounds = 'Pounds (lb)';
  static const unitKilograms = 'Kilograms (kg)';
  static const settingsDistance = 'Distance and speed';
  static const settingsDistanceHint = 'Used by cardio activities.';
  static const unitKm = 'km and km/h';
  static const unitMi = 'mi and mph';
  static const settingsTraining = 'Training';
  static const settingsRestTimer = 'Rest timer';
  static const settingsRestTimerHint = 'Default length';
  static const settingsRestDecrease = 'Decrease default rest time';
  static const settingsRestIncrease = 'Increase default rest time';
  static const settingsAutoStart = 'Start timer after each set';
  static const settingsAutoStartHint = 'Add set starts the rest timer';
  static const settingsUnfinished = 'Unfinished sets';
  static const settingsUnfinishedHint = 'Auto-removed after';
  static const settingsFewerDays = 'Fewer days';
  static const settingsMoreDays = 'More days';
  static String days(int n) => n == 1 ? '1 day' : '$n days';
  static const settingsWeekStart = 'Week starts on';
  static const settingsWeekStartHint = 'Calendar layout';
  static const weekMon = 'Mon';
  static const weekSun = 'Sun';

  // Streak reminders (REM-2, REM-5 to REM-7, screens 110 to 113;
  // PROPOSED copy, A87)
  static const settingsReminders = 'Reminders';
  static const streakSaver = 'Streak saver';
  static const streakSaverHint =
      'A reminder 3 days and 1 day before your streak would end, if you '
      "haven't trained that week.";
  static const allowRemindersTitle = 'Allow reminders?';
  static const allowRemindersBody =
      'To remind you before a streak ends, Workout Tracker needs permission '
      'to show notifications. You can turn reminders off any time.';
  static const notificationsOffNotice =
      'Notifications are off for Workout Tracker. Turn them on in Android '
      'settings to use reminders.';
  static const openAndroidSettings = 'Open Android settings';
  static const streakRemindersChannel = 'Streak reminders';
  static const streakRemindersChannelDescription =
      'Reminds you before your streak ends.';
  static String reminderAtRiskTitle(int weeks) =>
      'Your $weeks-week streak is at risk';
  static String reminderAtRiskBody(int lastWeekday) =>
      'No workout yet this week. Train by ${weekdayName(lastWeekday)} to '
      'keep it going.';
  static const reminderEndsTitle = 'Your streak ends tomorrow night';
  static String reminderEndsBody(int weeks) =>
      'One workout keeps all $weeks weeks. Even a short one counts.';

  /// English weekday names, 1 = Monday ... 7 = Sunday (the strings are
  /// English only, so not the device locale's names).
  static String weekdayName(int isoWeekday) => const [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ][isoWeekday - 1];

  static const settingsData = 'Data';
  static const importExport = 'Import / Export';

  // Exercises (3, 16) and New exercise (4)
  static const searchExercises = 'Search exercises';
  static const filterExercises = 'Filter exercises';
  static const filterAll = 'All';
  static const topSet = 'top set';
  static const addExercise = 'Add exercise';
  static const exercisesEmptyTitle = 'No exercises yet';
  static const exercisesEmptyBody =
      'Create the exercises you do, then log your sets against them.';
  static const exercisesNoMatch = 'No exercises match.';
  static const newExercise = 'New exercise';
  static const fieldName = 'Name';
  static const exerciseNamePlaceholder = 'e.g. Incline Dumbbell Press';
  static const timedNamePlaceholder = 'e.g. Plank';

  // Count and Use weight (TIME-1 to TIME-3 (sprint 8), boards 145 to 150)
  static const fieldCount = 'Count';
  static const countReps = 'Reps';
  static const countTime = 'Time';
  static const countTimeHint =
      'Counts how long you hold, like a plank or a dead hang.';
  static String countLocked(String count) => 'Count, $count, locked';
  static const countLockedHint =
      'Fixed once the exercise exists, because its sets depend on it. '
      'To count differently, create a new exercise.';
  static const useWeight = 'Use weight';
  static const useWeightOnHint =
      'Turning it off hides the weight. Weights you saved are kept.';
  static String useWeightJustOnHint(WeightUnit unit) =>
      'Earlier sets count as 0 ${unitLabel(unit)}. They still read as reps '
      'only in History, and the Graph starts at 0 ${unitLabel(unit)}.';
  static String useWeightOffHint(WeightUnit unit) =>
      'Turn on to add a weight field. Earlier sets count as '
      '0 ${unitLabel(unit)}.';
  static const holdEditNote = 'How long you held this set.';
  static const fieldWeightUnit = 'Weight unit';

  /// The "follow Settings" option of an exercise's weight unit (UNIT-10).
  static String unitFollowSettings(WeightUnit settings) =>
      'Settings (${unitLabel(settings)})';
  // Shortened in sprint 8 (board 145).
  static const newExerciseUnitHint =
      "Follow the Settings unit, or use this exercise's own.";
  static const editExerciseUnitHint =
      'Changing it only changes how weights are shown. Saved sets are kept.';
  static const fieldRestTime = 'Rest time';
  static const restDefault = 'Default rest time';
  static const restThisExercise = 'This exercise';
  static const useDefaultRestTime = 'Use default rest time';

  // Typed-time pop-up (sprint 8, POP-1 to POP-5; boards 137, 151 to 154)
  static const typedTimeMinutes = 'min';
  static const typedTimeSeconds = 'sec';
  static const restTimeNote = 'This exercise’s rest time. 0:00 means no rest.';
  static const restTimeRunningNote =
      'The timer is running: this sets the time left, and this exercise’s '
      'rest time.';
  static const restTimeEditNote =
      'This exercise’s rest time. Use default rest time resets it.';
  static const durationNote = 'Minutes can go above 59.';
  static String typedTimeField(String title, String unit) => '$title, $unit';

  /// The tappable rest timer number (POP-4).
  static String restTimeTap(String time) => 'Rest time $time. Tap to type it.';
  static const fieldCategoryOptional = 'Category (optional)';
  static const metaSeparator = ' · ';

  // Routines (31 to 38, ROUT-1 to ROUT-15)
  static const routinesEmptyTitle = 'No routines yet';
  static const routinesEmptyBody =
      'A routine is a list of exercises you go through in one workout. You '
      'can skip or swap exercises while you train.';
  static const newRoutine = 'New routine';
  static const editRoutine = 'Edit routine';
  static String routineInProgress(int done, int total) =>
      'In progress · $done of $total done';
  static String startRoutineNamed(String name) => 'Start $name';
  static String resumeRoutineNamed(String name) => 'Resume $name';
  static const startRoutine = 'Start routine';
  static String routineHint(int n) =>
      '${exerciseCount(n)}. Start the routine and go through them in order, '
      'or in any order you like.';
  static String lastCompleted(String relative) => 'last completed $relative';
  static const neverLogged = 'never logged';
  static const hiddenTag = 'Hidden';
  static const routineExercises = 'Exercises';
  static String inOrder(int n) => '$n in order';
  static String reorderNamed(String name) => 'Reorder $name';
  static String removeNamed(String name) => 'Remove $name';
  static const moveUp = 'Move up';
  static const moveDown = 'Move down';
  static const addExercises = '+ Add exercises';
  static const routineNeedsExercise = 'Add at least one exercise.';
  static const saveRoutine = 'Save routine';
  static const deleteRoutine = 'Delete routine';
  static String deleteRoutineTitle(String name) => 'Delete $name?';
  static const deleteRoutineMessage =
      'The routine is removed. Your logged exercises and history are not '
      'affected.';
  static const routineNamePlaceholder = 'e.g. Push day';

  // Exercise picker (ROUT-3, ROUT-8; wireframes 55, 56)
  static const pickExercisesTitle = 'Add exercises';
  static const pickNothing = 'Add';
  static String pickCount(int n) => 'Add $n';

  /// Wireframes 55, 56: "To Push day. Tap to select." (no name typed yet:
  /// the second sentence only).
  static String pickToRoutine(String routine) =>
      routine.isEmpty ? 'Tap to select.' : 'To $routine. Tap to select.';

  /// Wireframes 55, 56: the multi-select picker's placeholder.
  static const pickSearch = 'Search';
  static const pickNoneLeft = 'Every exercise is already in the list.';

  // Routine run (34, 35)
  static String runProgress(int done, int total, int skipped) =>
      '$done of $total done${skipped > 0 ? ' · $skipped skipped' : ''}';
  static String runStarted(String time) => 'Started $time';
  static const nextUp = 'Next up';

  // ---- supersets (sprint 8, SSET-1 to SSET-9) ----
  static const supersetLabel = 'Superset';
  static const supersetNextUp = 'Superset · Next up';
  static const supersetNote =
      'Tap the link between two exercises to do them back to back as a '
      'superset. Up to 4 in a group. Cardio can’t be linked.';
  static const linkAsSuperset = 'Link as superset';
  static const linkedTapToUnlink = 'Linked. Tap to unlink';
  static const linkDisabled = 'Can’t link';
  static String linkBetween(String a, String b, {required bool linked}) =>
      linked ? '$linkedTapToUnlink: $a and $b' : '$linkAsSuperset: $a and $b';
  static String supersetWith(List<String> names) =>
      'Superset with ${names.join(', ')}';
  static String supersetRound(int n) => 'Round $n';
  static String roundHeader(int n) => 'Round $n';
  static String restStartsAfter(String name) => 'Rest starts after $name';
  static const upNext = 'Up next';
  static const finishSuperset = 'Finish superset';
  static const supersetMembers = 'Exercises of the superset';
  static String openSuperset(List<String> names) =>
      'Superset: ${names.join(', ')}';
  static String insteadOf(String name) => 'Instead of $name';
  static const skippedState = 'Skipped';
  static const undo = 'Undo';
  static String inProgressSets(int n) =>
      'In progress · ${n == 1 ? '1 set' : '$n sets'}';
  static String doneSummary(int sets, String top) =>
      '${sets == 1 ? '1 set' : '$sets sets'} · top $top';
  static String lastTop(String top) => 'last $top';
  static String lastAgo(String relative) => 'last $relative';
  static String swapNamed(String name) => 'Swap $name';
  static String skipNamed(String name) => 'Skip $name';
  static String undoSkipNamed(String name) => 'Undo skip of $name';
  static String reopenNamed(String name) => 'Edit $name: reopen as unfinished';
  static const doneState = 'Done';
  static const addForToday = '+ Add exercise for today';
  static const addForTodayTitle = 'Add exercise for today';
  static const addForTodayNote =
      'For this workout only. To keep it, update the routine when you '
      'finish.';
  static const add = 'Add';
  static const finishWorkout = 'Finish workout';
  static const finishWorkoutTitle = 'Finish workout?';
  static String finishWorkoutMessage(String routine, List<String> parts) =>
      '${parts.isEmpty ? '' : 'This workout differs from $routine: '
                '${parts.join(', ')}. '}'
      'Update $routine to match, or keep it as it was?';
  static String diffSkipped(int n) => '$n skipped';
  static String diffNotDone(int n) => '$n not done';
  static String diffSwapped(int n) => '$n swapped';
  static String diffAdded(int n) => '$n added';
  static const finishAndUpdate = 'Finish and update routine';
  static const finishKeep = 'Finish, keep routine as it was';
  static const keepTraining = 'Keep training';
  static const workoutFallback = 'Workout';
  // Discard workout (43, ROUT-17)
  static const discardWorkout = 'Discard workout';
  static const discardWorkoutNote =
      'Nothing is done yet. Once you log an exercise, use Finish workout.';
  static const discardWorkoutTitle = 'Discard this workout?';
  static const discardWorkoutMessage =
      "You haven't logged anything in it yet, so nothing is lost. The "
      'routine itself stays as it is.';
  static const swap = 'Swap';
  static const swapNote =
      'For this workout only. The routine stays as it is until you finish.';
  static String sameCategory(String category) => 'Same category · $category';
  static const otherExercises = 'Other exercises';

  // Start conflict (not wireframed, ROUT-4)
  static const runConflictTitle = 'Finish the current workout first?';
  static String runConflictMessage(String current) =>
      '$current is in progress. Only one routine can run at a time.';
  static const resumeCurrent = 'Resume current';
  static const finishAndStart = 'Finish it and start';
  static const allHiddenTitle = "Can't start this routine";
  static const allHiddenMessage =
      'All its exercises are hidden. Restore one in Settings under Hidden '
      'items, or edit the routine.';

  // Home card (36) and the Log header in a run (38, LOG-2 (sprint 5))
  static const routineInProgressTitle = 'Routine in progress';
  static String routineProgressLine(String name, int done, int total) =>
      '$name · $done of $total done';
  static String runPosition(String name, int index, int total) =>
      '$name · $index of $total';
  static String runTitleLabel(String name, int index, int total) =>
      '$name, exercise $index of $total. Open the routine.';

  // Finish routine celebration (ANIM-2, storyboard 98)
  static String routineDone(String name) => '$name done';
  static const workoutDone = 'Workout done';

  // Edit exercise (26)
  static const closeWithoutSaving = 'Close without saving';
  static const renameHint =
      'Renaming also updates it everywhere in your history.';
  static const hideExercise = 'Hide exercise';
  static String hideExerciseTitle(String name) => 'Hide $name?';
  static const hideExerciseBody =
      'It disappears from your exercise list and pickers. Its history stays '
      'in History, Calendar and Home. You can bring it back in Settings '
      'under Hidden items.';
  static const hide = 'Hide';

  // Categories (sprint 3, CAT-1 to CAT-5): filter sheet (49), New and
  // Rename category dialogs (50, 51), Settings > Categories (52)
  static String exerciseCount(int n) => n == 1 ? '1 exercise' : '$n exercises';

  /// A filter sheet row read by TalkBack (CAT-2): "Chest, 4 exercises".
  static String categoryFilterRow(String name, int n) =>
      '$name, ${exerciseCount(n)}';
  static const newCategory = 'New category';
  static const categoryNamePlaceholder = 'e.g. Shoulders';
  static const renameCategory = 'Rename category';
  static String renameCategoryLabel(String name) => 'Rename $name';
  static String categoryUsage(int n) => switch (n) {
    0 => 'No exercises use this category yet.',
    1 => '1 exercise uses this category. It keeps it under the new name.',
    _ => '$n exercises use this category. They keep it under the new name.',
  };
  static const rename = 'Rename';
  static const categoryRenameHint = 'Tap a category to rename it.';
  static const categoryFilterTitle = 'Category';
  static const categoryFilterAll = 'All';
  static const allExercises = 'All exercises';
  static String categoryFilterLabel(String pill) => 'Filter by category: $pill';
  static const titleCategories = 'Categories';
  static const categoriesIntro =
      'Hidden categories disappear from the filter and from the pickers. '
      'Their exercises keep working and keep their history. Create and '
      'rename categories when you add or edit an exercise.';
  static const categoriesNone =
      'No categories yet. Create one when you add or edit an exercise.';
  static String categoryMeta(int n, {required bool hidden}) =>
      hidden ? '${exerciseCount(n)} · hidden' : exerciseCount(n);
  static String showCategory(String name) => 'Show $name';

  // Exercise detail and Log (7, 18)
  static const tabLog = 'Log';
  static const tabHistory = 'History';
  static const tabGraph = 'Graph';
  static const editExercise = 'Edit exercise';
  static const backToExercises = 'Back to exercises';
  static const backToRoutine = 'Back to the routine';
  static const fieldReps = 'Reps';
  static const fieldTime = 'Time';
  static const noTarget = 'No target';
  static const timeGoalNote =
      'Used as the stopwatch target. 0:00 means no target.';
  static const decreaseTime = 'Decrease time';
  static const increaseTime = 'Increase time';

  // The stopwatch (TIME-5 to TIME-12 (sprint 8), boards 133 to 144)
  static const startStopwatch = 'Start stopwatch';
  static const stopStopwatch = 'Stop stopwatch';
  static const minimize = 'Minimize';
  static const stop = 'Stop';
  static String holdOf(String goal) => 'of $goal';

  // The lead-in (TIME-15 to TIME-19 (sprint 9), boards 181 to 183)
  static const getReady = 'Get ready';
  static const startNow = 'Start now';
  static const cancelStart = 'Cancel start';
  static String startingIn(int seconds) => 'Starting in $seconds';
  static String startingInOf(int seconds, String target) =>
      '${startingIn(seconds)}… · $target';
  static const goalReached = 'Goal reached';
  static const ringIsOneMinute = 'The ring is one minute';
  static const lastSet = 'Last set';
  static String holdSet(int n) => 'Set $n';
  static String holdSetWeight(int n, String weight) => 'Set $n · $weight';
  static const youHeld = 'YOU HELD';
  static String holdGoalOver(String goal, String over) => 'Goal $goal · +$over';
  static String holdGoalShort(String goal, String short) =>
      'Goal $goal · $short short';
  static String addHold(String time) => 'Add $time';
  static const yourGoal = 'your goal';
  static const whatYouHeld = 'what you held';
  static const longestHoldSet = 'the longest a set can be';
  static String holdElapsed(String time) => 'Held $time';
  static String holdNotificationTitle(String exercise) => exercise;
  static String holdGoalTitle(String exercise, String goal) =>
      '$exercise: goal reached $goal';
  static const holdGoalBody = 'Keep holding or tap Stop';
  static String fieldWeight(WeightUnit unit) => 'Weight (${unitLabel(unit)})';
  static const decreaseReps = 'Decrease reps';
  static const increaseReps = 'Increase reps';
  static const decreaseWeight = 'Decrease weight';
  static const increaseWeight = 'Increase weight';
  static String typeValue(String field) => '$field. Tap to type a value.';
  static const addSet = 'Add set';
  static const thisSession = 'This session';
  static String setCount(int n) => n == 1 ? '1 set' : '$n sets';
  static String deleteSet(int n) => 'Delete set $n';
  static String editSet(int n) => 'Edit set $n';
  static String deleteSetOf(String name, int n) => 'Delete $name set $n';
  static String editSetOf(String name, int n) => 'Edit $name set $n';
  static String saveSet(int n) => 'Save set $n';
  static const cancelEditingSet = 'Cancel editing set';
  static const notes = 'Notes';
  static const notesPlaceholder = 'Add a note (optional)';
  static const addNote = 'Add a note';
  static const editNote = 'Edit note';
  static const noSetsTitle = 'No sets yet';
  static const noSetsBody =
      'Enter reps and weight, then tap Add set. Sets are saved when you tap '
      'Finish exercise.';
  static const finishExercise = 'Finish exercise';
  static const finishSession = 'Finish session'; // cardio Log (29, CLN-3)

  // Cardio intervals (INT-2 to INT-9, boards 155 to 163).
  static const addInterval = 'Add interval';
  static String saveInterval(int n) => 'Save interval $n';
  static String intervalCount(int n) => n == 1 ? '1 interval' : '$n intervals';

  /// THIS SESSION's count (boards 155 to 157): "0 intervals",
  /// "3 intervals · 13:00".
  static String intervalsSummary(int n, String total) =>
      n == 0 ? intervalCount(0) : '${intervalCount(n)} · $total';
  static const noIntervalsBody =
      'No intervals yet. Add one for each speed or level you do. Finish '
      'session with nothing added saves the values above as one interval.';

  /// One interval row: "01:00 · Level 6".
  static String intervalRow(String duration, List<String> values) =>
      [duration, ...values].join(' · ');
  static String intervalBadge(int n) => 'Interval $n';
  static String editInterval(int n) => 'Edit interval $n';
  static String removeInterval(int n) => 'Remove interval $n';
  static const wholeSession = 'Whole session';
  static const wholeSessionCaps = 'WHOLE SESSION';

  /// The sheet's subtitle (board 158): "3 intervals · 13:00 total".
  static String wholeSessionSubtitle(int n, String total) =>
      '${intervalCount(n)} · $total total';
  static const wholeSessionNote = 'Optional. Leave a field empty to skip it.';
  static const saveSession = 'Save session';
  static const intervalsRow = 'Intervals';
  static String intervalsRowLabel(int n) => 'Intervals, $n';
  static const showIntervals = 'Show intervals';
  static const hideIntervals = 'Hide intervals';

  /// A History value that is an interval average (INT-7): "9.4 avg".
  static String averageValue(String value) => '$value avg';
  static const addIntervalRow = '+ Add interval';
  static const needOneInterval = 'Add at least one interval.';
  static const howItCounts = 'How it counts';
  static const perInterval = 'Per interval';
  static const scopeNote =
      'Per interval: you enter it for every interval. Whole session: you '
      'enter it once, when you finish. Saved sessions keep what you entered.';
  static const warnCheckIntervals = 'Check the intervals.';

  /// WARN-7 in the Whole session sheet (board 159): "The total is far
  /// above your usual 13 min. Check the intervals."
  static String warnTotalLine({required bool high, required String usual}) =>
      'The total is ${_farFrom(high)} your usual $usual. $warnCheckIntervals';
  static String intervalDurationField(int n) => 'Interval $n, duration';
  static String intervalField(int n, String field) => 'Interval $n, $field';

  // Unusual-value warnings (WARN-2, boards 114 to 119).
  static const addAnyway = 'Add anyway';
  static const finishAnyway = 'Finish anyway';
  static const saveAnyway = 'Save anyway';
  static const warnCheckWeight = 'Check the weight.';
  static const warnCheckReps = 'Check the reps.';
  static const warnCheckDuration = 'Check the duration.';
  static String _farFrom(bool high) => high ? 'far above' : 'far below';

  /// "That’s far above your usual 60 kg. Check the weight." [usual] is
  /// the reference with its unit ("60 kg", "12 reps", "30 min").
  static String warnLine({
    required bool high,
    required String usual,
    required String check,
  }) => 'That’s ${_farFrom(high)} your usual $usual. $check';

  /// Edit session (WARN-8): "Set 3 is far above your usual 60 kg. Check
  /// the weight."
  static String warnSetLine(
    int set, {
    required bool high,
    required String usual,
    required String check,
  }) => 'Set $set is ${_farFrom(high)} your usual $usual. $check';
  static String usualReps(int n) => n == 1 ? '1 rep' : '$n reps';
  static String usualMinutes(int n) => '$n min';
  static const needOneRep = 'Enter at least 1 rep.';
  static const needOneSecond = 'Enter at least 1 second.';
  static const noFutureTimes = "Future times can't be chosen.";
  static String dateChip(String date) => 'Date, $date';
  static String timeChip(String time) => 'Time, $time';

  // Log screen, sprint 3: date/time button and modal (7, 41, 42; LOG-11,
  // LOG-12) and the kg | lb switch (UNIT-13).
  static const fieldWeightPlain = 'Weight';
  static const useKg = 'Use kilograms for this exercise';
  static const useLb = 'Use pounds for this exercise';
  static const changeDateTime = 'Change date and time';
  static String sessionTimeChanged(String when) => 'Changed to $when';
  static String thisSessionAt(String when) => '$thisSession · $when';
  static const dateTimeTitle = 'Date and time';
  static const dateTimeNote =
      "When you did this session. It can't be in the future.";
  static const resetToNow = 'Reset to now';
  static const resetToStart = 'Reset to start'; // with sets (72, DT-2)
  static const done = 'Done';

  // Home (1, 15) and the Unfinished sheet (14)
  static const logAnExercise = 'Log an exercise';
  static const youLastWorkedOut = 'YOU LAST WORKED OUT';
  static const details = 'DETAILS';

  // The rating page (170, 171; RATE-2 to RATE-4)
  static const routineFinished = 'ROUTINE FINISHED';
  static const howWasIt = 'HOW WAS IT?';
  static const rating = 'Rating';
  static String stars(int n) => n == 1 ? '1 star' : '$n stars';
  static const exercisesLabel = 'EXERCISES';
  static const discardRatingBody = 'Your rating and note will be lost.';

  // The Finished Routine page (172 to 174; RATE-8 to RATE-10)
  static String runTimes(String start, String end) => '$start to $end';
  static const yourRating = 'YOUR RATING';
  static String ratingOfFive(int n) => '$n / 5';
  static String ratedOutOfFive(int n) => 'Rated $n out of 5';
  static const editRating = 'Edit rating and note';
  static const tapToRate = 'Tap a star to rate this workout.';
  static const clearRating = 'Clear rating';

  /// The routine text line on Home and the Calendar card (HOME-15, CAL-7).
  static const routineLine = 'Routine';

  /// After the routine's name when there are several. No-break spaces, so
  /// the dot and the time wrap together.
  static String startTime(String time) =>
      '·\u00A0${time.replaceAll(' ', '\u00A0')}';

  /// The Calendar's card of a day without a routine (CAL-8); next to a
  /// routine it is [otherExercises].
  static const dayExercises = 'Exercises';
  static String tileExercises(int n) => n == 1 ? 'exercise' : 'exercises';
  static String tileSets(int n) => n == 1 ? 'set' : 'sets';
  static String tileReps(int n) => n == 1 ? 'rep' : 'reps';
  static String lifted(WeightUnit unit) => '${unitLabel(unit)} lifted';
  static const homeEmptyTitle = 'No workouts yet';
  static const homeEmptyBody =
      'Log your first exercise and your latest workout will show up here.';
  static const addFirstExercise = 'Add your first exercise';
  static const importBackup = 'Import a backup';
  static const howItWorks = 'HOW IT WORKS';
  static const howItWorksSteps = [
    (
      title: 'Create an exercise',
      text: 'Name it and pick a type. A category is optional.',
    ),
    (
      title: 'Log your sets',
      text: 'Add reps and weight, then tap Finish exercise.',
    ),
    (
      title: 'Review your progress',
      text: 'History, calendar and graphs fill in as you go.',
    ),
  ];
  static String draftBannerTitle(String exercise) => 'Unfinished: $exercise';
  static String draftBannerBody(int sets, DraftExpiry expiry, int others) =>
      '${setCount(sets)} · expires in ${expiresIn(expiry)}'
      '${others > 0 ? ' · +$others more' : ''}';
  static const unfinishedExercise = 'UNFINISHED EXERCISE';
  static String startedAt(String date, String time) => 'Started $date · $time';
  static String draftNote(int days, String date) =>
      'Unfinished exercises are removed automatically after '
      '${days == 1 ? '1 day' : '$days days'}. This one goes on $date. '
      'Saving keeps its original date and time.';
  static const resume = 'Resume';
  static const saveAsFinished = 'Save as finished';
  static const discardDraftTitle = 'Discard this unfinished exercise?';
  static String discardDraftBody(String exercise, int sets) =>
      'This deletes $exercise and its ${setCount(sets)}. '
      "This can't be undone.";

  // Import / Export (24, IO-1..7)
  static const importBackupTitle = 'Import backup';
  static const exportLabel = 'EXPORT';
  static const exportBody =
      'Save all your data as one file. There is no cloud copy, so keep this '
      'file somewhere safe.';
  static const exportBackup = 'Export backup';
  static const importLabel = 'IMPORT';
  static const importBody =
      'Add data from a backup file. You will see a summary before anything '
      'is changed.';
  static const chooseFile = 'Choose file…';
  static const previewIntro = 'Backup file found. This is what it contains:';
  static const previewExercises = 'Exercises';
  static const previewCategories = 'Categories';
  static const previewEntries = 'Logged exercises';
  static const previewSets = 'Sets';
  static const previewMeasurements = 'Body measurements';
  static const previewCardioSessions = 'Cardio sessions';
  static const previewRoutines = 'Routines';
  static const previewCompletions = 'Routine completions';
  static const previewNote =
      'Items you already have are skipped, so importing the same file twice '
      'is safe.';
  static String previewRenamed(List<String> names) =>
      'Same name, different type: imported as ${names.join(', ')}.';
  static const back = 'Back';
  static const import = 'Import';
  static String previewCount(String fresh, String total, {required bool all}) =>
      all ? total : '$fresh new · $total';
  static const notABackup = 'This is not a $appName backup.';
  static const newerBackup =
      'This backup was made by a newer version of the app.';
  static const invalidBackup =
      'This backup has problems, so nothing was imported:';
  static String importDone(int added, int skipped) =>
      'Imported $added new ${added == 1 ? 'item' : 'items'}, skipped '
      '$skipped that ${skipped == 1 ? 'was' : 'were'} already there.';
  static const backupSaved = 'Backup saved.';
  static const backupTooLarge = 'This file is too large to be a backup.';
  static const exportFailed = "The backup couldn't be saved.";
  static const importFailed =
      "The import couldn't be completed. Nothing was changed.";

  // Tools (6)
  static const tools = [
    (title: 'Calendar', subtitle: 'Workout days'),
    (title: 'Weight', subtitle: 'Body stats'),
    (title: 'Statistics', subtitle: 'Totals and trends'),
    // Sprint 7 (PR-10): between Statistics and History.
    (title: 'Records', subtitle: 'Personal bests'),
    (title: 'History', subtitle: 'All exercises'),
    // The subtitle is the last export's age (BKP-6, [lastExportedTile]).
    (title: 'Import / Export', subtitle: ''),
  ];
  static const backToTools = 'Back to tools';

  // Statistics (39, STATS)
  static const titleStatistics = 'Statistics';
  static const statsRanges = ['4 weeks', '3 months', '12 months', 'All time'];
  static const earlierPeriod = 'Earlier period';
  static const laterPeriod = 'Later period';
  static const statsWorkouts = 'Workouts';
  static const statsSets = 'Sets';
  static const statsReps = 'Reps';
  static String statsLifted(String unit) => 'Lifted ($unit)';
  static const workoutsPerWeek = 'Workouts per week';
  static const workoutsPerMonth = 'Workouts per month';
  static const workoutsPerYear = 'Workouts per year';
  static const mostTrained = 'Most trained';
  static const rankExercises = 'Exercises';
  static const rankCategories = 'Categories';
  static const nothingInPeriod = 'Nothing logged in this period.';
  static String rankSemantics(int rank, String name, int count) =>
      '$rank. $name, ${count == 1 ? '1 session' : '$count sessions'}';
  static String chartSemantics(String title, String period, int total) =>
      '$title, $period: $total ${total == 1 ? 'workout' : 'workouts'}';
  static const statsEmptyTitle = 'No statistics yet';
  static const statsEmptyBody =
      'Finish an exercise and your totals, streak and trends will show '
      'up here.';

  // The streak pill and sheet (screens 1, 40, STREAK-10 to STREAK-13)
  static String streakPill(int n) => '$n week streak';
  static String streakPillSemantics(int n) => '${streakPill(n)}. Show details';
  static String weeks(int n) => n == 1 ? '1 week' : '$n weeks';
  static const currentStreakNote = 'Current streak · at least 1 workout a week';
  static const best = 'Best';
  static String streakSemantics(int current, int best) =>
      'Current streak ${weeks(current)}, at least 1 workout a week. '
      'Best ${weeks(best)}';
  static const streakDetails = 'Streak details';
  static const lastTwelveWeeks = 'Last 12 weeks';
  static String weeksOf(int trained, int total) => '$trained of $total';
  static const twelveWeeksAgo = '12 weeks ago';
  static const thisWeek = 'This week';

  /// The dots' label (wireframe 40): the finished weeks while this week is
  /// still open, else all 12, and the current run.
  /// The dots' label in the perfect state (wireframe 83, FIX-39).
  static const perfectStreakDotsSemantics =
      'Trained in all of the last 12 weeks. A perfect streak.';
  static String streakDotsSemantics({
    required int trained,
    required int current,
    required bool thisWeekOpen,
  }) {
    final weeks = thisWeekOpen
        ? 'Trained in $trained of the last 11 finished weeks'
        : 'Trained in $trained of the last 12 weeks';
    final run = switch (current) {
      0 => '',
      1 => ', and the last one',
      _ => ', and the last $current in a row',
    };
    return '$weeks$run.${thisWeekOpen ? ' This week is still open.' : ''}';
  }

  // History (all) (11, 21)
  static String editEntryOf(String exercise) => 'Edit $exercise';
  static const historyAllEmptyBody =
      'Every exercise you finish will be listed here. If you already have '
      'entries, try a wider date range.';
  static const rangeEmptyTitle = 'Nothing in this date range';
  static const rangeEmptyBody = 'Try a wider date range.';

  // Calendar (10, 22)
  static const calendarLegend = 'Days with logged exercises';
  static const calendarEmptyBody =
      'Each day you finish an exercise gets a dumbbell here.';
  static const noWorkouts = 'No workouts';
  static String exercisesAndSets(int exercises, int sets) =>
      '$exercises ${tileExercises(exercises)} · ${setCount(sets)}';
  static String calendarDay(String date, {required bool workout}) =>
      workout ? '$date, workout day' : date;

  // Weight (12, 23)
  static const addMeasurement = 'ADD MEASUREMENT';
  static String addMeasurementChip(String name) => '+ $name';
  static String removeMeasurement(String name) => 'Remove $name';
  static String lastMeasurement(String value) => 'Last $value';
  static String useLastMeasurement(String name, String value) =>
      '$name, last $value. Tap to use it.';
  static const customMeasurementTitle = 'Custom measurement';
  static const measurementAlreadyAdded = 'Already added.';
  static const weightRequired = 'Enter a weight above 0.';
  static const customNameRequired = 'Give this measurement a name.';
  static const customNamePlaceholder = 'e.g. Arm';
  static const customUnitPlaceholder = 'e.g. cm';
  static const saveEntry = 'Save entry';
  static const weightHistoryEmptyTitle = 'No entries yet';
  static const weightHistoryEmptyBody =
      'Body weight, body fat and other measurements you save will be listed '
      'here.';
  static const weightGraphEmptyBody =
      'A trend needs at least two entries. Add a few over time and your '
      'graph will appear.';
  static const addFirstEntry = 'Add your first entry';
  static const statLatest = 'Latest';
  static String statSince(String date) => 'Since $date';
  static const titleEditEntry = 'Edit entry';
  static const deleteEntry = 'Delete entry';
  static const deleteEntryTitle = 'Delete this entry?';
  static String deleteEntryBody(String date) =>
      'This permanently removes the measurements from $date. '
      "This can't be undone.";
  static const percentPoints = 'pt';
  static const bodyTrendNeedsTwo = 'A trend needs at least two entries.';
  static const noEntriesInRange = 'No entries in this range.';
  static const trendRangeGroup = 'Range';
  static String trendRange(TrendRange range) => switch (range) {
    TrendRange.month1 => '1M',
    TrendRange.months3 => '3M',
    TrendRange.months6 => '6M',
    TrendRange.year1 => '1Y',
    TrendRange.all => 'All',
  };
  static String trendRangeSpoken(TrendRange range) => switch (range) {
    TrendRange.month1 => '1 month',
    TrendRange.months3 => '3 months',
    TrendRange.months6 => '6 months',
    TrendRange.year1 => '1 year',
    TrendRange.all => 'All entries',
  };

  /// The change box's caption (BODY-21); All says "Since ...", and this
  /// only while there is no entry at all.
  static String trendRangeLast(TrendRange range) => switch (range) {
    TrendRange.month1 => 'Last month',
    TrendRange.months3 => 'Last 3 months',
    TrendRange.months6 => 'Last 6 months',
    TrendRange.year1 => 'Last year',
    TrendRange.all => 'Change',
  };
  static String trendAverage(TrendAverage average) => switch (average) {
    TrendAverage.sevenDays => '7-day average',
    TrendAverage.week => 'Weekly average',
    TrendAverage.month => 'Monthly average',
  };
  static const trendEntries = 'Entries';
  static String weekOf(String date) => 'Week of $date';

  /// `Weight graph, 3 months. Latest 76.6 kg. Last 3 months: +3.2 kg.`
  /// (BODY-23).
  static String trendChartLabel(
    String metric,
    String range, {
    String? latest,
    String? change,
    String? empty,
  }) => [
    '$metric graph, $range.',
    ?empty,
    if (latest != null) '$statLatest $latest.',
    if (change != null) '$change.',
  ].join(' ');
  static String bodyMetric(BodyMetricKind kind, String? customName) =>
      switch (kind) {
        BodyMetricKind.weight => 'Weight',
        BodyMetricKind.bodyFat => 'Body fat',
        BodyMetricKind.muscleMass => 'Muscle mass',
        BodyMetricKind.water => 'Water',
        BodyMetricKind.waist => 'Waist',
        BodyMetricKind.chest => 'Chest',
        BodyMetricKind.custom => customName ?? 'Custom',
      };
  static const customMeasurement = 'Custom';
  static String openEntry(String date) => 'Edit entry from $date';

  // Exercise history (8, 19) and Edit session (25)
  static const historyEmptyTitle = 'No history yet';
  static const historyEmptyBody =
      'Finished sessions for this exercise will appear here, newest first.';
  static const logASet = 'Log a set';
  static const editSession = 'Edit session';
  static String setsAndReps(int sets, int reps) =>
      '${setCount(sets)} · ${Strings.reps(reps)}';

  /// A timed exercise's History header: "3 sets · 2:15" (TIME-14 (sprint
  /// 8), A98).
  static String setsAndTime(int sets, String total) =>
      '${setCount(sets)} · $total';
  static const columnReps = 'REPS';
  static const columnTime = 'TIME';
  static String timeForSet(int n) => 'Time for set $n';
  static String columnWeight(WeightUnit unit) =>
      'WEIGHT (${unitLabel(unit).toUpperCase()})';
  static String repsForSet(int n) => 'Reps for set $n';
  static String weightForSet(int n) => 'Weight for set $n';
  static const addSetRow = '+ Add set';
  static const deleteSession = 'Delete session';
  static const deleteSessionTitle = 'Delete this session?';
  static String deleteSessionBody(String exercise, String date, int sets) =>
      'This permanently removes $exercise from $date, including its '
      "${setCount(sets)}. This can't be undone.";
  static const delete = 'Delete';
  static const sessionNeedsSet =
      'A session needs at least one set. To remove it, use Delete session.';
  static const fixSetErrors = 'Fix the highlighted values first.';
  static const discardChangesTitle = 'Discard changes?';
  static const discardChangesBody =
      'Your changes to this session will be lost.';
  static const discardExerciseChangesBody =
      'Your changes to this exercise will be lost.';
  static const discardRoutineChangesBody =
      'Your changes to this routine will be lost.';
  static const discardEntryChangesBody =
      'Your changes to this entry will be lost.';
  static const discardActivityChangesBody =
      'Your changes to this activity will be lost.';
  static const keepEditing = 'Keep editing';
  static const discard = 'Discard';

  // Exercise graph (9, 20)
  static String graphMetric(GraphMetric m) => switch (m) {
    GraphMetric.maxWeight => 'Max weight',
    GraphMetric.volume => 'Volume',
    GraphMetric.maxReps => 'Max reps',
    GraphMetric.totalReps => 'Total reps',
    GraphMetric.longestHold => 'Longest hold',
  };
  static const rangeTo = 'to';
  static String rangeFrom(String date) => 'From date, $date';
  static String rangeUntil(String date) => 'To date, $date';
  static const statBest = 'Best';
  static const statSessions = 'Sessions';
  static const noValue = '–';
  static const noData = 'No data';
  static const noDataBody =
      'Nothing logged in this date range. Finish this exercise to see your '
      'progress here.';
  static String chartLabel(GraphMetric m, int points) =>
      '${graphMetric(m)} chart, ${points == 1 ? '1 session' : '$points sessions'}';

  // Rest timer in the background (TIMER-6/7)
  static const restTimerChannel = 'Rest timer';
  static const restTimerChannelDescription =
      'Tells you when your rest time is over.';
  static const restOverTitle = 'Rest is over';
  static const restOverBody = 'Time for your next set.';

  // Ongoing countdown in the shade (TIMER-12, A18)
  static const restCountdownChannel = 'Rest countdown';
  static const restCountdownChannelDescription =
      'Shows the time left while a rest timer runs.';
  static String restCountdownTitle(String? exercise) =>
      exercise == null ? 'Rest' : 'Rest · $exercise';
  static const alertsOffHint =
      'Background alerts are off. Turn on notifications to hear the timer '
      'when the app is closed.';
  static const alertsLateHint =
      'Background alerts may be late. Tap to allow alarms & reminders.';

  // Rest timer (TIMER-2)
  static const resetRestTimer = 'Reset rest timer';
  static const decreaseRestTime = 'Decrease rest time';
  static const increaseRestTime = 'Increase rest time';
  static const startRestTimer = 'Start rest timer';
  static const pauseRestTimer = 'Pause rest timer';

  // Hidden items (28)
  static const hiddenIntro =
      "Hidden exercises don't show up in lists or pickers. Their history is "
      'kept. Hide or show categories in Settings under Categories.';
  static const hiddenExercises = 'Exercises';
  static const hiddenNoExercises = 'No hidden exercises.';
  static String lastLogged(String date) => 'last logged $date';
  static const backToSettings = 'Back to settings';

  // Units and sets (FMT-2)
  static const times = '×';
  static String unitLabel(WeightUnit unit) => switch (unit) {
    WeightUnit.kg => 'kg',
    WeightUnit.lb => 'lb',
  };
  static String distanceLabel(DistanceUnit unit) => switch (unit) {
    DistanceUnit.km => 'km',
    DistanceUnit.mi => 'mi',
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
    NameError.reserved => 'Cardio is built in. Use another name.',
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

  // Cardio (sprint 3, 29, 30, 44 to 47, CARDIO-1 to CARDIO-15)
  static const searchCardio = 'Search cardio';
  static const filterCardio = 'Filter cardio activities';
  static const cardioNoMatch = 'No cardio activities match.';
  static const cardioEmptyTitle = 'No cardio yet';
  static const cardioEmptyBody =
      'Add the machines or activities you do, such as a treadmill or a '
      'rowing machine, and choose what to log for each.';
  static const addCardioActivity = 'Add cardio activity';
  static const noSessionsYet = 'No sessions yet';
  static const lastSession = 'last session';
  static const newCardioActivity = 'New cardio activity';
  static const cardioNamePlaceholder = 'e.g. Treadmill';
  static const fieldsToLog = 'Fields to log';
  static const fieldDuration = 'Duration';
  static const durationAlwaysLogged = 'Duration, always logged';
  static const addCustomField = '+ Custom field';
  static const newCardioFieldsHint =
      'Duration is always logged. Pick what this machine or activity shows, '
      'or add your own field.';
  static const editCardioFieldsHint =
      'Turning a field off hides it. Values you already saved are kept.';
  static const titleEditCardio = 'Edit cardio activity';
  static const editCardio = 'Edit cardio activity';
  static const backToCardio = 'Back to cardio';
  static const hideActivity = 'Hide activity';
  static const hideActivityBody =
      'It disappears from your cardio list and pickers. Its history stays in '
      'History, Calendar and Home. You can bring it back in Settings under '
      'Hidden items.';
  static String editCustomField(String name) => 'Edit custom field $name';
  static const customFieldTitle = 'Custom field';
  static const customFieldNamePlaceholder = 'e.g. Floors';
  static const fieldUnitOptional = 'Unit (optional)';
  static const customUnitPlaceholderCardio = 'e.g. floors';
  static const customUnitHint =
      'Shown next to the value. The app does not convert custom units.';
  static const fieldStep = 'Step of the plus and minus buttons';
  static const customStepHint =
      'Values are numbers. You can also type them directly.';
  static const hideField = 'Hide field';
  static const showField = 'Show field';
  static const hideFieldHint =
      'A hidden field disappears from the Log screen. Values you saved with '
      'it are kept in History.';
  static const removeField = 'Remove field';
  static String unitTooLong(int max) => 'Use at most $max characters.';
  static const cardioFieldsNotSaved =
      'The fields could not be saved. Check their names and try again.';
  static const fieldNameTaken =
      'This activity already has a field with this '
      'name.';
  static String decreaseField(String name) => 'Decrease $name';
  static String increaseField(String name) => 'Increase $name';
  static const decreaseDuration = 'Decrease duration by one minute';
  static const increaseDuration = 'Increase duration by one minute';
  static const durationTypeHint = 'mm:ss, h:mm:ss or minutes';
  static const fieldValueClearHint = 'Leave empty for no value.';
  static const durationNeeded = 'Set a duration of at least 1 second.';
  static String cardioDraftTitle(String activity, String duration) =>
      '$activity · $duration';
  static String cardioDraftBannerBody(DraftExpiry expiry, int others) =>
      'expires in ${expiresIn(expiry)}'
      '${others > 0 ? ' · +$others more' : ''}';
  static const unfinishedCardio = 'UNFINISHED CARDIO';
  static String discardCardioDraftBody(String activity) =>
      "This deletes $activity's unfinished session. This can't be undone.";
  static String deleteCardioSessionBody(String activity, String date) =>
      "This permanently removes $activity from $date. This can't be undone.";
  static String inProgressDuration(String duration) =>
      'In progress · $duration';

  /// A stopwatch running before its first set (LIVE-3).
  static const inProgress = 'In progress';

  /// "In progress · 3 sets · yesterday" (LIVE-3); the day keeps its "·" when
  /// the line wraps.
  static String inProgressSince(String progress, String day) =>
      '$progress ·\u00A0${day.replaceAll(' ', '\u00A0')}';
  static String lastDuration(String duration) => 'last $duration';
  static const cardioTag = 'Cardio';
  static const pickCardio = 'Cardio';
  static const pickExercises = 'Exercises';
  static const hiddenNoItems = 'No hidden exercises or cardio activities.';
  static String cardioChartLabel(String metric, int points) =>
      '$metric chart, ${points == 1 ? '1 session' : '$points sessions'}';
  static const cardioNoDataBody =
      'Nothing logged in this date range. Finish this activity to see your '
      'progress here.';
  static const cardioHistoryEmptyBody =
      'Finished sessions for this activity will appear here, newest first.';
  static const logASession = 'Log a session';
  static String durationMinutes(String n) => '$n min';

  /// A preset field's name (CARDIO-3).
  static String cardioPreset(CardioPreset p) => switch (p) {
    CardioPreset.distance => 'Distance',
    CardioPreset.speed => 'Speed',
    CardioPreset.incline => 'Incline',
    CardioPreset.level => 'Level',
    CardioPreset.heart => 'Heart rate',
    CardioPreset.calories => 'Calories',
  };

  /// A preset's display unit (CARDIO-3, CARDIO-14).
  static String cardioUnit(CardioUnit u) => switch (u) {
    CardioUnit.km => 'km',
    CardioUnit.mi => 'mi',
    CardioUnit.kmh => 'km/h',
    CardioUnit.mph => 'mph',
    CardioUnit.percent => '%',
    CardioUnit.bpm => 'bpm',
    CardioUnit.kcal => 'kcal',
  };

  // First-run flow (sprint 4: 59 to 61, RUN-1 to RUN-8). The Welcome
  // title is [appName] (D19), not the board's placeholder.
  static const skip = 'Skip';
  static const welcomeLead = 'A simple log for your sets, cardio and routines.';
  static const welcomeFacts = [
    'Log sets by weight and reps, and cardio by duration',
    'Build routines and keep a weekly streak',
    'Your workouts stay on this phone. No account, no cloud.',
  ];
  static const getStarted = 'Get started';
  static const lookTitle = 'Pick your look';
  static const lookIntro = 'You can change this any time in Settings.';
  static const unitsTitle = 'Set your units';
  static const unitsIntro = 'You can change these later in Settings.';
  static const unitsWeight = 'Weight';
  static const unitsWeightNote =
      'Each exercise can still switch between kg and lb on its own.';
  static const unitsDistance = 'Distance and speed';
  static const unitsWeekStart = 'Week starts on';
  static const unitsWeekStartNote = 'Your streak counts whole weeks.';
  static const monday = 'Monday';
  static const sunday = 'Sunday';
  static const continueLabel = 'Continue';
  static const startTitle = 'How do you want to start?';
  static const startIntro = 'Either way, you can change everything later.';
  static const startPresetsBody =
      'Ready-made exercises, cardio activities and routines. You pick what '
      'to add.';
  static const startEmpty = 'Start empty';
  static const startEmptyBody =
      'Create everything yourself. Presets stay available in Settings.';
  static const settingsHelp = 'Help';
  static const replayTutorial = 'Replay tutorial';
  static const replayTutorialNote =
      'Shows the setup and hints again. Kept for testing.';

  // About (sprint 5: 84, PRIV-1 to PRIV-3)
  static const settingsAbout = 'About';
  static const privacyPolicy = 'Privacy policy';
  static const opensInBrowser = 'Opens in your browser';
  static String versionLine(String version, int build) =>
      'Version $version ($build)';
  static const linkFailed = "Couldn't open the browser.";
  static const legalNotice = 'Legal notice';
  static const legalNoticeBody =
      'The legal notice is added here if one is required.';

  // Presets (sprint 4: 62, 63, 64, PRE-1 to PRE-12)
  static const loadPresets = 'Load presets';
  static const presetsIntro =
      'Tick what you want to add. Items you already have are skipped.';
  static const presetsFirstRunTitle = 'Choose presets';
  static const presetsFirstRunIntro =
      'Tick what you want to add. Routines bring the exercises they use.';
  static const neededByRoutines = 'Needed by Routines';
  static const review = 'Review';
  static const load = 'Load';
  static const presetPreviewIntro = 'This is what will be added:';
  static const previewCardioActivities = 'Cardio activities';
  static const previewSkipped = 'Skipped, already exist';
  static const presetPreviewNote =
      'Loading the same presets twice is safe. Added items behave like any '
      'other.';
  static const presetsFailed =
      'The presets could not be loaded. Nothing was '
      'added.';
  static String addItems(int n) => n == 1 ? 'Add 1 item' : 'Add $n items';
  static String presetNew(int n) => '$n new';

  static String presetPack(PresetPack p) => switch (p) {
    PresetPack.gymBasics => 'Gym basics',
    PresetPack.bodyweight => 'Bodyweight',
    PresetPack.cardioMachines => 'Cardio machines',
    PresetPack.routines => 'Routines',
  };

  /// A pack's size: "24 exercises", "6 activities", "4 routines" (62).
  static String presetPackSize(PresetPack p, int n) => switch (p) {
    PresetPack.gymBasics || PresetPack.bodyweight => exerciseCount(n),
    PresetPack.cardioMachines => n == 1 ? '1 activity' : '$n activities',
    PresetPack.routines => n == 1 ? '1 routine' : '$n routines',
  };

  /// A pack's description; the Settings picker (63) shortens Cardio
  /// machines, as drawn.
  static String presetPackAbout(PresetPack p, {required bool firstRun}) =>
      switch (p) {
        PresetPack.gymBasics =>
          'Barbell, dumbbell, cable and machine exercises, sorted into '
              'categories.',
        PresetPack.bodyweight =>
          // Q93 (PROPOSED): the pack now holds two holds (PRE-18).
          'Push-up, pull-up, plank, dead hang and more.',
        PresetPack.cardioMachines =>
          firstRun
              ? 'Treadmill, rowing machine, stairmaster, exercise bike, '
                    'elliptical, outdoor run.'
              : 'Treadmill, rowing machine, stairmaster and more.',
        PresetPack.routines => 'Push, Pull, Legs and Full body.',
      };

  /// A pack with items that exist: "24 exercises. 2 already exist." (63).
  static String presetPackExisting(PresetPack p, int total, int existing) =>
      '${presetPackSize(p, total)}. '
      '${existing == 1 ? '1 already exists' : '$existing already exist'}.';

  /// PRE-12 (proposed, not drawn): after Load.
  static String presetsAdded(PresetPlan plan) {
    final parts = [
      if (plan.exercises.isNotEmpty) exerciseCount(plan.exercises.length),
      if (plan.activities.isNotEmpty)
        plan.activities.length == 1
            ? '1 cardio activity'
            : '${plan.activities.length} cardio activities',
      if (plan.routines.isNotEmpty)
        presetPackSize(PresetPack.routines, plan.routines.length),
    ];
    return parts.isEmpty
        ? 'Nothing added: everything already exists.'
        : 'Added ${parts.join(', ')}';
  }

  // Hints (65 to 71, HINT-1 to HINT-4, H1 to H6)
  static const gotIt = 'Got it';
  static const a11yDismissHint = 'Dismiss hint';
  static const hintFirstSet =
      'Add set saves one set. Finish exercise saves the whole exercise. '
      'An unfinished exercise is kept for about 3 days.';
  static const hintDateTitle = 'Logging an old workout?';
  static const hintDateBody = 'Tap the date to change when it happened.';
  static const hintUnfinished =
      'Unfinished exercises stay here for about 3 days. Tap to continue.';
  static const hintSwipeTitle = 'Swipe to move between pages';
  static const hintSwipeBody =
      'Home, Exercises, Cardio, Routines and Tools are one swipe apart.';
  static const hintStreakTitle = 'Your first streak week';
  static const hintStreakBody =
      'Train at least once a week to keep your streak going.';

  // Backup reminder and "Last exported" (BKP-1 to BKP-7)
  static const backupHintTitle = 'Back up your data';
  static String backupHintOldTitle(int weeks) =>
      'Your last backup is ${Strings.weeks(weeks)} old';
  static const backupHintBody =
      'Your workouts stay private on this phone, with no account and no '
      'cloud copy. If the phone is lost or reset, they are gone. Export a '
      'backup in Tools > Import / Export.';
  static const openImportExport = 'Open Import / Export';
  static const lastExported = 'Last exported';
  static const neverExportedValue = 'Never';
  static const neverExported = 'Never exported';

  /// BKP-6 (PROPOSED wording): "today", "3 days ago", "3 weeks ago".
  static String exportAge(ExportAge age) => switch (age) {
    ExportToday() => 'today',
    ExportDays(:final days) => '${Strings.days(days)} ago',
    ExportWeeks(:final weeks) => '${Strings.weeks(weeks)} ago',
  };

  /// The Tools tile's subtitle (BKP-6).
  static String lastExportedTile(ExportAge? age) =>
      age == null ? neverExported : '$lastExported ${exportAge(age)}';

  /// The Import / Export row's value (BKP-7): "21 Sep 2026 · 3 weeks ago".
  static String lastExportedValue(String date, ExportAge age) =>
      '$date · ${exportAge(age)}';

  // Personal records (sprint 7, PR-5 to PR-7)
  static const newRecord = 'New record';
  static const recordHeaviestWeight = 'Heaviest weight';
  static const recordBestVolume = 'Best set volume';
  static const recordOneRepMax = 'Estimated one-rep max';
  static const recordMostReps = 'Most reps';
  static const recordLongestHold = 'Longest hold';
  static const recordStripHeaviest = 'Heaviest';
  static const recordWas = 'was';
  static const recordMark = 'RECORD';
  static const recordMarkLabel = 'Personal record';
  static String recordSubtitle(String name, String date) => '$name · $date';
  static String recordRowLabel(String kind, String value, String was) =>
      '$kind: $value, was $was. Details';
  static String recordStripLabel(String kind, String value, String date) =>
      '$kind record: $value, $date';

  // Records screen and the details sheet (sprint 7, PR-8 to PR-10)
  static const titleRecords = 'Records';
  static const searchRecords = 'Search records';
  static const recordsRanges = ['All', 'Last 30 days'];
  static const recordNew = 'NEW';
  static const recordsEmptyTitle = 'No records yet';
  static const recordsEmptyBody =
      'Finish an exercise and your bests show up here.';
  static const recordsNoMatch = 'No records match.';
  static const personalRecords = 'Personal records';
  static const oneRepMaxNote =
      'A guide worked out from your best sets of 12 reps or fewer, with a '
      'standard formula.';

  /// The value keeps together (no-break spaces) when the line wraps.
  static String recordCardLine(String kind, String value) =>
      '$kind ${value.replaceAll(' ', ' ')}';
  static String recordCardLabel(
    String name,
    String line,
    String date, {
    required bool isNew,
  }) => '$name records. $line, $date${isNew ? ', new' : ''}';
  static String recordWasValue(String was) => 'was $was';
  static String recordsSheetLabel(String name) => '$name records';
  static String recordDetailLabel(
    String kind,
    String value,
    String date,
    String was,
  ) => '$kind: $value, $date, was $was. Open in History';

  // Placeholders (removed as each phase lands)
  static const placeholderTitle = 'Coming soon';
  static const placeholderBody = 'This screen is built in a later phase.';
}
