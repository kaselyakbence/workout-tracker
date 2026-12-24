import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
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
import '../../../domain/run_sessions.dart';
import '../../../shared/entry_time_pickers.dart';
import '../../../shared/widgets/app_icon.dart';
import '../../../shared/widgets/dashed_border.dart';
import '../../../shared/widgets/pill_chip.dart';
import '../../../shared/widgets/routine_line.dart';
import '../history_all/history_all_screen.dart';

/// Local date of the earliest finished entry (CAL-1); refreshed whenever
/// finished entries change.
final _firstEntryProvider = FutureProvider.autoDispose<LocalDate?>((ref) {
  ref.watch(hasFinishedEntriesProvider);
  return ref.watch(entryRepositoryProvider).firstFinishedDate();
});

/// Days with finished entries in `[from, to]` (CAL-3), live.
final _workoutDaysProvider = StreamProvider.autoDispose
    .family<Set<LocalDate>, ({LocalDate from, LocalDate to})>(
      (ref, r) =>
          ref.watch(entryRepositoryProvider).watchWorkoutDays(r.from, r.to),
    );

/// A day's finished sessions, split by routine run (CAL-7, CAL-8), live.
final _dayProvider = StreamProvider.autoDispose
    .family<SessionsByRun, LocalDate>(
      (ref, day) => ref.watch(entryRepositoryProvider).watchDay(day),
    );

/// Calendar (wireframes 10, 22 and 175 to 179, PRODUCT_SPEC CAL-1 to CAL-10).
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late LocalDate _today = zonedNow(ref).localDate;
  late CalendarMonth _month = (year: _today.year, month: _today.month);
  late LocalDate _selected = _today;

  // The last loaded markers and selected-day sessions: shown while a new
  // month, week start or day loads, so the screen never blanks.
  Set<LocalDate>? _days;

  // With its own date, so a heading never stands over another day's cards.
  ({LocalDate date, SessionsByRun sessions})? _day;

  /// The app can come back on another day. The selection moves along only
  /// while it stands on the old today. The user's own picks refresh
  /// [_today] themselves, so a pick of yesterday stays.
  void _syncToday() {
    ref.watch(resumeCountProvider);
    final now = zonedNow(ref).localDate;
    if (now == _today) return;
    if (_selected == _today) {
      _selected = now;
      _month = (year: now.year, month: now.month);
    }
    _today = now;
  }

  @override
  Widget build(BuildContext context) {
    _syncToday();
    final settings = ref.watch(currentSettingsProvider);
    final dates = ref.watch(dateFormatterProvider);
    final hasAny = ref.watch(hasFinishedEntriesProvider);
    final first = ref.watch(_firstEntryProvider);
    final grid = CalendarRules.grid(_month, settings.weekStart);
    final days = ref.watch(
      _workoutDaysProvider((from: grid.first.date, to: grid.last.date)),
    );
    final selectedDay = ref.watch(_dayProvider(_selected)).value;
    _days = days.value ?? _days;
    if (selectedDay != null) _day = (date: _selected, sessions: selectedDay);
    final loaded =
        hasAny.hasValue && first.hasValue && _days != null && _day != null;
    final months = CalendarRules.months(today: _today, firstEntry: first.value);

    /// A soft swipe (NAV-14, A46): the previous or next month, selecting
    /// today in the current month and the 1st otherwise.
    void swipe({required bool later}) {
      final today = zonedNow(ref).localDate;
      final next = CalendarRules.swipe(
        months: months,
        current: _month,
        later: later,
        today: today,
      );
      if (next == null) return;
      setState(() {
        _today = today;
        _month = next.month;
        _selected = next.selected;
      });
    }

    return AppScaffold(
      title: Strings.titleCalendar,
      leading: AppBarLeading.back,
      leadingSemanticLabel: Strings.backToTools,
      detailTitle: true,
      periodSwipe: (
        earlier: () => swipe(later: false),
        later: () => swipe(later: true),
      ),
      body: !loaded
          ? const SizedBox.shrink()
          : ListView(
              padding: const EdgeInsets.only(bottom: AppSpace.screen),
              children: [
                _MonthPills(
                  months: months,
                  selected: _month,
                  label: dates.monthYear,
                  onSelected: (m) => setState(() {
                    if (m == _month) return;
                    _today = zonedNow(ref).localDate;
                    _month = m;
                    _selected = CalendarRules.selectedIn(m, _today);
                  }),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.screen,
                    AppSpace.lg,
                    AppSpace.screen,
                    0,
                  ),
                  child: _Grid(
                    days: grid,
                    weekdays: CalendarRules.weekdays(settings.weekStart),
                    workoutDays: _days!,
                    today: _today,
                    selected: _selected,
                    onSelected: (d) => setState(() {
                      _today = zonedNow(ref).localDate;
                      _selected = d;
                    }),
                  ),
                ),
                const _Legend(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.screen,
                    14,
                    AppSpace.screen,
                    0,
                  ),
                  child: hasAny.value!
                      ? _Day(date: _day!.date, day: _day!.sessions)
                      : const _EmptyCard(),
                ),
              ],
            ),
    );
  }
}

/// Horizontally scrolling month pills (CAL-1). Opens with the month before
/// the selected one at the left edge, as drawn. When a swipe selects a
/// month whose pill is out of view, the row scrolls it back in the same
/// way.
class _MonthPills extends StatefulWidget {
  const _MonthPills({
    required this.months,
    required this.selected,
    required this.label,
    required this.onSelected,
  });

  final List<CalendarMonth> months;
  final CalendarMonth selected;
  final String Function(int year, int month) label;
  final ValueChanged<CalendarMonth> onSelected;

  @override
  State<_MonthPills> createState() => _MonthPillsState();
}

class _MonthPillsState extends State<_MonthPills> {
  final _controller = ScrollController();
  final _anchor = GlobalKey();
  final _selectedPill = GlobalKey();

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addPostFrameCallback((_) => _scrollToAnchor());
  }

  @override
  void didUpdateWidget(_MonthPills oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected != oldWidget.selected) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_isVisible(_selectedPill)) _scrollToAnchor();
      });
    }
  }

  bool _isVisible(GlobalKey key) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    final list = context.findRenderObject() as RenderBox?;
    if (box == null || list == null) return false;
    final dx = box.localToGlobal(Offset.zero, ancestor: list).dx;
    return dx >= 0 && dx + box.size.width <= list.size.width;
  }

  void _scrollToAnchor() {
    final box = _anchor.currentContext?.findRenderObject() as RenderBox?;
    final list = context.findRenderObject() as RenderBox?;
    if (box == null || list == null || !_controller.hasClients) return;
    final dx = box.localToGlobal(Offset.zero, ancestor: list).dx;
    final target = (_controller.offset + dx - AppSpace.screen).clamp(
      0.0,
      _controller.position.maxScrollExtent,
    );
    _controller.jumpTo(target);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final months = widget.months;
    final index = months.indexOf(widget.selected);
    final anchor = index > 0 ? index - 1 : 0;
    // Built eagerly (a few pills per year of history), so the anchor pill
    // exists for the initial scroll.
    return SingleChildScrollView(
      controller: _controller,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
      child: Row(
        children: [
          for (var i = 0; i < months.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpace.xs),
            KeyedSubtree(
              key: i == anchor ? _anchor : null,
              child: KeyedSubtree(
                key: i == index ? _selectedPill : null,
                child: PillChip(
                  label: widget.label(months[i].year, months[i].month),
                  variant: PillChipVariant.metric,
                  selected: months[i] == widget.selected,
                  onPressed: () => widget.onSelected(months[i]),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Weekday header and the day cells (CAL-2, CAL-3): 7 columns, gap 4.
class _Grid extends ConsumerWidget {
  const _Grid({
    required this.days,
    required this.weekdays,
    required this.workoutDays,
    required this.today,
    required this.selected,
    required this.onSelected,
  });

  final List<CalendarDay> days;
  final List<int> weekdays;
  final Set<LocalDate> workoutDays;
  final LocalDate today;
  final LocalDate selected;
  final ValueChanged<LocalDate> onSelected;

  static const _gap = AppSpace.xxs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dates = ref.watch(dateFormatterProvider);
    Widget row(List<Widget> cells) => Row(
      children: [
        for (var i = 0; i < cells.length; i++) ...[
          if (i > 0) const SizedBox(width: _gap),
          Expanded(child: cells[i]),
        ],
      ],
    );
    return Column(
      children: [
        ExcludeSemantics(
          child: row([
            for (final w in weekdays)
              Text(
                dates.weekdayHeader(w),
                textAlign: TextAlign.center,
                style: context.text.fieldLabel,
              ),
          ]),
        ),
        const SizedBox(height: 6),
        for (var week = 0; week < days.length ~/ 7; week++) ...[
          if (week > 0) const SizedBox(height: _gap),
          row([
            for (final d in days.sublist(week * 7, week * 7 + 7))
              _DayCell(
                day: d,
                workout: workoutDays.contains(d.date),
                today: d.date == today,
                selected: d.date == selected,
                label: Strings.calendarDay(
                  dates.entryDate(d.date),
                  workout: workoutDays.contains(d.date),
                ),
                onTap: () => onSelected(d.date),
              ),
          ]),
        ],
      ],
    );
  }
}

/// One day: 56 high, radius 12, `surface`; number on top (dimmed for
/// adjacent months, bold today), dumbbell marker below on workout days.
/// Today has a 1.5 accent outline; the selected day a 1.5 `muted` one.
class _DayCell extends StatelessWidget {
  static const _height = 56.0;
  static const _marker = 16.0;

  const _DayCell({
    required this.day,
    required this.workout,
    required this.today,
    required this.selected,
    required this.label,
    required this.onTap,
  });

  final CalendarDay day;
  final bool workout;
  final bool today;
  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final width = today || selected ? 1.5 : AppSize.border;
    final border = Border.all(
      color: today
          ? t.primaryText
          : selected
          ? t.muted
          : t.border,
      width: width,
    );
    final style = text.chip.copyWith(
      color: day.inMonth ? t.text : t.muted,
      fontWeight: today ? FontWeight.w700 : FontWeight.w500,
    );
    // CSS `space-between` in a 56 dp border-box: whatever height the
    // number and marker leave becomes the gap.
    final line = MediaQuery.textScalerOf(
      context,
    ).scale(style.fontSize! * style.height!);
    final gap = (_height - 2 * width - 13 - line - _marker).clamp(0.0, _height);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          // 56 as drawn; grows instead of overflowing with large text.
          constraints: const BoxConstraints(minHeight: _height),
          padding: const EdgeInsets.only(top: 7, bottom: 6),
          decoration: BoxDecoration(
            color: t.surface,
            borderRadius: BorderRadius.circular(AppRadius.iconButton),
            border: border,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${day.date.day}', style: style),
              SizedBox(height: gap),
              SizedBox(
                height: _marker,
                child: workout ? const _Marker() : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The dumbbell marker (16 dp, stroke 2.6, accent; `primaryText` keeps it
/// visible in light mode, D26).
class _Marker extends StatelessWidget {
  const _Marker();

  @override
  Widget build(BuildContext context) => AppIcon(
    AppIcons.barbell,
    size: 16,
    strokeWidth: 2.6,
    color: context.tokens.primaryText,
  );
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        AppSpace.lg,
        AppSpace.screen,
        0,
      ),
      child: Row(
        children: [
          const _Marker(),
          const SizedBox(width: AppSpace.xs),
          Expanded(
            child: Text(Strings.calendarLegend, style: context.text.secondary),
          ),
        ],
      ),
    );
  }
}

/// The selected day (CAL-6 to CAL-10): the date as a heading and a card
/// per routine run, the loose exercises last, or "No workouts".
class _Day extends ConsumerWidget {
  const _Day({required this.date, required this.day});

  final LocalDate date;
  final SessionsByRun day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = context.text;
    final dates = ref.watch(dateFormatterProvider);
    final force24h = MediaQuery.alwaysUse24HourFormatOf(context);

    Widget card(SessionBlock block) {
      final run = block.run;
      return _DayCard(
        onTap: () => context.push(
          run == null
              ? Routes.toolsHistoryRange(date, date)
              : Routes.finishedRoutine(run.id),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (run == null)
              RoutineLine.card(
                name: day.runs.isEmpty
                    ? Strings.dayExercises
                    : Strings.otherExercises,
                routine: false,
              )
            else
              RoutineLine.card(
                name: run.routineName,
                startTime: day.showsStartTimes
                    ? dates.time(run.startedAt, force24h: force24h)
                    : null,
                rating: run.rating,
              ),
            const SizedBox(height: AppSpace.xxs),
            Text(block.exerciseNames.join(', '), style: text.secondary),
            const SizedBox(height: 2),
            Text(
              Strings.exercisesAndSets(block.sessions.length, block.setCount),
              style: text.secondary,
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(dates.entryDate(date), style: text.cardTitle),
        ),
        const SizedBox(height: AppSpace.xs),
        if (day.isEmpty)
          _DayCard(child: Text(Strings.noWorkouts, style: text.secondary)),
        for (final (i, block) in day.earliestFirst.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpace.sm),
          card(block),
        ],
      ],
    );
  }
}

/// One card of the day (boards 175, 177 to 179), with a chevron when it
/// opens something.
class _DayCard extends StatelessWidget {
  const _DayCard({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.tile),
      side: BorderSide(color: t.border),
    );
    final content = Padding(
      // 14/16 plus the border, which is painted over the padding.
      padding: const EdgeInsets.symmetric(
        vertical: 14 + AppSize.border,
        horizontal: AppSpace.lg + AppSize.border,
      ),
      child: Row(
        children: [
          Expanded(child: child),
          if (onTap != null) ...[
            const SizedBox(width: AppSpace.xs),
            AppIcon(AppIcons.chevronRight, size: 20, color: t.text),
          ],
        ],
      ),
    );
    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        child: Material(
          color: t.surface,
          shape: shape,
          child: onTap == null
              ? content
              : InkWell(customBorder: shape, onTap: onTap, child: content),
        ),
      ),
    );
  }
}

/// The empty variant's card (wireframe 22): dashed `border2` outline.
class _EmptyCard extends StatelessWidget {
  const _EmptyCard();

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return DashedBorder(
      radius: AppRadius.tile,
      color: context.tokens.border2,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpace.xl + 1.5,
          horizontal: AppSpace.lg + 1.5,
        ),
        child: Column(
          children: [
            Text(
              Strings.homeEmptyTitle,
              textAlign: TextAlign.center,
              style: text.cardTitle,
            ),
            const SizedBox(height: AppSpace.xxs),
            Text(
              Strings.calendarEmptyBody,
              textAlign: TextAlign.center,
              style: text.smallNote,
            ),
          ],
        ),
      ),
    );
  }
}
