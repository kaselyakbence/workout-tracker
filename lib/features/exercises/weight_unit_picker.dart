import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../../core/units.dart';
import '../../shared/widgets/segmented_tabs.dart';

/// An exercise's weight unit (UNIT-10; wireframes 4 and 26): "Settings
/// (kg)" (follow Settings, `null`), "kg", "lb".
class WeightUnitPicker extends StatelessWidget {
  const WeightUnitPicker({
    super.key,
    required this.settingsUnit,
    required this.selected,
    required this.onChanged,
    required this.track,
  });

  /// The Settings unit, shown in the first option's label.
  final WeightUnit settingsUnit;

  /// `null` = follow Settings.
  final WeightUnit? selected;
  final ValueChanged<WeightUnit?> onChanged;

  /// `sunken` in the New exercise sheet, `field` on Edit exercise.
  final SegmentedTrack track;

  @override
  Widget build(BuildContext context) => SegmentedTabs<WeightUnit?>(
    track: track,
    segments: [
      (value: null, label: Strings.unitFollowSettings(settingsUnit)),
      (value: WeightUnit.kg, label: Strings.unitLabel(WeightUnit.kg)),
      (value: WeightUnit.lb, label: Strings.unitLabel(WeightUnit.lb)),
    ],
    selected: selected,
    onChanged: onChanged,
  );
}
