import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../core/time.dart';
import '../../data/providers.dart';
import '../../domain/cardio.dart';
import '../../domain/graph_series.dart';
import '../../domain/models/models.dart';
import '../../shared/cardio_text.dart';
import '../../shared/entry_time_pickers.dart';
import '../../shared/widgets/date_range_chips.dart';
import '../../shared/widgets/lolli_chart.dart';
import '../../shared/widgets/pill_chip.dart';
import '../../shared/widgets/stat_tile.dart';
import 'cardio_providers.dart';

/// The cardio Graph tab (wireframe 29, CARDIO-9): chips Duration plus one
/// per visible field, the date range, one point per session, and Best /
/// Sessions. GRAPH-2 to GRAPH-7 otherwise.
class CardioGraphTab extends ConsumerStatefulWidget {
  const CardioGraphTab({super.key, required this.exercise});

  final Exercise exercise;

  @override
  ConsumerState<CardioGraphTab> createState() => _CardioGraphTabState();
}

class _CardioGraphTabState extends ConsumerState<CardioGraphTab> {
  CardioMetric _metric = const CardioMetric.duration();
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
    final entries = ref.watch(cardioHistoryProvider(widget.exercise.id));
    final fields =
        ref.watch(cardioFieldsProvider(widget.exercise.id)).value ??
        const <CardioField>[];
    final cardio = ref.watch(cardioTextProvider);
    final numbers = ref.watch(numberFormatterProvider);
    final dates = ref.watch(dateFormatterProvider);
    final metrics = CardioGraph.metrics(fields);
    // A field hidden meanwhile falls back to Duration (its chip is gone).
    final metric = metrics.contains(_metric)
        ? metrics.firstWhere((m) => m == _metric)
        : const CardioMetric.duration();
    final series = CardioGraph.build(
      entries.value ?? const [],
      metric,
      from: _from,
      to: _to,
      distanceUnit: ref.watch(currentSettingsProvider).distanceUnit,
    );
    final scale = series.scale;
    final best = series.best;
    String label(CardioMetric m) =>
        m.field == null ? Strings.fieldDuration : cardio.name(m.field!);
    String withUnit(double v) {
      final f = metric.field;
      if (f == null) return Strings.durationMinutes(numbers.decimal(v));
      final u = cardio.unit(f);
      return u == null ? numbers.decimal(v) : '${numbers.decimal(v)} $u';
    }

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
            for (final m in metrics)
              PillChip(
                label: label(m),
                variant: PillChipVariant.metric,
                selected: m == metric,
                onPressed: () => setState(() => _metric = m),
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
        // Wireframe 29: 14 above a 230 dp plot (the exercise graph: 16, 250).
        const SizedBox(height: 14),
        LolliChart(
          geometry: LolliGeometry.cardio,
          yLabelsRight: true,
          fractions: [
            if (scale != null)
              for (final p in series.points) scale.fraction(p.value),
          ],
          xLabels: [for (final p in series.points) dates.dayMonth(p.date)],
          yLabels: [
            if (scale != null)
              for (final v in scale.ticks) numbers.decimal(v),
          ],
          semanticLabel: Strings.cardioChartLabel(
            label(metric),
            series.sessions,
          ),
          emptyTitle: Strings.noData,
          emptyMessage: Strings.cardioNoDataBody,
        ),
        const SizedBox(height: AppSpace.md),
        Row(
          children: [
            Expanded(
              child: StatTile(
                label: Strings.statBest,
                value: best == null ? Strings.noValue : withUnit(best),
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
}
