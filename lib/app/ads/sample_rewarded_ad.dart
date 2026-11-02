import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/strings.dart';
import '../../domain/ads.dart';
import '../app_scaffold.dart';
import '../routes.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';

/// The mock's full-screen sample ad (SUP-2, not wireframed): a placeholder
/// creative in the banner's neutral colours ([AdColors], fixed in both
/// themes) with a 5 second countdown. Closing it early (the X, the edge
/// swipe, system Back) pops with nothing, which the gateway reads as
/// [ClosedEarly]; the countdown's end pops with [RewardEarned].
class SampleRewardedAdScreen extends StatefulWidget {
  const SampleRewardedAdScreen({super.key});

  @override
  State<SampleRewardedAdScreen> createState() => _SampleRewardedAdState();
}

class _SampleRewardedAdState extends State<SampleRewardedAdScreen> {
  Timer? _ticker;
  int _elapsed = 0;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _tick() {
    if (!mounted) return;
    setState(() => _elapsed++);
    if (SupportRules.secondsLeft(_elapsed) == 0) {
      _ticker?.cancel();
      context.pop(const RewardEarned());
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final left = SupportRules.secondsLeft(_elapsed);
    return AppScaffold(
      title: Strings.sampleAdTitle,
      leading: AppBarLeading.close,
      leadingSemanticLabel: Strings.closeSampleAd,
      detailTitle: true,
      actions: [
        Semantics(
          label: Strings.sampleAdSecondsLeft(left),
          liveRegion: true,
          excludeSemantics: true,
          child: Container(
            width: AppSize.minTouch,
            height: AppSize.minTouch,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: t.border),
            ),
            child: Text('$left', style: context.text.monoValue),
          ),
        ),
      ],
      body: const Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpace.screen,
          AppSpace.xxs,
          AppSpace.screen,
          AppSpace.screen,
        ),
        child: _SampleCreative(),
      ),
    );
  }
}

/// The full-screen placeholder: an icon block, two text bars and an
/// Install button (not tappable: nothing leaves the phone, ADS-13), with
/// the "Ad" corner badge.
class _SampleCreative extends StatelessWidget {
  const _SampleCreative();

  static const _radius = AppRadius.settingsCard;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    Widget bar(double widthFactor, double height, Color color) =>
        FractionallySizedBox(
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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_radius),
        child: ColoredBox(
          color: AdColors.background,
          child: Stack(
            children: [
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: AdColors.block,
                          borderRadius: BorderRadius.circular(22),
                        ),
                      ),
                      const SizedBox(height: 28),
                      bar(0.6, 12, AdColors.bar),
                      const SizedBox(height: 12),
                      bar(0.85, 8, AdColors.block),
                      const SizedBox(height: 8),
                      bar(0.7, 8, AdColors.block),
                      const SizedBox(height: 32),
                      Container(
                        height: AppSize.minTouch,
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        decoration: BoxDecoration(
                          color: AdColors.button,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Center(
                          widthFactor: 1,
                          child: Text(
                            Strings.adInstall,
                            style: text.buttonCompact.copyWith(
                              color: AdColors.onDark,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                top: 0,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(10, 3, 8, 3),
                  decoration: const BoxDecoration(
                    color: AdColors.badge,
                    borderRadius: BorderRadius.only(
                      bottomRight: Radius.circular(8),
                    ),
                  ),
                  child: Text(
                    Strings.adBadge,
                    style: text.hint.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AdColors.onDark,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The mock gateway's presenter: pushes [Routes.sampleAd] and reads how
/// it ended (SUP-2).
Future<RewardedOutcome> presentSampleRewardedAd(BuildContext context) async =>
    await GoRouter.of(context).push<RewardedOutcome>(Routes.sampleAd) ??
    const ClosedEarly();
