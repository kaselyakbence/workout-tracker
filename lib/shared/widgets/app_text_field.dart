import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';

/// Labelled text field from the wireframes: 12/w600 label, 52-high input
/// (radius 14, `border2` border), optional 12 hint below. An [error]
/// replaces the hint and turns the border red.
///
/// [sunken] uses the `bg` fill (inside sheets); otherwise `surface`.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    required this.controller,
    this.placeholder,
    this.hint,
    this.error,
    this.sunken = false,
    this.autofocus = false,
    this.maxLength,
    this.onChanged,
    this.onSubmitted,
    this.textInputAction = TextInputAction.done,
    this.keyboardType,
    this.inputFormatters,
    this.style,
  });

  final String label;
  final TextEditingController controller;
  final String? placeholder;
  final String? hint;
  final String? error;
  final bool sunken;
  final bool autofocus;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction textInputAction;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;

  /// The input's text style; `input` by default (mono 18 for the Whole
  /// session sheet's numbers, board 158).
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final below = error ?? hint;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: text.fieldLabel),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          autofocus: autofocus,
          maxLength: maxLength,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          textInputAction: textInputAction,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          textCapitalization: keyboardType == null
              ? TextCapitalization.sentences
              : TextCapitalization.none,
          style: style ?? text.input,
          decoration: InputDecoration(
            hintText: placeholder,
            fillColor: sunken ? t.bg : t.surface,
            counterText: '',
            isDense: true,
            constraints: const BoxConstraints(minHeight: AppSize.inputHeight),
            errorText: error == null ? null : '',
            errorStyle: const TextStyle(height: 0, fontSize: 0),
          ),
        ),
        if (below != null) ...[
          const SizedBox(height: 6),
          Text(
            below,
            style: error != null
                ? text.hint.copyWith(color: t.dangerText)
                : text.hint,
          ),
        ],
      ],
    );
  }
}

/// The Exercises search box: 48 high, `surface`, `border` border, search
/// icon. [leading] is the icon widget (kept generic for reuse).
class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.controller,
    required this.placeholder,
    required this.semanticLabel,
    required this.leading,
    this.onChanged,
    this.sunken = false,
  });

  final TextEditingController controller;
  final String placeholder;
  final String semanticLabel;
  final Widget leading;
  final ValueChanged<String>? onChanged;

  /// `bg` fill inside a sheet (wireframe 35) instead of `surface`.
  final bool sunken;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return Container(
      constraints: const BoxConstraints(minHeight: AppSize.searchHeight),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: sunken ? t.bg : t.surface,
        borderRadius: BorderRadius.circular(AppRadius.input),
        border: Border.all(color: t.border),
      ),
      child: Row(
        children: [
          leading,
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Semantics(
              label: semanticLabel,
              textField: true,
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                style: text.body,
                decoration: InputDecoration(
                  hintText: placeholder,
                  hintStyle: text.body.copyWith(color: t.muted),
                  filled: false,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
