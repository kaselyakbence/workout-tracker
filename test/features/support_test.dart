import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/providers.dart';
import 'package:workoutlog/app/routes.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/data/database/app_database.dart';
import 'package:workoutlog/data/repositories/drift_install_state_repository.dart';
import 'package:workoutlog/domain/ads.dart';

import '../helpers/a11y.dart';
import '../helpers/fake_ads_gateway.dart';
import '../helpers/fake_clock.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_db.dart';

/// Support the developer, a mock rewarded ad (SUP-1 to SUP-6; screen 81).
void main() {
  final today = LocalDate(2026, 10, 12);

  Future<RewardedCount?> stored(WidgetTester tester, AppDatabase database) =>
      db(
        tester,
        () => DriftInstallStateRepository(database).watchRewardedCount().first,
      );

  Future<void> record(
    WidgetTester tester,
    AppDatabase database,
    LocalDate day,
    int times,
  ) => db(tester, () async {
    for (var i = 0; i < times; i++) {
      await DriftInstallStateRepository(database).recordRewardedCompletion(day);
    }
  });

  Finder supportRow() => find.ancestor(
    of: find.text(Strings.supportDeveloper),
    matching: find.byType(InkWell),
  );

  Future<void> openDialog(WidgetTester tester) async {
    await tester.tap(supportRow());
    await settle(tester);
  }

  Future<void> watch(WidgetTester tester) async {
    await tester.tap(find.text(Strings.watchSampleAd));
    await settle(tester);
  }

  testWidgets('the SUPPORT card is first, with the row and its subtitle; '
      'hidden while Remove ads is on (SUP-1, RM-2)', (tester) async {
    final database = openTestDb();
    await pumpApp(tester, location: Routes.settings, db: database);
    expect(find.text(Strings.settingsSupport.toUpperCase()), findsOneWidget);
    expect(find.text(Strings.supportHint), findsOneWidget);
    final support = tester.getTopLeft(find.text(Strings.supportDeveloper));
    final appearance = tester.getTopLeft(
      find.text(Strings.settingsAppearance.toUpperCase()),
    );
    expect(support.dy, lessThan(appearance.dy));

    await db(
      tester,
      () => DriftInstallStateRepository(database).setAdsRemoved(true),
    );
    await settle(tester);
    expect(find.text(Strings.supportDeveloper), findsNothing);
    expect(find.text(Strings.settingsSupport.toUpperCase()), findsNothing);
  });

  testWidgets('the row opens the dialog; "Not now" requests nothing '
      '(SUP-2, SUP-3)', (tester) async {
    final ads = FakeAdsGateway(rewarded: [const RewardEarned()]);
    await pumpApp(tester, location: Routes.settings, ads: ads);
    await openDialog(tester);
    expect(find.text(Strings.supportDialogBody), findsOneWidget);
    expect(find.text(Strings.watchSampleAd), findsOneWidget);
    await tester.tap(find.text(Strings.notNow));
    await settle(tester);
    expect(find.text(Strings.supportDialogBody), findsNothing);
    expect(ads.rewardedRequests, 0);
  });

  testWidgets('a completed sample ad: one request, the thank-you, the count '
      'stored for today (SUP-2, SUP-4, SUP-6)', (tester) async {
    final database = openTestDb();
    final ads = FakeAdsGateway(rewarded: [const RewardEarned()]);
    await pumpApp(tester, location: Routes.settings, db: database, ads: ads);
    await openDialog(tester);
    await watch(tester);
    expect(ads.rewardedRequests, 1);
    expect(find.text(Strings.supportThanks), findsOneWidget);
    expect(await stored(tester, database), (count: 1, date: today));
    await tester.tap(find.text(Strings.a11yClose));
    await settle(tester);
    expect(find.text(Strings.supportThanks), findsNothing);
    expect(find.text(Strings.supportHint), findsOneWidget);
  });

  testWidgets('no ad: the message, nothing counted, no retry (SUP-5, SUP-6)', (
    tester,
  ) async {
    final database = openTestDb();
    final ads = FakeAdsGateway(rewarded: [const RewardedNoFill()]);
    await pumpApp(tester, location: Routes.settings, db: database, ads: ads);
    await openDialog(tester);
    await watch(tester);
    expect(find.text(Strings.noSampleAd), findsOneWidget);
    expect(find.text(Strings.supportThanks), findsNothing);
    expect(ads.rewardedRequests, 1);
    expect(await stored(tester, database), isNull);
  });

  testWidgets('closed early: no thank-you, nothing counted (SUP-2)', (
    tester,
  ) async {
    final database = openTestDb();
    final ads = FakeAdsGateway(rewarded: [const ClosedEarly()]);
    await pumpApp(tester, location: Routes.settings, db: database, ads: ads);
    await openDialog(tester);
    await watch(tester);
    expect(find.text(Strings.supportThanks), findsNothing);
    expect(find.text(Strings.noSampleAd), findsNothing);
    expect(await stored(tester, database), isNull);
  });

  testWidgets('at 3 today the row is disabled with the cap subtitle; 3 '
      'yesterday counts as 0 (SUP-4)', (tester) async {
    final database = openTestDb();
    final ads = FakeAdsGateway(rewarded: [const RewardEarned()]);
    await record(tester, database, today, 3);
    await pumpApp(tester, location: Routes.settings, db: database, ads: ads);
    expect(find.text(Strings.supportCapped(3)), findsOneWidget);
    expect(
      find.text('You have tried it 3 times today. Thank you!'),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('Support the dev'))),
      isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
    );
    await tester.tap(supportRow());
    await settle(tester);
    expect(find.text(Strings.supportDialogBody), findsNothing);
    expect(ads.rewardedRequests, 0);
  });

  testWidgets('3 yesterday: available today', (tester) async {
    final database = openTestDb();
    await record(tester, database, today.addDays(-1), 3);
    await pumpApp(tester, location: Routes.settings, db: database);
    expect(find.text(Strings.supportHint), findsOneWidget);
  });

  testWidgets('the cap resets at local midnight (Clock, on resume)', (
    tester,
  ) async {
    final database = openTestDb();
    final clock = FakeClock(DateTime(2026, 10, 12, 23, 59));
    await record(tester, database, today, 3);
    final container = await pumpApp(
      tester,
      location: Routes.settings,
      db: database,
      clock: clock,
    );
    expect(find.text(Strings.supportCapped(3)), findsOneWidget);
    clock.set(DateTime(2026, 10, 13, 0, 1));
    container.read(resumeCountProvider.notifier).bump();
    await settle(tester);
    expect(find.text(Strings.supportHint), findsOneWidget);
  });

  testWidgets('the third completion of the day caps the row', (tester) async {
    final database = openTestDb();
    await record(tester, database, today, 2);
    await pumpApp(
      tester,
      location: Routes.settings,
      db: database,
      ads: FakeAdsGateway(rewarded: [const RewardEarned()]),
    );
    await openDialog(tester);
    await watch(tester);
    await tester.tap(find.text(Strings.a11yClose));
    await settle(tester);
    expect(find.text(Strings.supportCapped(3)), findsOneWidget);
  });

  group('the full-screen sample ad (SUP-2)', () {
    testWidgets('counts down from 5, then the thank-you and the count; no '
        'banner over it', (tester) async {
      final database = openTestDb();
      final ads = FakeAdsGateway(
        banners: [const BannerReady(heightDp: 56, creative: AdCreative.first)],
        rewarded: [const RewardEarned()],
        fullScreen: true,
      );
      await pumpApp(tester, location: Routes.settings, db: database, ads: ads);
      expect(find.byKey(const ValueKey('fakeBanner')), findsOneWidget);
      await openDialog(tester);
      await watch(tester);
      expect(find.text(Strings.sampleAdTitle), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.bySemanticsLabel(Strings.sampleAdSecondsLeft(5)), findsOne);
      expect(find.byKey(const ValueKey('fakeBanner')), findsNothing);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('4'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await settle(tester);
      expect(find.text(Strings.sampleAdTitle), findsNothing);
      expect(find.text(Strings.supportThanks), findsOneWidget);
      expect(await stored(tester, database), (count: 1, date: today));
      // Back on Settings, the slot returns (the dialog sits above it).
      expect(find.byKey(const ValueKey('fakeBanner')), findsOneWidget);
    });

    testWidgets('the X closes it early: back on Settings, nothing counted', (
      tester,
    ) async {
      final database = openTestDb();
      final ads = FakeAdsGateway(
        rewarded: [const RewardEarned()],
        fullScreen: true,
      );
      await pumpApp(tester, location: Routes.settings, db: database, ads: ads);
      await openDialog(tester);
      await watch(tester);
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.bySemanticsLabel(Strings.closeSampleAd));
      await settle(tester);
      expect(find.text(Strings.sampleAdTitle), findsNothing);
      expect(find.text(Strings.supportThanks), findsNothing);
      expect(find.text(Strings.supportHint), findsOneWidget);
      // The countdown is gone with the screen: no late reward.
      await tester.pump(const Duration(seconds: 5));
      await settle(tester);
      expect(find.text(Strings.supportThanks), findsNothing);
      expect(await stored(tester, database), isNull);
    });
  });

  testWidgets('a11y: the row, the dialog and the sample ad meet the 44 dp '
      'tap target and activatable-button guidelines', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpApp(
      tester,
      location: Routes.settings,
      ads: FakeAdsGateway(rewarded: [const RewardEarned()], fullScreen: true),
    );
    await expectLater(tester, meetsGuideline(_tapTarget44));
    await expectLater(tester, meetsGuideline(activatableButtonGuideline));
    await openDialog(tester);
    await expectLater(tester, meetsGuideline(_tapTarget44));
    await watch(tester);
    await expectLater(tester, meetsGuideline(_tapTarget44));
    await expectLater(tester, meetsGuideline(activatableButtonGuideline));
    await tester.tap(find.bySemanticsLabel(Strings.closeSampleAd));
    await settle(tester);
    handle.dispose();
  });
}

/// The app's minimum touch target (44 x 44, CLAUDE.md conventions).
const _tapTarget44 = MinimumTapTargetGuideline(
  size: Size(44, 44),
  link: 'CLAUDE.md, Accessibility',
);
