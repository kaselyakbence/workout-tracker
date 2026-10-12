import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/app.dart';
import 'package:workoutlog/app/providers.dart';
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/data/providers.dart';

import 'fake_clock.dart';
import 'test_db.dart';

/// Pumps the full app over an in-memory database and a fake clock, and
/// returns its provider container so tests can read or change state.
Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  FakeClock? clock,
  AppDatabase? db,
}) async {
  final database = db ?? openTestDb();
  final container = ProviderContainer(
    overrides: [
      clockProvider.overrideWithValue(
        clock ?? FakeClock(DateTime(2026, 10, 12, 17)),
      ),
      appDatabaseProvider.overrideWithValue(database),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const WorkoutLogApp(),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}
