import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/app.dart';
import 'package:workoutlog/app/providers.dart';

import 'fake_clock.dart';

/// Pumps the full app with test overrides and returns its provider
/// container, so tests can read or change state directly.
Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  FakeClock? clock,
}) async {
  final container = ProviderContainer(
    overrides: [
      clockProvider.overrideWithValue(
        clock ?? FakeClock(DateTime(2026, 10, 12, 17)),
      ),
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
