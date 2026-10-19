import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../domain/validation/number_input.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/confirm_dialog.dart';

/// Typed input for the cardio Log screen (CARDIO-5, CARDIO-6; not
/// wireframed: the number entry dialog's frame). [parse] turns the text
/// into a result or an error; [allowed] limits the characters. Resolves
/// to the parsed result, or `null` when cancelled.
Future<R?> showCardioValueDialog<R extends Object>({
  required BuildContext context,
  required String title,
  required String initialText,
  required ({R? result, NumberInputError? error}) Function(String) parse,
  required RegExp allowed,
  TextInputType keyboardType = const TextInputType.numberWithOptions(
    decimal: true,
  ),
  String? hint,
}) => showDialog<R>(
  context: context,
  builder: (_) => _CardioValueDialog<R>(
    title: title,
    initialText: initialText,
    parse: parse,
    allowed: allowed,
    keyboardType: keyboardType,
    hint: hint,
  ),
);

class _CardioValueDialog<R extends Object> extends StatefulWidget {
  const _CardioValueDialog({
    required this.title,
    required this.initialText,
    required this.parse,
    required this.allowed,
    required this.keyboardType,
    required this.hint,
  });

  final String title;
  final String initialText;
  final ({R? result, NumberInputError? error}) Function(String) parse;
  final RegExp allowed;
  final TextInputType keyboardType;
  final String? hint;

  @override
  State<_CardioValueDialog<R>> createState() => _CardioValueDialogState<R>();
}

class _CardioValueDialogState<R extends Object>
    extends State<_CardioValueDialog<R>> {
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
    final parsed = widget.parse(_controller.text);
    if (parsed.error case final error?) {
      setState(() => _error = Strings.numberError(error));
      return;
    }
    Navigator.of(context).pop(parsed.result);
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
          hint: widget.hint,
          error: _error,
          keyboardType: widget.keyboardType,
          inputFormatters: [FilteringTextInputFormatter.allow(widget.allowed)],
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
