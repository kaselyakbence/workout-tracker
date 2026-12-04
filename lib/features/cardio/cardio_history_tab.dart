import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../domain/cardio_intervals.dart';
import '../../domain/models/models.dart';
import '../../shared/cardio_text.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/cardio_rows.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/icon_square_button.dart';
import '../../shared/widgets/set_row.dart';
import 'cardio_providers.dart';

/// The cardio History tab (wireframe 29, CARDIO-8): one card per finished
/// session, newest first, with date, time, the edit pencil and the stacked
/// label/value rows.
class CardioHistoryTab extends ConsumerWidget {
  const CardioHistoryTab({
    super.key,
    required this.exercise,
    required this.onLog,
  });

  final Exercise exercise;

  /// Switches to the Log tab (the empty state's button).
  final VoidCallback onLog;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(cardioHistoryProvider(exercise.id)).value;
    if (entries == null) return const SizedBox.shrink();
    if (entries.isEmpty) {
      return EmptyState(
        icon: AppIcons.history,
        title: Strings.historyEmptyTitle,
        message: Strings.cardioHistoryEmptyBody,
        actionLabel: Strings.logASession,
        actionIcon: null,
        onAction: onLog,
        bottomPadding: 60,
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        14,
        AppSpace.screen,
        AppSpace.screen,
      ),
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpace.md),
      itemBuilder: (_, i) => CardioHistoryCard(entry: entries[i]),
    );
  }
}

/// One finished cardio session (wireframe 29 History, boards 160 and 161):
/// the header row as on the strength History card, then the rows 8 below
/// with totals and averages (INT-7), and for more than one interval a
/// 44 dp Intervals row that opens the interval list.
class CardioHistoryCard extends ConsumerStatefulWidget {
  const CardioHistoryCard({super.key, required this.entry});

  final EntryDetail entry;

  @override
  ConsumerState<CardioHistoryCard> createState() => _CardioHistoryCardState();
}

class _CardioHistoryCardState extends ConsumerState<CardioHistoryCard> {
  bool _open = false;

  // As `HistoryEntryCard`: the pencil overlaps the padding (margin -8).
  static const _editTop = 6.0;
  static const _editRight = 8.0;
  static const _timeRight = AppSize.iconButton + _editRight + 2 - 16;

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final t = context.tokens;
    final text = context.text;
    final dates = ref.watch(dateFormatterProvider);
    final cardio = ref.watch(cardioTextProvider);
    final at = entry.entry.performedAt;
    final data = entry.cardio;
    final intervals = data == null || !CardioSummary.hasIntervalsRow(data)
        ? const <CardioInterval>[]
        : data.intervals;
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 28),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                dates.entryDate(at.localDate),
                                style: text.cardTitle,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(right: _timeRight),
                              child: Text(
                                dates.time(
                                  at,
                                  force24h: MediaQuery.alwaysUse24HourFormatOf(
                                    context,
                                  ),
                                ),
                                style: text.monoSmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpace.xs),
                      if (data != null)
                        CardioSessionRows(
                          data: data,
                          fields: entry.cardioFields,
                        ),
                    ],
                  ),
                ),
                if (intervals.isNotEmpty) ...[
                  _IntervalsRow(
                    count: intervals.length,
                    open: _open,
                    onTap: () => setState(() => _open = !_open),
                  ),
                  if (_open)
                    for (var i = 0; i < intervals.length; i++)
                      MergeSemantics(
                        child: Container(
                          // CSS content-box: 36 plus the top hairline.
                          constraints: const BoxConstraints(
                            minHeight: 36 + AppSize.border,
                          ),
                          decoration: BoxDecoration(
                            border: Border(top: BorderSide(color: t.divider)),
                          ),
                          child: Row(
                            children: [
                              SetNumberBadge(number: i + 1),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  cardio.intervalRow(
                                    intervals[i],
                                    entry.cardioFields,
                                  ),
                                  style: text.mono,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                ],
              ],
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

/// The Intervals row (board 160, INT-7): 44 dp high with a hairline above,
/// "Intervals" in the label column, the count in mono 15 and a chevron
/// (down closed, up open) whose 44 dp box overlaps the padding by 10.
class _IntervalsRow extends StatelessWidget {
  const _IntervalsRow({
    required this.count,
    required this.open,
    required this.onTap,
  });

  final int count;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return Semantics(
      container: true,
      button: true,
      expanded: open,
      label: Strings.intervalsRowLabel(count),
      hint: open ? Strings.hideIntervals : Strings.showIntervals,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppSize.minTouch + AppSize.border,
          ),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: t.divider)),
          ),
          child: Row(
            children: [
              SizedBox(
                width: CardioSessionRows.labelWidth,
                child: Text(Strings.intervalsRow, style: text.inlineMuted),
              ),
              Expanded(child: Text('$count', style: text.monoSet)),
              Transform.translate(
                offset: const Offset(10, 0),
                child: SizedBox.square(
                  dimension: AppSize.minTouch,
                  child: Center(
                    child: AppIcon(
                      open ? AppIcons.chevronUp : AppIcons.chevronDown,
                      size: 20,
                      strokeWidth: 2,
                      color: t.text,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
