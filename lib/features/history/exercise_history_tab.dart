import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/formatters.dart';
import '../../core/motion.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/exercise_settings.dart';
import '../../domain/metrics.dart';
import '../../domain/models/models.dart';
import '../../domain/records.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/icon_square_button.dart';
import '../../shared/widgets/set_row.dart';
import '../records/record_providers.dart';
import '../records/record_widgets.dart';
import '../routines/superset_widgets.dart';
import 'history_focus.dart';

/// Finished entries of one exercise, newest first (HIST-1), live.
final exerciseHistoryProvider = StreamProvider.autoDispose
    .family<List<EntryDetail>, String>(
      (ref, exerciseId) => ref
          .watch(entryRepositoryProvider)
          .watchFinishedForExercise(exerciseId),
    );

/// The names of the other exercises each finished session of this
/// exercise was a superset with, by entry id (SSET-8), live.
final supersetPartnersProvider = StreamProvider.autoDispose
    .family<Map<String, List<String>>, String>(
      (ref, exerciseId) =>
          ref.watch(entryRepositoryProvider).watchSupersetPartners(exerciseId),
    );

/// The History tab (wireframes 8 and 19): one card per finished entry with
/// date, time, `N sets · M reps`, the sets stacked and an edit button.
/// With a [focus] (the details sheet's rows, PR-9) it scrolls to that
/// session, however old, and lights the set for a moment.
class ExerciseHistoryTab extends ConsumerStatefulWidget {
  const ExerciseHistoryTab({
    super.key,
    required this.exercise,
    required this.onLogSet,
    this.focus,
  });

  final Exercise exercise;

  /// Switches to the Log tab (the empty state's "Log a set").
  final VoidCallback onLogSet;
  final HistoryFocus? focus;

  @override
  ConsumerState<ExerciseHistoryTab> createState() => _ExerciseHistoryTabState();
}

class _ExerciseHistoryTabState extends ConsumerState<ExerciseHistoryTab> {
  final _scroll = ScrollController();
  final _target = GlobalKey(debugLabel: 'historyFocus');

  /// The focus is handled once, when the sessions first load.
  late bool _toReveal = widget.focus != null;

  /// The set lit now (PR-9); cleared when its fade ends.
  String? _flashSetId;

  /// The first and last list index built since the last jump.
  (int, int)? _built;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _noteBuilt(int i) {
    final b = _built;
    _built = b == null ? (i, i) : (i < b.$1 ? i : b.$1, i > b.$2 ? i : b.$2);
  }

  /// Brings the focused session into view. The list is lazy and its cards
  /// differ in height, so it jumps to an estimate, then steps towards the
  /// card until it is built, and lets `ensureVisible` place it.
  Future<void> _reveal(int index, int count) async {
    for (var tries = 0; tries < 60 && mounted; tries++) {
      final target = _target.currentContext;
      if (target != null && target.mounted) {
        await Scrollable.ensureVisible(target, alignment: 0.3);
        if (mounted) setState(() => _flashSetId = widget.focus!.setId);
        return;
      }
      if (!_scroll.hasClients) return;
      final p = _scroll.position;
      final built = _built;
      final double to;
      if (tries == 0 || built == null) {
        to = p.maxScrollExtent * index / (count > 1 ? count - 1 : 1);
      } else if (index < built.$1) {
        to = p.pixels - p.viewportDimension * 0.8;
      } else {
        to = p.pixels + p.viewportDimension * 0.8;
      }
      _built = null;
      _scroll.jumpTo(to.clamp(p.minScrollExtent, p.maxScrollExtent));
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  @override
  Widget build(BuildContext context) {
    final exercise = widget.exercise;
    final entries = ref.watch(exerciseHistoryProvider(exercise.id)).value;
    if (entries == null) return const SizedBox.shrink();
    if (entries.isEmpty) {
      return EmptyState(
        icon: AppIcons.history,
        title: Strings.historyEmptyTitle,
        message: Strings.historyEmptyBody,
        actionLabel: Strings.logASet,
        actionIcon: null,
        onAction: widget.onLogSet,
        bottomPadding: 60,
      );
    }
    // PR-6: the Records strip above the sessions and the RECORD mark on
    // the sets that hold a record (none while the records load).
    final recordsAsync = ref.watch(exerciseRecordsProvider(exercise.id));
    final records = recordsAsync.value ?? ExerciseRecords.empty;
    final strip = records.isEmpty ? 0 : 1;
    final focus = widget.focus;
    // Wait for the records too, so the strip above doesn't shift the list
    // after the jump.
    if (_toReveal && focus != null && recordsAsync.hasValue) {
      _toReveal = false;
      final at = entries.indexWhere((e) => e.entry.id == focus.entryId);
      if (at >= 0) {
        final count = entries.length + strip;
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _reveal(at + strip, count),
        );
      }
    }
    return ListView.separated(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        14,
        AppSpace.screen,
        AppSpace.screen,
      ),
      itemCount: entries.length + strip,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpace.md),
      itemBuilder: (_, i) {
        _noteBuilt(i);
        if (i < strip) {
          return _ExerciseRecordsStrip(exercise: exercise, records: records);
        }
        final entry = entries[i - strip];
        final partners = ref
            .watch(supersetPartnersProvider(exercise.id))
            .value?[entry.entry.id];
        final focused = focus != null && entry.entry.id == focus.entryId;
        return HistoryEntryCard(
          key: focused ? _target : null,
          entry: entry,
          recordSetIds: records.holderSetIds,
          supersetWith: partners,
          flashSetId: focused ? _flashSetId : null,
          onFlashEnd: () {
            if (mounted) setState(() => _flashSetId = null);
          },
        );
      },
    );
  }
}

/// "3 sets · 24 reps", and the superset tag 10 dp after it (SSET-8).
class _CountLine extends StatelessWidget {
  const _CountLine({required this.count, this.supersetWith});

  final String count;
  final List<String>? supersetWith;

  @override
  Widget build(BuildContext context) {
    final line = Text(count, style: context.text.secondary);
    final names = supersetWith;
    if (names == null || names.isEmpty) return line;
    return Row(
      children: [
        line,
        const SizedBox(width: AppSpace.sm),
        Flexible(child: SupersetTag(label: Strings.supersetWith(names))),
      ],
    );
  }
}

/// One finished entry (wireframe 8 card). Also used by History (all).
class HistoryEntryCard extends ConsumerWidget {
  const HistoryEntryCard({
    super.key,
    required this.entry,
    this.recordSetIds = const {},
    this.supersetWith,
    this.flashSetId,
    this.onFlashEnd,
  });

  final EntryDetail entry;

  /// The set lit for a moment after the History jump (PR-9), and the call
  /// when its fade ends.
  final String? flashSetId;
  final VoidCallback? onFlashEnd;

  /// The sets that hold a record: they get the RECORD mark and their text
  /// in `primaryText` (PR-6). Empty on History (all).
  final Set<String> recordSetIds;

  /// The other exercises of the superset this session was part of: the
  /// "Superset with Pull-Up" tag beside the count (SSET-8, board 168).
  final List<String>? supersetWith;

  // The edit button overlaps the card's padding as drawn (margin -8): a
  // 44 dp square 6 dp below the top and 8 dp in from the right (inside
  // the border). The time ends 2 dp left of it.
  static const _editTop = 6.0;
  static const _editRight = 8.0;
  static const _timeRight = AppSize.iconButton + _editRight + 2 - 16;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final text = context.text;
    final unit = entry.exercise.effectiveWeightUnit(
      ref.watch(currentSettingsProvider),
    );
    final numbers = ref.watch(numberFormatterProvider);
    final dates = ref.watch(dateFormatterProvider);
    final at = entry.entry.performedAt;
    final sets = entry.setData;
    final date = dates.entryDate(at.localDate);
    final time = dates.time(
      at,
      force24h: MediaQuery.alwaysUse24HourFormatOf(context),
    );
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
                  // The header row is 28 high (the 44 dp button minus its
                  // -8 margins); the time ends 2 dp left of the button.
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 28),
                    child: Row(
                      children: [
                        Expanded(child: Text(date, style: text.cardTitle)),
                        Padding(
                          padding: const EdgeInsets.only(right: _timeRight),
                          child: Text(time, style: text.monoSmall),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 3),
                  _CountLine(
                    // TIME-14 (sprint 8, A98): a timed exercise's total time.
                    count: entry.exercise.isTimed
                        ? Strings.setsAndTime(
                            sets.length,
                            formatHold(totalHoldSeconds(sets)),
                          )
                        : Strings.setsAndReps(sets.length, totalReps(sets)),
                    supersetWith: supersetWith,
                  ),
                  const SizedBox(height: AppSpace.xs),
                  for (var i = 0; i < sets.length; i++)
                    SetFlash(
                      on: flashSetId == entry.sets[i].id,
                      onEnd: onFlashEnd,
                      child: StackedSetRow(
                        number: i + 1,
                        text: numbers.set(
                          sets[i],
                          unit,
                          useWeight: entry.exercise.useWeight,
                        ),
                        accent: recordSetIds.contains(entry.sets[i].id),
                        trailing: recordSetIds.contains(entry.sets[i].id)
                            ? const RecordMark()
                            : null,
                      ),
                    ),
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

/// The Records strip of one exercise (PR-6): Heaviest and Best set volume,
/// or Most reps for a Reps only exercise, each with its value and date.
class _ExerciseRecordsStrip extends ConsumerWidget {
  const _ExerciseRecordsStrip({required this.exercise, required this.records});

  final Exercise exercise;
  final ExerciseRecords records;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final numbers = ref.watch(numberFormatterProvider);
    final dates = ref.watch(dateFormatterProvider);
    final unit = exercise.effectiveWeightUnit(
      ref.watch(currentSettingsProvider),
    );
    return RecordsStrip(
      columns: [
        for (final kind in records.kinds)
          if (kind.announced)
            (
              label: recordStripLabel(kind),
              value: recordValueText(numbers, kind, records[kind]!.best, unit),
              date: dates.mediumDate(
                records[kind]!.best.set.performedAt.localDate,
              ),
            ),
      ],
    );
  }
}

/// Lights [child] in `tint` (8 dp past its sides, radius 8) while [on],
/// fading out over the end of `AppMotion.recordFlash`, then calls [onEnd]
/// (the History jump, PR-9). A colour fade, so reduced motion keeps it.
class SetFlash extends StatelessWidget {
  const SetFlash({
    super.key,
    required this.on,
    required this.child,
    this.onEnd,
  });

  final bool on;
  final Widget child;
  final VoidCallback? onEnd;

  static const _overhang = 8.0;

  @override
  Widget build(BuildContext context) {
    if (!on) return child;
    final t = context.tokens;
    final total = AppMotion.recordFlash.inMilliseconds;
    final fadeFrom = (total - AppMotion.recordFlashFade.inMilliseconds) / total;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          key: const ValueKey('setFlash'),
          left: -_overhang,
          right: -_overhang,
          top: 0,
          bottom: 0,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 1, end: 0),
            duration: AppMotion.recordFlash,
            curve: Interval(fadeFrom, 1),
            onEnd: onEnd,
            builder: (_, v, _) => DecoratedBox(
              decoration: BoxDecoration(
                color: t.tint.withValues(alpha: v),
                borderRadius: BorderRadius.circular(_overhang),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
