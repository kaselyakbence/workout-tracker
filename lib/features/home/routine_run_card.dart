import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/routine_run.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_icon.dart';

/// "Routine in progress" on Home (wireframe 36, ROUT-11): above the draft
/// banner while a run is active, with 12 below. Opens the run screen.
class RoutineRunCard extends ConsumerWidget {
  const RoutineRunCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeRunProvider).value;
    if (active == null) return const SizedBox.shrink();
    final t = context.tokens;
    final text = context.text;
    final progress = RunRules.progress(active.run, active.done);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.md),
      child: MergeSemantics(
        child: Semantics(
          button: true,
          child: AppCard(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
            // `primaryText`: the lime when dark, the darker accent when light.
            borderColor: t.primaryText,
            borderWidth: AppSize.accentOutline,
            onTap: () => context.push(Routes.routineRun),
            child: Row(
              children: [
                Container(
                  width: AppSize.iconBox,
                  height: AppSize.iconBox,
                  decoration: BoxDecoration(
                    color: t.primary,
                    borderRadius: BorderRadius.circular(AppRadius.iconButton),
                  ),
                  alignment: Alignment.center,
                  child: AppIcon(
                    AppIcons.play,
                    size: AppSize.iconSmall,
                    color: t.onPrimary,
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        Strings.routineInProgressTitle,
                        style: text.bannerTitle,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        Strings.routineProgressLine(
                          active.routineName ?? Strings.workoutFallback,
                          progress.done,
                          progress.total,
                        ),
                        style: text.hint,
                      ),
                    ],
                  ),
                ),
                AppIcon(AppIcons.chevronRight, size: 20, color: t.text),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
