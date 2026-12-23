import 'dart:async';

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
  final slot = find.byKey(const ValueKey('bannerSlot'));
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

  testWidgets('the slot: the ad right under the content, no gap and no '
      'line, flush with the bottom edge above the system inset (ADS-5, '
      'ADS-19, FIX-51)', (tester) async {
    phone(tester);
    final handle = tester.ensureSemantics();
    final ads = filled();
    await pumpApp(tester, ads: ads);
    expect(ads.bannerRequests, 1, reason: 'requested at start (ADS-7)');
    expect(find.text('SAMPLE AD'), findsNothing, reason: 'FIX-41a');
    expect(separator, findsNothing, reason: 'no gap on Home (ADS-19)');
    expect(line, findsNothing, reason: 'no line on Home (FIX-51)');
    final ad = tester.getRect(banner);
    expect(tester.getRect(slot).top, ad.top);
    expect((ad.height, ad.bottom, ad.width), (56, height - inset, 390));
    // The navigator (and so the page) ends right on the ad.
    expect(tester.getRect(find.byType(Navigator).first).bottom, ad.top);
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
    expect(slot, findsNothing);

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
    expect(slot, findsOneWidget);
  });

  testWidgets('the first-run flow: no request and no slot until it ends; '
      'the first request is made as it ends, ads on by default (ADS-7, '
      'ADS-12, ADS-18)', (tester) async {
    final r = TestRepos.over(openTestDb(), FakeClock(DateTime(2026, 10, 12)));
    final ads = filled();
    await pumpApp(tester, db: r.db, ads: ads, location: Routes.firstRun);
    expect(ads.bannerRequests, 0);
    expect(slot, findsNothing);
    await tester.tap(find.text(Strings.skip));
    await settle(tester);
    expect(find.text(Strings.homeEmptyTitle), findsOneWidget);
    expect(ads.bannerRequests, 1);
    expect(slot, findsOneWidget);
    // Nothing wrote the switch: a fresh install is "ads on" by default.
    expect(await db(tester, () => r.install.watchAdsRemoved().first), isFalse);
  });

  testWidgets('Remove ads hides the slot at once; switching back loads a new '
      'ad first (RM-2, ADS-7)', (tester) async {
    final r = TestRepos.over(openTestDb(), FakeClock(DateTime(2026, 10, 12)));
    final ads = filled();
    await pumpApp(tester, db: r.db, ads: ads);
    expect(slot, findsOneWidget);
    await db(tester, () => r.install.setAdsRemoved(true));
    await settle(tester);
    expect(slot, findsNothing);
    await db(tester, () => r.install.setAdsRemoved(false));
    await settle(tester);
    expect(ads.bannerRequests, 2);
    expect(slot, findsOneWidget);
  });

  testWidgets('hidden while the keyboard is open (ADS-11)', (tester) async {
    phone(tester);
    await pumpApp(tester, ads: filled());
    expect(slot, findsOneWidget);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 3);
    await tester.pump();
    expect(slot, findsNothing);
    tester.view.resetViewInsets();
    await tester.pump();
    expect(slot, findsOneWidget);
  });

  testWidgets('the + sits 28 dp above the ad, 84 dp from the safe bottom '
      '(ADS-9, ADS-19, board 80)', (tester) async {
    phone(tester);
    await pumpApp(tester, ads: filled(), location: Routes.exercises);
    final fab = tester.getRect(find.byType(AppFab));
    expect(separator, findsNothing);
    expect(fab.bottom, tester.getRect(banner).top - 28);
    expect(
      height - inset - fab.bottom,
      BannerRules.fabBottomOffsetDp(bannerHeightDp: 56),
    );
    expect(height - inset - fab.bottom, 84);
  });

  for (final h in MockAdsRules.heightsDp) {
    testWidgets('Log: the Finish panel drops its bottom padding; the gap '
        'continues its surface with a plain line ($h dp banner, ADS-19, '
        'board 75)', (tester) async {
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

      // History has no panel: the page keeps its flag (the exercise page
      // has a bottom action, FIX-51), so the gap takes the page's surface
      // and keeps its line.
      await tester.tap(find.text(Strings.tabHistory));
      await settle(tester);
      expect(separatorColour(tester), context.tokens.bg);
      expect(line, findsOneWidget);
    });
  }

  testWidgets('the banner hides while the menu is open and the menu uses the '
      'full height (ADS-14, FIX-46, board 85)', (tester) async {
    phone(tester);
    final ads = filled();
    final container = await pumpApp(tester, ads: ads);
    expect(slot, findsOneWidget);
    await tester.tap(find.bySemanticsLabel(Strings.a11yOpenMenu));
    await settle(tester);
    expect(container.read(bannerSurfacesProvider).menuOpen, isTrue);
    expect(slot, findsNothing);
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
    expect(slot, findsOneWidget);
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

  testWidgets("an edit screen's raised panel: the gap continues it, with "
      'the plain line (ADS-19)', (tester) async {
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
    expect(line, findsOneWidget);
  });

  testWidgets('the weight entry: Save entry right above the gap and line '
      '(ADS-19, board 103)', (tester) async {
    phone(tester);
    await pumpApp(tester, ads: filled(), location: Routes.toolsWeight);
    await settle(tester);
    final save = tester.getRect(
      find
          .ancestor(
            of: find.text(Strings.saveEntry),
            matching: find.byType(Material),
          )
          .first,
    );
    final row = tester.getRect(separator);
    expect(save.bottom, moreOrLessEquals(row.top, epsilon: 0.5));
    expect(line, findsOneWidget);
    expect(separatorColour(tester), tester.element(separator).tokens.bg);
  });

  testWidgets('a sheet ends right on the ad and keeps at least 24 dp of '
      'bottom padding (ADS-10, ADS-19)', (tester) async {
    phone(tester);
    final r = await withExercise(tester);
    final container = await pumpApp(
      tester,
      db: r.db,
      ads: filled(90),
      location: Routes.exercises,
    );
    await openCategoryFilter(tester);
    final sheet = tester.getRect(find.byType(AppBottomSheet));
    expect(sheet.bottom, tester.getRect(banner).top);
    final scroll = tester.widget<SingleChildScrollView>(
      find.descendant(
        of: find.byType(AppBottomSheet),
        matching: find.byType(SingleChildScrollView),
      ),
    );
    expect((scroll.padding! as EdgeInsets).bottom, greaterThanOrEqualTo(24));
    expect(container.read(bannerSurfacesProvider).surface, BannerSurface.page);
  });

  testWidgets('the streak sheet (22 dp without the banner) keeps 24 dp '
      'above the ad (ADS-19)', (tester) async {
    phone(tester);
    final r = await withExercise(tester);
    await pumpApp(tester, db: r.db, ads: filled(), location: Routes.home);
    final context = tester.element(find.byType(Scaffold).first);
    unawaited(
      showAppBottomSheet<void>(
        context: context,
        title: null,
        semanticLabel: 'test sheet',
        bottomGap: 22,
        builder: (_) => const SizedBox(height: 40),
      ),
    );
    await settle(tester);
    final scroll = tester.widget<SingleChildScrollView>(
      find.descendant(
        of: find.byType(AppBottomSheet),
        matching: find.byType(SingleChildScrollView),
      ),
    );
    expect((scroll.padding! as EdgeInsets).bottom, 24);
  });

  group('the placement list (ADS-12)', () {
    test('hides exactly the first-run flow, the sample ad and the '
        'stopwatch (TIME-6)', () {
      expect(BannerPlacement.hidden, {
        Routes.firstRun,
        Routes.firstRunLook,
        Routes.firstRunUnits,
        Routes.firstRunStart,
        Routes.firstRunPresets,
        Routes.sampleAd,
        Routes.stopwatch,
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

    test('ADS-19: "has bottom action" flags the bottom-panel routes only '
        '(route templates, Q77)', () {
      const id = ':id';
      expect(BannerPlacement.bottomAction, {
        Routes.exercise(id),
        Routes.cardioActivity(id),
        Routes.routineRun,
        Routes.toolsWeight,
        Routes.editExercise(id),
        Routes.editCardio(id),
        Routes.newRoutine,
        Routes.editRoutine(id),
        Routes.editEntry(id),
        Routes.editMeasurement(id),
        // Sprint 8 (Y7): the combined Log of a superset (SSET-4).
        Routes.supersetLogPath,
        // Sprint 9 (Z1): the rating page (RATE-2).
        Routes.rateRoutine(id),
        // Z2: the Finished Routine page's editor (RATE-10).
        Routes.finishedRoutine(id),
      });
      for (final route in [
        Routes.home,
        Routes.exercises,
        Routes.cardio,
        Routes.routines,
        Routes.routine(id),
        Routes.tools,
        Routes.toolsHistory,
        Routes.toolsCalendar,
        Routes.toolsStatistics,
        Routes.settings,
        Routes.loadPresets,
      ]) {
        expect(BannerPlacement.hasBottomAction(route), isFalse, reason: route);
      }
    });
  });
}
