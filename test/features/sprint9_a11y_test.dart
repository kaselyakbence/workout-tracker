import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/app/theme/app_tokens.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/debug/sample_data.dart';
import 'package:workoutlog/domain/ads.dart';
import 'package:workoutlog/domain/settings/appearance.dart';
import 'package:workoutlog/shared/widgets/app_card.dart';
import 'package:workoutlog/shared/widgets/app_icon.dart';
import 'package:workoutlog/shared/widgets/confirm_dialog.dart';
import 'package:workoutlog/shared/widgets/line_chart.dart';
import 'package:workoutlog/shared/widgets/rating_stars.dart';

import '../app/theme/app_tokens_test.dart' show contrast;
import '../helpers/a11y.dart';
import '../helpers/fake_ads_gateway.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

/// TalkBack, touch targets and contrast on what sprint 9 added, in each of
/// the eight palettes, with and without ads (LOOK-8, LIGHT-6).
void main() {
  Future<void> expectGuidelines(WidgetTester tester) async {
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(activatableButtonGuideline));
  }

  /// The rating page of the sample's "Core day" (boards 170, 171), or its
  /// Finished Routine page with [finished] (172 to 174).
  Future<void> openRating(
    WidgetTester tester, {
    ThemeId theme = ThemeId.cobalt,
    ModeSetting mode = ModeSetting.dark,
    bool ads = false,
    SampleProfile? finished,
  }) async {
    final r = TestRepos.over(openTestDb(), FakeClock(coreDayNow));
    final id = await tester.runAsync(() async {
      await seedSampleProfile(r.db, finished ?? SampleProfile.coreUnrated);
      await r.settings.setThemeId(theme);
      await r.settings.setMode(mode);
      final rows = await r.db.select(r.db.routineCompletions).get();
      return rows.singleWhere((c) => c.runId != null).id;
    });
    await pumpApp(
      tester,
      db: r.db,
      clock: r.clock,
      location: finished == null
          ? Routes.rateRoutine(id!)
          : Routes.finishedRoutine(id!),
      ads: ads
          ? FakeAdsGateway(
              banners: [
                const BannerReady(heightDp: 56, creative: AdCreative.first),
              ],
            )
          : null,
    );
    await settle(tester);
  }

  for (final theme in ThemeId.values) {
    for (final mode in [ModeSetting.dark, ModeSetting.light]) {
      testWidgets('rating page, ${theme.name} ${mode.name}: guidelines, and '
          'every star has 3:1 on its card (LIGHT-6)', (tester) async {
        final semantics = tester.ensureSemantics();
        await openRating(
          tester,
          theme: theme,
          mode: mode,
          ads: mode == ModeSetting.light,
        );
        await expectGuidelines(tester);
        await tester.tap(find.byKey(const ValueKey('star4')));
        await tester.pumpAndSettle();
        await expectGuidelines(tester);

        final t = AppTokens.of(theme, dark: mode == ModeSetting.dark);
        final colours = {
          for (final icon in tester.widgetList<AppIcon>(
            find.descendant(
              of: find.byType(RatingStar),
              matching: find.byType(AppIcon),
            ),
          ))
            icon.color!,
        };
        expect(colours, {t.mark, t.muted});
        for (final c in colours) {
          expect(contrast(c, t.surface), greaterThanOrEqualTo(3));
        }
        semantics.dispose();
      });
    }
  }

  for (final theme in ThemeId.values) {
    for (final mode in [ModeSetting.dark, ModeSetting.light]) {
      testWidgets('Finished Routine page, ${theme.name} ${mode.name}: rated, '
          'editing and unrated meet the guidelines; the stars have 3:1', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        void expectStars() {
          final t = AppTokens.of(theme, dark: mode == ModeSetting.dark);
          for (final icon in tester.widgetList<AppIcon>(
            find.descendant(
              of: find.byType(RatingStar),
              matching: find.byType(AppIcon),
            ),
          )) {
            expect([t.mark, t.muted], contains(icon.color));
            expect(contrast(icon.color!, t.surface), greaterThanOrEqualTo(3));
          }
        }

        await openRating(
          tester,
          theme: theme,
          mode: mode,
          ads: mode == ModeSetting.light,
          finished: SampleProfile.coreRated,
        );
        await expectGuidelines(tester);
        expectStars();
        await tester.tap(find.bySemanticsLabel(Strings.editRating));
        await tester.pumpAndSettle();
        await expectGuidelines(tester);
        expectStars();
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
        await openRating(
          tester,
          theme: theme,
          mode: mode,
          ads: mode == ModeSetting.light,
          finished: SampleProfile.coreUnrated,
        );
        await expectGuidelines(tester);
        expectStars();
        semantics.dispose();
      });
    }
  }

  testWidgets('Finished Routine page for TalkBack: the unrated stars are five '
      '48 dp targets; a card is one button', (tester) async {
    final semantics = tester.ensureSemantics();
    await openRating(tester, finished: SampleProfile.coreUnrated);
    for (var n = 1; n <= 5; n++) {
      expect(
        tester.getSize(find.bySemanticsLabel(Strings.stars(n))),
        const Size(48, 48),
      );
    }
    expect(
      tester.getSemantics(find.text('Landmine 180')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    semantics.dispose();
  });

  for (final finished in [null, SampleProfile.coreRated]) {
    testWidgets('the note is one labelled edit box, apart from the card\'s '
        'label (${finished == null ? 'rating page' : 'editor'})', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await openRating(tester, finished: finished);
      if (finished != null) {
        await tester.tap(find.bySemanticsLabel(Strings.editRating));
        await tester.pumpAndSettle();
      }
      final notes = find.bySemanticsLabel(RegExp('^${Strings.notes}'));
      expect(notes, findsOneWidget);
      expect(
        tester.getSemantics(notes),
        isSemantics(isTextField: true, hasTapAction: true),
      );
      expect(
        tester.getSemantics(notes).rect.size,
        tester.getSize(find.byType(TextField)),
      );
      expect(
        find.bySemanticsLabel(
          finished == null ? Strings.howWasIt : Strings.yourRating,
        ),
        findsOneWidget,
      );
      semantics.dispose();
    });
  }

  // Z4: the running items of the three lists and the ordered run page.
  for (final theme in ThemeId.values) {
    for (final mode in [ModeSetting.dark, ModeSetting.light]) {
      testWidgets('running items and the run order, ${theme.name} '
          '${mode.name}: guidelines; the border has 3:1, its text 4.5:1 '
          '(LIGHT-6)', (tester) async {
        final semantics = tester.ensureSemantics();
        final t = AppTokens.of(theme, dark: mode == ModeSetting.dark);
        for (final (profile, route, line) in [
          (
            SampleProfile.runningItems,
            Routes.exercises,
            Strings.inProgressSets(2),
          ),
          (
            SampleProfile.runningItems,
            Routes.cardio,
            Strings.inProgressDuration('12:30'),
          ),
          (SampleProfile.runOrderLater, Routes.routineRun, null),
        ]) {
          final r = TestRepos.over(
            openTestDb(),
            FakeClock(profileNow(profile)),
          );
          await tester.runAsync(() async {
            await seedSampleProfile(r.db, profile);
            await r.settings.setThemeId(theme);
            await r.settings.setMode(mode);
          });
          await pumpApp(tester, db: r.db, clock: r.clock, location: route);
          await settle(tester);
          await expectGuidelines(tester);
          if (line != null) {
            final card = find.ancestor(
              of: find.text(line),
              matching: find.byType(AppCard),
            );
            expect(tester.widget<AppCard>(card).borderColor, t.mark);
            expect(
              tester.widget<Text>(find.text(line)).style!.color,
              t.primaryText,
            );
            // The row keeps its height: the outline is inside it.
            expect(
              tester.widget<AppCard>(card).minHeight,
              AppSize.rowMinHeight,
            );
            expect(
              tester.getSemantics(find.text(line)),
              isSemantics(hasTapAction: true),
            );
          }
          await tester.pumpWidget(const SizedBox());
          await tester.pump();
        }
        expect(contrast(t.mark, t.surface), greaterThanOrEqualTo(3));
        expect(contrast(t.primaryText, t.surface), greaterThanOrEqualTo(4.5));
        semantics.dispose();
      });
    }
  }

  testWidgets('five whole 48 dp stars on a 320 dp phone', (tester) async {
    tester.view.physicalSize = const Size(960, 1704);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await openRating(tester);
    expect(tester.takeException(), isNull);
    final card = tester.getRect(find.byType(RatingInput));
    for (var n = 1; n <= 5; n++) {
      final star = tester.getRect(
        find.ancestor(
          of: find.byKey(ValueKey('star$n')),
          matching: find.byType(InkResponse),
        ),
      );
      expect(star.size, const Size(48, 48));
      expect(star.left, greaterThanOrEqualTo(card.left));
      expect(star.right, lessThanOrEqualTo(card.right));
    }
  });

  testWidgets('the stars for TalkBack: a Rating group of five radio buttons, '
      '48 dp each, that a double tap sets and clears', (tester) async {
    final semantics = tester.ensureSemantics();
    await openRating(tester);
    expect(find.bySemanticsLabel(Strings.rating), findsOneWidget);
    Finder star(int n) => find.bySemanticsLabel(Strings.stars(n));
    for (var n = 1; n <= 5; n++) {
      expect(tester.getSize(star(n)), const Size(48, 48));
      expect(
        tester.getSemantics(star(n)),
        isSemantics(
          label: n == 1 ? '1 star' : '$n stars',
          hasCheckedState: true,
          isChecked: false,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
        ),
      );
    }
    void activate(int n) => tester.semantics.performAction(
      find.semantics.byLabel(Strings.stars(n)),
      SemanticsAction.tap,
    );
    activate(3);
    await tester.pumpAndSettle();
    expect(tester.getSemantics(star(3)), isSemantics(isChecked: true));
    expect(tester.getSemantics(star(4)), isSemantics(isChecked: false));
    expect(find.text(Strings.save), findsOneWidget);
    activate(3);
    await tester.pumpAndSettle();
    expect(find.text(Strings.save), findsNothing);
    semantics.dispose();
  });

  for (final theme in ThemeId.values) {
    for (final mode in [ModeSetting.dark, ModeSetting.light]) {
      Future<void> openPage(
        WidgetTester tester,
        SampleProfile profile,
        String location,
      ) async {
        final r = TestRepos.over(openTestDb(), FakeClock(profileNow(profile)));
        await tester.runAsync(() async {
          await seedSampleProfile(r.db, profile);
          await r.settings.setThemeId(theme);
          await r.settings.setMode(mode);
        });
        await pumpApp(tester, db: r.db, clock: r.clock, location: location);
        await settle(tester);
      }

      final t = AppTokens.of(theme, dark: mode == ModeSetting.dark);

      testWidgets('Weight cards and the pop-up, ${theme.name} ${mode.name}: '
          'guidelines, "Last" in primaryText', (tester) async {
        final semantics = tester.ensureSemantics();
        await openPage(tester, SampleProfile.weightCustom, Routes.toolsWeight);
        await expectGuidelines(tester);
        final last = find.textContaining(RegExp('^Last '));
        expect(tester.widget<Text>(last.first).style!.color, t.primaryText);
        await reveal(
          tester,
          find.text(Strings.addMeasurementChip(Strings.customMeasurement)),
        );
        await tester.tap(
          find.text(Strings.addMeasurementChip(Strings.customMeasurement)),
        );
        await settle(tester);
        final fields = find.descendant(
          of: find.byType(AppDialog),
          matching: find.byType(TextField),
        );
        await tester.enterText(fields.at(0), 'Biceps');
        await tester.enterText(fields.at(1), 'cm');
        await settle(tester);
        await expectGuidelines(tester);
        semantics.dispose();
      });

      testWidgets('Weight graph, ${theme.name} ${mode.name}: guidelines with '
          'a tapped point and in 1Y, the range in onTrack', (tester) async {
        final semantics = tester.ensureSemantics();
        await openPage(tester, SampleProfile.weightGraph, Routes.toolsWeight);
        await tester.tap(find.text(Strings.tabGraph));
        await tester.pumpAndSettle();
        expect(tester.widget<Text>(find.text('3M')).style!.color, t.onTrack);
        await tester.tap(find.byType(LineChart));
        await tester.pumpAndSettle();
        expect(
          tester.widget<LineChart>(find.byType(LineChart)).mark,
          isNotNull,
        );
        await expectGuidelines(tester);
        await tester.tap(find.text('1Y'));
        await tester.pumpAndSettle();
        await expectGuidelines(tester);
        semantics.dispose();
      });

      testWidgets('Statistics with the switch, ${theme.name} ${mode.name}: '
          'guidelines (FIX-59)', (tester) async {
        final semantics = tester.ensureSemantics();
        useTallView(tester);
        await openPage(
          tester,
          SampleProfile.statisticsSwitch,
          Routes.toolsStatistics,
        );
        await expectGuidelines(tester);
        await tester.tap(find.text(Strings.rankCategories));
        await settle(tester);
        await expectGuidelines(tester);
        semantics.dispose();
      });
    }
  }
}
