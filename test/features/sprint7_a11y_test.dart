import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/settings/appearance.dart';
import 'package:workoutlog/features/records/record_details_sheet.dart';

import '../helpers/a11y.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'history_test.dart' show finished;

typedef Step = Future<void> Function(WidgetTester tester);

/// Phase X5: TalkBack, targets and contrast on what sprint 7 added so far
/// (the Records tile, the Records screen with its chips, cards and NEW
/// tag, the details sheet), in each of the eight palettes.
void main() {
  Future<void> expectGuidelines(WidgetTester tester) async {
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(activatableButtonGuideline));
  }

  SetData kg(int reps, double w) => SetData(reps: reps, weightKg: w);

  Future<void> open(
    WidgetTester tester,
    String route, {
    required ThemeId theme,
    required ModeSetting mode,
  }) async {
    final clock = FakeClock(DateTime(2026, 10, 12, 17));
    final r = TestRepos.over(openTestDb(), clock);
    await tester.runAsync(() async {
      await r.settings.setThemeId(theme);
      await r.settings.setMode(mode);
      await r.settings.setWeightUnit(WeightUnit.kg);
      await r.seeAllHints();
      final bench = await r.exercises.create(name: 'Bench Press');
      await finished(r, bench, at(2026, 9, 27, 16), [kg(8, 60)]);
      await finished(r, bench, at(2026, 10, 11, 16), [kg(8, 62.5)]);
      final squat = await r.exercises.create(name: 'Squat');
      await finished(r, squat, at(2026, 9, 1, 16), [kg(5, 95)]);
      await finished(r, squat, at(2026, 9, 22, 16), [kg(5, 100)]);
    });
    await pumpApp(tester, db: r.db, clock: clock, location: route);
    await settle(tester);
  }

  final states = <(String, String, Step)>[
    ('Tools with Records', Routes.tools, (t) async {}),
    ('Records screen', Routes.toolsRecords, (t) async {}),
    (
      'Records details sheet',
      Routes.toolsRecords,
      (t) async {
        await t.tap(find.text('Bench Press'));
        await settle(t);
        expect(find.byType(RecordDetailsSheet), findsOneWidget);
      },
    ),
  ];

  for (final theme in ThemeId.values) {
    for (final mode in [ModeSetting.dark, ModeSetting.light]) {
      final look = '${theme.name} ${mode.name}';
      for (final (name, route, step) in states) {
        testWidgets('$name meets the a11y guidelines ($look)', (tester) async {
          final handle = tester.ensureSemantics();
          await open(tester, route, theme: theme, mode: mode);
          await step(tester);
          await expectGuidelines(tester);
          handle.dispose();
        });
      }
    }
  }

  testWidgets('a Records card is one button with its name, line and date', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await open(
      tester,
      Routes.toolsRecords,
      theme: ThemeId.cobalt,
      mode: ModeSetting.dark,
    );
    expect(
      find.bySemanticsLabel(
        Strings.recordCardLabel(
          'Bench Press',
          Strings.recordCardLine('Heaviest', '62.5 kg × 8'),
          '11 Oct',
          isNew: true,
        ),
      ),
      findsOneWidget,
    );
    handle.dispose();
  });
}
