import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/core/units.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/domain/settings/theme_preference.dart';

import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

/// Accessibility guidelines on every implemented screen, dark and light:
/// tap targets at least 44 x 44 (DESIGN_TOKENS; the iOS guideline uses 44),
/// every tap target labelled, and text contrast.
void main() {
  Future<Map<String, String>> seed(TestRepos r) async {
    final chest = await r.categories.create('Chest');
    final bench = await r.exercises.create(
      name: 'Bench Press',
      categoryId: chest.id,
    );
    await r.exercises.create(name: 'Pull-up', type: ExerciseType.repsOnly);
    final hidden = await r.exercises.create(name: 'Dips');
    await r.exercises.setHidden(hidden.id, hidden: true);
    final draft = await r.entries.addDraftSet(
      exerciseId: bench.id,
      set: SetData(
        reps: 8,
        weightKg: UnitConverter.displayToKg(88, WeightUnit.lb),
      ),
      performedAt: ZonedInstant.fromDateTime(DateTime(2026, 10, 12, 16)),
    );
    final squat = await r.exercises.create(name: 'Squat');
    final squatDraft = await r.entries.addDraftSet(
      exerciseId: squat.id,
      set: const SetData(reps: 5, weightKg: 100),
      performedAt: ZonedInstant.fromDateTime(DateTime(2026, 10, 1, 8)),
    );
    await r.entries.finishDraft(squatDraft.entry.id);
    await r.settings.setWeightUnit(WeightUnit.lb);
    return {
      'bench': bench.id,
      'draft': draft.entry.id,
      'squat': squat.id,
      'entry': squatDraft.entry.id,
    };
  }

  for (final theme in [ThemePreference.dark, ThemePreference.light]) {
    for (final (name, route, tab)
        in <(String, String Function(Map<String, String>), String?)>[
          ('Exercises', (ids) => Routes.exercises, null),
          ('Categories', (ids) => Routes.categories, null),
          ('Settings', (ids) => Routes.settings, null),
          ('Hidden items', (ids) => Routes.settingsHidden, null),
          ('Log', (ids) => Routes.exercise(ids['bench']!), null),
          ('Edit exercise', (ids) => Routes.editExercise(ids['bench']!), null),
          (
            'History',
            (ids) => Routes.exercise(ids['squat']!),
            Strings.tabHistory,
          ),
          (
            'History empty',
            (ids) => Routes.exercise(ids['bench']!),
            Strings.tabHistory,
          ),
          ('Graph', (ids) => Routes.exercise(ids['squat']!), Strings.tabGraph),
          (
            'Graph empty',
            (ids) => Routes.exercise(ids['bench']!),
            Strings.tabGraph,
          ),
          ('Edit session', (ids) => Routes.editEntry(ids['entry']!), null),
          ('Home', (ids) => Routes.home, null),
          (
            'Unfinished sheet',
            (ids) => Routes.home,
            Strings.draftBannerTitle('Bench Press'),
          ),
        ]) {
      testWidgets('$name meets tap-target, label and contrast guidelines '
          '(${theme.name})', (tester) async {
        final handle = tester.ensureSemantics();
        useTallView(tester);
        final clock = FakeClock(DateTime(2026, 10, 12, 17));
        final r = TestRepos.over(openTestDb(), clock);
        final ids = (await tester.runAsync(() async {
          final ids = await seed(r);
          await r.settings.setTheme(theme);
          return ids;
        }))!;
        await pumpApp(tester, db: r.db, clock: clock, location: route(ids));
        await settle(tester);
        if (tab != null) {
          await tester.tap(find.text(tab));
          await settle(tester);
        }

        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    }
  }

  for (final theme in [ThemePreference.dark, ThemePreference.light]) {
    testWidgets('Home first run meets tap-target, label and contrast '
        'guidelines (${theme.name})', (tester) async {
      final handle = tester.ensureSemantics();
      useTallView(tester);
      final clock = FakeClock(DateTime(2026, 10, 12, 17));
      final r = TestRepos.over(openTestDb(), clock);
      await tester.runAsync(() => r.settings.setTheme(theme));
      await pumpApp(tester, db: r.db, clock: clock, location: Routes.home);
      await settle(tester);
      expect(find.text(Strings.homeEmptyTitle), findsOneWidget);
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  }
}
