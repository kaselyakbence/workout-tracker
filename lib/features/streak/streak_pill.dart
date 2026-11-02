import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../core/time.dart';
import '../../data/providers.dart';
import '../../domain/streaks.dart';
import '../../shared/widgets/app_icon.dart';
import 'streak_sheet.dart';

/// The streak and the last 12 weeks, live (STREAK-10 to STREAK-14), or
/// null while the finished entries load. "Today" is read again when the
/// entries or the week start change and when the app returns from the
/// background ([resumeCountProvider]).
final streakSheetProvider = Provider.autoDispose<StreakSheet?>((ref) {
  final instants = ref.watch(finishedInstantsProvider).value;
  if (instants == null) return null;
  final weekStart = ref.watch(
    currentSettingsProvider.select((s) => s.weekStart),
  );
  ref.watch(resumeCountProvider);
  final today = ZonedInstant.fromDateTime(
    ref.watch(clockProvider).now(),
  ).localDate;
  return StreakRules.sheet(
    Workouts.spans(instants),
    today: today,
    weekStart: weekStart,
  );
});

/// The header's streak pill (STREAK-10, screen 1): "N week streak" with the
/// accent flame, 36 dp inside a 44 dp target, 8 dp after the title. Hidden
/// while the streak is 0. Opens the streak sheet (STREAK-11).
///
/// On a narrow screen with large text the pill leaves the title at least
/// [minTitleWidth] and its own text ellipsizes, so the header row never
/// overflows; the title ellipsizes in what is left.
class StreakPill extends ConsumerWidget {
  const StreakPill({super.key});

  static const minTitleWidth = 96.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weeks = ref.watch(streakSheetProvider)?.current ?? 0;
    if (weeks == 0) return const SizedBox.shrink();
    final t = context.tokens;
    void open() => showStreakSheet(context);
    const radius = BorderRadius.all(Radius.circular(AppRadius.streakPill));
    return ConstrainedBox(
      constraints: BoxConstraints(
        // The header: 12 dp padding each side, the 44 dp menu button and
        // the 8 dp gaps before the title and before the pill.
        maxWidth:
            MediaQuery.sizeOf(context).width -
            2 * AppSpace.md -
            AppSize.iconButton -
            AppSpace.xs -
            minTitleWidth,
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: AppSpace.xs),
        child: Semantics(
          button: true,
          label: Strings.streakPillSemantics(weeks),
          onTap: open,
          excludeSemantics: true,
          child: GestureDetector(
            // The 44 dp target around the 36 dp pill.
            behavior: HitTestBehavior.opaque,
            onTap: open,
            child: SizedBox(
              height: AppSize.minTouch,
              child: Center(
                widthFactor: 1,
                child: Material(
                  color: t.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: radius,
                    side: BorderSide(color: t.border),
                  ),
                  child: InkWell(
                    onTap: open,
                    borderRadius: radius,
                    child: SizedBox(
                      height: AppSize.streakPillHeight,
                      child: Padding(
                        // The wireframe's 0 14 0 11 plus the painted border.
                        padding: const EdgeInsetsDirectional.only(
                          start: 11 + AppSize.border,
                          end: 14 + AppSize.border,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // A mark on the surface: primaryText, so it stays
                            // visible in light mode (D26).
                            // The centred flame, like the sheet's (FIX-38c).
                            AppIcon(
                              AppIcons.flameCentred,
                              size: AppSize.chipIcon,
                              color: t.primaryText,
                            ),
                            const SizedBox(width: 7),
                            Flexible(
                              child: Text(
                                Strings.streakPill(weeks),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.text.bannerTitle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
