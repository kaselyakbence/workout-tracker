import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';
import '../app/theme/app_theme.dart';
import '../app/theme/app_tokens.dart';
import '../core/strings.dart';
import '../core/time.dart';
import '../domain/log_rules.dart';
import 'entry_time_pickers.dart';
import 'widgets/app_button.dart';
import 'widgets/app_icon.dart';

/// Opens the Date and time modal (wireframe 41, LOG-11) on [initial].
///
/// The Date and Time fields open the platform pickers, which keep the
/// wall-clock time and block the future (TIME-4, TIME-5). The Reset button
/// sets the fields to [resetTo] and is shown only while they are changed
/// from [referenceMillis] (LOG-12, A58). It reads "Reset to start" when
/// [hasStart] (the session already has a draft, so [resetTo] is its start)
/// and "Reset to now" otherwise (DT-1, DT-2). Nothing is saved before Done.
/// Resolves to the chosen time on Done, `null` on Cancel or Back.
Future<ZonedInstant?> showDateTimeModal(
  BuildContext context, {
  required ZonedInstant initial,
  required ZonedInstant resetTo,
  required int referenceMillis,
  bool hasStart = false,
}) => showDialog<ZonedInstant>(
  context: context,
  builder: (_) => DateTimeModal(
    initial: initial,
    resetTo: resetTo,
    referenceMillis: referenceMillis,
    hasStart: hasStart,
  ),
);

class DateTimeModal extends ConsumerStatefulWidget {
  const DateTimeModal({
    super.key,
    required this.initial,
    required this.resetTo,
    required this.referenceMillis,
    this.hasStart = false,
  });

  final ZonedInstant initial;
  final ZonedInstant resetTo;
  final int referenceMillis;
  final bool hasStart;

  @override
  ConsumerState<DateTimeModal> createState() => _DateTimeModalState();
}

class _DateTimeModalState extends ConsumerState<DateTimeModal> {
  late ZonedInstant _value = widget.initial;

  Future<void> _pickDate() async {
    final at = await pickEntryDate(context, ref, _value);
    if (at != null && mounted) setState(() => _value = at);
  }

  Future<void> _pickTime() async {
    final at = await pickEntryTime(context, ref, _value);
    if (at != null && mounted) setState(() => _value = at);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final dates = ref.watch(dateFormatterProvider);
    final dateText = dates.shortDate(_value.localDate);
    final timeText = dates.time(
      _value,
      force24h: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final changed = LogRules.isTimeChanged(_value, widget.referenceMillis);
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.xl + AppSize.border),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(Strings.dateTimeTitle, style: text.dialogTitle),
            ),
            const SizedBox(height: AppSpace.xxs),
            Text(Strings.dateTimeNote, style: text.secondary),
            const SizedBox(height: AppSpace.lg),
            Row(
              children: [
                Expanded(
                  child: _PickerField(
                    icon: AppIcons.calendar,
                    text: dateText,
                    semanticLabel: Strings.dateChip(dateText),
                    onTap: _pickDate,
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                // 124 wide (markup); room to grow for "11:30 PM" at 1.3x.
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 124,
                    maxWidth: 180,
                  ),
                  child: _PickerField(
                    icon: AppIcons.clock,
                    text: timeText,
                    semanticLabel: Strings.timeChip(timeText),
                    onTap: _pickTime,
                  ),
                ),
              ],
            ),
            if (changed) ...[
              const SizedBox(height: AppSpace.sm),
              SizedBox(
                height: AppSize.minTouch,
                child: TextButton(
                  onPressed: () => setState(() => _value = widget.resetTo),
                  style: TextButton.styleFrom(
                    foregroundColor: t.accentText,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.iconButton),
                    ),
                  ),
                  child: Text(
                    widget.hasStart ? Strings.resetToStart : Strings.resetToNow,
                    style: text.buttonSmall.copyWith(
                      fontWeight: FontWeight.w700,
                      color: t.accentText,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: AppButton.secondary(
                    label: Strings.cancel,
                    compact: true,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: AppButton.primary(
                    label: Strings.done,
                    compact: true,
                    onPressed: () => Navigator.of(context).pop(_value),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A date or time field of the modal: 56 high, `bg` fill, `lineStrong`
/// outline, radius 14, a 20 dp muted icon and mono 15 text.
class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.icon,
    required this.text,
    required this.semanticLabel,
    required this.onTap,
  });

  final AppIconData icon;
  final String text;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.input),
      side: BorderSide(color: t.lineStrong),
    );
    return Semantics(
      container: true,
      button: true,
      label: semanticLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: t.bg,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14 + AppSize.border,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(icon, size: 20, strokeWidth: 1.9, color: t.muted),
                  const SizedBox(width: AppSpace.sm),
                  Flexible(
                    child: Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.fade,
                      softWrap: false,
                      style: context.text.monoSet,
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
