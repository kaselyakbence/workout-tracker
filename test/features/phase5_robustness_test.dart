import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/units.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'history_test.dart' show finished;
import 'home_test.dart' show s, seedDraft, seedSampleWorkout;

/// Home (summary with banner, first run) and the Unfinished sheet at 360
/// and 412 dp, at 1.0× and 1.3× text: no overflow (fidelity step 5).
void main() {
  for (final width in const [360.0, 412.0]) {
    for (final scale in const [1.0, 1.3]) {
      final label = '${width.toInt()} dp, ${scale}x text';

      testWidgets('Home and Unfinished sheet at $label', (tester) async {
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
          // A long name and a large total stress the tiles and the header.
          final big = await r.exercises.create(
            name: 'Incline Dumbbell Press Machine Extra Long',
          );
          await finished(r, big, at(2026, 10, 12, 8, 40, 120), [
            for (var i = 0; i < 10; i++) s(12, 9999),
          ]);
          await seedDraft(r, DateTime(2026, 10, 11, 17), name: 'Pec Deck Fly');
          await seedDraft(r, DateTime(2026, 10, 12, 9));
        });
        await pumpApp(tester, db: r.db, clock: clock, location: Routes.home);
        await settle(tester);
        expect(tester.takeException(), isNull, reason: 'home');
        expect(find.text(Strings.youLastWorkedOut), findsOneWidget);
        await tester.tap(find.text(Strings.draftBannerTitle('Pec Deck Fly')));
        await tester.pumpAndSettle();
        expect(find.text(Strings.saveAsFinished), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'sheet');
      });

      testWidgets('Home first run at $label', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        tester.view.physicalSize = Size(width * 3, 780 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final clock = FakeClock(DateTime(2026, 10, 12, 17));
        final r = TestRepos.over(openTestDb(), clock);
        await tester.runAsync(() => seedDraft(r, DateTime(2026, 10, 12, 9)));
        await pumpApp(tester, db: r.db, clock: clock, location: Routes.home);
        await settle(tester);
        expect(find.text(Strings.homeEmptyTitle), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
