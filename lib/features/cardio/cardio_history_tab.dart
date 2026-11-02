import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../domain/models/models.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/cardio_rows.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/icon_square_button.dart';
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

/// One finished cardio session (wireframe 29 History): the header row as
/// on the strength History card, then the rows 8 below.
class CardioHistoryCard extends ConsumerWidget {
  const CardioHistoryCard({super.key, required this.entry});

  final EntryDetail entry;

  // As `HistoryEntryCard`: the pencil overlaps the padding (margin -8).
  static const _editTop = 6.0;
  static const _editRight = 8.0;
  static const _timeRight = AppSize.iconButton + _editRight + 2 - 16;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final text = context.text;
    final dates = ref.watch(dateFormatterProvider);
    final at = entry.entry.performedAt;
    final data = entry.cardio;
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
                    CardioSessionRows(data: data, fields: entry.cardioFields),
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
