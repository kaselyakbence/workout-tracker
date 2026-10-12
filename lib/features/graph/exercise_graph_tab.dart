import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/formatters.dart';
import '../../core/strings.dart';
import '../../core/time.dart';
import '../../core/units.dart';
import '../../data/providers.dart';
import '../../domain/graph_series.dart';
import '../../domain/metrics.dart';
import '../../domain/models/models.dart';
import '../../shared/entry_time_pickers.dart';
import '../../shared/widgets/date_time_chips.dart';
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
  late GraphMetric _metric = GraphMetric.forType(widget.exercise.type).first;
  late LocalDate _from;
  late LocalDate _to;

  @override
  void initState() {
    super.initState();
    final range = GraphBuilder.defaultRange(zonedNow(ref).localDate);
    _from = range.from;
    _to = range.to;
  }

  Future<void> _pickFrom() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _from._picker,
      firstDate: DateTime(2000),
      lastDate: _to._picker,
    );
    if (picked != null && mounted) {
      setState(() => _from = LocalDate.fromDateTime(picked));
    }
  }

  Future<void> _pickTo() async {
    final today = zonedNow(ref).localDate;
    final last = today.compareTo(_from) < 0 ? _from : today;
    final picked = await showDatePicker(
      context: context,
      initialDate: (_to.compareTo(last) > 0 ? last : _to)._picker,
      firstDate: _from._picker,
      lastDate: last._picker,
    );
    if (picked != null && mounted) {
      setState(() => _to = LocalDate.fromDateTime(picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(exerciseHistoryProvider(widget.exercise.id));
    final unit = ref.watch(currentSettingsProvider).weightUnit;
    final numbers = ref.watch(numberFormatterProvider);
    final dates = ref.watch(dateFormatterProvider);
    final series = GraphBuilder.build(
      entries.value ?? const [],
      _metric,
      unit: unit,
      from: _from,
      to: _to,
    );
    final fromText = dates.shortDate(_from);
    final toText = dates.shortDate(_to);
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
            for (final m in GraphMetric.forType(widget.exercise.type))
              PillChip(
                label: Strings.graphMetric(m),
                variant: PillChipVariant.metric,
                selected: m == _metric,
                onPressed: () => setState(() => _metric = m),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        Row(
          children: [
            Expanded(
              child: DateChip(
                text: fromText,
                semanticLabel: Strings.rangeFrom(fromText),
                onTap: _pickFrom,
              ),
            ),
            const SizedBox(width: AppSpace.xs),
            ExcludeSemantics(
              child: Text(Strings.rangeTo, style: context.text.inlineMuted),
            ),
            const SizedBox(width: AppSpace.xs),
            Expanded(
              child: DateChip(
                text: toText,
                semanticLabel: Strings.rangeUntil(toText),
                onTap: _pickTo,
              ),
            ),
          ],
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
  /// volume as a whole number with separators, reps as whole numbers.
  /// [withUnit] adds `lb`/`kg` or `reps` (the Best tile).
  String _format(NumberFormatter n, double v, WeightUnit unit, bool withUnit) {
    final number = switch (_metric) {
      GraphMetric.maxWeight => n.decimal(v),
      GraphMetric.volume ||
      GraphMetric.maxReps ||
      GraphMetric.totalReps => n.integer(v.round()),
    };
    if (!withUnit) return number;
    return _metric.isWeight
        ? '$number ${Strings.unitLabel(unit)}'
        : Strings.reps(v.round());
  }
}

extension on LocalDate {
  /// Midnight local time, as the date picker expects.
  DateTime get _picker => DateTime(year, month, day);
}
