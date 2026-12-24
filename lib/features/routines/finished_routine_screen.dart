import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scaffold.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/metrics.dart';
import '../../domain/models/models.dart';
import '../../domain/rating.dart';
import '../../shared/discard_changes.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/bottom_action_bar.dart';
import '../../shared/widgets/finished_entry_card.dart';
import '../../shared/widgets/icon_square_button.dart';
import '../../shared/widgets/notes_field.dart';
import '../../shared/widgets/rating_stars.dart';
import '../../shared/widgets/workout_tiles.dart';
import 'finished_run.dart';

/// A finished run's score and note.
typedef _Rated = ({int? rating, String? note});

/// The Finished Routine page (boards 172 to 174; RATE-7 to RATE-12): one
/// finished run with its times, its rating card, the stat tiles and its
/// sessions. The rating card turns into an editor in place (RATE-10).
class FinishedRoutineScreen extends ConsumerStatefulWidget {
  const FinishedRoutineScreen({super.key, required this.completionId});

  final String completionId;

  @override
  ConsumerState<FinishedRoutineScreen> createState() =>
      _FinishedRoutineScreenState();
}

class _FinishedRoutineScreenState extends ConsumerState<FinishedRoutineScreen> {
  final _note = TextEditingController();
  int? _rating;
  bool _editing = false;

  /// "Add a note" opens the editor with the note focused (RATE-9).
  bool _focusNote = false;
  bool _saving = false;
  bool _leaving = false;

  /// What was just saved, until the stored run arrives with it.
  _Rated? _justSaved;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  _Rated get _stored {
    final c = ref.read(completionProvider(widget.completionId)).value;
    return _justSaved ?? (rating: c?.rating, note: c?.note);
  }

  bool get _changed => RatingRules.changed(
    rating: _rating,
    rawNote: _note.text,
    storedRating: _stored.rating,
    storedNote: _stored.note,
  );

  /// Opens the editor (RATE-10), with the tapped star already chosen or
  /// the note focused (RATE-9).
  void _edit({int? rating, bool focusNote = false}) {
    final stored = _stored;
    setState(() {
      _editing = true;
      _focusNote = focusNote;
      _rating = rating ?? stored.rating;
      _note.text = stored.note ?? '';
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    _saving = true;
    final saved = (rating: _rating, note: RatingRules.note(_note.text));
    try {
      if (_changed) {
        await ref
            .read(routineCompletionRepositoryProvider)
            .rate(widget.completionId, rating: saved.rating, note: saved.note);
        _justSaved = saved;
      }
      if (mounted) setState(() => _editing = false);
    } finally {
      _saving = false;
    }
  }

  /// RATE-12: the run's last session was deleted on a page above, so going
  /// back skips this one too.
  void _leave() {
    if (_leaving) return;
    _leaving = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppScaffold.popOrHome(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final run = completionProvider(widget.completionId);
    ref.listen(run, (_, _) {
      if (_justSaved != null) setState(() => _justSaved = null);
    });
    final completion = ref.watch(run);
    final sessions = ref.watch(completionEntriesProvider(widget.completionId));
    final c = completion.value;
    final entries = sessions.value ?? const <EntryDetail>[];
    final gone =
        (completion.hasValue && c == null) ||
        (sessions.hasValue && entries.isEmpty);
    if (gone && (ModalRoute.isCurrentOf(context) ?? true)) _leave();

    return DiscardChangesGuard(
      active: _editing,
      hasChanges: () => _changed,
      message: Strings.discardRatingBody,
      // Leaving the editor returns to the page, not to the one before it.
      onClose: () => setState(() => _editing = false),
      child: AppScaffold(
        title: c?.routineName ?? '',
        detailTitle: true,
        leading: _editing ? AppBarLeading.close : AppBarLeading.back,
        leadingSemanticLabel: _editing ? Strings.closeWithoutSaving : null,
        onLeadingPressed: _editing
            ? () => DiscardChangesGuard.close(context)
            : null,
        bottomBar: _editing
            ? AboveKeyboard(
                child: BottomActionBar(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: AppButton.secondary(
                            label: Strings.cancel,
                            onPressed: () => DiscardChangesGuard.close(context),
                          ),
                        ),
                        const SizedBox(width: AppSpace.sm),
                        Expanded(
                          child: AppButton.primary(
                            label: Strings.save,
                            onPressed: () => unawaited(_save()),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              )
            : null,
        body: c == null || entries.isEmpty
            ? const SizedBox.shrink()
            : CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.screen,
                      AppSpace.xxs,
                      AppSpace.screen,
                      0,
                    ),
                    sliver: SliverList.list(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(2, 0, 2, 14),
                          child: RunDateLine(completion: c, times: true),
                        ),
                        if (_editing)
                          _RatingEditor(
                            rating: _rating,
                            note: _note,
                            focusNote: _focusNote,
                            onRating: (r) => setState(() => _rating = r),
                          )
                        else
                          _RatingCard(rated: _stored, onEdit: _edit),
                        const SizedBox(height: AppSpace.md),
                        WorkoutTiles(totals: workoutTotals(entries)),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            2,
                            18,
                            0,
                            AppSpace.sm,
                          ),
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
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpace.sm),
                      itemBuilder: (_, i) => FinishedEntryCard(
                        entry: entries[i],
                        // RATE-11; a cardio id opens the activity's page.
                        onTap: () => context.push(
                          Routes.exerciseHistory(entries[i].exercise.id),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// The card's frame. Its sides are 10 dp narrower than the content's
/// inset, so 44 dp and 48 dp targets reach past the text ([_inset]).
class _Card extends StatelessWidget {
  const _Card({required this.children});

  static const _reach = 10.0;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, AppSpace.lg),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        border: Border.all(color: t.border),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

Widget _inset(Widget child) => Padding(
  padding: const EdgeInsets.symmetric(horizontal: _Card._reach),
  child: child,
);

/// YOUR RATING with [action] at the right end, 44 dp high. [tight]: 8 dp
/// less below the label, which the taller star targets take instead.
class _CardHeader extends StatelessWidget {
  const _CardHeader({this.action, this.tight = false});

  final Widget? action;
  final bool tight;

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(minHeight: tight ? 36 : AppSize.minTouch),
    padding: EdgeInsets.only(top: tight ? AppSpace.xs : 0),
    child: Row(
      children: [
        const SizedBox(width: _Card._reach),
        Expanded(
          child: Text(Strings.yourRating, style: context.text.sectionLabel),
        ),
        ?action,
      ],
    ),
  );
}

/// The stored rating (RATE-8, board 172) or the invitation to rate (RATE-9,
/// board 173). Without a score the stars can be tapped; the pencil is there
/// once there is a score or a note.
class _RatingCard extends StatelessWidget {
  const _RatingCard({required this.rated, required this.onEdit});

  final _Rated rated;
  final void Function({int? rating, bool focusNote}) onEdit;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final (:rating, :note) = rated;
    final divider = Container(height: 1, color: t.divider);
    return _Card(
      children: [
        _CardHeader(
          tight: !RatingRules.hasInput(rating, note),
          action: RatingRules.hasInput(rating, note)
              ? IconSquareButton(
                  icon: AppIcons.pencil,
                  iconSize: 20,
                  color: t.mark,
                  semanticLabel: Strings.editRating,
                  onPressed: onEdit,
                )
              : null,
        ),
        if (rating != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(_Card._reach, 2, 0, 0),
            child: Row(
              children: [
                RatingDisplay(rating: rating, size: 28, gap: AppSpace.xxs),
                const SizedBox(width: AppSpace.md),
                ExcludeSemantics(
                  child: Text(
                    Strings.ratingOfFive(rating),
                    style: text.monoSet.copyWith(color: t.muted),
                  ),
                ),
              ],
            ),
          )
        else ...[
          // 48 dp targets around the 28 dp stars (RATE-9).
          RatingInput.compact(onChanged: (n) => onEdit(rating: n)),
          // 8 under the drawn stars, not under their targets (board 173).
          Transform.translate(
            offset: const Offset(0, -2),
            child: _inset(Text(Strings.tapToRate, style: text.secondary)),
          ),
        ],
        if (note != null) ...[
          const SizedBox(height: 14),
          _inset(divider),
          const SizedBox(height: AppSpace.md),
          _inset(Text(note, style: text.body.copyWith(height: 1.5))),
        ] else if (rating == null) ...[
          const SizedBox(height: AppSpace.xs),
          _inset(divider),
          _AddNote(onTap: () => onEdit(focusNote: true)),
        ],
      ],
    );
  }
}

/// "Add a note" (RATE-9): 44 dp high, the card's whole width.
class _AddNote extends StatelessWidget {
  const _AddNote({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      container: true,
      button: true,
      excludeSemantics: true,
      label: Strings.addNote,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.iconButton),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.minTouch),
          child: _inset(
            Row(
              children: [
                AppIcon(
                  AppIcons.pencil,
                  size: 16,
                  strokeWidth: 2,
                  color: t.primaryText,
                ),
                const SizedBox(width: AppSpace.xs),
                Expanded(
                  child: Text(
                    Strings.addNote,
                    style: context.text.bodyStrong.copyWith(
                      color: t.primaryText,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The editor in the card's place (RATE-10, board 174): the big stars,
/// Clear rating (only with a score; it keeps the note) and the note.
class _RatingEditor extends StatelessWidget {
  const _RatingEditor({
    required this.rating,
    required this.note,
    required this.focusNote,
    required this.onRating,
  });

  final int? rating;
  final TextEditingController note;
  final bool focusNote;
  final ValueChanged<int?> onRating;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return _Card(
      children: [
        _CardHeader(
          action: rating == null
              ? null
              : TextButton(
                  onPressed: () => onRating(null),
                  style: TextButton.styleFrom(
                    foregroundColor: t.muted,
                    minimumSize: const Size(0, AppSize.minTouch),
                    // 44 dp as drawn, not Material's 48.
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.only(left: 12, right: 14),
                  ),
                  child: Text(
                    Strings.clearRating,
                    style: context.text.buttonSmall.copyWith(color: t.muted),
                  ),
                ),
        ),
        RatingInput(rating: rating, onChanged: onRating),
        const SizedBox(height: AppSpace.xs),
        _inset(
          NotesField(
            controller: note,
            autofocus: focusNote,
            sunken: true,
            roomy: true,
          ),
        ),
      ],
    );
  }
}
