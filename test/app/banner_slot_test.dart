import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/ads/banner_placement.dart';
import 'package:workoutlog/app/ads/banner_slot.dart';
import 'package:workoutlog/app/app_drawer.dart';
import 'package:workoutlog/app/providers.dart';
import 'package:workoutlog/app/router.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/app/theme/app_theme.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/domain/ads.dart';
import 'package:workoutlog/shared/widgets/app_bottom_sheet.dart';
import 'package:workoutlog/shared/widgets/app_fab.dart';

import '../helpers/categories.dart';
import '../helpers/fake_ads_gateway.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

/// ADS-6 to ADS-12 (boards 75, 76, 79, 80, 85): the banner slot below the
/// navigator.
void main() {
  const height = 844.0;
  const inset = 48.0;

  FakeAdsGateway filled([int heightDp = 56]) => FakeAdsGateway(
    banners: [BannerReady(heightDp: heightDp, creative: AdCreative.first)],
  );

  void phone(WidgetTester tester, {double bottom = inset}) {
    tester.view.physicalSize = const Size(390 * 3, height * 3);
    tester.view.devicePixelRatio = 3;
    final padding = FakeViewPadding(top: 24 * 3, bottom: bottom * 3);
    tester.view.padding = padding;
    tester.view.viewPadding = padding;
    addTearDown(tester.view.reset);
  }

  final separator = find.byKey(const ValueKey('bannerSeparator'));
  final banner = find.byKey(const ValueKey('fakeBanner'));
  final line = find.byKey(const ValueKey('bannerLine'));

  Color separatorColour(WidgetTester tester) =>
      tester.widget<Container>(separator).color!;

  late String benchId;

  Future<TestRepos> withExercise(WidgetTester tester) async {
    final r = TestRepos.over(openTestDb(), FakeClock(DateTime(2026, 10, 12)));
    await tester.runAsync(() async {
      benchId = (await r.exercises.create(name: 'Bench Press')).id;
      await r.seeAllHints();
    });
    return r;
  }

  testWidgets('the slot: an empty 24 dp gap, then the ad flush with the '
      'bottom edge above the system inset (ADS-5, ADS-6, FIX-41)', (
    tester,
  ) async {
    phone(tester);
    final handle = tester.ensureSemantics();
    final ads = filled();
    await pumpApp(tester, ads: ads);
    expect(ads.bannerRequests, 1, reason: 'requested at start (ADS-7)');
    expect(find.text('SAMPLE AD'), findsNothing, reason: 'FIX-41a');
    expect(line, findsNothing, reason: 'no line outside the logging screens');
    final row = tester.getRect(separator);
    final ad = tester.getRect(banner);
    expect(row.height, 24);
    expect(row.bottom, ad.top);
    expect((ad.height, ad.bottom, ad.width), (56, height - inset, 390));
    final context = tester.element(separator);
    expect(separatorColour(tester), context.tokens.bg, reason: 'page surface');
    expect(find.bySemanticsLabel(Strings.sampleAdSlot), findsOneWidget);
    handle.dispose();
  });

  testWidgets('no ad: no slot and no blank strip; a retry waits 30 s and a '
      'screen change (ADS-4, ADS-7)', (tester) async {
    phone(tester);
    final clock = FakeClock(DateTime(2026, 10, 12, 17));
    final ads = FakeAdsGateway(
      banners: [
        const BannerNoFill(),
        const BannerReady(heightDp: 50, creative: AdCreative.second),
      ],
    );
    await pumpApp(tester, ads: ads, clock: clock);
    expect(separator, findsNothing);

    await tester.tap(find.bySemanticsLabel(Strings.a11yOpenMenu));
    await settle(tester);
    await tester.tap(find.text(Strings.navSettings).last);
    await settle(tester);
    expect(ads.bannerRequests, 1, reason: 'within 30 s of the no-fill');

    clock.advance(const Duration(seconds: 31));
    await tester.tap(find.bySemanticsLabel(Strings.a11yBack));
    await settle(tester);
    expect(ads.bannerRequests, 2);
    expect(tester.getRect(banner).height, 50);
  });

  testWidgets('kept for the session: no request once an ad has loaded', (
    tester,
  ) async {
    final ads = filled();
    await pumpApp(tester, ads: ads);
    await tester.tap(find.bySemanticsLabel(Strings.a11yOpenMenu));
    await settle(tester);
    await tester.tap(find.text(Strings.navSettings).last);
    await settle(tester);
    expect(ads.bannerRequests, 1);
    expect(separator, findsOneWidget);
  });

  testWidgets('the first-run flow: no request and no slot until it ends '
      '(ADS-7, ADS-12)', (tester) async {
    final r = TestRepos.over(openTestDb(), FakeClock(DateTime(2026, 10, 12)));
    final ads = filled();
    await pumpApp(tester, db: r.db, ads: ads, location: Routes.firstRun);
    expect(ads.bannerRequests, 0);
    expect(separator, findsNothing);
    await tester.tap(find.text(Strings.skip));
    await settle(tester);
    expect(find.text(Strings.homeEmptyTitle), findsOneWidget);
    expect(ads.bannerRequests, 1);
    expect(separator, findsOneWidget);
  });

  testWidgets('Remove ads hides the slot at once; switching back loads a new '
      'ad first (RM-2, ADS-7)', (tester) async {
    final r = TestRepos.over(openTestDb(), FakeClock(DateTime(2026, 10, 12)));
    final ads = filled();
    await pumpApp(tester, db: r.db, ads: ads);
    expect(separator, findsOneWidget);
    await db(tester, () => r.install.setAdsRemoved(true));
    await settle(tester);
    expect(separator, findsNothing);
    await db(tester, () => r.install.setAdsRemoved(false));
    await settle(tester);
    expect(ads.bannerRequests, 2);
    expect(separator, findsOneWidget);
  });

  testWidgets('hidden while the keyboard is open (ADS-11)', (tester) async {
    phone(tester);
    await pumpApp(tester, ads: filled());
    expect(separator, findsOneWidget);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 3);
    await tester.pump();
    expect(separator, findsNothing);
    tester.view.resetViewInsets();
    await tester.pump();
    expect(separator, findsOneWidget);
  });

  testWidgets('the + sits 28 dp above the separator row (ADS-9)', (
    tester,
  ) async {
    phone(tester);
    await pumpApp(tester, ads: filled(), location: Routes.exercises);
    final fab = tester.getRect(find.byType(AppFab));
    expect(fab.bottom, tester.getRect(separator).top - 28);
    expect(
      height - inset - fab.bottom,
      BannerRules.fabBottomOffsetDp(bannerHeightDp: 56),
    );
  });

  for (final h in MockAdsRules.heightsDp) {
    testWidgets('Log: the Finish panel drops its bottom padding; the gap '
        'continues its surface with a plain line ($h dp banner, ADS-8, '
        'FIX-41a, board 75)', (tester) async {
      phone(tester);
      final r = await withExercise(tester);
      await pumpApp(
        tester,
        db: r.db,
        clock: r.clock,
        ads: filled(h),
        location: Routes.exercise(benchId),
      );
      final finish = tester.getRect(find.text(Strings.finishExercise));
      final row = tester.getRect(separator);
      // The Finish button (54 dp) ends where the separator row starts.
      expect(row.top - (finish.center.dy + 27), moreOrLessEquals(0));
      final context = tester.element(separator);
      expect(separatorColour(tester), context.tokens.surface);
      final rule = tester.getRect(line);
      expect(rule.height, 1);
      expect((rule.left, rule.right), (20.0, 370.0));
      expect(rule.center.dy, moreOrLessEquals(row.center.dy, epsilon: 0.5));
      expect(tester.widget<Container>(line).color, context.tokens.border2);
      expect(find.text('SAMPLE AD'), findsNothing);
      expect(tester.getRect(banner).bottom, height - inset);
      expect(tester.takeException(), isNull);

      // History has no panel: the gap takes the page's surface, no line.
      await tester.tap(find.text(Strings.tabHistory));
      await settle(tester);
      expect(separatorColour(tester), context.tokens.bg);
      expect(line, findsNothing);
    });
  }

  testWidgets('the banner hides while the menu is open and the menu uses the '
      'full height (ADS-14, FIX-46, board 85)', (tester) async {
    phone(tester);
    final ads = filled();
    final container = await pumpApp(tester, ads: ads);
    expect(separator, findsOneWidget);
    await tester.tap(find.bySemanticsLabel(Strings.a11yOpenMenu));
    await settle(tester);
    expect(container.read(bannerSurfacesProvider).menuOpen, isTrue);
    expect(separator, findsNothing);
    expect(banner, findsNothing);
    expect(tester.getRect(find.byType(AppDrawer)).bottom, height);
    // Settings, the menu's last row, sits above the system inset.
    expect(
      tester.getRect(find.text(Strings.navSettings).last).bottom,
      lessThan(height - inset),
    );
    await tester.tapAt(const Offset(370, 300));
    await settle(tester);
    expect(container.read(bannerSurfacesProvider).menuOpen, isFalse);
    expect(separator, findsOneWidget);
    expect(ads.bannerRequests, 1, reason: 'the same ad comes back');
  });

  testWidgets('one height for the session: ten page changes and a resume '
      'keep the first ad (ADS-15, ADS-17, FIX-49)', (tester) async {
    phone(tester);
    final r = await withExercise(tester);
    final ads = FakeAdsGateway(
      banners: const [
        BannerReady(heightDp: 56, creative: AdCreative.first),
        BannerReady(heightDp: 90, creative: AdCreative.second),
        BannerReady(heightDp: 50, creative: AdCreative.third),
      ],
    );
    final container = await pumpApp(tester, db: r.db, ads: ads);
    expect(tester.getRect(banner).height, 56);
    final routes = [
      Routes.exercises,
      Routes.cardio,
      Routes.routines,
      Routes.tools,
      Routes.exercise(benchId),
      Routes.settings,
      Routes.toolsCalendar,
      Routes.toolsStatistics,
      Routes.toolsHistory,
      Routes.home,
    ];
    for (final route in routes) {
      container.read(routerProvider).go(route);
      await settle(tester);
      expect(tester.getRect(banner).height, 56, reason: route);
    }
    container.read(resumeCountProvider.notifier).bump();
    await settle(tester);
    expect(tester.getRect(banner).height, 56);
    expect(ads.bannerRequests, 1);
  });

  testWidgets("an edit screen's raised panel: the gap continues it, with no "
      'line (FIX-41a, Q64)', (tester) async {
    phone(tester);
    final r = await withExercise(tester);
    await pumpApp(
      tester,
      db: r.db,
      ads: filled(),
      location: Routes.editExercise(benchId),
    );
    final context = tester.element(separator);
    expect(separatorColour(tester), context.tokens.surface);
    expect(line, findsNothing);
  });

  testWidgets('a sheet ends above the slot and leaves the row as it was '
      '(ADS-10)', (tester) async {
    phone(tester);
    final r = await withExercise(tester);
    final container = await pumpApp(
      tester,
      db: r.db,
      ads: filled(90),
      location: Routes.exercises,
    );
    await openCategoryFilter(tester);
    expect(
      tester.getRect(find.byType(AppBottomSheet)).bottom,
      lessThanOrEqualTo(tester.getRect(separator).top),
    );
    expect(container.read(bannerSurfacesProvider).surface, BannerSurface.page);
  });

  group('the placement list (ADS-12)', () {
    test('hides exactly the first-run flow and the sample ad', () {
      expect(BannerPlacement.hidden, {
        Routes.firstRun,
        Routes.firstRunLook,
        Routes.firstRunUnits,
        Routes.firstRunStart,
        Routes.firstRunPresets,
        Routes.sampleAd,
      });
      for (final path in BannerPlacement.hidden) {
        expect(BannerPlacement.showsBanner(path), isFalse, reason: path);
      }
    });

    test('shows everywhere else, presets from Settings included', () {
      for (final path in [
        Routes.home,
        Routes.exercises,
        Routes.cardio,
        Routes.routines,
        Routes.tools,
        Routes.settings,
        Routes.loadPresets,
        Routes.routineRun,
        Routes.exercise('id'),
      ]) {
        expect(BannerPlacement.showsBanner(path), isTrue, reason: path);
      }
    });
  });
}
