import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/services/streak_banner.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../shared/widgets/flame_square.dart';

/// Shows the pending streak banner (STREAK-4, wireframe 40) over Home's
/// content while Home is the visible route: a floating card 20 dp from the
/// sides and 28 dp above the bottom edge that disappears by itself after
/// 5 seconds (`StreakBannerController.showFor`) or when tapped. Place it in
/// a [Stack] above the content.
class StreakBannerHost extends ConsumerStatefulWidget {
  const StreakBannerHost({super.key});

  @override
  ConsumerState<StreakBannerHost> createState() => _StreakBannerHostState();
}

class _StreakBannerHostState extends ConsumerState<StreakBannerHost> {
  PendingStreakBanner? _showing;

  void _dismiss() => ref.read(streakBannerProvider.notifier).dismiss();

  @override
  Widget build(BuildContext context) {
    final pending = ref.watch(streakBannerProvider);
    // Not while a pushed screen (the Log screen) covers Home; it waits.
    final visible = ModalRoute.of(context)?.isCurrent ?? true;
    if (pending == null) {
      _showing = null;
    } else if (visible && _showing != pending) {
      _showing = pending;
      // Starting the timer and storing the week are side effects: after
      // the frame, not during build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(ref.read(streakBannerProvider.notifier).shown(pending));
      });
    }
    final shown = _showing;
    return Positioned(
      left: AppSpace.screen,
      right: AppSpace.screen,
      bottom: 28,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: shown == null
            ? const SizedBox.shrink()
            : StreakBannerCard(weeks: shown.weeks, onTap: _dismiss),
      ),
    );
  }
}

/// The banner card: `raised` fill, `lineStrong` border, radius 18, a soft
/// shadow, a 40 dp flame square, the title (15 / 700) and the line (12,
/// muted). No close button: the whole card dismisses it.
class StreakBannerCard extends StatelessWidget {
  const StreakBannerCard({super.key, required this.weeks, required this.onTap});

  final int weeks;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return Semantics(
      container: true,
      button: true,
      liveRegion: true,
      label: Strings.streakBannerSemantics(weeks),
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
          decoration: BoxDecoration(
            color: t.raised,
            borderRadius: BorderRadius.circular(AppRadius.settingsCard),
            border: Border.all(color: t.lineStrong),
            boxShadow: [
              BoxShadow(
                color: t.floatShadow,
                offset: const Offset(0, 10),
                // CSS blur 28 is sigma 14; Flutter's sigma is
                // 0.57735 * blurRadius + 0.5.
                blurRadius: 23.4,
              ),
            ],
          ),
          child: Row(
            children: [
              const FlameSquare(
                size: 40,
                radius: AppRadius.flameSmall,
                glyph: 20,
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      Strings.streakTitle(weeks),
                      style: text.bodyStrong.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(Strings.streakBody(weeks), style: text.hint),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
