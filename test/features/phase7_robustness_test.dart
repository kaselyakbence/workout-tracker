import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/features/logging/rest_timer_controller.dart';

import '../domain/backup_test.dart' show fixture;
import '../helpers/fake_backup_files.dart';
import '../helpers/fake_clock.dart';
import '../helpers/fake_timer_notifier.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

/// The Import / Export modal (idle, preview, error) and the Log screen's
/// background-alert hint at 360 and 412 dp, at 1.0× and 1.3× text.
void main() {
  for (final width in const [360.0, 412.0]) {
    for (final scale in const [1.0, 1.3]) {
      void setSize(WidgetTester tester) {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        tester.view.physicalSize = Size(width * 3, 780 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
      }

      testWidgets('Import / Export at ${width.toInt()} dp, ${scale}x', (
        tester,
      ) async {
        setSize(tester);
        final files = FakeBackupFiles(toPick: 'not json');
        await pumpApp(tester, files: files, location: Routes.tools);
        await settle(tester);
        await tester.tap(find.text('Never exported'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'idle');
        // The dialog scrolls (the "Last exported" row, BKP-7, makes it
        // taller than a 780 dp screen at 1.3x).
        await tester.ensureVisible(find.text(Strings.chooseFile));
        await tester.pumpAndSettle();
        await tester.tap(find.text(Strings.chooseFile));
        await settle(tester);
        expect(tester.takeException(), isNull, reason: 'error');
        files.toPick = fixture();
        await tester.ensureVisible(find.text(Strings.chooseFile));
        await tester.pumpAndSettle();
        await tester.tap(find.text(Strings.chooseFile));
        await settle(tester);
        expect(find.text(Strings.importBackupTitle), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'preview');
      });

      testWidgets('timer hint at ${width.toInt()} dp, ${scale}x', (
        tester,
      ) async {
        setSize(tester);
        final clock = FakeClock(DateTime(2026, 10, 12, 17));
        final r = TestRepos.over(openTestDb(), clock);
        final ex = await db(tester, () => r.exercises.create(name: 'Squat'));
        final container = await pumpApp(
          tester,
          db: r.db,
          clock: clock,
          notifier: FakeTimerNotifier(exact: false),
          location: Routes.exercise(ex.id),
        );
        await settle(tester);
        await tester.tap(find.bySemanticsLabel(Strings.increaseReps));
        await tester.tap(find.text(Strings.addSet));
        await settle(tester);
        expect(find.text(Strings.alertsLateHint), findsOneWidget);
        expect(tester.takeException(), isNull);
        container.read(restTimerProvider.notifier).reset();
      });
    }
  }
}
