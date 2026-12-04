import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/services/draft_expiry.dart';
import '../../app/services/finish_entry.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/relative_time.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/exercise_settings.dart';
import '../../domain/hints.dart';
import '../../domain/home_summary.dart';
import '../../domain/models/models.dart';
import '../../shared/entry_time_pickers.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/cardio_rows.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/routine_line.dart';
import '../../shared/widgets/set_row.dart';
import '../exercises/new_exercise_sheet.dart';
import '../hints/hint_providers.dart';
import '../hints/hint_visit.dart';
import '../records/record_providers.dart';
import '../records/record_widgets.dart';
import '../streak/streak_pill.dart';
import '../tools/import_export/show_import_export.dart';
import 'draft_banner_card.dart';
import 'home_hints.dart';
import 'home_providers.dart';
import 'routine_run_card.dart';
import 'unfinished_sheet.dart';

/// Home (wireframes 1, 15 and 53, PRODUCT_SPEC HOME-1 to HOME-13): the
/// draft banner, the latest workout with its stats, the routine line or
/// "DETAILS", and its entries (no share button, HOME-5 removed; no "+"
/// button, HOME-6); or the first-run variant when nothing is finished yet.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with HintVisitState<HomeScreen, HomeHint> {
  @override
  void initState() {
    super.initState();
    // DRAFT-4: expired drafts go whenever Home loads.
    purgeExpiredDrafts(ref);
  }

  @override
  Widget build(BuildContext context) {
    final latest = ref.watch(latestWorkoutProvider);
    final drafts = ref.watch(draftsProvider);
    final hasExercises = ref.watch(hasExercisesProvider);
    final routine = ref.watch(latestWorkoutRoutineProvider);
    final settings = ref.watch(currentSettingsProvider);
    final now = zonedNow(ref);

    final loaded =
        latest.hasValue &&
        drafts.hasValue &&
        hasExercises.hasValue &&
        // An error only costs the routine line, never the screen.
        (routine.hasValue || routine.hasError);
    final summary = loaded
        ? HomeSummary.from(latest.value!, now.localDate)
        : null;
    final banner = loaded
        ? DraftBanner.from(
            drafts.value!,
            nowMillis: now.utcMillis,
            retentionDays: settings.draftRetentionDays,
          )
        : null;

    // The body of the main pager's Home page (no +, NAV-24).
    return !loaded
        ? const SizedBox.shrink()
        : summary == null
        ? _FirstRun(
            banner: banner,
            hasExercises: hasExercises.value!,
            onBanner: _openDraft,
          )
        : _Summary(
            summary: summary,
            routine: routine.value?.routineName,
            banner: banner,
            onBanner: _openDraft,
            hint: _hint(bannerShown: banner != null),
          );
  }

  /// The one hint of this visit (HINT-2: H3, H4, H5, H6), once everything
  /// it depends on has loaded, so the order never depends on load timing.
  _HomeHintView? _hint({required bool bannerShown}) {
    final tutorial = ref.watch(tutorialStateProvider).value;
    final streak = ref.watch(streakSheetProvider);
    final backup = ref.watch(backupReminderProvider);
    final loaded =
        tutorial != null &&
        streak != null &&
        ref.watch(finishedInstantsProvider).hasValue;
    final due = loaded
        ? HintRules.homeDue(
            seen: tutorial.seen,
            hasWorkout: true,
            bannerShown: bannerShown,
            streak: streak.current,
            backup: backup,
          )
        : const <HomeHint>[];
    // Read now: onShown runs after this frame, when Home may be disposed.
    final install = ref.read(installStateRepositoryProvider);
    final hint = visitHint(
      due,
      onShown: (h) {
        if (h is HomeSeenHint) install.markHintSeen(h.hint);
      },
    );
    return hint == null
        ? null
        : _HomeHintView(hint, onDismiss: () => _dismiss(hint));
  }

  void _dismiss(HomeHint hint) {
    dismissHint();
    if (hint is HomeBackupHint) {
      // BKP-5: "Got it" snoozes the reminder; it is not a permanent flag.
      ref
          .read(installStateRepositoryProvider)
          .snoozeBackupReminder(
            untilMillis: BackupReminderRules.snoozeUntil(
              zonedNow(ref).utcMillis,
            ),
          );
    }
  }

  /// The Unfinished sheet and its actions (DRAFT-6).
  Future<void> _openDraft(DraftBanner banner) async {
    final action = await showUnfinishedSheet(context, banner);
    if (action == null || !mounted) return;
    final draft = banner.draft;
    final entries = ref.read(entryRepositoryProvider);
    switch (action) {
      case UnfinishedAction.resume:
        await context.push(
          draft.cardio == null
              ? Routes.exercise(draft.exercise.id)
              : Routes.cardioActivity(draft.exercise.id),
        );
      case UnfinishedAction.saveAsFinished:
        await finishEntry(ref, draft.entry.id);
      case UnfinishedAction.discard:
        final ok = await showConfirmDialog(
          context: context,
          title: Strings.discardDraftTitle,
          message: draft.cardio == null
              ? Strings.discardDraftBody(draft.exercise.name, draft.sets.length)
              : Strings.discardCardioDraftBody(draft.exercise.name),
          cancelLabel: Strings.cancel,
          confirmLabel: Strings.discard,
          confirmKind: AppButtonKind.dangerConfirm,
        );
        if (ok) await entries.discardDraft(draft.entry.id);
    }
  }
}

/// The hint a Home visit shows and its "Got it".
final class _HomeHintView {
  const _HomeHintView(this.hint, {required this.onDismiss});

  final HomeHint hint;
  final VoidCallback onDismiss;

  /// H4 or H6: a card at the top of Home (wireframes 66, 70, 71).
  Widget? top(BuildContext context) => switch (hint) {
    HomeSeenHint(hint: Hint.swipe) => SwipeHintCard(onDismiss: onDismiss),
    HomeBackupHint(:final reminder) => BackupHintCard(
      reminder: reminder,
      onOpen: () => showImportExport(context),
      onDismiss: onDismiss,
    ),
    _ => null,
  };

  bool get underBanner => hint == const HomeSeenHint(Hint.unfinished);
  bool get atPill => hint == const HomeSeenHint(Hint.streak);
}

/// The latest workout (wireframe 1).
class _Summary extends ConsumerWidget {
  const _Summary({
    required this.summary,
    required this.routine,
    required this.banner,
    required this.onBanner,
    required this.hint,
  });

  final HomeSummary summary;

  /// The routine this workout completed (HOME-2'), if any.
  final String? routine;
  final DraftBanner? banner;
  final ValueChanged<DraftBanner> onBanner;
  final _HomeHintView? hint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = context.text;
    final hint = this.hint;
    final topHint = hint?.top(context);
    final dates = ref.watch(dateFormatterProvider);
    final numbers = ref.watch(numberFormatterProvider);
    final unit = ref.watch(currentSettingsProvider).weightUnit;
    final totals = summary.totals;
    final entries = summary.entries;

    final list = CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            6,
            AppSpace.screen,
            0,
          ),
          sliver: SliverList.list(
            children: [
              // H4 and H6 (margin 6 0 12 0 in the markup).
              if (topHint != null) ...[
                const SizedBox(height: 6),
                topHint,
                const SizedBox(height: AppSpace.md),
              ],
              const RoutineRunCard(),
              if (banner != null) ...[
                DraftBannerCard(
                  banner: banner!,
                  onTap: () => onBanner(banner!),
                ),
                const SizedBox(height: 18),
                // H3: its 10 dp top margin collapses into the banner's 18.
                if (hint != null && hint.underBanner) ...[
                  UnfinishedHintCallout(onDismiss: hint.onDismiss),
                  const SizedBox(height: 14),
                ],
              ],
              Text(Strings.youLastWorkedOut, style: text.sectionLabel),
              const SizedBox(height: AppSpace.xxs),
              MergeSemantics(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: AppSpace.sm,
                  children: [
                    Text(
                      formatRelativeAge(summary.age, capitalize: true),
                      style: text.display,
                    ),
                    Padding(
                      // Baseline alignment of 34 and 14 dp text.
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Text(
                        dates.entryDate(summary.date),
                        style: text.inlineMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _StatTile(
                    value: numbers.integer(totals.exercises),
                    label: Strings.tileExercises(totals.exercises),
                  ),
                  _StatTile(
                    value: numbers.integer(totals.sets),
                    label: Strings.tileSets(totals.sets),
                  ),
                  _StatTile(
                    value: numbers.integer(totals.reps),
                    label: Strings.tileReps(totals.reps),
                  ),
                  _StatTile(
                    value: numbers.total(totals.volumeKg, unit),
                    label: Strings.lifted(unit),
                    flex: 13,
                    last: true,
                  ),
                ],
              ),
              // HOME-13: the routine line replaces "DETAILS".
              if (routine case final name?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 18, 0, AppSpace.sm),
                  child: RoutineLine.home(name: name),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(top: 22, bottom: AppSpace.sm),
                  child: Text(Strings.details, style: text.sectionLabel),
                ),
            ],
          ),
        ),
        SliverPadding(
          // Home has no FAB since sprint 2 (HOME-6 removed, N1).
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            0,
            AppSpace.screen,
            AppSpace.screen,
          ),
          sliver: SliverList.separated(
            itemCount: entries.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpace.sm),
            itemBuilder: (_, i) => HomeEntryCard(entry: entries[i]),
          ),
        ),
      ],
    );
    // Always a Stack, so dismissing H5 keeps the list's scroll position.
    return Stack(
      children: [
        list,
        // H5 floats over the content under the header's pill (wireframe
        // 67: top 84 on the screen, 10 dp below the page bar).
        if (hint != null && hint.atPill)
          Positioned(
            top: 10,
            right: AppSpace.screen,
            child: StreakHintCallout(onDismiss: hint.onDismiss),
          ),
      ],
    );
  }
}

/// A Home stat tile (wireframe 1): mono 20 accent value over an 11 muted
/// label; `surface`, radius 16, padding 12/10. Tiles are 8 apart; the
/// "lifted" tile is 1.3× as wide.
class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.value,
    required this.label,
    this.flex = 10,
    this.last = false,
  });

  final String value;
  final String label;
  final int flex;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return Expanded(
      flex: flex,
      child: Padding(
        padding: EdgeInsets.only(right: last ? 0 : AppSpace.xs),
        child: MergeSemantics(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
            decoration: BoxDecoration(
              color: t.surface,
              borderRadius: BorderRadius.circular(AppRadius.statTile),
              border: Border.all(color: t.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value, maxLines: 1, style: text.statValue),
                ),
                const SizedBox(height: AppSpace.xxs),
                // One line: at 1.3x "exercises" would break mid-word.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(label, maxLines: 1, style: text.caption),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One finished entry on Home (wireframe 1): name and time, sets stacked.
class HomeEntryCard extends ConsumerWidget {
  const HomeEntryCard({super.key, required this.entry});

  final EntryDetail entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final text = context.text;
    // UNIT-11: each card in its exercise's unit (the tiles use Settings).
    final unit = entry.exercise.effectiveWeightUnit(
      ref.watch(currentSettingsProvider),
    );
    final numbers = ref.watch(numberFormatterProvider);
    final dates = ref.watch(dateFormatterProvider);
    final sets = entry.setData;
    final records = entry.cardio != null
        ? const <String>{}
        : ref
                  .watch(exerciseRecordsProvider(entry.exercise.id))
                  .value
                  ?.holderSetIds ??
              const <String>{};
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: BorderRadius.circular(AppRadius.tile),
          border: Border.all(color: t.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(entry.exercise.name, style: text.entryTitle),
                ),
                const SizedBox(width: AppSpace.xs),
                Text(
                  dates.time(
                    entry.entry.performedAt,
                    force24h: MediaQuery.alwaysUse24HourFormatOf(context),
                  ),
                  style: text.monoSmall,
                ),
              ],
            ),
            const SizedBox(height: 6),
            // CARDIO-11: a cardio session shows its label/value rows.
            if (entry.cardio case final cardio?)
              CardioSessionRows(
                data: cardio,
                fields: entry.cardioFields,
                withEmpty: false,
                minHeight: 32,
              )
            else
              for (var i = 0; i < sets.length; i++)
                StackedSetRow(
                  number: i + 1,
                  text: numbers.set(
                    sets[i],
                    unit,
                    useWeight: entry.exercise.useWeight,
                  ),
                  // PR-7: the same RECORD mark as History.
                  trailing: records.contains(entry.sets[i].id)
                      ? const RecordMark()
                      : null,
                ),
          ],
        ),
      ),
    );
  }
}

/// The first-run variant (wireframe 15, HOME-7).
class _FirstRun extends StatelessWidget {
  const _FirstRun({
    required this.banner,
    required this.hasExercises,
    required this.onBanner,
  });

  final DraftBanner? banner;
  final bool hasExercises;
  final ValueChanged<DraftBanner> onBanner;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        AppSpace.xxl,
        AppSpace.screen,
        AppSpace.screen,
      ),
      children: [
        const RoutineRunCard(),
        if (banner != null) ...[
          DraftBannerCard(banner: banner!, onTap: () => onBanner(banner!)),
          const SizedBox(height: 18),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: t.primary,
              borderRadius: BorderRadius.circular(AppRadius.sheet),
            ),
            alignment: Alignment.center,
            child: AppIcon(
              AppIcons.barbell,
              size: 38,
              strokeWidth: 2.2,
              color: t.onPrimary,
            ),
          ),
        ),
        const SizedBox(height: AppSpace.xl),
        Semantics(
          header: true,
          child: Text(Strings.homeEmptyTitle, style: text.heroTitle),
        ),
        const SizedBox(height: AppSpace.sm),
        Text(Strings.homeEmptyBody, style: text.bodyMuted),
        const SizedBox(height: AppSpace.xxl),
        AppButton.primary(
          label: hasExercises
              ? Strings.logAnExercise
              : Strings.addFirstExercise,
          height: AppSize.emptyButtonHeight,
          expand: true,
          onPressed: () => hasExercises
              ? context.go(Routes.exercises)
              : showNewExerciseSheet(context),
        ),
        const SizedBox(height: AppSpace.sm),
        AppButton.secondary(
          label: Strings.importBackup,
          compact: true,
          expand: true,
          onPressed: () => showImportExport(context),
        ),
        const SizedBox(height: 32),
        Text(Strings.howItWorks, style: text.sectionLabel),
        const SizedBox(height: AppSpace.sm),
        Container(
          padding: const EdgeInsets.symmetric(
            vertical: AppSpace.xxs,
            horizontal: AppSpace.lg,
          ),
          decoration: BoxDecoration(
            color: t.surface,
            borderRadius: BorderRadius.circular(AppRadius.tile),
            border: Border.all(color: t.border),
          ),
          child: Column(
            children: [
              for (var i = 0; i < Strings.howItWorksSteps.length; i++)
                _Step(
                  number: i + 1,
                  title: Strings.howItWorksSteps[i].title,
                  body: Strings.howItWorksSteps[i].text,
                  divider: i > 0,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.title,
    required this.body,
    required this.divider,
  });

  final int number;
  final String title;
  final String body;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return MergeSemantics(
      child: Container(
        // Content-box min-height 60 plus the hairline (rows 2 and 3).
        constraints: BoxConstraints(
          minHeight: 60 + (divider ? AppSize.border : 0),
        ),
        decoration: divider
            ? BoxDecoration(
                border: Border(top: BorderSide(color: t.divider)),
              )
            : null,
        child: Row(
          children: [
            SetNumberBadge.large(number: number),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: text.bodyStrong),
                  const SizedBox(height: 2),
                  Text(body, style: text.secondary),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
