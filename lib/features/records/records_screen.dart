import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_scaffold.dart';
import '../../app/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/exercise_settings.dart';
import '../../domain/records.dart';
import '../../domain/records_list.dart';
import '../../shared/entry_time_pickers.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/empty_state.dart';
import 'record_details_sheet.dart';
import 'record_providers.dart';
import 'record_widgets.dart';

/// The Records screen (PR-8, board 106), from the Tools tile (PR-10): the
/// search, the chips "All" and "Last 30 days", and one card per exercise
/// with records, the newest first. A card opens the details sheet (PR-9).
class RecordsScreen extends ConsumerStatefulWidget {
  const RecordsScreen({super.key});

  @override
  ConsumerState<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends ConsumerState<RecordsScreen> {
  final _search = TextEditingController();
  String _query = '';
  RecordsRange _range = RecordsRange.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(allExerciseRecordsProvider);
    // "Today" moves on while the app is in the background (NEW, 30 days).
    ref.watch(resumeCountProvider);
    final Widget body;
    if (items == null) {
      body = const SizedBox.shrink();
    } else if (!items.any((i) => !i.$1.hidden && !i.$2.isEmpty)) {
      body = const EmptyState(
        icon: AppIcons.trophy,
        title: Strings.recordsEmptyTitle,
        message: Strings.recordsEmptyBody,
      );
    } else {
      final cards = RecordsListRules.cards(
        items,
        today: zonedNow(ref).localDate,
        query: _query,
        range: _range,
      );
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.screen,
              AppSpace.xxs,
              AppSpace.screen,
              0,
            ),
            child: SearchField(
              controller: _search,
              placeholder: Strings.searchRecords,
              semanticLabel: Strings.searchRecords,
              leading: AppIcon(
                AppIcons.search,
                size: AppSize.iconSmall,
                color: context.tokens.muted,
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          // 12 dp to the drawn chips: 8 plus the 4 dp of the 44 dp target.
          const SizedBox(height: AppSpace.xs),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
            child: Row(
              children: [
                for (final r in RecordsRange.values) ...[
                  if (r.index > 0) const SizedBox(width: AppSpace.xs),
                  _RangeChip(
                    label: Strings.recordsRanges[r.index],
                    selected: r == _range,
                    onTap: () => setState(() => _range = r),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: cards.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(AppSpace.screen),
                    child: Text(
                      Strings.recordsNoMatch,
                      textAlign: TextAlign.center,
                      style: context.text.body.copyWith(
                        color: context.tokens.muted,
                      ),
                    ),
                  )
                : ListView.separated(
                    // 12 dp below the drawn chips (8 plus the target's 4).
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.screen,
                      AppSpace.xs,
                      AppSpace.screen,
                      AppSpace.screen,
                    ),
                    itemCount: cards.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _RecordCard(card: cards[i]),
                  ),
          ),
        ],
      );
    }
    return AppScaffold(
      title: Strings.titleRecords,
      detailTitle: true,
      leading: AppBarLeading.back,
      leadingSemanticLabel: Strings.backToTools,
      body: body,
    );
  }
}

/// A 36 dp pill drawn inside a 44 dp target (board 106): the selected one
/// filled in `primary` (13/w700, `onPrimary`), the other outlined in
/// `border2` (13, `text`), padding 14.
class _RangeChip extends StatelessWidget {
  const _RangeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSize.recordChip / 2),
      side: selected ? BorderSide.none : BorderSide(color: t.border2),
    );
    // The 44 dp box is the button (taps and TalkBack); the pill is drawn
    // inside it.
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: AppSize.minTouch,
          child: Center(
            widthFactor: 1,
            child: Material(
              color: selected ? t.primary : Colors.transparent,
              shape: shape,
              child: InkWell(
                customBorder: shape,
                onTap: onTap,
                child: Container(
                  height: AppSize.recordChip,
                  constraints: const BoxConstraints(minWidth: AppSize.minTouch),
                  padding: EdgeInsets.symmetric(
                    horizontal: 14 + (selected ? 0 : AppSize.border),
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: context.text.secondary.copyWith(
                        color: selected ? t.onPrimary : t.text,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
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

/// One exercise's card (board 106): a 36 dp `tint` disc with the trophy,
/// the name (16/w700) with NEW for a record from the last 7 days, the
/// best line (mono 13, muted), the date (12, muted) and a chevron; at
/// least 74 high, padding 0 16, radius 18.
class _RecordCard extends ConsumerWidget {
  const _RecordCard({required this.card});

  final RecordsCard card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final text = context.text;
    final numbers = ref.watch(numberFormatterProvider);
    final dates = ref.watch(dateFormatterProvider);
    final exercise = card.exercise;
    final unit = exercise.effectiveWeightUnit(
      ref.watch(currentSettingsProvider),
    );
    final kind = card.headline.kind;
    final line = Strings.recordCardLine(
      kind == RecordKind.heaviest
          ? recordStripLabel(kind)
          : recordKindLabel(kind),
      recordValueText(numbers, kind, card.headline.best, unit),
    );
    final date = dates.dayMonthShort(card.latest.localDate);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.tile),
      side: BorderSide(color: t.border),
    );
    void open() => showRecordDetails(context, exercise);
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: Strings.recordCardLabel(
        exercise.name,
        line,
        date,
        isNew: card.isNew,
      ),
      onTap: open,
      child: Material(
        color: t.surface,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: open,
          child: Container(
            // The board's 74 is content-box: the outline adds 2.
            constraints: const BoxConstraints(
              minHeight: AppSize.recordCard + 2 * AppSize.border,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.lg + AppSize.border,
              vertical: AppSpace.xs,
            ),
            child: Row(
              children: [
                Container(
                  width: AppSize.recordCardDisc,
                  height: AppSize.recordCardDisc,
                  decoration: BoxDecoration(
                    color: t.tint,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const RecordTrophy(size: 20, strokeWidth: 2),
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              exercise.name,
                              style: text.cardTitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (card.isNew) ...[
                            const SizedBox(width: AppSpace.xs),
                            const _NewTag(),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      // Wraps rather than cut a value (1.3x, 360 dp).
                      Text(line, style: text.monoSmall),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Text(date, style: text.hint),
                const SizedBox(width: AppSpace.md),
                AppIcon(
                  AppIcons.chevronRight,
                  size: 18,
                  strokeWidth: 2,
                  color: t.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The NEW tag (board 106): 10/w700, 0.06em, `primaryText` on `tint`,
/// padding 1 7, radius 8.
class _NewTag extends StatelessWidget {
  const _NewTag();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      decoration: BoxDecoration(
        color: t.tint,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        Strings.recordNew,
        style: context.text.themeTag.copyWith(
          color: t.primaryText,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
