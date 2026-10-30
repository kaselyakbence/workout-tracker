import 'package:flutter/widgets.dart';
import 'package:workoutlog/app/ads/ads_gateway.dart';
import 'package:workoutlog/app/ads/sample_ad_banner.dart';
import 'package:workoutlog/domain/ads.dart';

/// Deterministic ads (ADS-2): each request takes the next scripted result
/// at once, then repeats the last one. By default no ad ever fills, so
/// screens look like the no-ads boards unless a test asks for a banner.
class FakeAdsGateway implements AdsGateway {
  FakeAdsGateway({
    List<BannerLoad> banners = const [BannerNoFill()],
    List<RewardedOutcome> rewarded = const [RewardedNoFill()],
    this.sampleView = false,
  }) : _banners = [...banners],
       _rewarded = [...rewarded];

  final List<BannerLoad> _banners;
  final List<RewardedOutcome> _rewarded;
  int bannerRequests = 0;

  /// Draws the mock's real creative instead of a keyed box (screenshots).
  final bool sampleView;
  int rewardedRequests = 0;

  static T _next<T>(List<T> queue) =>
      queue.length > 1 ? queue.removeAt(0) : queue.single;

  @override
  Future<BannerLoad> loadBanner() async {
    bannerRequests++;
    return _next(_banners);
  }

  @override
  Widget bannerView(BannerReady ad) => sampleView
      ? SampleAdBanner(ad: ad)
      : SizedBox(
          key: const ValueKey('fakeBanner'),
          height: ad.heightDp.toDouble(),
        );

  @override
  Future<RewardedOutcome> showRewarded(BuildContext context) async {
    rewardedRequests++;
    return _next(_rewarded);
  }
}
