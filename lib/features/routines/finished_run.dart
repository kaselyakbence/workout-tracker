import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/models/models.dart';
import '../../domain/rating.dart';

/// One finished run, live: the rating page and the Finished Routine page.
final completionProvider = StreamProvider.autoDispose
    .family<RoutineCompletion?, String>(
      (ref, id) => ref.watch(routineCompletionRepositoryProvider).watchById(id),
    );

/// Its finished sessions, newest first (RATE-12).
final completionEntriesProvider = StreamProvider.autoDispose
    .family<List<EntryDetail>, String>(
      (ref, id) =>
          ref.watch(entryRepositoryProvider).watchFinishedOfCompletion(id),
    );

/// "Mon, 12 Oct 2026 · 42 min" (RATE-2), or with [times]
/// "Mon, 12 Oct 2026 · 17:05 to 17:47 · 42 min" (RATE-8).
class RunDateLine extends ConsumerWidget {
  const RunDateLine({super.key, required this.completion, this.times = false});

  final RoutineCompletion completion;
  final bool times;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dates = ref.watch(dateFormatterProvider);
    final force24h = MediaQuery.alwaysUse24HourFormatOf(context);
    final start = completion.startedAt;
    final minutes = RatingRules.minutes(
      startedAt: completion.startedAtMillis,
      finishedAt: completion.finishedAt.utcMillis,
    );
    return Text(
      [
        dates.entryDate(start.localDate),
        if (times)
          Strings.runTimes(
            dates.time(start, force24h: force24h),
            dates.time(completion.finishedAt, force24h: force24h),
          ),
        Strings.durationMinutes(
          ref.watch(numberFormatterProvider).integer(minutes),
        ),
      ].join(' · '),
      style: context.text.inlineMuted,
    );
  }
}
