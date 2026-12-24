import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../core/strings.dart';
import '../../../domain/body_metrics.dart';
import '../../../domain/validation/set_rules.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/confirm_dialog.dart';

/// The "+ Custom" pop-up (board 189, BODY-13): Name (required), Unit
/// (optional), Cancel and Add. [isAdded] says whether a name and unit
/// already have a card ("Already added."). Resolves to the measurement, or
/// `null` when cancelled.
Future<BodyMetric?> showCustomMeasurementDialog({
  required BuildContext context,
  required bool Function(String name, String unit) isAdded,
}) => showDialog<BodyMetric>(
  context: context,
  builder: (_) => _CustomMeasurementDialog(isAdded: isAdded),
);

class _CustomMeasurementDialog extends StatefulWidget {
  const _CustomMeasurementDialog({required this.isAdded});

  final bool Function(String name, String unit) isAdded;

  @override
  State<_CustomMeasurementDialog> createState() =>
      _CustomMeasurementDialogState();
}

class _CustomMeasurementDialogState extends State<_CustomMeasurementDialog> {
  final _name = TextEditingController();
  final _unit = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _unit.dispose();
    super.dispose();
  }

  void _add() {
    final name = _name.text.trim();
    final unit = _unit.text.trim();
    final error = name.isEmpty
        ? Strings.customNameRequired
        : widget.isAdded(name, unit)
        ? Strings.measurementAlreadyAdded
        : null;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop(BodyMetric.custom(name, unit));
  }

  void _clearError() {
    if (_error != null) setState(() => _error = null);
  }

  @override
  Widget build(BuildContext context) => AppDialog(
    title: Strings.customMeasurementTitle,
    insetPadding: const EdgeInsets.symmetric(horizontal: AppSpace.xxl),
    // Flexible: two fields and a keyboard don't fit on a small phone.
    body: Flexible(
      child: SingleChildScrollView(
        // Board 189: 14 above each field, 20 above the buttons (the dialog
        // adds 18).
        padding: const EdgeInsets.only(top: 14, bottom: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              label: Strings.fieldName,
              controller: _name,
              placeholder: Strings.customNamePlaceholder,
              sunken: true,
              autofocus: true,
              maxLength: MeasurementRules.maxCustomNameLength,
              error: _error,
              textInputAction: TextInputAction.next,
              onChanged: (_) => _clearError(),
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: Strings.fieldUnitOptional,
              controller: _unit,
              placeholder: Strings.customUnitPlaceholder,
              sunken: true,
              maxLength: MeasurementRules.maxCustomUnitLength,
              onChanged: (_) => _clearError(),
              onSubmitted: (_) => _add(),
            ),
          ],
        ),
      ),
    ),
    actions: [
      AppButton.secondary(
        label: Strings.cancel,
        onPressed: () => Navigator.of(context).pop(),
      ),
      AppButton.primary(label: Strings.add, onPressed: _add),
    ],
  );
}
