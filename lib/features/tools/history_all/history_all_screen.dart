import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_scaffold.dart';
import '../../../app/providers.dart';
import '../../../app/routes.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/strings.dart';
import '../../../core/time.dart';
import '../../../data/providers.dart';
import '../../../domain/calendar_rules.dart';
import '../../../domain/exercise_settings.dart';
import '../../../domain/models/models.dart';
import '../../../shared/entry_time_pickers.dart';
import '../../../shared/widgets/app_icon.dart';
import '../../../shared/widgets/date_range_chips.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/icon_square_button.dart';
import '../../../shared/widgets/set_row.dart';

/// Finished entries of all exercises with local dates in a range, newest
/// first, live.
final entriesInRangeProvider = StreamProvider.autoDispose
    .family<List<EntryDetail>, ({LocalDate from, LocalDate to})>(
      (ref, r) =>
          ref.watch(entryRepositoryProvider).watchFinishedInRange(r.from, r.to),
    );

/// Whether any finished entry exists (HOME-7, SCREENS 21).
final hasFinishedEntriesProvider = StreamProvider.autoDispose<bool>(
  (ref) => ref.watch(entryRepositoryProvider).watchHasFinishedEntries(),
);

/// History (all) (wireframes 11 and 21): a date range (default the last 7
/// days) and every finished entry in it, newest first, each with an edit
/// button to Edit session (25).
class HistoryAllScreen extends ConsumerStatefulWidget {
  const HistoryAllScreen({super.key, this.from, this.to});

  /// Optional initial range (the Calendar's day card, CAL-4).
  final LocalDate? from;
  final LocalDate? to;

  @override
  ConsumerState<HistoryAllScreen> createState() => _HistoryAllScreenState();
}

class _HistoryAllScreenState extends ConsumerState<HistoryAllScreen> {
  late LocalDate _from;
  late LocalDate _to;

  @override
  void initState() {
    super.initState();
    final range = HistoryRange.defaultFor(zonedNow(ref).localDate);
    _from = widget.from ?? range.from;
    _to = widget.to ?? range.to;
    if (_to.compareTo(_from) < 0) _to = _from;
  }

  @override
  Widget build(BuildContext context) {
    final dates = ref.watch(dateFormatterProvider);
    final entries = ref.watch(entriesInRangeProvider((from: _from, to: _to)));
    final hasAny = ref.watch(hasFinishedEntriesProvider);

    Widget body;
    if (!entries.hasValue || !hasAny.hasValue) {
      body = const SizedBox.shrink();
    } else if (!hasAny.value!) {
      body = EmptyState(
        icon: AppIcons.history,
        title: Strings.historyEmptyTitle,
        message: Strings.historyAllEmptyBody,
        actionLabel: Strings.logAnExercise,
        actionIcon: null,
        onAction: () => context.go(Routes.exercises),
      );
    } else if (entries.value!.isEmpty) {
      body = const EmptyState(
        icon: AppIcons.history,
        title: Strings.rangeEmptyTitle,
        message: Strings.rangeEmptyBody,
      );
    } else {
      final list = entries.value!;
      body = ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.screen,
          14,
          AppSpace.screen,
          AppSpace.screen,
        ),
        itemCount: list.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpace.md),
        itemBuilder: (_, i) => HistoryAllCard(entry: list[i]),
      );
    }

    return AppScaffold(
      title: Strings.titleHistory,
      leading: AppBarLeading.back,
      leadingSemanticLabel: Strings.backToTools,
      detailTitle: true,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
            child: DateRangeChips(
              from: _from,
              to: _to,
              today: zonedNow(ref).localDate,
              format: dates.shortDate,
              onChanged: (from, to) => setState(() {
                _from = from;
                _to = to;
              }),
            ),
          ),
          Expanded(child: body),
        ],
      ),
    );
  }
}

/// One entry on History (all) (wireframe 11): exercise name with an edit
/// button, date and time below, sets stacked.
class HistoryAllCard extends ConsumerWidget {
  const HistoryAllCard({super.key, required this.entry});

  final EntryDetail entry;

  // The edit button overlaps the padding as drawn (margin −10): 44 dp,
  // 4 below the inner top and 6 in from the right.
  static const _editTop = 14.0 - 10;
  static const _editRight = 16.0 - 10;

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
    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        border: Border.all(color: t.line),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 24 high: the 44 dp button minus its −10 margins.
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 24),
                    child: Padding(
                      padding: const EdgeInsets.only(
                        right: AppSize.iconButton - 10,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          entry.exercise.name,
                          style: text.entryTitle,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpace.xxs),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: Text(
                          dates.entryDate(at.localDate),
                          style: text.secondary,
                        ),
                      ),
                      Text(
                        dates.time(
                          at,
                          force24h: MediaQuery.alwaysUse24HourFormatOf(context),
                        ),
                        style: text.monoSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.xs),
                  for (var i = 0; i < sets.length; i++)
                    StackedSetRow(
                      number: i + 1,
                      text: numbers.set(sets[i].reps, sets[i].weightKg, unit),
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
              semanticLabel: Strings.editEntryOf(entry.exercise.name),
              onPressed: () => context.push(Routes.editEntry(entry.entry.id)),
            ),
          ),
        ],
      ),
    );
  }
}
