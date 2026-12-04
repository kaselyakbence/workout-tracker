import 'package:flutter/material.dart';

import '../../app/motion.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/motion.dart';
import 'app_icon.dart';
import 'icon_square_button.dart';

/// One set: a 26 dp round number badge and mono text (`8 reps × 88 lb`),
/// optionally a pencil to edit it and an X to remove it (44 dp targets),
/// 44 dp high with a hairline over its bottom edge (wireframes 7, 57).
/// While [editing], the row is outlined instead (FIX-33b): 1.5 dp
/// `primaryText`, radius 12, `surface` fill, 8 dp left padding and an
/// `primaryText` pencil.
class SetRow extends StatelessWidget {
  const SetRow({
    super.key,
    required this.number,
    required this.text,
    this.onEdit,
    this.editLabel,
    this.editing = false,
    this.onRemove,
    this.removeLabel,
    this.divider = true,
    this.arriving,
    this.label,
  }) : assert(onRemove == null || removeLabel != null),
       assert(onEdit == null || editLabel != null);

  final int number;
  final String text;
  final VoidCallback? onEdit;
  final String? editLabel;
  final bool editing;
  final VoidCallback? onRemove;
  final String? removeLabel;
  final bool divider;

  /// A new row's entrance (ANIM-6): its numbers tick in, rolling up into
  /// place over `AppMotion.numberTick` at the end of the slide.
  final Animation<double>? arriving;

  /// The exercise's name over the set (12, muted), on the combined Log of
  /// a superset (SSET-4, boards 166, 167); the row is then 52 dp high.
  final String? label;

  static const _editBorder = 1.5;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final styles = context.text;
    final label = this.label;
    final setText = _ticking(Text(text, style: styles.monoSet));
    return Container(
      constraints: BoxConstraints(
        minHeight: label == null ? AppSize.minTouch : AppSize.supersetSetRow,
      ),
      padding: EdgeInsets.only(left: editing ? AppSpace.xs : 0),
      decoration: editing
          ? BoxDecoration(
              color: t.surface,
              border: Border.all(color: t.primaryText, width: _editBorder),
              borderRadius: BorderRadius.circular(AppRadius.editingSet),
            )
          : null,
      // The hairline is painted over the row's bottom edge, not below it:
      // the markup's inset shadow inside a 44 dp border-box row (57).
      foregroundDecoration: !editing && divider
          ? BoxDecoration(
              border: Border(bottom: BorderSide(color: t.divider)),
            )
          : null,
      // One node per row: number and set text read together; the edit and
      // delete buttons stay separate actions.
      child: Semantics(
        container: true,
        selected: editing ? true : null,
        child: Row(
          children: [
            Expanded(
              child: MergeSemantics(
                child: Row(
                  children: [
                    SetNumberBadge(number: number, size: 26),
                    const SizedBox(width: 14),
                    Expanded(
                      child: label == null
                          ? setText
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(label, style: styles.hint),
                                setText,
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ),
            if (onEdit != null)
              IconSquareButton(
                icon: AppIcons.pencil,
                iconSize: 16,
                color: editing ? t.primaryText : t.muted,
                semanticLabel: editLabel!,
                onPressed: onEdit,
              ),
            if (onRemove != null)
              IconSquareButton(
                icon: AppIcons.close,
                iconSize: 16,
                color: t.muted,
                semanticLabel: removeLabel!,
                onPressed: onRemove,
              ),
          ],
        ),
      ),
    );
  }

  Widget _ticking(Widget numbers) {
    final arriving = this.arriving;
    if (arriving == null) return numbers;
    final tick = CurvedAnimation(
      parent: arriving,
      curve: Interval(
        1 -
            AppMotion.numberTick.inMilliseconds /
                AppMotion.newSet.inMilliseconds,
        1,
        curve: AppMotion.enter.curve,
      ),
    );
    return ClipRect(
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.6),
          end: Offset.zero,
        ).animate(tick),
        child: FadeTransition(opacity: tick, child: numbers),
      ),
    );
  }
}

/// A set in a stacked list on a card (wireframes 1, 8, 11, 14): a 24 dp
/// number badge and mono 14 text, at least [minHeight] high plus a hairline
/// above.
class StackedSetRow extends StatelessWidget {
  const StackedSetRow({
    super.key,
    required this.number,
    required this.text,
    this.minHeight = 32,
    this.trailing,
    this.accent = false,
  });

  final int number;
  final String text;
  final double minHeight;

  /// At the row's end, e.g. the RECORD mark (PR-6, PR-7).
  final Widget? trailing;

  /// Draws the set text in `primaryText` (the record set on History, PR-6).
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final styles = context.text;
    return MergeSemantics(
      child: Container(
        // CSS content-box: the min-height excludes the 1 dp top border.
        constraints: BoxConstraints(minHeight: minHeight + AppSize.border),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: t.divider)),
        ),
        child: Row(
          children: [
            SetNumberBadge(number: number),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                text,
                style: accent
                    ? styles.mono.copyWith(color: t.primaryText)
                    : styles.mono,
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// The round set number (24 dp, `track`, 12/w700); 28 dp with 13/w700
/// for the first-run steps.
class SetNumberBadge extends StatelessWidget {
  const SetNumberBadge({super.key, required this.number, this.size = 24});

  const SetNumberBadge.large({super.key, required this.number}) : size = 28;

  final int number;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: context.tokens.track,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        '$number',
        style: size >= 28 ? context.text.badgeLarge : context.text.badge,
      ),
    );
  }
}
