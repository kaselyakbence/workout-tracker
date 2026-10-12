import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/models/models.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'history_test.dart' show finished, lb;

/// History, Graph and Edit session at 360 and 412 dp, at 1.0× and 1.3×
/// text: no overflow or layout errors (fidelity protocol step 5).
void main() {
  for (final width in const [360.0, 412.0]) {
    for (final scale in const [1.0, 1.3]) {
      testWidgets('History, Graph and Edit session at ${width.toInt()} dp, '
          '${scale}x text', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        tester.view.physicalSize = Size(width * 3, 780 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final clock = FakeClock(DateTime(2026, 10, 12, 17));
        final r = TestRepos.over(openTestDb(), clock);
        final ids = (await tester.runAsync(() async {
          await r.settings.setWeightUnit(WeightUnit.lb);
          final ex = await r.exercises.create(
            name: 'Incline Dumbbell Press Machine',
          );
          String? entry;
          for (var i = 0; i < 12; i++) {
            entry = await finished(r, ex, at(2026, 9, 1 + i * 2, 8), [
              SetData(reps: 12, weightKg: lb(1234.56 + i)),
              SetData(reps: 10, weightKg: lb(9999)),
            ]);
          }
          return (ex: ex.id, entry: entry!);
        }))!;
        await pumpApp(
          tester,
          db: r.db,
          clock: clock,
          location: Routes.exercise(ids.ex),
        );
        await settle(tester);
        for (final tab in [Strings.tabHistory, Strings.tabGraph]) {
          await tester.tap(find.text(tab));
          await settle(tester);
          expect(tester.takeException(), isNull, reason: tab);
        }
        // Volume labels are the widest (e.g. 200,000).
        await tester.tap(find.text('Volume'));
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'volume');

        await tester.tap(find.text(Strings.tabHistory));
        await settle(tester);
        await tester.tap(find.bySemanticsLabel(Strings.editSession).first);
        await settle(tester);
        expect(find.text(Strings.titleEditSession), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'edit session');
      });
    }
  }
}
