import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_scaffold.dart';
import '../../../app/providers.dart';
import '../../../app/routes.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/formatters.dart';
import '../../../core/strings.dart';
import '../../../core/time.dart';
import '../../../data/providers.dart';
import '../../../domain/statistics.dart';
import '../../../domain/streaks.dart';
import '../../../shared/entry_time_pickers.dart';
import '../../../shared/widgets/app_icon.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/flame_square.dart';
import '../../../shared/widgets/lolli_chart.dart';
import '../../../shared/widgets/pill_chip.dart';

/// Every finished entry's instant, live (workouts for streaks and the
/// chart; no sets are loaded).
final finishedInstantsProvider = StreamProvider.autoDispose<List<EntryInstant>>(
  (ref) => ref.watch(statisticsRepositoryProvider).watchFinishedInstants(),
);

/// Totals and rankings for local dates `[from, to]`, live (STATS-4,
/// STATS-6).
final windowStatsProvider = StreamProvider.autoDispose
    .family<WindowStats, ({LocalDate from, LocalDate to})>(
      (ref, w) =>
          ref.watch(statisticsRepositoryProvider).watchWindow(w.from, w.to),
    );

/// Statistics (wireframe 39, PRODUCT_SPEC STATS-1 to STATS-7): range chips,
/// the period with earlier/later buttons, the streak card, totals, the
/// workouts chart and Most trained. Soft swipes move the window by its
/// own length (NAV-14); the buttons are the visible alternative (NAV-18).
class StatisticsScreen extends ConsumerStatefulWidget {
  const StatisticsScreen({super.key});

  @override
  ConsumerState<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends ConsumerState<StatisticsScreen> {
  StatsRange _range = StatsRange.defaultValue;
  int _offset = 0;
  bool _byCategory = false;

  // Workouts derived from the last instants (recomputed only when they
  // change), and the last window stats, shown while a new window loads so
  // the page never blanks.
  List<EntryInstant>? _instants;
  List<WorkoutSpan> _spans = const [];
  WindowStats? _stats;

  StatsWindow _window(LocalDate today) => StatisticsRules.window(
    _range,
    offset: _offset,
    today: today,
    weekStart: ref.read(currentSettingsProvider).weekStart,
    firstEntry: _spans.isEmpty ? null : _spans.first.first,
  );

  /// Earlier ([later] false) or later by one window, within the limits.
  void _move({required bool later}) {
    final w = _window(zonedNow(ref).localDate);
    if (later ? !w.canGoLater : !w.canGoEarlier) return;
    setState(() => _offset += later ? -1 : 1);
  }

  @override
  Widget build(BuildContext context) {
    final instants = ref.watch(finishedInstantsProvider).value;
    if (instants != null && !identical(instants, _instants)) {
      _instants = instants;
      _spans = Workouts.spans(instants);
    }
    final settings = ref.watch(currentSettingsProvider);
    final today = zonedNow(ref).localDate;

    Widget body;
    StatsWindow? window;
    if (_instants == null) {
      body = const SizedBox.shrink();
    } else if (_spans.isEmpty) {
      body = EmptyState(
        icon: AppIcons.statistics,
        title: Strings.statsEmptyTitle,
        message: Strings.statsEmptyBody,
        actionLabel: Strings.logAnExercise,
        actionIcon: null,
        onAction: () => context.go(Routes.exercises),
      );
    } else {
      window = _window(today);
      _stats =
          ref
              .watch(windowStatsProvider((from: window.from, to: window.to)))
              .value ??
          _stats;
      body = _StatisticsBody(
        range: _range,
        window: window,
        spans: _spans,
        streak: StreakRules.streak(
          _spans,
          today: today,
          weekStart: settings.weekStart,
        ),
        stats: _stats,
        byCategory: _byCategory,
        onRange: (r) => setState(() {
          _range = r;
          _offset = 0;
        }),
        onEarlier: () => _move(later: false),
        onLater: () => _move(later: true),
        onRankTab: (byCategory) => setState(() => _byCategory = byCategory),
      );
    }

    return AppScaffold(
      title: Strings.titleStatistics,
      detailTitle: true,
      leading: AppBarLeading.back,
      leadingSemanticLabel: Strings.backToTools,
      periodSwipe: (
        earlier: () => _move(later: false),
        later: () => _move(later: true),
      ),
      body: body,
    );
  }
}

class _StatisticsBody extends ConsumerWidget {
  const _StatisticsBody({
    required this.range,
    required this.window,
    required this.spans,
    required this.streak,
    required this.stats,
    required this.byCategory,
    required this.onRange,
    required this.onEarlier,
    required this.onLater,
    required this.onRankTab,
  });

  final StatsRange range;
  final StatsWindow window;
  final List<WorkoutSpan> spans;
  final Streak streak;
  final WindowStats? stats;
  final bool byCategory;
  final ValueChanged<StatsRange> onRange;
  final VoidCallback onEarlier;
  final VoidCallback onLater;
  final ValueChanged<bool> onRankTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dates = ref.watch(dateFormatterProvider);
    final numbers = ref.watch(numberFormatterProvider);
    final unit = ref.watch(currentSettingsProvider).weightUnit;
    final period = window.kind == StatsBucketKind.week
        ? dates.dayPeriod(window.from, window.to)
        : dates.monthPeriod(window.from, window.to);
    final s = stats;
    final ranking = s == null
        ? const <RankRow>[]
        : StatisticsRules.topRanked(byCategory ? s.categories : s.exercises);
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpace.screen),
      children: [
        // The chips scroll when they do not fit (NAV-15: the row wins
        // horizontal drags on itself), clipped at the content edge as
        // drawn.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final r in StatsRange.values) ...[
                  if (r.index > 0) const SizedBox(width: AppSpace.xs),
                  PillChip(
                    label: Strings.statsRanges[r.index],
                    selected: r == range,
                    variant: PillChipVariant.toggle,
                    onPressed: () => onRange(r),
                  ),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            0,
            AppSpace.screen,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpace.xxs),
              _PeriodRow(
                label: period,
                onEarlier: window.canGoEarlier ? onEarlier : null,
                onLater: window.canGoLater ? onLater : null,
              ),
              _StreakCard(streak: streak),
              const SizedBox(height: AppSpace.sm),
              _TotalsGrid(
                values: [
                  numbers.integer(
                    StatisticsRules.workoutCount(spans, window.from, window.to),
                  ),
                  numbers.integer(s?.sets ?? 0),
                  numbers.integer(s?.reps ?? 0),
                  numbers.total(s?.volumeKg ?? 0, unit),
                ],
                labels: [
                  Strings.statsWorkouts,
                  Strings.statsSets,
                  Strings.statsReps,
                  Strings.statsLifted(Strings.unitLabel(unit)),
                ],
              ),
              const SizedBox(height: AppSpace.sm),
              _ChartCard(
                window: window,
                counts: StatisticsRules.bucketCounts(window, spans),
                period: period,
                dates: dates,
              ),
              const SizedBox(height: AppSpace.sm),
              _MostTrainedCard(
                rows: ranking,
                byCategory: byCategory,
                onTab: onRankTab,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Earlier button, period label, later button (44 dp targets, 20 dp
/// chevrons at stroke 2.2; a disabled one is drawn in `lineDashed`).
class _PeriodRow extends StatelessWidget {
  const _PeriodRow({
    required this.label,
    required this.onEarlier,
    required this.onLater,
  });

  final String label;
  final VoidCallback? onEarlier;
  final VoidCallback? onLater;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      _PeriodButton(
        icon: AppIcons.back,
        label: Strings.earlierPeriod,
        onTap: onEarlier,
      ),
      Expanded(
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: context.text.secondary,
        ),
      ),
      _PeriodButton(
        icon: AppIcons.forward,
        label: Strings.laterPeriod,
        onTap: onLater,
      ),
    ],
  );
}

class _PeriodButton extends StatelessWidget {
  const _PeriodButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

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
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox.square(
          dimension: AppSize.minTouch,
          child: Center(
            child: AppIcon(
              icon,
              size: 20,
              strokeWidth: 2.2,
              color: onTap == null ? t.lineDashed : t.text,
            ),
          ),
        ),
      ),
    );
  }
}

/// Current and best streak (STREAK-5), independent of the range.
class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.streak});

  final Streak streak;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return Semantics(
      container: true,
      label: Strings.streakSemantics(streak.current, streak.best),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: BorderRadius.circular(AppRadius.settingsCard),
          border: Border.all(color: t.line),
        ),
        child: Row(
          children: [
            const FlameSquare(),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(Strings.weeks(streak.current), style: text.streakValue),
                  const SizedBox(height: 2),
                  Text(Strings.currentStreakNote, style: text.secondary),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(Strings.best, style: text.caption),
                const SizedBox(height: 2),
                Text(Strings.weeks(streak.best), style: text.monoSet),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 2 x 2 totals tiles (STATS-4): mono 22 accent value, 12 muted label.
class _TotalsGrid extends StatelessWidget {
  const _TotalsGrid({required this.values, required this.labels});

  final List<String> values;
  final List<String> labels;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var row = 0; row < 2; row++) ...[
        if (row > 0) const SizedBox(height: AppSpace.sm),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var col = 0; col < 2; col++) ...[
                if (col > 0) const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: _TotalTile(
                    value: values[row * 2 + col],
                    label: labels[row * 2 + col],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ],
  );
}

class _TotalTile extends StatelessWidget {
  const _TotalTile({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: BorderRadius.circular(AppRadius.statTile),
          border: Border.all(color: t.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.statLarge.copyWith(color: t.accentText),
            ),
            const SizedBox(height: 3),
            Text(label, style: text.hint),
          ],
        ),
      ),
    );
  }
}

/// Workouts per week, month or year (STATS-5); "No data" over an empty
/// grid when the window has none (STATS-7).
class _ChartCard extends ConsumerWidget {
  const _ChartCard({
    required this.window,
    required this.counts,
    required this.period,
    required this.dates,
  });

  final StatsWindow window;
  final List<int> counts;
  final String period;
  final DateFormatter dates;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final numbers = ref.watch(numberFormatterProvider);
    final t = context.tokens;
    final text = context.text;
    final kind = window.kind;
    final title = switch (kind) {
      StatsBucketKind.week => Strings.workoutsPerWeek,
      StatsBucketKind.month => Strings.workoutsPerMonth,
      StatsBucketKind.year => Strings.workoutsPerYear,
    };
    final (:total, :ticks, :fractions) = StatisticsRules.chart(counts);
    final shown = StatisticsRules.labelShown(counts.length, kind);
    final labels = [
      for (var i = 0; i < counts.length; i++)
        !shown[i]
            ? ''
            : switch (kind) {
                StatsBucketKind.week => dates.dayMonth(window.buckets[i].from),
                StatsBucketKind.month => dates.monthLetter(
                  window.buckets[i].from.month,
                ),
                StatsBucketKind.year => dates.yearShort(
                  window.buckets[i].from.year,
                ),
              },
    ];
    const g = LolliGeometry.statistics;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 14, 10),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(AppRadius.settingsCard),
        border: Border.all(color: t.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 12),
            child: Text(title, style: text.bannerTitle),
          ),
          Semantics(
            container: true,
            label: Strings.chartSemantics(title, period, total),
            excludeSemantics: true,
            child: Stack(
              children: [
                LolliPlot(
                  geometry: g,
                  yLabelsRight: true,
                  thinLabels: false,
                  fractions: fractions,
                  xLabels: total == 0 ? const [] : labels,
                  yLabels: [for (final v in ticks) numbers.integer(v)],
                ),
                if (total == 0)
                  Positioned(
                    left: g.minYLabelWidth + g.yLabelGap,
                    right: 0,
                    top: 0,
                    height: g.plotHeight,
                    child: Center(
                      child: Text(Strings.noData, style: text.secondary),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Most trained (STATS-6) with its Exercises | Categories switch.
class _MostTrainedCard extends StatelessWidget {
  const _MostTrainedCard({
    required this.rows,
    required this.byCategory,
    required this.onTab,
  });

  final List<RankRow> rows;
  final bool byCategory;
  final ValueChanged<bool> onTab;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final top = rows.isEmpty ? 1 : rows.first.count;
    // The header is 44 high for the switch's touch targets; the markup's
    // 36 dp switch box sits in its middle, so the top padding and the gap
    // below are 4 dp smaller than drawn (14 and 10) and everything lands
    // where drawn.
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(AppRadius.settingsCard),
        border: Border.all(color: t.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // At large text sizes the switch moves under the title rather
          // than overflow or shrink its 44 dp targets.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(Strings.mostTrained, style: text.bannerTitle),
              _RankSwitch(byCategory: byCategory, onChanged: onTab),
            ],
          ),
          const SizedBox(height: 6),
          if (rows.isEmpty)
            Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: t.hairline)),
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(Strings.nothingInPeriod, style: text.secondary),
            )
          else
            for (var i = 0; i < rows.length; i++)
              _RankRowView(rank: i + 1, row: rows[i], top: top),
        ],
      ),
    );
  }
}

class _RankSwitch extends StatelessWidget {
  const _RankSwitch({required this.byCategory, required this.onChanged});

  final bool byCategory;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Stack(
      children: [
        // The drawn box: padding 3 and a 1 dp border around 28 dp options.
        Positioned.fill(
          top: 4,
          bottom: 4,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: t.bg,
              borderRadius: BorderRadius.circular(AppRadius.iconButton),
              border: Border.all(color: t.line),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: _RankOption(
                  label: Strings.rankExercises,
                  selected: !byCategory,
                  onTap: () => onChanged(false),
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: _RankOption(
                  label: Strings.rankCategories,
                  selected: byCategory,
                  onTap: () => onChanged(true),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RankOption extends StatelessWidget {
  const _RankOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      container: true,
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: selected,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: AppSize.minTouch,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Center(
              widthFactor: 1,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: selected ? t.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.rankOption),
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.badge.copyWith(
                    color: selected ? t.onAccent : t.text,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One ranked row: rank, name over a proportional bar, count. 44 high
/// plus its hairline top border (content-box markup).
class _RankRowView extends ConsumerWidget {
  const _RankRowView({
    required this.rank,
    required this.row,
    required this.top,
  });

  final int rank;
  final RankRow row;
  final int top;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final numbers = ref.watch(numberFormatterProvider);
    final t = context.tokens;
    final text = context.text;
    return Semantics(
      container: true,
      label: Strings.rankSemantics(rank, row.name, row.count),
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(
          minHeight: AppSize.minTouch + AppSize.border,
        ),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: t.hairline)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 22,
              child: Text(numbers.integer(rank), style: text.monoRank),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    row.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.buttonSmall,
                  ),
                  const SizedBox(height: 5),
                  Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: t.raised,
                      borderRadius: BorderRadius.circular(
                        AppRadius.progressBar,
                      ),
                    ),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: (row.count / top).clamp(0.0, 1.0),
                      child: Container(
                        decoration: BoxDecoration(
                          color: t.accentText,
                          borderRadius: BorderRadius.circular(
                            AppRadius.progressBar,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 44,
              child: Text(
                numbers.integer(row.count),
                textAlign: TextAlign.right,
                style: text.mono,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
