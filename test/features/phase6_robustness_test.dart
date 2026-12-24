import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/shared/widgets/stepper_card.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'home_test.dart' show seedSampleWorkout;
import 'tools_test.dart' show seedBody;

/// Tools, History (all), Calendar and Weight at 360 and 412 dp, at 1.0×
/// and 1.3× text: no overflow (fidelity step 5).
void main() {
  for (final width in const [360.0, 412.0]) {
    for (final scale in const [1.0, 1.3]) {
      for (final (name, route) in [
        ('Tools', Routes.tools),
        ('History (all)', Routes.toolsHistory),
        ('Calendar', Routes.toolsCalendar),
        ('Weight', Routes.toolsWeight),
      ]) {
        testWidgets('$name at ${width.toInt()} dp, ${scale}x text', (
          tester,
        ) async {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          tester.view.physicalSize = Size(width * 3, 780 * 3);
          tester.view.devicePixelRatio = 3;
          addTearDown(tester.view.reset);
          final clock = FakeClock(DateTime(2026, 10, 12, 17));
          final r = TestRepos.over(openTestDb(), clock);
          await tester.runAsync(() async {
            await r.settings.setWeightUnit(WeightUnit.lb);
            await seedSampleWorkout(r);
            await seedBody(r);
          });
          await pumpApp(tester, db: r.db, clock: clock, location: route);
          await settle(tester);
          expect(tester.takeException(), isNull, reason: name);
          if (route != Routes.toolsWeight) return;

          // The chips can sit under the Save bar at 360 dp and 1.3x text:
          // bring each into view first, so the tap really adds the field.
          for (final chip in [
            Strings.addMeasurementChip('Waist'),
            Strings.addMeasurementChip(Strings.customMeasurement),
          ]) {
            await tester.ensureVisible(find.text(chip));
            await tester.pump();
            await tester.tap(find.text(chip));
            await tester.pump();
          }
          await settle(tester);
          expect(tester.takeException(), isNull, reason: 'custom pop-up');
          await tester.enterText(
            find.byType(TextField).at(1),
            'Left upper arm, flexed, after training',
          );
          await tester.enterText(find.byType(TextField).last, 'centimetres');
          await tester.tap(find.text(Strings.add));
          await settle(tester);
          // Waist was added (its chip is gone); four cards with the custom.
          expect(find.text(Strings.addMeasurementChip('Waist')), findsNothing);
          expect(find.byType(StepperCard), findsNWidgets(4));
          expect(tester.takeException(), isNull, reason: 'extras');
          for (final tab in [Strings.tabHistory, Strings.tabGraph]) {
            await tester.tap(find.text(tab));
            await tester.pump();
            expect(tester.takeException(), isNull, reason: tab);
          }
        });
      }
    }
  }
}
