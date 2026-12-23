import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/app/theme/app_tokens.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/debug/sample_data.dart';
import 'package:workoutlog/domain/ads.dart';
import 'package:workoutlog/domain/settings/appearance.dart';
import 'package:workoutlog/shared/widgets/app_icon.dart';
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

  /// The rating page of the sample's "Core day" (boards 170, 171).
  Future<void> openRating(
    WidgetTester tester, {
    ThemeId theme = ThemeId.cobalt,
    ModeSetting mode = ModeSetting.dark,
    bool ads = false,
  }) async {
    final r = TestRepos.over(openTestDb(), FakeClock(coreDayNow));
    final id = await tester.runAsync(() async {
      await seedSampleProfile(r.db, SampleProfile.coreUnrated);
      await r.settings.setThemeId(theme);
      await r.settings.setMode(mode);
      final rows = await r.db.select(r.db.routineCompletions).get();
      return rows.singleWhere((c) => c.runId != null).id;
    });
    await pumpApp(
      tester,
      db: r.db,
      clock: r.clock,
      location: Routes.rateRoutine(id!),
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
}
