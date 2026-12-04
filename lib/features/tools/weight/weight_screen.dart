import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/ads/banner_slot.dart';
import '../../../app/app_scaffold.dart';
import '../../../app/gestures/swipe_detectors.dart';
import '../../../app/providers.dart';
import '../../../app/routes.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/strings.dart';
import '../../../data/providers.dart';
import '../../../domain/body_format.dart';
import '../../../domain/body_metrics.dart';
import '../../../domain/models/models.dart';
import '../../../domain/unusual_values.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_icon.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/lolli_chart.dart';
import '../../../shared/widgets/pill_chip.dart';
import '../../../shared/widgets/segmented_tabs.dart';
import '../../../shared/widgets/stat_tile.dart';
import 'measurement_form.dart';

/// All body measurements, newest first (BODY-4), live.
final measurementsProvider = StreamProvider.autoDispose<List<BodyMeasurement>>(
  (ref) => ref.watch(bodyMeasurementRepositoryProvider).watchAll(),
);

enum WeightTab { log, history, graph }

/// Weight (wireframes 12 and 23, PRODUCT_SPEC BODY-1 to BODY-7): Log,
/// History and Graph tabs.
///
/// Sprint 3 (NAV-13): the tabs swipe and stay alive like an exercise
/// page's, so typed values and the Graph's range survive switching. The
/// Log form starts over from the newest entry after each save, as before.
class WeightScreen extends ConsumerStatefulWidget {
  const WeightScreen({super.key});

  @override
  ConsumerState<WeightScreen> createState() => _WeightScreenState();
}

class _WeightScreenState extends ConsumerState<WeightScreen> {
  WeightTab _tab = WeightTab.log;
  final _pages = PageController();
  var _form = GlobalKey<MeasurementFormState>();
  bool _saving = false;

  /// The form's body weight warning (WARN-6): Save anyway (board 118).
  final _warning = ValueNotifier<UnusualWarning?>(null);

  // What the current form was started from: the save count and the newest
  // entry's id. A new form (a new key) replaces it when either changes.
  var _saves = 0;
  ({int saves, String? latestId})? _formBasis;

  @override
  void dispose() {
    _pages.dispose();
    _warning.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final saved = await _form.currentState?.save() ?? false;
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (saved) _saves++;
    });
    if (saved) _select(WeightTab.history);
  }

  /// A tap on a tab (or a button that opens one) jumps straight there; a
  /// swipe animates (NAV-1).
  void _select(WeightTab tab) {
    setState(() => _tab = tab);
    if (_pages.hasClients) _pages.jumpToPage(tab.index);
  }

  void _showLog() => _select(WeightTab.log);

  GlobalKey<MeasurementFormState> _formKeyFor(String? latestId) {
    final basis = (saves: _saves, latestId: latestId);
    if (_formBasis != null && _formBasis != basis) _form = GlobalKey();
    _formBasis = basis;
    return _form;
  }

  @override
  Widget build(BuildContext context) {
    final measurements = ref.watch(measurementsProvider).value;
    return AppScaffold(
      title: Strings.titleWeight,
      leading: AppBarLeading.back,
      leadingSemanticLabel: Strings.backToTools,
      detailTitle: true,
      bottomBar: _tab == WeightTab.log && measurements != null
          ? Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpace.screen,
                AppSpace.xs,
                AppSpace.screen,
                // Board 103 (ADS-19): Save entry sits right above the
                // slot's 24 dp gap and line while the banner shows.
                BannerSlotScope.gapOf(context)
                    ? 0
                    : AppSpace.xxl + MediaQuery.viewPaddingOf(context).bottom,
              ),
              child: ValueListenableBuilder(
                valueListenable: _warning,
                builder: (context, warning, _) => AppButton(
                  kind: warning == null
                      ? AppButtonKind.primary
                      : AppButtonKind.warning,
                  label: warning == null
                      ? Strings.saveEntry
                      : Strings.saveAnyway,
                  height: AppSize.emptyButtonHeight,
                  radius: AppRadius.tile,
                  expand: true,
                  onPressed: _saving ? null : _save,
                ),
              ),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
            child: SegmentedTabs<WeightTab>(
              track: SegmentedTrack.tabs,
              segments: const [
                (value: WeightTab.log, label: Strings.tabLog),
                (value: WeightTab.history, label: Strings.tabHistory),
                (value: WeightTab.graph, label: Strings.tabGraph),
              ],
              selected: _tab,
              onChanged: _select,
            ),
          ),
          Expanded(
            child: measurements == null
                ? const SizedBox.shrink()
                : SwipeTabView(
                    controller: _pages,
                    onPageChanged: (i) =>
                        setState(() => _tab = WeightTab.values[i]),
                    children: [
                      ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpace.screen,
                          14,
                          AppSpace.screen,
                          AppSpace.screen,
                        ),
                        children: [
                          MeasurementForm(
                            key: _formKeyFor(
                              measurements.isEmpty
                                  ? null
                                  : measurements.first.id,
                            ),
                            latest: measurements.isEmpty
                                ? null
                                : measurements.first,
                            warning: _warning,
                          ),
                        ],
                      ),
                      _History(measurements: measurements, onAdd: _showLog),
                      _Graph(measurements: measurements, onAdd: _showLog),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// The empty variant (wireframe 23): History and Graph.
class _WeightEmpty extends StatelessWidget {
  const _WeightEmpty({
    required this.title,
    required this.message,
    required this.onAdd,
  });

  final String title;
  final String message;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) => EmptyState(
    icon: AppIcons.scale,
    title: title,
    message: message,
    actionLabel: onAdd == null ? null : Strings.addFirstEntry,
    actionIcon: null,
    onAction: onAdd,
    bottomPadding: 60,
  );
}

/// History tab (BODY-4): cards newest first, rows with signed deltas;
/// tapping a card edits it (BODY-6).
class _History extends ConsumerWidget {
  const _History({required this.measurements, required this.onAdd});

  final List<BodyMeasurement> measurements;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (measurements.isEmpty) {
      return _WeightEmpty(
        title: Strings.weightHistoryEmptyTitle,
        message: Strings.weightHistoryEmptyBody,
        onAdd: onAdd,
      );
    }
    final unit = ref.watch(currentSettingsProvider).weightUnit;
    final history = BodyMetrics.history(measurements, unit);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        14,
        AppSpace.screen,
        AppSpace.screen,
      ),
      itemCount: history.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpace.md),
      itemBuilder: (_, i) => _HistoryCard(item: history[i]),
    );
  }
}

class _HistoryCard extends ConsumerWidget {
  const _HistoryCard({required this.item});

  final BodyHistoryEntry item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final text = context.text;
    final unit = ref.watch(currentSettingsProvider).weightUnit;
    final format = BodyFormat(ref.watch(numberFormatterProvider), unit);
    final dates = ref.watch(dateFormatterProvider);
    final at = item.entry.measuredAt;
    final date = dates.entryDate(at.localDate);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.tile),
      side: BorderSide(color: t.border),
    );
    return MergeSemantics(
      child: Semantics(
        button: true,
        hint: Strings.openEntry(date),
        child: Material(
          color: t.surface,
          shape: shape,
          child: InkWell(
            customBorder: shape,
            onTap: () => context.push(Routes.editMeasurement(item.entry.id)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(17, 15, 17, 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(child: Text(date, style: text.cardTitle)),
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
                  for (final row in item.rows)
                    Container(
                      // Content-box min-height 40 plus the hairline.
                      constraints: const BoxConstraints(
                        minHeight: 40 + AppSize.border,
                      ),
                      decoration: BoxDecoration(
                        border: Border(top: BorderSide(color: t.divider)),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 96,
                            child: Text(
                              format.label(row.metric),
                              style: text.inlineMuted,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              format.value(row.metric, row.value),
                              style: text.monoBody,
                            ),
                          ),
                          if (row.delta != null)
                            Text(
                              format.delta(row.metric, row.delta!),
                              style: text.monoSmall,
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Graph tab (BODY-5): metric chips, the lollipop chart, Latest and the
/// change since the first entry.
class _Graph extends ConsumerStatefulWidget {
  const _Graph({required this.measurements, required this.onAdd});

  final List<BodyMeasurement> measurements;
  final VoidCallback onAdd;

  @override
  ConsumerState<_Graph> createState() => _GraphState();
}

class _GraphState extends ConsumerState<_Graph> {
  BodyMetric _metric = BodyMetric.weight;

  @override
  Widget build(BuildContext context) {
    final unit = ref.watch(currentSettingsProvider).weightUnit;
    final numbers = ref.watch(numberFormatterProvider);
    final dates = ref.watch(dateFormatterProvider);
    final format = BodyFormat(numbers, unit);
    final metrics = BodyMetrics.graphMetrics(widget.measurements, unit);
    if (!metrics.contains(_metric)) _metric = BodyMetric.weight;
    final graph = BodyMetrics.graph(widget.measurements, _metric, unit);
    // The weight graph decides the empty variant: no trend at all.
    final weightTrend = BodyMetrics.graph(
      widget.measurements,
      BodyMetric.weight,
      unit,
    ).hasTrend;
    if (!weightTrend) {
      return _WeightEmpty(
        title: Strings.noData,
        message: Strings.weightGraphEmptyBody,
        onAdd: widget.measurements.isEmpty ? widget.onAdd : null,
      );
    }
    final scale = graph.scale;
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
                label: format.label(m),
                variant: PillChipVariant.toggle,
                selected: m == _metric,
                onPressed: () => setState(() => _metric = m),
              ),
          ],
        ),
        const SizedBox(height: 14),
        LolliChart(
          fractions: [
            if (graph.hasTrend)
              for (final p in graph.points) scale!.fraction(p.value),
          ],
          xLabels: [
            if (graph.hasTrend)
              for (final p in graph.points) dates.dayMonth(p.date),
          ],
          yLabels: [
            if (graph.hasTrend)
              for (final v in scale!.ticks) numbers.decimal(v),
          ],
          yLabelsRight: true,
          semanticLabel: Strings.bodyChartLabel(
            format.label(_metric),
            graph.points.length,
          ),
          emptyTitle: Strings.noData,
          emptyMessage: Strings.bodyTrendNeedsTwo,
        ),
        const SizedBox(height: AppSpace.md),
        Row(
          children: [
            Expanded(
              child: StatTile(
                label: Strings.statLatest,
                value: graph.latest == null
                    ? Strings.noValue
                    : format.value(_metric, graph.latest!),
                dim: graph.latest == null,
              ),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: StatTile(
                label: graph.firstDate == null
                    ? Strings.statSince('')
                    : Strings.statSince(dates.dayMonthShort(graph.firstDate!)),
                value: graph.change == null
                    ? Strings.noValue
                    : format.change(_metric, graph.change!),
                dim: graph.change == null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
