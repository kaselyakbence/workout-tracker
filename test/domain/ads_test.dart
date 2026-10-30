import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/core/time.dart';
import 'package:workoutlog/domain/ads.dart';

void main() {
  group('AdsRules.allowed (ADS-1)', () {
    test('ads are allowed unless Remove ads is on', () {
      expect(AdsRules.allowed(adsRemoved: false), isTrue);
      expect(AdsRules.allowed(adsRemoved: true), isFalse);
    });

    test('an unknown switch (still loading) shows no ads', () {
      expect(AdsRules.allowed(adsRemoved: null), isFalse);
    });
  });

  group('BannerRules.shouldRequest (ADS-7)', () {
    bool ask({
      bool allowed = true,
      bool hasAd = false,
      bool loading = false,
      bool placementShows = true,
      int? lastNoFillAtMillis,
      int nowMillis = 100000,
    }) => BannerRules.shouldRequest(
      allowed: allowed,
      hasAd: hasAd,
      loading: loading,
      placementShows: placementShows,
      lastNoFillAtMillis: lastNoFillAtMillis,
      nowMillis: nowMillis,
    );

    test('asks at start on a screen that shows the banner', () {
      expect(ask(), isTrue);
    });

    test('never during the first-run flow, or with ads removed', () {
      expect(ask(placementShows: false), isFalse);
      expect(ask(allowed: false), isFalse);
    });

    test('keeps the loaded ad for the session and never asks twice', () {
      expect(ask(hasAd: true), isFalse);
      expect(ask(loading: true), isFalse);
    });

    test('after no ad, waits 30 s before asking again (ADS-4)', () {
      expect(ask(lastNoFillAtMillis: 80000), isFalse);
      expect(ask(lastNoFillAtMillis: 70000), isTrue);
    });
  });

  group('BannerRules.visible (ADS-6, ADS-7, ADS-11, ADS-12, RM-2)', () {
    bool show({
      bool allowed = true,
      bool hasAd = true,
      bool placementShows = true,
      bool keyboardOpen = false,
    }) => BannerRules.visible(
      allowed: allowed,
      hasAd: hasAd,
      placementShows: placementShows,
      keyboardOpen: keyboardOpen,
    );

    test('shows once an ad has loaded', () {
      expect(show(), isTrue);
      expect(show(hasAd: false), isFalse);
    });

    test('hidden with Remove ads on, on hidden screens, with the keyboard', () {
      expect(show(allowed: false), isFalse);
      expect(show(placementShows: false), isFalse);
      expect(show(keyboardOpen: true), isFalse);
    });
  });

  test('BannerRules.fabBottomOffsetDp (ADS-9, NAV-24)', () {
    expect(BannerRules.fabBottomOffsetDp(bannerHeightDp: null), 28);
    expect(BannerRules.fabBottomOffsetDp(bannerHeightDp: 56), 108);
    expect(BannerRules.fabBottomOffsetDp(bannerHeightDp: 90), 142);
  });

  group('AdsRules.mayRequestBanner (ADS-4 retry)', () {
    test('the first request is always allowed', () {
      expect(
        AdsRules.mayRequestBanner(lastNoFillAtMillis: null, nowMillis: 0),
        isTrue,
      );
    });

    test('after no ad, the next request waits at least 30 s', () {
      const noFill = 1000000;
      expect(
        AdsRules.mayRequestBanner(
          lastNoFillAtMillis: noFill,
          nowMillis: noFill + 29999,
        ),
        isFalse,
      );
      expect(
        AdsRules.mayRequestBanner(
          lastNoFillAtMillis: noFill,
          nowMillis: noFill + 30000,
        ),
        isTrue,
      );
    });
  });

  group('AdsMode.resolve (ADS-2)', () {
    test('mock is the default and the only implemented mode', () {
      expect(AdsMode.resolve('', debug: true), AdsMode.mock);
      expect(AdsMode.resolve('mock', debug: true), AdsMode.mock);
      expect(AdsMode.resolve('mock', debug: false), AdsMode.mock);
    });

    test('live fails loudly in debug', () {
      expect(
        () => AdsMode.resolve('live', debug: true),
        throwsA(isA<UnsupportedError>()),
      );
    });

    test('live falls back to mock in release', () {
      expect(AdsMode.resolve('live', debug: false), AdsMode.mock);
    });

    test('an unknown mode fails in debug and is mock in release', () {
      expect(
        () => AdsMode.resolve('admob', debug: true),
        throwsA(isA<ArgumentError>()),
      );
      expect(AdsMode.resolve('admob', debug: false), AdsMode.mock);
    });
  });

  group('MockAdsScenario.parse (ADS-4 debug controls)', () {
    test('empty means no forcing', () {
      final s = MockAdsScenario.parse('');
      expect(s.delay, isNull);
      expect(s.fill, MockFill.random);
      expect(s.heightDp, isNull);
    });

    test('reads delay, fill and height', () {
      final s = MockAdsScenario.parse('delay=0, fill=never ,height=90');
      expect(s.delay, Duration.zero);
      expect(s.fill, MockFill.never);
      expect(s.heightDp, 90);
      expect(MockAdsScenario.parse('fill=always').fill, MockFill.always);
      expect(
        MockAdsScenario.parse('delay=2500').delay,
        const Duration(milliseconds: 2500),
      );
    });

    test('rejects heights the mock does not serve and unknown keys', () {
      expect(() => MockAdsScenario.parse('height=60'), throwsArgumentError);
      expect(() => MockAdsScenario.parse('colour=red'), throwsArgumentError);
      expect(
        () => MockAdsScenario.parse('fill=sometimes'),
        throwsArgumentError,
      );
      expect(() => MockAdsScenario.parse('delay=-1'), throwsArgumentError);
    });
  });

  group('MockAdsRules (ADS-4 realism)', () {
    test('delays are 0.8 to 2 s, heights 50/56/90, about one in five '
        'no-fill, at least three creatives', () {
      final random = Random(7);
      const n = 5000;
      var noFill = 0;
      final heights = <int>{};
      final creatives = <int>{};
      for (var i = 0; i < n; i++) {
        final r = MockAdsRules.nextBanner(random, MockAdsScenario.none);
        expect(r.delay.inMilliseconds, inInclusiveRange(800, 2000));
        switch (r.result) {
          case BannerNoFill():
            noFill++;
          case BannerReady(:final heightDp, :final creative):
            heights.add(heightDp);
            creatives.add(creative.index);
        }
      }
      expect(heights, {50, 56, 90});
      expect(creatives.length, greaterThanOrEqualTo(3));
      expect(noFill / n, closeTo(0.2, 0.03));
    });

    test('the same seed gives the same sequence', () {
      List<String> run() {
        final random = Random(42);
        return [
          for (var i = 0; i < 20; i++)
            '${MockAdsRules.nextBanner(random, MockAdsScenario.none)}',
        ];
      }

      expect(run(), run());
    });

    test('a debug scenario forces delay, fill and height', () {
      final random = Random(1);
      const forced = MockAdsScenario(
        delay: Duration.zero,
        fill: MockFill.always,
        heightDp: 90,
      );
      for (var i = 0; i < 50; i++) {
        final r = MockAdsRules.nextBanner(random, forced);
        expect(r.delay, Duration.zero);
        expect(r.result, isA<BannerReady>());
        expect((r.result as BannerReady).heightDp, 90);
      }
      const never = MockAdsScenario(fill: MockFill.never);
      for (var i = 0; i < 50; i++) {
        expect(
          MockAdsRules.nextBanner(random, never).result,
          isA<BannerNoFill>(),
        );
      }
    });

    test('rewarded requests use the same delay and no-fill', () {
      final random = Random(3);
      var noFill = 0;
      for (var i = 0; i < 2000; i++) {
        final r = MockAdsRules.nextRewarded(random, MockAdsScenario.none);
        expect(r.delay.inMilliseconds, inInclusiveRange(800, 2000));
        if (!r.filled) noFill++;
      }
      expect(noFill / 2000, closeTo(0.2, 0.04));
      expect(
        MockAdsRules.nextRewarded(
          random,
          const MockAdsScenario(fill: MockFill.never),
        ).filled,
        isFalse,
      );
    });
  });

  group('SupportRules (SUP-1 to SUP-4)', () {
    final today = LocalDate(2026, 10, 12);
    final yesterday = LocalDate(2026, 10, 11);

    test('the count belongs to its day and resets at local midnight', () {
      expect(SupportRules.countOn(null, today), 0);
      expect(SupportRules.countOn((count: 2, date: today), today), 2);
      expect(SupportRules.countOn((count: 3, date: yesterday), today), 0);
    });

    test('a completion adds one to today, or starts today at 1', () {
      expect(SupportRules.afterCompletion(null, today), (
        count: 1,
        date: today,
      ));
      expect(SupportRules.afterCompletion((count: 2, date: today), today), (
        count: 3,
        date: today,
      ));
      expect(SupportRules.afterCompletion((count: 3, date: yesterday), today), (
        count: 1,
        date: today,
      ));
    });

    SupportRow row(RewardedCount? stored, {bool allowed = true}) =>
        SupportRules.row(
          allowed: allowed,
          loaded: true,
          stored: stored,
          today: today,
        );

    test('the row: available under the cap, capped at 3 for today', () {
      expect(row(null), SupportRow.available);
      expect(row((count: 2, date: today)), SupportRow.available);
      expect(row((count: 3, date: today)), SupportRow.capped);
      expect(row((count: 3, date: yesterday)), SupportRow.available);
    });

    test('hidden while ads are off or the counter is not read yet', () {
      expect(row(null, allowed: false), SupportRow.hidden);
      expect(
        SupportRules.row(
          allowed: true,
          loaded: false,
          stored: null,
          today: today,
        ),
        SupportRow.hidden,
      );
    });

    test('the countdown runs 5 seconds and stops at 0', () {
      expect(SupportRules.secondsLeft(0), 5);
      expect(SupportRules.secondsLeft(4), 1);
      expect(SupportRules.secondsLeft(5), 0);
      expect(SupportRules.secondsLeft(9), 0);
    });
  });
}
