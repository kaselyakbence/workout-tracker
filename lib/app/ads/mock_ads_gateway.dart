import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../domain/ads.dart';
import 'ads_gateway.dart';
import 'sample_ad_banner.dart';

/// The mock gateway (ADS-2 to ADS-4): sample ads drawn by the app. No ads
/// software, no network, nothing earned or sent (ADS-3, ADS-13).
class MockAdsGateway implements AdsGateway {
  MockAdsGateway({
    Random? random,
    this.scenario = MockAdsScenario.none,
    Future<void> Function(Duration)? wait,
    Future<RewardedOutcome> Function(BuildContext)? presentSampleAd,
  }) : _random = random ?? Random(),
       _wait = wait ?? Future<void>.delayed,
       _present = presentSampleAd ?? _closedEarly;

  final Random _random;

  /// Debug forcing (ADS-4); [MockAdsScenario.none] in release.
  final MockAdsScenario scenario;
  final Future<void> Function(Duration) _wait;
  final Future<RewardedOutcome> Function(BuildContext) _present;

  /// The full-screen sample ad (SUP-2) arrives with the Support flow in
  /// V7; until then a filled request ends as if closed early.
  static Future<RewardedOutcome> _closedEarly(BuildContext _) async =>
      const ClosedEarly();

  @override
  Future<BannerLoad> loadBanner() async {
    final next = MockAdsRules.nextBanner(_random, scenario);
    await _wait(next.delay);
    return next.result;
  }

  @override
  Widget bannerView(BannerReady ad) => SampleAdBanner(ad: ad);

  @override
  Future<RewardedOutcome> showRewarded(BuildContext context) async {
    final next = MockAdsRules.nextRewarded(_random, scenario);
    await _wait(next.delay);
    if (!next.filled) return const RewardedNoFill();
    if (!context.mounted) return const ClosedEarly();
    return _present(context);
  }
}
