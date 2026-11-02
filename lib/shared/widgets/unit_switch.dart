import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../core/units.dart';

/// The `kg | lb` switch in the Weight card header (wireframe 7, UNIT-13):
/// two 44 x 44 targets (the markup's are 40 wide; 44 is the app's minimum),
/// the selected unit an accent pill (radius 12, padding 3 x 8, 12/w700).
class UnitSwitch extends StatelessWidget {
  const UnitSwitch({super.key, required this.unit, required this.onChanged});

  final WeightUnit unit;
  final ValueChanged<WeightUnit> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _UnitOption(
        unit: WeightUnit.kg,
        semanticLabel: Strings.useKg,
        selected: unit == WeightUnit.kg,
        onTap: () => onChanged(WeightUnit.kg),
      ),
      _UnitOption(
        unit: WeightUnit.lb,
        semanticLabel: Strings.useLb,
        selected: unit == WeightUnit.lb,
        onTap: () => onChanged(WeightUnit.lb),
      ),
    ],
  );
}

class _UnitOption extends StatelessWidget {
  const _UnitOption({
    required this.unit,
    required this.semanticLabel,
    required this.selected,
    required this.onTap,
  });

  final WeightUnit unit;
  final String semanticLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      container: true,
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: selected,
      label: semanticLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: AppSize.minTouch,
            minHeight: AppSize.minTouch,
          ),
          child: Center(
            widthFactor: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: selected ? t.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.iconButton),
              ),
              child: Text(
                Strings.unitLabel(unit),
                style: context.text.badge.copyWith(
                  color: selected ? t.onPrimary : t.text,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
