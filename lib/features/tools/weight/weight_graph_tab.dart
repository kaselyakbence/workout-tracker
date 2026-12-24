import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/formatters.dart';
import '../../../core/strings.dart';
import '../../../core/time.dart';
import '../../../core/units.dart';
import '../../../data/providers.dart';
import '../../../domain/body_format.dart';
import '../../../domain/body_metrics.dart';
import '../../../domain/body_trend.dart';
import '../../../domain/models/models.dart';
import '../../../shared/entry_time_pickers.dart';
import '../../../shared/widgets/chart_grid.dart';
import '../../../shared/widgets/line_chart.dart';
import '../../../shared/widgets/pill_chip.dart';
import '../../../shared/widgets/stat_tile.dart';
import 'weight_empty.dart';

/// The Weight page's Graph tab (boards 190 and 191, BODY-15 to BODY-23):
/// the measurement chips, a line with its ranges, Latest and the change.
class WeightGraphTab extends ConsumerStatefulWidget {
  const WeightGraphTab({
    super.key,
    required this.measurements,
    required this.onAdd,
  });

  final List<BodyMeasurement> measurements;
  final VoidCallback onAdd;

  @override
  ConsumerState<WeightGraphTab> createState() => _WeightGraphTabState();
}

class _WeightGraphTabState extends ConsumerState<WeightGraphTab> {
  BodyMetric _metric = BodyMetric.weight;

  /// Kept while the measurement or the tab changes (BODY-16).
  TrendRange _range = TrendRange.defaultValue;

  /// The tapped point (BODY-20).
  TrendPoint? _mark;

  @override
  Widget build(BuildContext context) {
    // Every entry has a weight: with fewer than two, nothing has a trend
    // (board 23, BODY-22).
    if (widget.measurements.length < 2) {
      return WeightEmpty(
        title: Strings.noData,
        message: Strings.weightGraphEmptyBody,
        onAdd: widget.measurements.isEmpty ? widget.onAdd : null,
      );
    }
    final settings = ref.watch(currentSettingsProvider);
    final unit = settings.weightUnit;
    final numbers = ref.watch(numberFormatterProvider);
    final dates = ref.watch(dateFormatterProvider);
    final format = BodyFormat(numbers, unit);
    // "Today" moves on while the app is in the background.
    ref.watch(resumeCountProvider);
    final today = zonedNow(ref).localDate;
    final metrics = BodyTrends.metrics(widget.measurements);
    if (!metrics.contains(_metric)) _metric = BodyMetric.weight;
    final trend = BodyTrends.of(
      widget.measurements,
      _metric,
      unit: unit,
      range: _range,
      today: today,
      weekStart: settings.weekStart,
    );
    final words = _TrendWords(trend, _metric, _range, format, dates, today);

    return ListView(
      padding: const EdgeInsets.only(top: 14, bottom: AppSpace.screen),
      children: [
        // One row that runs off the edge, as drawn.
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
          child: Row(
            children: [
              for (final (i, m) in metrics.indexed) ...[
                if (i > 0) const SizedBox(width: AppSpace.xs),
                PillChip(
                  label: format.nameOf(m),
                  variant: PillChipVariant.metric,
                  selected: m == _metric,
                  onPressed: () => setState(() {
                    _metric = m;
                    _mark = null;
                  }),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            AppSpace.md,
            AppSpace.screen,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _card(context, trend, words),
              const SizedBox(height: AppSpace.md),
              // Both as high as the taller one (a long "Since" at 1.3x).
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: StatTile(
                        label: Strings.statLatest,
                        value: words.latest,
                        dim: trend.latest == null,
                        compact: true,
                      ),
                    ),
                    const SizedBox(width: AppSpace.md),
                    Expanded(
                      child: StatTile(
                        label: words.changeLabel,
                        value: words.change,
                        dim: trend.change == null,
                        compact: true,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _card(BuildContext context, BodyTrend trend, _TrendWords words) {
    final t = context.tokens;
    // Below two entries overall there is nothing to choose a range for, but
    // the row stays: the choice is the page's, not the measurement's.
    final empty = !trend.hasTrend || trend.isEmpty;
    final mark = empty || !trend.marks.contains(_mark) ? null : _mark;
    ChartPoint at(LocalDate date, double value) =>
        (x: trend.xOf(date), y: trend.scale!.fraction(value));
    return Container(
      // The markup's 6 16 14, inside a 1 dp outline.
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(AppRadius.settingsCard),
        border: Border.all(color: t.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _RangeRow(
            selected: _range,
            onChanged: (range) => setState(() {
              _range = range;
              _mark = null;
            }),
          ),
          const SizedBox(height: 14),
          Semantics(
            container: true,
            explicitChildNodes: true,
            label: words.chartLabel,
            child: empty
                ? _EmptyChart(
                    message: trend.hasTrend
                        ? Strings.noEntriesInRange
                        : Strings.bodyTrendNeedsTwo,
                  )
                : LineChart(
                    line: [for (final p in trend.line) at(p.date, p.value)],
                    dots: [
                      if (trend.showsEntries)
                        for (final e in trend.entries) at(e.date, e.value),
                    ],
                    yLabels: [
                      for (final v in trend.scale!.ticks)
                        words.format.numbers.axis(v, trend.scale!.step),
                    ],
                    xLabels: [
                      for (final set in trend.ticks)
                        [
                          for (final tick in set)
                            (x: trend.xOf(tick.date), text: words.tick(tick)),
                        ],
                    ],
                    mark: mark == null
                        ? null
                        : (
                            at: at(mark.date, mark.value),
                            text: words.markText(mark),
                            value: words.markValue(mark),
                          ),
                    onTap: (p) =>
                        setState(() => _mark = trend.nearest(p.x, p.y)),
                    onTapOutside: _mark == null
                        ? null
                        : () => setState(() => _mark = null),
                  ),
          ),
          const SizedBox(height: 13),
          // Keeps its place in an empty chart, so the card stays as high.
          Visibility(
            visible: !empty,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: _Legend(
              average: Strings.trendAverage(trend.average),
              entries: trend.showsEntries,
            ),
          ),
        ],
      ),
    );
  }
}

/// The words of one trend, for the boxes, the chart and its label.
class _TrendWords {
  const _TrendWords(
    this.trend,
    this.metric,
    this.range,
    this.format,
    this.dates,
    this.today,
  );

  final BodyTrend trend;
  final BodyMetric metric;
  final TrendRange range;
  final BodyFormat format;
  final DateFormatter dates;
  final LocalDate today;

  String get latest => trend.latest == null
      ? Strings.noValue
      : format.value(metric, trend.latest!);

  String get change => trend.change == null
      ? Strings.noValue
      : format.change(metric, trend.change!);

  /// "Last 3 months", or "Since 24 Feb" (BODY-21).
  String get changeLabel => switch (trend.since) {
    final since? => Strings.statSince(_day(since)),
    null => Strings.trendRangeLast(range),
  };

  /// `24 Feb`, with its year when that is not this year's.
  String _day(LocalDate d) =>
      d.year == today.year ? dates.dayMonthShort(d) : dates.mediumDate(d);

  String tick(TrendTick tick) => switch (tick.kind) {
    TrendTickKind.day => dates.dayMonthShort(tick.date),
    TrendTickKind.month => dates.monthName(tick.date.month),
    TrendTickKind.year => '${tick.date.year}',
  };

  /// The tap label's date (BODY-20) and the dot after it.
  String markText(TrendPoint p) =>
      '${switch (trend.average) {
        TrendAverage.sevenDays => dates.weekdayDay(p.date),
        TrendAverage.week => Strings.weekOf(_day(p.start)),
        TrendAverage.month => dates.monthYear(p.start.year, p.start.month),
      }} · ';

  /// An entry as typed; a mean with one decimal.
  String markValue(TrendPoint p) => format.value(
    metric,
    trend.showsEntries ? p.value : roundHalfUp(p.value, 1),
  );

  /// BODY-23.
  String get chartLabel => Strings.trendChartLabel(
    format.nameOf(metric),
    Strings.trendRangeSpoken(range),
    latest: trend.latest == null ? null : latest,
    change: trend.change == null ? null : '$changeLabel: $change',
    empty: !trend.hasTrend
        ? Strings.bodyTrendNeedsTwo
        : trend.isEmpty
        ? Strings.noEntriesInRange
        : null,
  );
}

/// 1M, 3M, 6M, 1Y, All: five equal options, 44 high with 34 drawn
/// (BODY-16, BODY-23).
class _RangeRow extends StatelessWidget {
  const _RangeRow({required this.selected, required this.onChanged});

  final TrendRange selected;
  final ValueChanged<TrendRange> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: Strings.trendRangeGroup,
    child: Row(
      children: [
        for (final range in TrendRange.values) ...[
          if (range.index > 0) const SizedBox(width: AppSpace.xxs),
          Expanded(child: _option(context, range)),
        ],
      ],
    ),
  );

  Widget _option(BuildContext context, TrendRange range) {
    final t = context.tokens;
    final on = range == selected;
    final radius = BorderRadius.circular(AppRadius.segment);
    void tap() => onChanged(range);
    return Semantics(
      button: true,
      selected: on,
      inMutuallyExclusiveGroup: true,
      label: Strings.trendRangeSpoken(range),
      onTap: tap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        child: Container(
          height: AppSize.minTouch,
          padding: const EdgeInsets.symmetric(
            vertical: (AppSize.minTouch - AppSize.trendRange) / 2,
          ),
          child: Material(
            color: on ? t.track : Colors.transparent,
            borderRadius: radius,
            child: InkWell(
              borderRadius: radius,
              onTap: tap,
              child: Center(
                child: Text(
                  Strings.trendRange(range),
                  maxLines: 1,
                  style: context.text.badgeLarge.copyWith(
                    color: on ? t.onTrack : t.muted,
                    fontWeight: on ? FontWeight.w700 : FontWeight.w600,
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

/// What the line is and, up to 3M, what the dots are (BODY-17, BODY-18).
class _Legend extends StatelessWidget {
  const _Legend({required this.average, required this.entries});

  final String average;
  final bool entries;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = context.text.hint;
    Widget item(Size sample, Color color, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: sample.width,
          height: sample.height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(sample.height / 2),
          ),
        ),
        const SizedBox(width: 6),
        Flexible(child: Text(label, style: style)),
      ],
    );
    return Wrap(
      spacing: AppSpace.lg,
      runSpacing: AppSpace.xxs,
      children: [
        item(const Size(16, 3), t.mark, average),
        if (entries)
          item(
            const Size(6, 6),
            t.mark.withValues(alpha: 0.5),
            Strings.trendEntries,
          ),
      ],
    );
  }
}

/// The grid with [message] in it (GRAPH-5, BODY-22).
class _EmptyChart extends StatelessWidget {
  const _EmptyChart({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: LineChart.height,
    child: Stack(
      children: [
        const Positioned.fill(
          child: LineChart(line: [], yLabels: [], xLabels: []),
        ),
        Positioned.fill(
          bottom: LineChart.height - LineChart.baseline,
          child: ChartEmptyMessage(title: Strings.noData, message: message),
        ),
      ],
    ),
  );
}
