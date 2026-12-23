import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/strings.dart';
import '../core/time.dart';
import '../features/cardio/cardio_detail_screen.dart';
import '../features/cardio/cardio_screen.dart';
import '../features/cardio/edit_cardio_screen.dart';
import '../features/exercises/edit_exercise_screen.dart';
import '../features/exercises/exercise_detail_screen.dart';
import '../features/exercises/exercises_screen.dart';
import '../features/first_run/look_screen.dart';
import '../features/first_run/start_screen.dart';
import '../features/first_run/units_screen.dart';
import '../features/first_run/welcome_screen.dart';
import '../features/history/edit_session_screen.dart';
import '../features/history/history_focus.dart';
import '../features/hold/stopwatch_screen.dart';
import '../features/home/home_screen.dart';
import '../features/presets/preset_packs_screen.dart';
import '../features/records/records_screen.dart';
import '../features/routines/edit_routine_screen.dart';
import '../features/routines/finished_routine_screen.dart';
import '../features/routines/rate_routine_screen.dart';
import '../features/routines/routine_screen.dart';
import '../features/routines/routines_screen.dart';
import '../features/routines/run_screen.dart';
import '../features/routines/superset_log_screen.dart';
import '../features/settings/hidden_items_screen.dart';
import '../features/settings/legal_notice_screen.dart';
import '../features/settings/settings_categories_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/tools/calendar/calendar_screen.dart';
import '../features/tools/history_all/history_all_screen.dart';
import '../features/tools/statistics/statistics_screen.dart';
import '../features/tools/tools_screen.dart';
import '../features/tools/weight/edit_measurement_screen.dart';
import '../features/tools/weight/weight_screen.dart';
import 'ads/banner_slot.dart';
import 'ads/sample_rewarded_ad.dart';
import 'gestures/main_pager.dart';
import 'gestures/page_type.dart';
import 'routes.dart';

/// The app router.
///
/// Sprint 3 (NAV-11): the main pages (drawer destinations) are top-level
/// routes that all show one [MainPager], so `context.go('/exercises')`
/// moves the pager and system back on a main page returns to Home. Detail
/// screens are nested under their main page and opened with
/// `context.push`. Every route declares its [PageType] (NAV-17).
/// (React analogy: nested `<Route>`s, where the URL path decides the page
/// stack.)
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: appRoutes,
    initialLocation: ref.watch(initialLocationProvider),
    // Always start where the app says, never at an OS-supplied deep link.
    overridePlatformDefaultLocation: true,
    // Tells the banner slot which surface is above it (ADS-6).
    observers: [ref.watch(bannerSurfacesProvider)],
  );
  ref.onDispose(router.dispose);
  return router;
});

/// Where the app opens. Home in production; the debug entry point
/// overrides it to jump straight to a screen for screenshots.
final initialLocationProvider = Provider<String>((ref) => Routes.home);

/// The swipe pages in drawer order (NAV-19): Home, Exercises, Cardio,
/// Routines, Tools. Settings is opened from the menu only (NAV-26).
final List<MainPage> mainPages = [
  (
    route: Routes.home,
    title: Strings.navHome,
    addLabel: null,
    build: () => const HomeScreen(),
  ),
  (
    route: Routes.exercises,
    title: Strings.navExercises,
    addLabel: Strings.newExercise,
    build: () => const ExercisesScreen(),
  ),
  (
    route: Routes.cardio,
    title: Strings.navCardio,
    addLabel: Strings.newCardioActivity,
    build: () => const CardioScreen(),
  ),
  (
    route: Routes.routines,
    title: Strings.navRoutines,
    addLabel: Strings.newRoutine,
    build: () => const RoutinesScreen(),
  ),
  (
    route: Routes.tools,
    title: Strings.navTools,
    addLabel: null,
    build: () => const ToolsScreen(),
  ),
];

/// The one navigator page every main route shows. The shared key makes
/// the navigator update it in place instead of replacing it.
const _mainPagerKey = ValueKey('main-pager');

AppRoute _main(String path, {List<RouteBase> routes = const []}) =>
    AppRoute.main(
      path: path,
      pageBuilder: (_, _) => NoTransitionPage<void>(
        key: _mainPagerKey,
        child: MainPager(
          pages: mainPages,
          index: mainPages.indexWhere((p) => p.route == path),
        ),
      ),
      routes: routes,
    );

final appRoutes = <RouteBase>[
  _main(
    Routes.home,
    routes: [
      AppRoute(
        path: 'entries/:id/edit',
        type: PageType.detail,
        builder: (_, s) => EditSessionScreen(entryId: s.pathParameters['id']!),
      ),
      // Pushed from Home and the Calendar, so Back returns there (RATE-7).
      AppRoute(
        path: 'finished/:id',
        type: PageType.detail,
        builder: (_, s) =>
            FinishedRoutineScreen(completionId: s.pathParameters['id']!),
      ),
      // Under Home, so Back (= Skip) from the rating page lands there
      // (RATE-4).
      AppRoute(
        path: 'finished/:id/rate',
        type: PageType.detail,
        builder: (_, s) =>
            RateRoutineScreen(completionId: s.pathParameters['id']!),
      ),
    ],
  ),
  _main(
    Routes.exercises,
    routes: [
      AppRoute(
        path: ':id',
        type: PageType.tabbed,
        builder: (_, s) => ExerciseDetailScreen(
          exerciseId: s.pathParameters['id']!,
          fromRun: s.uri.queryParameters['run'] == '1',
          historyFocus: HistoryFocus.fromQuery(s.uri.queryParameters),
          openHistory: s.uri.queryParameters['tab'] == 'history',
        ),
        routes: [
          AppRoute(
            path: 'edit',
            type: PageType.detail,
            builder: (_, s) =>
                EditExerciseScreen(exerciseId: s.pathParameters['id']!),
          ),
        ],
      ),
    ],
  ),
  _main(
    Routes.cardio,
    routes: [
      AppRoute(
        path: ':id',
        type: PageType.tabbed,
        builder: (_, s) =>
            CardioDetailScreen(exerciseId: s.pathParameters['id']!),
        routes: [
          AppRoute(
            path: 'edit',
            type: PageType.detail,
            builder: (_, s) =>
                EditCardioScreen(exerciseId: s.pathParameters['id']!),
          ),
        ],
      ),
    ],
  ),
  _main(
    Routes.routines,
    routes: [
      AppRoute(
        path: 'new',
        type: PageType.detail,
        builder: (_, _) => const EditRoutineScreen(),
      ),
      AppRoute(
        path: 'run',
        type: PageType.detail,
        builder: (_, _) => const RunScreen(),
        routes: [
          // SSET-4: the combined Log of a superset (no tabs: a detail page).
          AppRoute(
            path: 'superset',
            type: PageType.detail,
            builder: (_, s) => SupersetLogScreen(
              exerciseIds: [
                for (final id in (s.uri.queryParameters['ids'] ?? '').split(
                  ',',
                ))
                  if (id.isNotEmpty) id,
              ],
              at: s.uri.queryParameters['at'],
            ),
          ),
        ],
      ),
      AppRoute(
        path: ':id',
        type: PageType.detail,
        builder: (_, s) => RoutineScreen(routineId: s.pathParameters['id']!),
        routes: [
          AppRoute(
            path: 'edit',
            type: PageType.detail,
            builder: (_, s) =>
                EditRoutineScreen(routineId: s.pathParameters['id']!),
          ),
        ],
      ),
    ],
  ),
  _main(
    Routes.tools,
    routes: [
      AppRoute(
        path: 'history',
        type: PageType.period,
        builder: (_, s) => HistoryAllScreen(
          from: LocalDate.tryParse(s.uri.queryParameters['from']),
          to: LocalDate.tryParse(s.uri.queryParameters['to']),
        ),
      ),
      AppRoute(
        path: 'calendar',
        type: PageType.period,
        builder: (_, _) => const CalendarScreen(),
      ),
      AppRoute(
        path: 'statistics',
        type: PageType.period,
        builder: (_, _) => const StatisticsScreen(),
      ),
      AppRoute(
        path: 'records',
        type: PageType.detail,
        builder: (_, _) => const RecordsScreen(),
      ),
      AppRoute(
        path: 'weight',
        type: PageType.tabbed,
        builder: (_, _) => const WeightScreen(),
        routes: [
          AppRoute(
            path: ':id/edit',
            type: PageType.detail,
            builder: (_, s) =>
                EditMeasurementScreen(id: s.pathParameters['id']!),
          ),
        ],
      ),
    ],
  ),
  // Sprint 4: the pack picker (PRE-10, PRE-11).
  AppRoute(
    path: Routes.loadPresets,
    type: PageType.detail,
    builder: (_, _) => const PresetPacksScreen(),
  ),
  // The first-run flow (RUN-1): separate routes, each step pushed on the
  // last, so Back walks back through the steps and system Back on Welcome
  // leaves the app (first run) or returns to Settings (replay, RUN-8).
  AppRoute(
    path: Routes.firstRun,
    type: PageType.detail,
    builder: (_, _) => const WelcomeScreen(),
  ),
  AppRoute(
    path: Routes.firstRunLook,
    type: PageType.detail,
    builder: (_, _) => const LookScreen(),
  ),
  AppRoute(
    path: Routes.firstRunUnits,
    type: PageType.detail,
    builder: (_, _) => const UnitsScreen(),
  ),
  AppRoute(
    path: Routes.firstRunStart,
    type: PageType.detail,
    builder: (_, _) => const StartScreen(),
  ),
  AppRoute(
    path: Routes.firstRunPresets,
    type: PageType.detail,
    builder: (_, _) => const PresetPacksScreen(firstRun: true),
  ),
  // The mock's full-screen sample ad (SUP-2): X, edge swipe and Back
  // close it early.
  AppRoute(
    path: Routes.sampleAd,
    type: PageType.detail,
    builder: (_, _) => const SampleRewardedAdScreen(),
  ),
  // TIME-6 (sprint 8): pushed over the Log; no banner (BannerPlacement).
  AppRoute(
    path: Routes.stopwatch,
    type: PageType.detail,
    builder: (_, _) => const StopwatchScreen(),
  ),
  // A sub-screen since sprint 4 (NAV-19, NAV-20, NAV-26): the drawer
  // pushes it over the pager, its back arrow returns there.
  AppRoute(
    path: Routes.settings,
    type: PageType.detail,
    builder: (_, _) => const SettingsScreen(),
    routes: [
      AppRoute(
        path: 'hidden',
        type: PageType.detail,
        builder: (_, _) => const HiddenItemsScreen(),
      ),
      AppRoute(
        path: 'categories',
        type: PageType.detail,
        builder: (_, _) => const SettingsCategoriesScreen(),
      ),
      AppRoute(
        path: 'legal',
        type: PageType.detail,
        builder: (_, _) => const LegalNoticeScreen(),
      ),
    ],
  ),
];
