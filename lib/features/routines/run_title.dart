import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scaffold.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/run_order.dart';
import '../../shared/widgets/app_icon.dart';
import 'routine_providers.dart';
import 'run_flow.dart';

/// The Log header's title block in a routine run (wireframes 7 and 76 with
/// `routine`, LOG-2 (sprint 5)): the name over "Push day · 1 of 5" and a
/// small chevron; a tap opens the routine overview (wireframe 34). It
/// replaces the sprint 2 previous/next strip, also on the cardio page
/// (Q48). The plain title when no run is active or the exercise is not in
/// it.
class RunTitle extends ConsumerWidget {
  const RunTitle({super.key, required this.exerciseId, required this.title});

  final String exerciseId;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeRunProvider).value;
    // ROUT-19: its place on the routine page, not the stored one.
    final n = active == null
        ? null
        : RunOrder.positionOf(
            active,
            exerciseId,
            cardio: cardioIdsOf(ref.watch(exerciseSummariesProvider)),
          );
    if (n == null) return AppBarTitle(title, detail: true);
    final t = context.tokens;
    final text = context.text;
    final name = active!.routineName ?? Strings.workoutFallback;
    void open() => context.go(Routes.routineRun);

    // The InkWell's tap merges into this node; a second onTap here would
    // conflict and split off an unlabelled node.
    return Semantics(
      container: true,
      button: true,
      label: Strings.runTitleLabel(name, n.index, n.total),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.iconButton),
        onTap: open,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.minTouch),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The name stays its own heading; the label above reads the
              // routine line (LOG-2's accessibility label).
              Semantics(
                container: true,
                header: true,
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  // Markup: 22 px on a 26 px line.
                  style: text.detailTitle.copyWith(height: 26 / 22),
                ),
              ),
              const SizedBox(height: 1),
              ExcludeSemantics(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        Strings.runPosition(name, n.index, n.total),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        // Markup: 12 px muted on a 15 px line.
                        style: text.hint.copyWith(height: 15 / 12),
                      ),
                    ),
                    const SizedBox(width: AppSpace.xxs),
                    AppIcon(
                      AppIcons.chevronDown,
                      size: 10,
                      strokeWidth: 3,
                      color: t.muted,
                    ),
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
