import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/time.dart';
import '../features/exercises/edit_exercise_screen.dart';
import '../features/exercises/exercise_detail_screen.dart';
import '../features/exercises/exercises_screen.dart';
import '../features/history/edit_session_screen.dart';
import '../features/home/home_screen.dart';
import '../features/routines/edit_routine_screen.dart';
import '../features/routines/routine_screen.dart';
import '../features/routines/routines_screen.dart';
import '../features/routines/run_screen.dart';
import '../features/settings/hidden_items_screen.dart';
import '../features/settings/settings_categories_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/tools/calendar/calendar_screen.dart';
import '../features/tools/history_all/history_all_screen.dart';
import '../features/tools/tools_screen.dart';
import '../features/tools/weight/edit_measurement_screen.dart';
import '../features/tools/weight/weight_screen.dart';
import 'routes.dart';

/// The app router.
///
/// Every route is nested under Home, so `context.go('/exercises')` builds
/// the stack [Home, Exercises] and Android back returns to Home, as drawer
/// apps usually do. Detail screens are nested under their parent and opened
/// with `context.push`. (React analogy: nested `<Route>`s, where the
/// URL path decides the page stack.)
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: appRoutes,
    initialLocation: ref.watch(initialLocationProvider),
    // Always start where the app says, never at an OS-supplied deep link.
    overridePlatformDefaultLocation: true,
  );
  ref.onDispose(router.dispose);
  return router;
});

/// Where the app opens. Home in production; the debug entry point
/// overrides it to jump straight to a screen for screenshots.
final initialLocationProvider = Provider<String>((ref) => Routes.home);

final appRoutes = <RouteBase>[
  GoRoute(
    path: Routes.home,
    builder: (_, _) => const HomeScreen(),
    routes: [
      GoRoute(
        path: 'exercises',
        builder: (_, _) => const ExercisesScreen(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (_, s) => ExerciseDetailScreen(
              exerciseId: s.pathParameters['id']!,
              fromRun: s.uri.queryParameters['run'] == '1',
            ),
            routes: [
              GoRoute(
                path: 'edit',
                builder: (_, s) =>
                    EditExerciseScreen(exerciseId: s.pathParameters['id']!),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: 'routines',
        builder: (_, _) => const RoutinesScreen(),
        routes: [
          GoRoute(path: 'new', builder: (_, _) => const EditRoutineScreen()),
          GoRoute(path: 'run', builder: (_, _) => const RunScreen()),
          GoRoute(
            path: ':id',
            builder: (_, s) =>
                RoutineScreen(routineId: s.pathParameters['id']!),
            routes: [
              GoRoute(
                path: 'edit',
                builder: (_, s) =>
                    EditRoutineScreen(routineId: s.pathParameters['id']!),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: 'tools',
        builder: (_, _) => const ToolsScreen(),
        routes: [
          GoRoute(
            path: 'history',
            builder: (_, s) => HistoryAllScreen(
              from: LocalDate.tryParse(s.uri.queryParameters['from']),
              to: LocalDate.tryParse(s.uri.queryParameters['to']),
            ),
          ),
          GoRoute(path: 'calendar', builder: (_, _) => const CalendarScreen()),
          GoRoute(
            path: 'weight',
            builder: (_, _) => const WeightScreen(),
            routes: [
              GoRoute(
                path: ':id/edit',
                builder: (_, s) =>
                    EditMeasurementScreen(id: s.pathParameters['id']!),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: 'settings',
        builder: (_, _) => const SettingsScreen(),
        routes: [
          GoRoute(path: 'hidden', builder: (_, _) => const HiddenItemsScreen()),
          GoRoute(
            path: 'categories',
            builder: (_, _) => const SettingsCategoriesScreen(),
          ),
        ],
      ),
      GoRoute(
        path: 'entries/:id/edit',
        builder: (_, s) => EditSessionScreen(entryId: s.pathParameters['id']!),
      ),
    ],
  ),
];
