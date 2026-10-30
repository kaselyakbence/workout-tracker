import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/ads.dart';
import 'mock_ads_gateway.dart';

/// Where ads come from (ADS-2; V0 check 7). Screens know only this
/// interface and [adsAllowedProvider], so the real implementation
/// (`docs/GO_LIVE.md`: consent inside [loadBanner]) replaces the mock
/// behind [adsGatewayProvider] without touching a screen.
abstract interface class AdsGateway {
  /// Requests one banner (ADS-4, ADS-7).
  Future<BannerLoad> loadBanner();

  /// Draws a loaded banner, [BannerReady.heightDp] tall. A real banner is
  /// a platform view, which is why this lives in the app layer.
  Widget bannerView(BannerReady ad);

  /// Requests and shows one rewarded ad over [context] (SUP-2, SUP-6: one
  /// request per call, no retry).
  Future<RewardedOutcome> showRewarded(BuildContext context);
}

/// The build settings for ads (ADS-2, ADS-4).
///
/// `--dart-define=ADS_MODE=mock|live` (default mock) and, in debug builds
/// only, `--dart-define=ADS_SCENARIO=delay=0,fill=never,height=90` to force
/// the mock's cases. Release builds ignore the scenario (REL-9).
abstract final class AdsConfig {
  static const _mode = String.fromEnvironment('ADS_MODE');
  static const _scenario = String.fromEnvironment('ADS_SCENARIO');

  /// Throws in debug for `live` or an unknown mode (ADS-2).
  static AdsMode get mode => AdsMode.resolve(_mode, debug: kDebugMode);

  static MockAdsScenario get scenario =>
      kDebugMode ? MockAdsScenario.parse(_scenario) : MockAdsScenario.none;

  /// Called by `main` before the first frame, so a wrong setting fails
  /// loudly in debug instead of on the first ad request (ADS-2).
  static void validate() {
    AdsMode.resolve(_mode, debug: kDebugMode);
    if (kDebugMode) MockAdsScenario.parse(_scenario);
  }
}

/// The app's ads gateway. Tests override it with a fake.
final adsGatewayProvider = Provider<AdsGateway>(
  (ref) => switch (AdsConfig.mode) {
    // `live` resolves to mock outside debug until GO_LIVE.md is built.
    AdsMode.mock ||
    AdsMode.live => MockAdsGateway(scenario: AdsConfig.scenario),
  },
);

/// The menu's Remove ads switch, live (RM-2, RM-3); loading until read.
final adsRemovedProvider = StreamProvider<bool>(
  (ref) => ref.watch(installStateRepositoryProvider).watchAdsRemoved(),
);

/// ADS-1: the one "ads allowed" check. Every ad (the banner slot, the
/// Support row) reads this and nothing else.
final adsAllowedProvider = Provider<bool>(
  (ref) => AdsRules.allowed(adsRemoved: ref.watch(adsRemovedProvider).value),
);

/// SUP-4: the sample-ad counter, live (`null` until the first one).
final rewardedCountProvider = StreamProvider<RewardedCount?>(
  (ref) => ref.watch(installStateRepositoryProvider).watchRewardedCount(),
);
