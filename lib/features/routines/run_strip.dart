import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/routine_run.dart';
import '../../shared/widgets/app_icon.dart';
import 'routine_providers.dart';

/// The previous/next strip at the top of the Log bottom bar when the
/// exercise was opened from a routine or its run (wireframe 38, ROUT-15).
/// Nothing when no run is active or the exercise is not in it.
class RunStrip extends ConsumerWidget {
  const RunStrip({super.key, required this.exerciseId});

  final String exerciseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final text = context.text;
    final active = ref.watch(activeRunProvider).value;
    final summaries = ref.watch(exerciseSummariesProvider);
    if (active == null) return const SizedBox.shrink();
    final n = RunRules.neighbours(active.run, exerciseId);
    if (n == null) return const SizedBox.shrink();
    String? nameOf(String? id) =>
        id == null ? null : summaries?[id]?.exercise.name;
    final previous = nameOf(n.previous?.exerciseId);
    final next = nameOf(n.next?.exerciseId);
    void open(String id) => context.pushReplacement(Routes.exerciseInRun(id));

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpace.xs),
      padding: const EdgeInsets.only(bottom: AppSpace.xs),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: t.line)),
      ),
      child: Row(
        children: [
          _Arrow(
            icon: AppIcons.back,
            label: Strings.previousExercise(previous),
            onTap: n.previous == null
                ? null
                : () => open(n.previous!.exerciseId),
          ),
          const SizedBox(width: AppSpace.xs),
          Expanded(
            child: Semantics(
              button: true,
              label: Strings.openRun,
              onTap: () => context.go(Routes.routineRun),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.iconButton),
                onTap: () => context.go(Routes.routineRun),
                child: Column(
                  children: [
                    Text(
                      Strings.runPosition(
                        active.routineName ?? Strings.workoutFallback,
                        n.index,
                        n.total,
                      ),
                      textAlign: TextAlign.center,
                      style: text.bannerTitle,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      next == null ? Strings.runLast : Strings.runNext(next),
                      textAlign: TextAlign.center,
                      style: text.hint,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpace.xs),
          _Arrow(
            icon: AppIcons.forward,
            label: Strings.nextExercise(next),
            onTap: n.next == null ? null : () => open(n.next!.exerciseId),
          ),
        ],
      ),
    );
  }
}

/// A 52 × 44 arrow; `lineDashed` when there is nowhere to go.
class _Arrow extends StatelessWidget {
  const _Arrow({required this.icon, required this.label, required this.onTap});

  final AppIconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.iconButton),
        onTap: onTap,
        child: SizedBox(
          width: AppSize.stripArrowWidth,
          height: AppSize.minTouch,
          child: Center(
            child: AppIcon(
              icon,
              size: 22,
              strokeWidth: 2.2,
              color: onTap == null ? t.lineDashed : t.text,
            ),
          ),
        ),
      ),
    );
  }
}
