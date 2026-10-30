import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/app/ads/mock_ads_gateway.dart';
import 'package:workoutlog/app/ads/sample_ad_banner.dart';
import 'package:workoutlog/app/theme/app_theme.dart';
import 'package:workoutlog/core/strings.dart';
import 'package:workoutlog/domain/ads.dart';

void main() {
  test('loadBanner waits the drawn delay and returns the drawn result '
      '(ADS-4)', () async {
    final waits = <Duration>[];
    final gateway = MockAdsGateway(
      random: Random(5),
      wait: (d) async => waits.add(d),
    );
    final expected = Random(5);
    for (var i = 0; i < 10; i++) {
      final next = MockAdsRules.nextBanner(expected, MockAdsScenario.none);
      expect(await gateway.loadBanner(), next.result);
      expect(waits.last, next.delay);
    }
  });

  test('a debug scenario reaches the mock', () async {
    final gateway = MockAdsGateway(
      scenario: const MockAdsScenario(
        delay: Duration.zero,
        fill: MockFill.always,
        heightDp: 56,
      ),
      wait: (_) async {},
    );
    final ad = await gateway.loadBanner();
    expect(ad, isA<BannerReady>());
    expect((ad as BannerReady).heightDp, 56);
  });

  testWidgets('showRewarded: no ad, or the sample ad presenter once '
      '(SUP-2, SUP-6)', (tester) async {
    await tester.pumpWidget(const SizedBox());
    final context = tester.element(find.byType(SizedBox));
    var presented = 0;
    Future<RewardedOutcome> present(BuildContext _) async {
      presented++;
      return const RewardEarned();
    }

    final empty = MockAdsGateway(
      scenario: const MockAdsScenario(fill: MockFill.never),
      wait: (_) async {},
      presentSampleAd: present,
    );
    expect(await empty.showRewarded(context), isA<RewardedNoFill>());
    expect(presented, 0);

    final full = MockAdsGateway(
      scenario: const MockAdsScenario(fill: MockFill.always),
      wait: (_) async {},
      presentSampleAd: present,
    );
    expect(await full.showRewarded(context), isA<RewardEarned>());
    expect(presented, 1);
  });

  for (final height in MockAdsRules.heightsDp) {
    testWidgets('the sample creative fills $height dp in every variant', (
      tester,
    ) async {
      for (final creative in AdCreative.values) {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(Brightness.dark),
            home: Align(
              alignment: Alignment.bottomCenter,
              child: SampleAdBanner(
                ad: BannerReady(heightDp: height, creative: creative),
              ),
            ),
          ),
        );
        expect(
          tester.getSize(find.byType(SampleAdBanner)),
          Size(800, height.toDouble()),
        );
        expect(find.bySemanticsLabel(Strings.exampleAd), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });
  }
}
