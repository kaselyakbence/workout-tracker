import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scaffold.dart';
import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/relative_time.dart';
import '../../core/strings.dart';
import '../../core/time.dart';
import '../../domain/models/models.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_fab.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/icon_square_button.dart';
import 'routine_providers.dart';
import 'run_flow.dart';

/// A routine before it starts (wireframe 37, ROUT-14): its exercises with
/// when each was last done, a play button that starts the run, and cards
/// that start it at that exercise (A29).
class RoutineScreen extends ConsumerWidget {
  const RoutineScreen({super.key, required this.routineId});

  final String routineId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routine = ref
        .watch(routinesProvider)
        .value
        ?.where((r) => r.id == routineId)
        .firstOrNull;
    final summaries = ref.watch(exerciseSummariesProvider);
    return AppScaffold(
      title: routine?.name ?? '',
      leading: AppBarLeading.back,
      detailTitle: true,
      actions: [
        IconSquareButton(
          icon: AppIcons.pencil,
          iconSize: 20,
          semanticLabel: Strings.editRoutine,
          onPressed: () => context.push(Routes.editRoutine(routineId)),
        ),
      ],
      floatingActionButton: routine == null
          ? null
          : AppFab(
              icon: AppIcons.play,
              semanticLabel: Strings.startRoutine,
              onPressed: () => unawaited(startRoutine(context, ref, routine)),
            ),
      body: routine == null || summaries == null
          ? const SizedBox.shrink()
          : _Body(routine: routine, summaries: summaries),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.routine, required this.summaries});

  final Routine routine;
  final Map<String, ExerciseSummary> summaries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = LocalDate.fromDateTime(ref.watch(clockProvider).now());
    final ids = routine.exerciseIds;
    return ListView.builder(
      // Bottom padding keeps the last card clear of the play button.
      padding: const EdgeInsets.only(bottom: 104),
      itemCount: ids.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) return _Hint(count: ids.length);
        final summary = summaries[ids[i - 1]];
        if (summary == null) return const SizedBox.shrink();
        return Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpace.screen,
            i == 1 ? 0 : AppSpace.sm,
            AppSpace.screen,
            0,
          ),
          child: RoutineExerciseCard(
            summary: summary,
            meta: routineExerciseMeta(summary, today),
            onTap: () => unawaited(
              startRoutine(
                context,
                ref,
                routine,
                atExerciseId: summary.exercise.id,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Its own widget so it reads the theme from its own context (a list
/// builder's context keeps stale colours after a theme switch).
class _Hint extends StatelessWidget {
  const _Hint({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.screen,
      0,
      AppSpace.screen,
      AppSpace.md,
    ),
    child: Text(Strings.routineHint(count), style: context.text.inlineMuted),
  );
}

/// `{category} · last completed {relative}` or `{category} · never logged`
/// (ROUT-14, FMT-1).
String routineExerciseMeta(ExerciseSummary s, LocalDate today) {
  final last = s.lastCompleted;
  return [
    ?s.category?.name,
    if (last == null)
      Strings.neverLogged
    else
      Strings.lastCompleted(
        formatRelativeAge(relativeAge(last.localDate, today)),
      ),
  ].join(Strings.metaSeparator);
}

/// A routine exercise row (wireframe 37): name, meta and a chevron, with a
/// "Hidden" tag for a hidden exercise (ROUT-3).
class RoutineExerciseCard extends StatelessWidget {
  const RoutineExerciseCard({
    super.key,
    required this.summary,
    required this.meta,
    required this.onTap,
  });

  final ExerciseSummary summary;
  final String meta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return AppCard(
      minHeight: AppSize.routineRowMinHeight,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.lg,
        vertical: AppSpace.sm,
      ),
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(summary.exercise.name, style: text.rowTitle),
                    ),
                    if (summary.exercise.hidden) ...[
                      const SizedBox(width: AppSpace.xs),
                      const HiddenTag(),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(meta, style: text.secondary),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.xs),
          AppIcon(AppIcons.chevronRight, size: 20, color: t.text),
        ],
      ),
    );
  }
}

/// The small outlined "Hidden" tag (ROUT-3), styled like the drawer's
/// former "Soon" tag.
class HiddenTag extends StatelessWidget {
  const HiddenTag({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.soonTag),
        border: Border.all(color: context.tokens.border),
      ),
      child: Text(Strings.hiddenTag, style: context.text.caption),
    );
  }
}
