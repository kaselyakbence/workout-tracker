import 'package:flutter/widgets.dart' show Scrollable;
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/app_drawer.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/settings/theme_preference.dart';
import 'package:workoutlog/shared/widgets/app_bottom_sheet.dart';

import '../helpers/a11y.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'home_test.dart' show s;

typedef Step = Future<void> Function(WidgetTester tester);

/// Phase V8: TalkBack on the controls sprint 5 added (the note icon, the
/// routine subtitle, the SUPPORT row, the menu switch, About), dark and
/// light, with ads allowed (no banner loaded).
void main() {
  late String benchId;

  /// Bench Press with a draft set, the second of a running two-exercise
  /// routine.
  Future<void> seed(TestRepos r) async {
    final squat = await r.exercises.create(name: 'Squat');
    benchId = (await r.exercises.create(name: 'Bench Press')).id;
    await r.entries.addDraftSet(
      exerciseId: benchId,
      set: s(8, 88),
      performedAt: at(2026, 10, 12, 16, 50),
    );
    final routine = await r.routines.create(
      name: 'Push day',
      exerciseIds: [squat.id, benchId],
    );
    await r.runs.start(
      routine.id,
      at: ZonedInstant.fromDateTime(DateTime(2026, 10, 12, 16, 50)),
    );
    await r.seeAllHints();
  }

  Future<void> expectGuidelines(WidgetTester tester) async {
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(activatableButtonGuideline));
  }

  Future<void> scrollTo(WidgetTester tester, String text) async {
    await tester.scrollUntilVisible(
      find.text(text),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  final states = <(String, String Function(), Step)>[
    (
      'Log in a run: note icon and routine subtitle',
      () => Routes.exerciseInRun(benchId),
      (t) async {
        expect(find.bySemanticsLabel(Strings.addNote), findsOneWidget);
        expect(
          find.bySemanticsLabel(RegExp('Open the routine')),
          findsOneWidget,
        );
      },
    ),
    (
      'Note sheet',
      () => Routes.exercise(benchId),
      (t) async {
        await t.tap(find.bySemanticsLabel(Strings.addNote));
        await settle(t);
        expect(find.byType(AppBottomSheet), findsOneWidget);
      },
    ),
    (
      'Settings: SUPPORT row',
      () => Routes.settings,
      (t) async => expect(find.text(Strings.supportDeveloper), findsOneWidget),
    ),
    (
      'Settings: About card',
      () => Routes.settings,
      (t) => scrollTo(t, Strings.privacyPolicy),
    ),
    (
      'Menu with the Remove ads switch',
      () => Routes.home,
      (t) async {
        await t.tap(find.bySemanticsLabel(Strings.a11yOpenMenu));
        await settle(t);
        expect(find.byType(AppDrawer), findsOneWidget);
      },
    ),
  ];

  for (final theme in [ThemePreference.dark, ThemePreference.light]) {
    for (final (name, route, step) in states) {
      testWidgets('$name meets the a11y guidelines (${theme.name})', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        final clock = FakeClock(DateTime(2026, 10, 12, 17));
        final r = TestRepos.over(openTestDb(), clock);
        await tester.runAsync(() async {
          await seed(r);
          await r.settings.setTheme(theme);
        });
        await pumpApp(tester, db: r.db, clock: clock, location: route());
        await settle(tester);
        await step(tester);
        await expectGuidelines(tester);
        handle.dispose();
      });
    }
  }

  group('control semantics (V8)', () {
    Future<void> open(WidgetTester tester, String Function() route) async {
      final clock = FakeClock(DateTime(2026, 10, 12, 17));
      final r = TestRepos.over(openTestDb(), clock);
      await tester.runAsync(() => seed(r));
      await pumpApp(tester, db: r.db, clock: clock, location: route());
      await settle(tester);
    }

    testWidgets('note icon and routine subtitle: labelled buttons with a '
        'tap action', (tester) async {
      final handle = tester.ensureSemantics();
      await open(tester, () => Routes.exerciseInRun(benchId));
      expect(
        tester.getSemantics(find.bySemanticsLabel(Strings.addNote)),
        isSemantics(isButton: true, hasTapAction: true),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel(RegExp('Open the routine'))),
        isSemantics(isButton: true, hasTapAction: true),
      );
      handle.dispose();
    });

    testWidgets('SUPPORT row and Privacy policy: buttons with a tap action', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await open(tester, () => Routes.settings);
      expect(
        tester.getSemantics(
          find.bySemanticsLabel(RegExp(Strings.supportDeveloper)),
        ),
        isSemantics(isButton: true, hasTapAction: true),
      );
      await scrollTo(tester, Strings.privacyPolicy);
      expect(
        tester.getSemantics(
          find.bySemanticsLabel(RegExp(Strings.privacyPolicy)),
        ),
        isSemantics(isButton: true, hasTapAction: true),
      );
      handle.dispose();
    });
  });
}
