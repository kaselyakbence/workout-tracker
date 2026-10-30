import 'dart:math';

/// Mock ads, sprint 5 (PRODUCT_SPEC section 27; V0 check 7). Pure rules:
/// the one "ads allowed" check (ADS-1), the gateway's results and mode
/// (ADS-2), and the mock's numbers (ADS-4, A76). The gateway itself and its
/// widgets are in `lib/app/ads/`.
abstract final class AdsRules {
  /// A retry after no ad waits at least this long (ADS-4).
  static const retryWait = Duration(seconds: 30);

  /// ADS-1: the single check every ad goes through. True unless Remove ads
  /// is on (RM-2); `null` (the switch not read yet) shows no ads, so an
  /// install that removed them never sees one flash in. The purchase of a
  /// later sprint plugs in here.
  static bool allowed({required bool? adsRemoved}) => adsRemoved == false;

  /// ADS-4: after a request returned no ad at [lastNoFillAtMillis], the
  /// next one waits [retryWait].
  static bool mayRequestBanner({
    required int? lastNoFillAtMillis,
    required int nowMillis,
  }) =>
      lastNoFillAtMillis == null ||
      nowMillis - lastNoFillAtMillis >= retryWait.inMilliseconds;
}

/// The banner slot (ADS-6 to ADS-12). Where it may show is the placement
/// list (`BannerPlacement`, app layer, because it names routes).
abstract final class BannerRules {
  /// The separator row above the ad: the 24 dp minimum distance (ADS-8).
  static const separatorHeightDp = 24;

  /// ADS-7: request a banner while ads are allowed, none is loaded or on
  /// its way, the screen may show one (not during the first-run flow), and
  /// the last no-fill is at least [AdsRules.retryWait] old (ADS-4). A
  /// loaded ad is kept for the session, so this asks at most until the
  /// first one arrives.
  static bool shouldRequest({
    required bool allowed,
    required bool hasAd,
    required bool loading,
    required bool placementShows,
    required int? lastNoFillAtMillis,
    required int nowMillis,
  }) =>
      allowed &&
      !hasAd &&
      !loading &&
      placementShows &&
      AdsRules.mayRequestBanner(
        lastNoFillAtMillis: lastNoFillAtMillis,
        nowMillis: nowMillis,
      );

  /// Whether the slot is on screen: an ad has loaded (ADS-7: no ad, no
  /// blank strip), ads are allowed (ADS-1, RM-2), the placement list shows
  /// it here (ADS-12) and the keyboard is closed (ADS-11).
  static bool visible({
    required bool allowed,
    required bool hasAd,
    required bool placementShows,
    required bool keyboardOpen,
  }) => allowed && hasAd && placementShows && !keyboardOpen;

  /// ADS-9: the + button's distance from the screen's safe bottom: 28 dp,
  /// plus the slot (separator row and ad) while it shows.
  static int fabBottomOffsetDp({required int? bannerHeightDp}) =>
      28 + (bannerHeightDp == null ? 0 : separatorHeightDp + bannerHeightDp);
}

/// The build setting `ADS_MODE` (ADS-2).
enum AdsMode {
  mock,

  /// Real ads (GO_LIVE.md). Not implemented in sprint 5.
  live;

  /// [raw] is the `--dart-define=ADS_MODE` value (empty = mock). `live`
  /// and unknown values fail loudly in debug and fall back to mock in
  /// release (ADS-2).
  static AdsMode resolve(String raw, {required bool debug}) {
    switch (raw.trim()) {
      case '' || 'mock':
        return AdsMode.mock;
      case 'live':
        if (debug) {
          throw UnsupportedError(
            'ADS_MODE=live is not implemented (sprint 5 ships mock ads '
            'only, ADS-2). Build with ADS_MODE=mock.',
          );
        }
        return AdsMode.mock;
      default:
        if (debug) {
          throw ArgumentError.value(raw, 'ADS_MODE', 'expected mock or live');
        }
        return AdsMode.mock;
    }
  }
}

/// The placeholder creatives (ADS-4: at least three variants).
enum AdCreative { first, second, third }

/// The result of one banner request.
sealed class BannerLoad {
  const BannerLoad();
}

final class BannerReady extends BannerLoad {
  const BannerReady({required this.heightDp, required this.creative});

  /// 50, 56 or 90 (ADS-4); the slot is this tall below its separator.
  final int heightDp;
  final AdCreative creative;

  @override
  bool operator ==(Object other) =>
      other is BannerReady &&
      other.heightDp == heightDp &&
      other.creative == creative;

  @override
  int get hashCode => Object.hash(heightDp, creative);

  @override
  String toString() => 'BannerReady($heightDp, ${creative.name})';
}

final class BannerNoFill extends BannerLoad {
  const BannerNoFill();

  @override
  String toString() => 'BannerNoFill';
}

/// How a rewarded (sample) ad ended (SUP-2).
sealed class RewardedOutcome {
  const RewardedOutcome();
}

/// The countdown ended: the ad counts as completed (SUP-4).
final class RewardEarned extends RewardedOutcome {
  const RewardEarned();
}

/// Closed before the countdown ended: no reward (SUP-2).
final class ClosedEarly extends RewardedOutcome {
  const ClosedEarly();
}

/// No ad this time (SUP-5).
final class RewardedNoFill extends RewardedOutcome {
  const RewardedNoFill();
}

/// Whether the mock fills a request (debug control, ADS-4).
enum MockFill { random, always, never }

/// Debug-only forcing of the mock (ADS-4, `ADS_SCENARIO`), e.g.
/// `delay=0,fill=never,height=90`. Release builds use [none] (REL-9).
final class MockAdsScenario {
  const MockAdsScenario({
    this.delay,
    this.fill = MockFill.random,
    this.heightDp,
  });

  static const none = MockAdsScenario();

  final Duration? delay;
  final MockFill fill;
  final int? heightDp;

  /// Throws [ArgumentError] on anything it does not understand, so a typo
  /// in a debug define is not silently ignored.
  static MockAdsScenario parse(String raw) {
    Duration? delay;
    var fill = MockFill.random;
    int? height;
    for (final part in raw.split(',')) {
      final p = part.trim();
      if (p.isEmpty) continue;
      final [key, value] = switch (p.split('=')) {
        [final k, final v] => [k.trim(), v.trim()],
        _ => throw ArgumentError.value(p, 'ADS_SCENARIO', 'expected key=value'),
      };
      switch (key) {
        case 'delay':
          final ms = int.tryParse(value);
          if (ms == null || ms < 0) {
            throw ArgumentError.value(value, 'delay', 'milliseconds >= 0');
          }
          delay = Duration(milliseconds: ms);
        case 'fill':
          fill = MockFill.values.firstWhere(
            (f) => f.name == value,
            orElse: () =>
                throw ArgumentError.value(value, 'fill', 'random|always|never'),
          );
        case 'height':
          final h = int.tryParse(value);
          if (!MockAdsRules.heightsDp.contains(h)) {
            throw ArgumentError.value(value, 'height', '50, 56 or 90');
          }
          height = h;
        default:
          throw ArgumentError.value(key, 'ADS_SCENARIO', 'unknown key');
      }
    }
    return MockAdsScenario(delay: delay, fill: fill, heightDp: height);
  }
}

/// One mock request: how long it takes and what it returns.
typedef MockBanner = ({Duration delay, BannerLoad result});
typedef MockRewarded = ({Duration delay, bool filled});

/// The mock's numbers (ADS-4; proposed, A76).
abstract final class MockAdsRules {
  static const minDelay = Duration(milliseconds: 800);
  static const maxDelay = Duration(milliseconds: 2000);

  /// About one request in five returns no ad.
  static const noFillRate = 0.2;
  static const heightsDp = [50, 56, 90];

  // Every value is drawn on each request, so forcing one field doesn't
  // shift the sequence of the others.
  static Duration _delay(Random random, MockAdsScenario s) {
    final drawn =
        minDelay +
        Duration(
          milliseconds: random.nextInt(
            (maxDelay - minDelay).inMilliseconds + 1,
          ),
        );
    return s.delay ?? drawn;
  }

  static bool _fills(Random random, MockAdsScenario s) {
    final drawn = random.nextDouble() >= noFillRate;
    return switch (s.fill) {
      MockFill.always => true,
      MockFill.never => false,
      MockFill.random => drawn,
    };
  }

  static MockBanner nextBanner(Random random, MockAdsScenario s) {
    final delay = _delay(random, s);
    final fills = _fills(random, s);
    final height = heightsDp[random.nextInt(heightsDp.length)];
    final creative =
        AdCreative.values[random.nextInt(AdCreative.values.length)];
    return (
      delay: delay,
      result: fills
          ? BannerReady(heightDp: s.heightDp ?? height, creative: creative)
          : const BannerNoFill(),
    );
  }

  static MockRewarded nextRewarded(Random random, MockAdsScenario s) =>
      (delay: _delay(random, s), filled: _fills(random, s));
}
