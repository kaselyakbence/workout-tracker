import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scaffold.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/models/models.dart';
import '../../domain/routine_run.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_fab.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/empty_state.dart';
import 'routine_providers.dart';
import 'run_flow.dart';

/// Routines (wireframes 31 and 32, ROUT-2).
class RoutinesScreen extends ConsumerWidget {
  const RoutinesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routines = ref.watch(routinesProvider);
    final empty = routines.value?.isEmpty ?? false;
    return AppScaffold(
      title: Strings.navRoutines,
      floatingActionButton: routines.hasValue && !empty
          ? AppFab(
              semanticLabel: Strings.newRoutine,
              onPressed: () => context.push(Routes.newRoutine),
            )
          : null,
      body: switch (routines) {
        AsyncData(:final value) when value.isEmpty => EmptyState(
          icon: AppIcons.routines,
          title: Strings.routinesEmptyTitle,
          message: Strings.routinesEmptyBody,
          actionLabel: Strings.newRoutine,
          onAction: () => context.push(Routes.newRoutine),
        ),
        AsyncData(:final value) => _RoutineList(routines: value),
        AsyncError(:final error) => Center(child: Text('$error')),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _RoutineList extends ConsumerWidget {
  const _RoutineList({required this.routines});

  final List<Routine> routines;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeRunProvider).value;
    final summaries = ref.watch(exerciseSummariesProvider);
    return ListView.separated(
      // Bottom padding keeps the last card clear of the FAB.
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        AppSpace.xs,
        AppSpace.screen,
        104,
      ),
      itemCount: routines.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpace.md),
      itemBuilder: (context, i) {
        final r = routines[i];
        return _RoutineCard(
          routine: r,
          run: active?.run.routineId == r.id ? active : null,
          names: [
            for (final id in r.exerciseIds) summaries?[id]?.exercise.name ?? '',
          ],
        );
      },
    );
  }
}

class _RoutineCard extends ConsumerWidget {
  const _RoutineCard({
    required this.routine,
    required this.run,
    required this.names,
  });

  final Routine routine;

  /// The active run, when it belongs to this routine.
  final ActiveRun? run;
  final List<String> names;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final text = context.text;
    final run = this.run;
    final progress = run == null ? null : RunRules.progress(run.run, run.done);
    void play() => unawaited(startRoutine(context, ref, routine));
    return AppCard(
      radius: AppRadius.tile,
      borderColor: run == null ? null : t.accentText,
      borderWidth: run == null ? AppSize.border : 1.5,
      onTap: () => context.push(
        run == null ? Routes.routine(routine.id) : Routes.routineRun,
      ),
      child: Row(
        children: [
          Expanded(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(routine.name, style: text.entryTitle),
                  const SizedBox(height: 3),
                  Text(
                    progress == null
                        ? Strings.exerciseCount(routine.exerciseIds.length)
                        : Strings.routineInProgress(
                            progress.done,
                            progress.total,
                          ),
                    style: text.secondary.copyWith(
                      color: progress == null ? t.muted : t.accentText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    names.where((n) => n.isNotEmpty).join(', '),
                    style: text.secondary.copyWith(height: 1.4),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpace.md),
          PlayButton(
            size: 52,
            radius: AppRadius.button,
            iconSize: 22,
            semanticLabel: run == null
                ? Strings.startRoutineNamed(routine.name)
                : Strings.resumeRoutineNamed(routine.name),
            onPressed: play,
          ),
        ],
      ),
    );
  }
}

/// The accent rounded-square play button (wireframes 31, 36, 37).
class PlayButton extends StatelessWidget {
  const PlayButton({
    super.key,
    required this.size,
    required this.radius,
    required this.iconSize,
    required this.semanticLabel,
    required this.onPressed,
  });

  final double size;
  final double radius;
  final double iconSize;
  final String semanticLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shape = BorderRadius.circular(radius);
    return Semantics(
      container: true,
      button: true,
      label: semanticLabel,
      onTap: onPressed,
      excludeSemantics: true,
      child: Material(
        color: t.accent,
        borderRadius: shape,
        child: InkWell(
          borderRadius: shape,
          onTap: onPressed,
          child: SizedBox.square(
            dimension: size,
            child: Center(
              child: AppIcon(AppIcons.play, size: iconSize, color: t.onAccent),
            ),
          ),
        ),
      ),
    );
  }
}
