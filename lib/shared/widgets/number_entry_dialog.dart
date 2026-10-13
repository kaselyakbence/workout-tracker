import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../domain/validation/number_input.dart';
import 'app_button.dart';
import 'app_text_field.dart';
import 'confirm_dialog.dart';

/// Typed input for a stepper value (LOG-2; not wireframed: it uses the
/// wireframe dialog frame). Parses with [NumberInput] (UNIT-5) and shows
/// errors inline. Resolves to the value, or `null` when cancelled.
Future<num?> showNumberEntryDialog({
  required BuildContext context,
  required String title,
  required String initialText,
  required bool decimal,
  ParsedNumber<num> Function(String text)? parse,
}) => showDialog<num>(
  context: context,
  builder: (_) => _NumberEntryDialog(
    title: title,
    initialText: initialText,
    decimal: decimal,
    parse: parse,
  ),
);

class _NumberEntryDialog extends StatefulWidget {
  const _NumberEntryDialog({
    required this.title,
    required this.initialText,
    required this.decimal,
    this.parse,
  });

  final String title;
  final String initialText;
  final bool decimal;

  /// Custom parsing (limits); defaults to UNIT-5 decimals or whole numbers.
  final ParsedNumber<num> Function(String text)? parse;

  @override
  State<_NumberEntryDialog> createState() => _NumberEntryDialogState();
}

class _NumberEntryDialogState extends State<_NumberEntryDialog> {
  late final _controller = TextEditingController(text: widget.initialText)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.initialText.length,
    );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final ParsedNumber<num> parsed =
        widget.parse?.call(_controller.text) ??
        (widget.decimal
            ? NumberInput.parseDecimal(_controller.text)
            : NumberInput.parseInt(_controller.text));
    if (parsed.error case final error?) {
      setState(() => _error = Strings.numberError(error));
      return;
    }
    Navigator.of(context).pop(parsed.value);
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: widget.title,
      body: Padding(
        padding: const EdgeInsets.only(top: AppSpace.lg),
        child: AppTextField(
          label: widget.title,
          controller: _controller,
          sunken: true,
          autofocus: true,
          error: _error,
          keyboardType: TextInputType.numberWithOptions(
            decimal: widget.decimal,
          ),
          inputFormatters: [
            FilteringTextInputFormatter.allow(
              RegExp(widget.decimal ? r'[0-9.,]' : r'[0-9]'),
            ),
          ],
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        AppButton.secondary(
          label: Strings.cancel,
          compact: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
        AppButton.primary(
          label: Strings.save,
          compact: true,
          onPressed: _submit,
        ),
      ],
    );
  }
}
