import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scaffold.dart';
import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/models/models.dart';
import '../../domain/rating.dart';
import '../../shared/discard_changes.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/bottom_action_bar.dart';
import '../../shared/widgets/finished_entry_card.dart';
import '../../shared/widgets/notes_field.dart';
import '../../shared/widgets/rating_stars.dart';

final _completionProvider = StreamProvider.autoDispose
    .family<RoutineCompletion?, String>(
      (ref, id) => ref.watch(routineCompletionRepositoryProvider).watchById(id),
    );

final _entriesProvider = StreamProvider.autoDispose
    .family<List<EntryDetail>, String>(
      (ref, runId) =>
          ref.watch(entryRepositoryProvider).watchFinishedOfRun(runId),
    );

/// The rating page (boards 170, 171; RATE-1 to RATE-6): opened once, by
/// Finish workout. Five stars and a note for this finished run, over the
/// exercises it logged. Skip, system Back and a hard right store nothing;
/// the last two ask first once something was entered (RATE-4).
class RateRoutineScreen extends ConsumerStatefulWidget {
  const RateRoutineScreen({super.key, required this.completionId});

  final String completionId;

  @override
  ConsumerState<RateRoutineScreen> createState() => _RateRoutineScreenState();
}

class _RateRoutineScreenState extends ConsumerState<RateRoutineScreen> {
  final _note = TextEditingController();
  int? _rating;
  bool _saving = false;

  bool get _hasInput => RatingRules.hasInput(_rating, _note.text);

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _skip() => context.go(Routes.home);

  Future<void> _save() async {
    if (_saving) return;
    _saving = true;
    try {
      await ref
          .read(routineCompletionRepositoryProvider)
          .rate(widget.completionId, rating: _rating, note: _note.text);
      if (mounted) context.go(Routes.home);
    } finally {
      _saving = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final completion = ref
        .watch(_completionProvider(widget.completionId))
        .value;
    final runId = completion?.runId;
    final entries = runId == null
        ? const <EntryDetail>[]
        : ref.watch(_entriesProvider(runId)).value ?? const <EntryDetail>[];
    return DiscardChangesGuard(
      hasChanges: () => _hasInput,
      message: Strings.discardRatingBody,
      child: AppScaffold(
        title: completion?.routineName ?? '',
        leading: AppBarLeading.hidden,
        onLeadingPressed: () => DiscardChangesGuard.close(context),
        bottomBar: _AboveKeyboard(
          child: BottomActionBar(
            children: _hasInput
                ? [
                    AppButton.primary(
                      label: Strings.save,
                      onPressed: () => unawaited(_save()),
                    ),
                    const SizedBox(height: 6),
                    QuietButton(
                      label: Strings.skip,
                      height: AppSize.minTouch,
                      onPressed: _skip,
                    ),
                  ]
                : [AppButton.secondary(label: Strings.skip, onPressed: _skip)],
          ),
        ),
        body: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.screen,
                22,
                AppSpace.screen,
                0,
              ),
              sliver: SliverList.list(
                children: [
                  if (completion != null) _Heading(completion: completion),
                  const SizedBox(height: AppSpace.lg),
                  _RatingCard(
                    rating: _rating,
                    note: _note,
                    onRating: (r) => setState(() => _rating = r),
                    // Save appears with the first character (RATE-4).
                    onNote: (_) => setState(() {}),
                  ),
                  if (entries.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(2, 18, 0, AppSpace.sm),
                      child: Text(
                        Strings.exercisesLabel,
                        style: context.text.sectionLabel,
                      ),
                    ),
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.screen,
                0,
                AppSpace.screen,
                AppSpace.screen,
              ),
              sliver: SliverList.separated(
                itemCount: entries.length,
                separatorBuilder: (_, _) => const SizedBox(height: AppSpace.sm),
                itemBuilder: (_, i) => FinishedEntryCard(entry: entries[i]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lifts the bottom panel above the open keyboard (a Scaffold leaves its
/// bottom bar under it), so Save stays in reach while a note is typed. The
/// keyboard covers the navigation bar, so that inset goes meanwhile.
class _AboveKeyboard extends StatelessWidget {
  const _AboveKeyboard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: MediaQuery.removeViewPadding(
        context: context,
        removeBottom: keyboard > 0,
        child: child,
      ),
    );
  }
}

/// ROUTINE FINISHED, the routine's name, and the date and length.
class _Heading extends ConsumerWidget {
  const _Heading({required this.completion});

  final RoutineCompletion completion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = context.text;
    final minutes = RatingRules.minutes(
      startedAt: completion.startedAtMillis,
      finishedAt: completion.finishedAt.utcMillis,
    );
    final date = ref
        .watch(dateFormatterProvider)
        .entryDate(completion.finishedAt.localDate);
    final length = Strings.durationMinutes(
      ref.watch(numberFormatterProvider).integer(minutes),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(Strings.routineFinished, style: text.sectionLabel),
        const SizedBox(height: AppSpace.xxs),
        Semantics(
          header: true,
          child: Text(completion.routineName, style: text.routineTitle),
        ),
        const SizedBox(height: AppSpace.xxs),
        Text('$date · $length', style: text.inlineMuted),
      ],
    );
  }
}

/// HOW WAS IT?, the five stars and the note.
class _RatingCard extends StatelessWidget {
  const _RatingCard({
    required this.rating,
    required this.note,
    required this.onRating,
    required this.onNote,
  });

  final int? rating;
  final TextEditingController note;
  final ValueChanged<int?> onRating;
  final ValueChanged<String> onNote;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.lg,
        14,
        AppSpace.lg,
        AppSpace.lg,
      ),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        border: Border.all(color: t.border),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(Strings.howWasIt, style: context.text.sectionLabel),
            const SizedBox(height: 6),
            RatingInput(rating: rating, onChanged: onRating),
            const SizedBox(height: AppSpace.xs),
            NotesField(
              controller: note,
              onChanged: onNote,
              sunken: true,
              roomy: true,
            ),
          ],
        ),
      ),
    );
  }
}
