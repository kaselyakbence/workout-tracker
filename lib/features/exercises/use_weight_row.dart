import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/app_switch.dart';

/// The Use weight row (TIME-1 (sprint 8), boards 145 to 150): "Use weight"
/// and a switch in a 56 dp field, `border` outline, radius 14. On New
/// exercise the field is sunken (`bg`), on Edit exercise `surface`.
class UseWeightRow extends StatelessWidget {
  const UseWeightRow({
    super.key,
    required this.value,
    required this.onChanged,
    this.sunken = false,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final bool sunken;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      constraints: const BoxConstraints(minHeight: AppSize.useWeightRow),
      // The switch's 56 dp target is 2 wider than its track on each side,
      // so 12 puts the track 14 from the edge (board 145).
      padding: const EdgeInsets.only(left: 14, right: 12),
      decoration: BoxDecoration(
        color: sunken ? t.bg : t.surface,
        borderRadius: BorderRadius.circular(AppRadius.input),
        border: Border.all(color: t.border),
      ),
      child: Row(
        children: [
          Expanded(child: Text(Strings.useWeight, style: context.text.input)),
          AppSwitch(
            value: value,
            onChanged: onChanged,
            semanticLabel: Strings.useWeight,
          ),
        ],
      ),
    );
  }
}

/// The Count of an existing exercise, locked (TIME-1 (sprint 8), boards
/// 147 to 150): "Reps" or "Time" in `muted` on `surface` with the lock
/// icon (18, stroke 2).
class LockedCountField extends StatelessWidget {
  const LockedCountField({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      label: Strings.countLocked(label),
      excludeSemantics: true,
      child: Container(
        height: AppSize.inputHeight,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: BorderRadius.circular(AppRadius.input),
          border: Border.all(color: t.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.input.copyWith(color: t.muted),
              ),
            ),
            AppIcon(
              AppIcons.lockSquare,
              size: AppSize.iconSmall,
              strokeWidth: 2,
              color: t.muted,
            ),
          ],
        ),
      ),
    );
  }
}
