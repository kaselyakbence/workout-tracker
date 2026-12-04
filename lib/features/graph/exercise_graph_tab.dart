import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/formatters.dart';
import '../../core/strings.dart';
import '../../core/time.dart';
import '../../core/units.dart';
import '../../data/providers.dart';
import '../../domain/exercise_settings.dart';
import '../../domain/graph_series.dart';
import '../../domain/metrics.dart';
import '../../domain/models/models.dart';
import '../../shared/entry_time_pickers.dart';
import '../../shared/widgets/date_range_chips.dart';
import '../../shared/widgets/lolli_chart.dart';
import '../../shared/widgets/pill_chip.dart';
import '../../shared/widgets/stat_tile.dart';
import '../history/exercise_history_tab.dart';

/// The Graph tab (wireframes 9 and 20, PRODUCT_SPEC GRAPH-1 to GRAPH-7):
/// metric chips, a date range, the lollipop chart, and Best / Sessions.
class ExerciseGraphTab extends ConsumerStatefulWidget {
  const ExerciseGraphTab({super.key, required this.exercise});

  final Exercise exercise;

  @override
  ConsumerState<ExerciseGraphTab> createState() => _ExerciseGraphTabState();
}

class _ExerciseGraphTabState extends ConsumerState<ExerciseGraphTab> {
  /// The chip picked; when Use weight changes the chips change too, and a
  /// metric no longer offered falls back to the first (TIME-14 (sprint 8)).
  late GraphMetric _picked = GraphMetric.forExercise(widget.exercise).first;

  List<GraphMetric> get _metrics => GraphMetric.forExercise(widget.exercise);

  GraphMetric get _metric =>
      _metrics.contains(_picked) ? _picked : _metrics.first;
  late LocalDate _from;
  late LocalDate _to;

  @override
  void initState() {
    super.initState();
    final range = GraphBuilder.defaultRange(zonedNow(ref).localDate);
    _from = range.from;
    _to = range.to;
  }

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(exerciseHistoryProvider(widget.exercise.id));
    // UNIT-11: axis and values in the exercise's own unit.
    final unit = widget.exercise.effectiveWeightUnit(
      ref.watch(currentSettingsProvider),
    );
    final numbers = ref.watch(numberFormatterProvider);
    final dates = ref.watch(dateFormatterProvider);
    final series = GraphBuilder.build(
      entries.value ?? const [],
      _metric,
      unit: unit,
      from: _from,
      to: _to,
    );
    final scale = series.scale;
    final best = series.best;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        14,
        AppSpace.screen,
        AppSpace.screen,
      ),
      children: [
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            for (final m in _metrics)
              PillChip(
                label: Strings.graphMetric(m),
                variant: PillChipVariant.metric,
                selected: m == _metric,
                onPressed: () => setState(() => _picked = m),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        DateRangeChips(
          from: _from,
          to: _to,
          today: zonedNow(ref).localDate,
          format: dates.shortDate,
          onChanged: (from, to) => setState(() {
            _from = from;
            _to = to;
          }),
        ),
        const SizedBox(height: AppSpace.lg),
        LolliChart(
          fractions: [
            if (scale != null)
              for (final p in series.points) scale.fraction(p.value),
          ],
          xLabels: [for (final p in series.points) dates.dayMonth(p.date)],
          yLabels: [
            if (scale != null)
              for (final v in scale.ticks) _format(numbers, v, unit, false),
          ],
          semanticLabel: Strings.chartLabel(_metric, series.sessions),
          emptyTitle: Strings.noData,
          emptyMessage: Strings.noDataBody,
        ),
        const SizedBox(height: AppSpace.md),
        Row(
          children: [
            Expanded(
              child: StatTile(
                label: Strings.statBest,
                value: best == null
                    ? Strings.noValue
                    : _format(numbers, best, unit, true),
                dim: best == null,
              ),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: StatTile(
                label: Strings.statSessions,
                value: numbers.integer(series.sessions),
                dim: series.sessions == 0,
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// A metric value in the display unit: weights with up to 2 decimals,
  /// volume as a whole number with separators, reps as whole numbers, a
  /// hold as m:ss. [withUnit] adds `lb`/`kg` or `reps` (the Best tile).
  String _format(NumberFormatter n, double v, WeightUnit unit, bool withUnit) {
    final number = switch (_metric) {
      GraphMetric.maxWeight => n.decimal(v),
      GraphMetric.longestHold => formatHold(v.round()),
      GraphMetric.volume ||
      GraphMetric.maxReps ||
      GraphMetric.totalReps => n.integer(v.round()),
    };
    if (_metric.isTime) return number;
    if (!withUnit) return number;
    return _metric.isWeight
        ? '$number ${Strings.unitLabel(unit)}'
        : Strings.reps(v.round());
  }
}
