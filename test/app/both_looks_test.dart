import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:workoutlog/app/app_drawer.dart';
import 'package:workoutlog/app/app_scaffold.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/domain/ads.dart';
import 'package:workoutlog/domain/models/models.dart';
import 'package:workoutlog/shared/widgets/app_fab.dart';

import '../helpers/fake_ads_gateway.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';
import 'app_shell_test.dart' show inDrawer, openDrawer;

/// LOOK-1 to LOOK-4: Log, Home, Exercises, Settings and the menu at 390 dp
/// with ads on (boards 75, 76, 79 to 81, 85) and off (the base boards).
/// Ads on adds only the slot (LOOK-2); the menu's Remove ads switch brings
/// back the no-ads look (RM-2, LOOK-4).
void main() {
  const height = 844.0;
  const inset = 48.0;
  final separator = find.byKey(const ValueKey('bannerSlot'));

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(390 * 3, height * 3);
    tester.view.devicePixelRatio = 3;
    const padding = FakeViewPadding(top: 24 * 3, bottom: inset * 3);
    tester.view.padding = padding;
    tester.view.viewPadding = padding;
    addTearDown(tester.view.reset);
  }

  late String benchId;

  /// One finished Bench Press session today, hints seen.
  Future<TestRepos> seeded(WidgetTester tester, {bool adsRemoved = false}) =>
      tester
          .runAsync(() async {
            final r = TestRepos.over(
              openTestDb(),
              FakeClock(DateTime(2026, 10, 12, 17)),
            );
            benchId = (await r.exercises.create(name: 'Bench Press')).id;
            final d = await r.entries.addDraftSet(
              exerciseId: benchId,
              set: const SetData(reps: 8, weightKg: 40),
              performedAt: at(2026, 10, 12, 15),
            );
            await r.entries.finishDraft(d.entry.id);
            await r.seeAllHints();
            if (adsRemoved) await r.install.setAdsRemoved(true);
            return r;
          })
          .then((r) => r!);

  Future<void> flipRemoveAds(WidgetTester tester) async {
    await openDrawer(tester);
    await tester.tap(
      find.ancestor(
        of: inDrawer(Strings.removeAds).hitTestable(),
        matching: find.byType(InkWell),
      ),
    );
    await settle(tester);
    expect(inDrawer(Strings.adsOff), findsOneWidget);
  }

  Future<void> closeDrawer(WidgetTester tester) async {
    await tester.tapAt(const Offset(370, 300));
    await settle(tester);
  }

  /// Drops the first app before pumping the second one.
  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  List<Rect> rects(WidgetTester tester, List<Finder> probes) => [
    for (final p in probes) tester.getRect(p.first),
  ];

  // `fixed` stay put in both looks; `anchored` sit on the bottom edge and
  // move up by the slot (LOOK-2).
  final screens =
      <String, ({String? location, List<Finder> fixed, List<Finder> anchored})>{
        'Home': (
          location: Routes.home,
          fixed: [find.text('Bench Press'), find.text(Strings.navHome)],
          anchored: [],
        ),
        'Exercises': (
          location: Routes.exercises,
          fixed: [find.text('Bench Press')],
          anchored: [find.byType(AppFab)],
        ),
        'Log': (
          location: null,
          fixed: [find.text(Strings.tabLog), find.text('Bench Press')],
          anchored: [find.text(Strings.finishExercise)],
        ),
        // With ads allowed the SUPPORT card sits above APPEARANCE (SUP-1).
        'Settings': (
          location: Routes.settings,
          fixed: [],
          anchored: [find.text(Strings.settingsAppearance.toUpperCase())],
        ),
      };

  for (final MapEntry(key: name, value: s) in screens.entries) {
    testWidgets('$name: ads on shows only the slot, the switch brings back '
        'the no-ads look (LOOK-1, LOOK-2, LOOK-4)', (tester) async {
      phone(tester);
      final all = [...s.fixed, ...s.anchored];

      // The no-ads look: Remove ads stored on, no slot.
      final base = await seeded(tester, adsRemoved: true);
      await pumpApp(
        tester,
        db: base.db,
        clock: base.clock,
        ads: FakeAdsGateway(),
        location: s.location ?? Routes.exercise(benchId),
      );
      expect(separator, findsNothing);
      expect(find.text(Strings.supportDeveloper), findsNothing);
      final noAds = rects(tester, all);

      await unmount(tester);

      // Ads on: a 56 dp banner.
      final r = await seeded(tester);
      await pumpApp(
        tester,
        db: r.db,
        clock: r.clock,
        ads: FakeAdsGateway(
          banners: [
            const BannerReady(heightDp: 56, creative: AdCreative.first),
          ],
        ),
        location: s.location ?? Routes.exercise(benchId),
      );
      // ADS-19: the 24 dp gap only on a bottom-action screen (Log).
      final slotTop = tester.getRect(separator).top;
      expect(slotTop, height - inset - 56 - (name == 'Log' ? 24 : 0));
      for (final rect in rects(tester, all)) {
        expect(rect.bottom, lessThanOrEqualTo(slotTop));
      }
      expect(rects(tester, s.fixed), noAds.take(s.fixed.length));
      expect(
        find.text(Strings.supportDeveloper),
        name == 'Settings' ? findsOneWidget : findsNothing,
      );

      // Log and Settings have no menu: switch on Home and come back.
      final location = s.location ?? Routes.exercise(benchId);
      final router = GoRouter.of(tester.element(find.byType(AppScaffold)));
      if (location != Routes.home && location != Routes.exercises) {
        router.go(Routes.home);
        await settle(tester);
      }
      await flipRemoveAds(tester);
      await closeDrawer(tester);
      if (location != Routes.home && location != Routes.exercises) {
        unawaited(router.push(location));
        await settle(tester);
      }
      expect(separator, findsNothing);
      expect(find.text(Strings.supportDeveloper), findsNothing);
      expect(rects(tester, all), noAds);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the menu: full height with ads on too (the slot hides, '
      'ADS-14), the same as board 86 after the switch (LOOK-4, RM-2)', (
    tester,
  ) async {
    phone(tester);
    final base = await seeded(tester, adsRemoved: true);
    await pumpApp(tester, db: base.db, clock: base.clock);
    await openDrawer(tester);
    final noAds = tester.getRect(find.byType(AppDrawer));
    final rowNoAds = tester.getRect(inDrawer(Strings.adsOff));
    await unmount(tester);

    final r = await seeded(tester);
    await pumpApp(
      tester,
      db: r.db,
      clock: r.clock,
      ads: FakeAdsGateway(
        banners: [const BannerReady(heightDp: 56, creative: AdCreative.first)],
      ),
    );
    await openDrawer(tester);
    expect(separator, findsNothing);
    expect(tester.getRect(find.byType(AppDrawer)), noAds);

    await flipRemoveAds(tester);
    expect(separator, findsNothing);
    expect(tester.getRect(find.byType(AppDrawer)), noAds);
    expect(tester.getRect(inDrawer(Strings.adsOff)), rowNoAds);
  });
}
