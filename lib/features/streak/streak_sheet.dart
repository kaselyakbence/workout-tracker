import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../domain/streaks.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/flame_square.dart';
import 'streak_pill.dart';

/// The streak details sheet (STREAK-11 to STREAK-13, screen 40): padding
/// 10 / 20 / 22, the flame block with the current and best streak, a
/// hairline, then the last 12 weeks as static dots.
Future<void> showStreakSheet(BuildContext context) => showAppBottomSheet<void>(
  context: context,
  title: null,
  semanticLabel: Strings.streakDetails,
  topGap: 10,
  handleGap: 14,
  bottomGap: 22,
  builder: (_) => const _StreakSheetBody(),
);

class _StreakSheetBody extends ConsumerWidget {
  const _StreakSheetBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sheet = ref.watch(streakSheetProvider);
    if (sheet == null) return const SizedBox.shrink();
    final t = context.tokens;
    final text = context.text;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          label: Strings.streakSemantics(sheet.current, sheet.best),
          excludeSemantics: true,
          child: Row(
            children: [
              const FlameSquare(),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(Strings.weeks(sheet.current), style: text.streakValue),
                    const SizedBox(height: 1),
                    Text(Strings.currentStreakNote, style: text.secondary),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(Strings.best, style: text.caption),
                  const SizedBox(height: 1),
                  Text(Strings.weeks(sheet.best), style: text.monoSet),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(height: AppSize.border, color: t.line),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  Strings.lastTwelveWeeks.toUpperCase(),
                  style: text.sectionLabel,
                ),
              ),
            ),
            Text(
              Strings.weeksOf(sheet.trained, StreakRules.windowWeeks),
              style: text.monoSmall,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Semantics(
          image: true,
          label: Strings.streakDotsSemantics(
            trained: sheet.trained,
            current: sheet.current,
            thisWeekOpen: sheet.thisWeekOpen,
          ),
          excludeSemantics: true,
          child: _WeekDots(
            weeks: sheet.weeks,
            thisWeekOpen: sheet.thisWeekOpen,
          ),
        ),
        const SizedBox(height: 6),
        ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(Strings.twelveWeeksAgo, style: text.caption),
              Text(Strings.thisWeek, style: text.caption),
            ],
          ),
        ),
      ],
    );
  }
}

/// 12 static 22 dp dots spread across the width, oldest first (STREAK-12,
/// STREAK-13): accent for a trained week, `line` for a missed one, and an
/// accent ring for this week until it has a finished workout.
class _WeekDots extends StatelessWidget {
  const _WeekDots({required this.weeks, required this.thisWeekOpen});

  final List<bool> weeks;
  final bool thisWeekOpen;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    // This week's dot, ringed while it is open (StreakSheet.thisWeekOpen).
    final ring = thisWeekOpen ? weeks.length - 1 : -1;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < weeks.length; i++)
          Container(
            width: AppSize.streakDot,
            height: AppSize.streakDot,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              // Dots are marks: accentText keeps them visible in light
              // mode (D26).
              color: weeks[i]
                  ? t.accentText
                  : i == ring
                  ? null
                  : t.line,
              border: i == ring
                  ? Border.all(
                      color: t.accentText,
                      width: AppSize.streakDotRing,
                    )
                  : null,
            ),
          ),
      ],
    );
  }
}
