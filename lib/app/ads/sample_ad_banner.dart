import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../../domain/ads.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';

/// The mock banner's neutral placeholder creative (ADS-4; boards 75, 76,
/// 85): an icon block, two text bars, an Install button and the "Ad"
/// corner badge, [BannerReady.heightDp] tall. The variants differ in the
/// block's shape and the bars' lengths. The SAMPLE AD separator above it is
/// the slot's (ADS-6, V6), not the creative's.
class SampleAdBanner extends StatelessWidget {
  const SampleAdBanner({super.key, required this.ad});

  final BannerReady ad;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final (blockRadius, title, line) = switch (ad.creative) {
      AdCreative.first => (9.0, 0.60, 0.85),
      AdCreative.second => (19.0, 0.45, 0.70),
      AdCreative.third => (4.0, 0.72, 0.55),
    };
    Widget bar(double widthFactor, double height, Color color) =>
        FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: widthFactor,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(height / 2),
            ),
          ),
        );
    return Semantics(
      image: true,
      label: Strings.exampleAd,
      excludeSemantics: true,
      child: Container(
        height: ad.heightDp.toDouble(),
        color: AdColors.background,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 12, 0),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AdColors.block,
                      borderRadius: BorderRadius.circular(blockRadius),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        bar(title, 8, AdColors.bar),
                        const SizedBox(height: 7),
                        bar(line, 6, AdColors.block),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    height: 30,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AdColors.button,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Text(
                      Strings.adInstall,
                      style: text.hint.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AdColors.onDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              top: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: const BoxDecoration(
                  color: AdColors.badge,
                  borderRadius: BorderRadius.only(
                    bottomRight: Radius.circular(6),
                  ),
                ),
                child: Text(
                  Strings.adBadge,
                  style: text.hint.copyWith(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: AdColors.onDark,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
