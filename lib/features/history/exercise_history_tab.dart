import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/exercise_settings.dart';
import '../../domain/metrics.dart';
import '../../domain/models/models.dart';
import '../../domain/records.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/icon_square_button.dart';
import '../../shared/widgets/set_row.dart';
import '../records/record_providers.dart';
import '../records/record_widgets.dart';

/// Finished entries of one exercise, newest first (HIST-1), live.
final exerciseHistoryProvider = StreamProvider.autoDispose
    .family<List<EntryDetail>, String>(
      (ref, exerciseId) => ref
          .watch(entryRepositoryProvider)
          .watchFinishedForExercise(exerciseId),
    );

/// The History tab (wireframes 8 and 19): one card per finished entry with
/// date, time, `N sets · M reps`, the sets stacked and an edit button.
class ExerciseHistoryTab extends ConsumerWidget {
  const ExerciseHistoryTab({
    super.key,
    required this.exercise,
    required this.onLogSet,
  });

  final Exercise exercise;

  /// Switches to the Log tab (the empty state's "Log a set").
  final VoidCallback onLogSet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(exerciseHistoryProvider(exercise.id)).value;
    if (entries == null) return const SizedBox.shrink();
    if (entries.isEmpty) {
      return EmptyState(
        icon: AppIcons.history,
        title: Strings.historyEmptyTitle,
        message: Strings.historyEmptyBody,
        actionLabel: Strings.logASet,
        actionIcon: null,
        onAction: onLogSet,
        bottomPadding: 60,
      );
    }
    // PR-6: the Records strip above the sessions and the RECORD mark on
    // the sets that hold a record (none while the records load).
    final records =
        ref.watch(exerciseRecordsProvider(exercise.id)).value ??
        ExerciseRecords.empty;
    final strip = records.isEmpty ? 0 : 1;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        14,
        AppSpace.screen,
        AppSpace.screen,
      ),
      itemCount: entries.length + strip,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpace.md),
      itemBuilder: (_, i) => i < strip
          ? _ExerciseRecordsStrip(exercise: exercise, records: records)
          : HistoryEntryCard(
              entry: entries[i - strip],
              recordSetIds: records.holderSetIds,
            ),
    );
  }
}

/// One finished entry (wireframe 8 card). Also used by History (all).
class HistoryEntryCard extends ConsumerWidget {
  const HistoryEntryCard({
    super.key,
    required this.entry,
    this.recordSetIds = const {},
  });

  final EntryDetail entry;

  /// The sets that hold a record: they get the RECORD mark and their text
  /// in `primaryText` (PR-6). Empty on History (all).
  final Set<String> recordSetIds;

  // The edit button overlaps the card's padding as drawn (margin -8): a
  // 44 dp square 6 dp below the top and 8 dp in from the right (inside
  // the border). The time ends 2 dp left of it.
  static const _editTop = 6.0;
  static const _editRight = 8.0;
  static const _timeRight = AppSize.iconButton + _editRight + 2 - 16;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final text = context.text;
    final unit = entry.exercise.effectiveWeightUnit(
      ref.watch(currentSettingsProvider),
    );
    final numbers = ref.watch(numberFormatterProvider);
    final dates = ref.watch(dateFormatterProvider);
    final at = entry.entry.performedAt;
    final sets = entry.setData;
    final date = dates.entryDate(at.localDate);
    final time = dates.time(
      at,
      force24h: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        border: Border.all(color: t.border),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // The header row is 28 high (the 44 dp button minus its
                  // -8 margins); the time ends 2 dp left of the button.
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 28),
                    child: Row(
                      children: [
                        Expanded(child: Text(date, style: text.cardTitle)),
                        Padding(
                          padding: const EdgeInsets.only(right: _timeRight),
                          child: Text(time, style: text.monoSmall),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    Strings.setsAndReps(sets.length, totalReps(sets)),
                    style: text.secondary,
                  ),
                  const SizedBox(height: AppSpace.xs),
                  for (var i = 0; i < sets.length; i++)
                    StackedSetRow(
                      number: i + 1,
                      text: numbers.set(sets[i].reps, sets[i].weightKg, unit),
                      accent: recordSetIds.contains(entry.sets[i].id),
                      trailing: recordSetIds.contains(entry.sets[i].id)
                          ? const RecordMark()
                          : null,
                    ),
                ],
              ),
            ),
          ),
          Positioned(
            top: _editTop,
            right: _editRight,
            child: IconSquareButton(
              icon: AppIcons.pencil,
              iconSize: AppSize.iconSmall,
              semanticLabel: Strings.editSession,
              onPressed: () => context.push(Routes.editEntry(entry.entry.id)),
            ),
          ),
        ],
      ),
    );
  }
}

/// The Records strip of one exercise (PR-6): Heaviest and Best set volume,
/// or Most reps for a Reps only exercise, each with its value and date.
class _ExerciseRecordsStrip extends ConsumerWidget {
  const _ExerciseRecordsStrip({required this.exercise, required this.records});

  final Exercise exercise;
  final ExerciseRecords records;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final numbers = ref.watch(numberFormatterProvider);
    final dates = ref.watch(dateFormatterProvider);
    final unit = exercise.effectiveWeightUnit(
      ref.watch(currentSettingsProvider),
    );
    return RecordsStrip(
      columns: [
        for (final kind in records.kinds)
          if (kind.announced)
            (
              label: recordStripLabel(kind),
              value: recordValueText(numbers, kind, records[kind]!.best, unit),
              date: dates.mediumDate(
                records[kind]!.best.set.performedAt.localDate,
              ),
            ),
      ],
    );
  }
}
