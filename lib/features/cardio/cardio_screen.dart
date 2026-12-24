import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/gestures/main_pager.dart';
import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/relative_time.dart';
import '../../core/strings.dart';
import '../../core/time.dart';
import '../../domain/cardio.dart';
import '../../domain/exercise_filter.dart';
import '../../domain/models/models.dart';
import '../../domain/running_items.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/list_search_row.dart';
import '../logging/running_items.dart';
import 'cardio_providers.dart';
import 'new_cardio_sheet.dart';

/// The Cardio main page (wireframes 45 and 46, CARDIO-1, CARDIO-2): a
/// search line (FIX-35), then one card per activity with the time of its
/// last session and that session's duration; "+" opens New cardio
/// activity. The empty state has no search line.
class CardioScreen extends ConsumerStatefulWidget {
  const CardioScreen({super.key});

  @override
  ConsumerState<CardioScreen> createState() => _CardioScreenState();
}

class _CardioScreenState extends ConsumerState<CardioScreen> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activities = ref.watch(cardioSummariesProvider);
    final empty = activities.value?.isEmpty ?? false;
    final running = ref.watch(runningItemsProvider);
    // The body of the main pager's Cardio page and what its + does
    // (NAV-24).
    return MainPageBody(
      onAdd: activities.hasValue && !empty
          ? () => showNewCardioSheet(context)
          : null,
      child: switch (activities) {
        AsyncData(:final value) when value.isEmpty => EmptyState(
          icon: AppIcons.cardio,
          title: Strings.cardioEmptyTitle,
          message: Strings.cardioEmptyBody,
          actionLabel: Strings.addCardioActivity,
          onAction: () => showNewCardioSheet(context),
          secondaryLabel: Strings.loadPresets,
          onSecondary: () => context.push(Routes.loadPresets),
        ),
        AsyncData(:final value) when running != null => Column(
          children: [
            ListSearchRow(
              controller: _query,
              placeholder: Strings.searchCardio,
              semanticLabel: Strings.filterCardio,
              onChanged: (_) => setState(() {}),
            ),
            Expanded(
              child: _CardioList(
                // LIVE-2, LIVE-5: running first, after the search.
                activities: RunningItems.onTop(
                  filterExercises(value, query: _query.text),
                  running,
                ),
                running: running,
              ),
            ),
          ],
        ),
        AsyncError(:final error) => Center(child: Text('$error')),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _CardioList extends ConsumerWidget {
  const _CardioList({required this.activities, required this.running});

  final List<ExerciseSummary> activities;
  final Map<String, RunningItem> running;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (activities.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppSpace.screen),
        child: Text(
          Strings.cardioNoMatch,
          textAlign: TextAlign.center,
          style: context.text.body.copyWith(color: context.tokens.muted),
        ),
      );
    }
    final today = LocalDate.fromDateTime(ref.watch(clockProvider).now());
    return ListView.separated(
      // Wireframe 45: 6 under the search line, 10 between cards; the
      // bottom keeps the last card clear of the FAB.
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        6,
        AppSpace.screen,
        104,
      ),
      itemCount: activities.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpace.sm),
      itemBuilder: (_, i) => _CardioCard(
        item: activities[i],
        running: running[activities[i].exercise.id],
        today: today,
      ),
    );
  }
}

/// One activity (wireframe 45): 72 high, name 16/600 and a 13 muted meta
/// line; at the right the last session's duration (mono 14) over "last
/// session" (11 muted).
class _CardioCard extends StatelessWidget {
  const _CardioCard({
    required this.item,
    required this.running,
    required this.today,
  });

  final ExerciseSummary item;

  /// In progress (LIVE-3); `null` = not.
  final RunningItem? running;
  final LocalDate today;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final last = item.lastCompleted;
    final running = this.running;
    final duration = item.lastDurationSeconds;
    return AppCard(
      minHeight: AppSize.rowMinHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
      borderColor: running == null ? null : context.tokens.mark,
      borderWidth: running == null ? AppSize.border : AppSize.accentOutline,
      onTap: () => context.push(Routes.cardioActivity(item.exercise.id)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.exercise.name, style: text.rowTitle),
                const SizedBox(height: 3),
                if (running != null)
                  RunningText(running, today: today)
                else
                  Text(
                    last == null
                        ? Strings.noSessionsYet
                        : formatRelativeAge(
                            relativeAge(last.localDate, today),
                            capitalize: true,
                          ),
                    style: text.secondary,
                  ),
              ],
            ),
          ),
          if (duration != null) ...[
            const SizedBox(width: AppSpace.md),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(CardioDuration.format(duration), style: text.mono),
                const SizedBox(height: 3),
                Text(Strings.lastSession, style: text.caption),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
