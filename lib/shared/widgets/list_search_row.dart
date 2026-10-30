import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import 'app_icon.dart';
import 'app_text_field.dart';

/// The search line under the page bar of a main list page (Exercises,
/// Cardio; wireframes 3 and 45, FIX-35, FIX-36): 4 above, 6 below, a 48 dp
/// [SearchField] with the magnifier. An optional [trailing] control (the
/// category pill) sits 10 to its right; it is capped so the field never
/// gets narrower than [minSearchWidth] (FIX-36a, FIX-36c).
class ListSearchRow extends StatelessWidget {
  const ListSearchRow({
    super.key,
    required this.controller,
    required this.placeholder,
    required this.semanticLabel,
    required this.onChanged,
    this.trailing,
  });

  final TextEditingController controller;
  final String placeholder;
  final String semanticLabel;
  final ValueChanged<String> onChanged;
  final Widget? trailing;

  /// The narrowest the field may get next to [trailing].
  static const minSearchWidth = 190.0;

  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) {
    final field = SearchField(
      controller: controller,
      placeholder: placeholder,
      semanticLabel: semanticLabel,
      leading: AppIcon(
        AppIcons.search,
        size: AppSize.iconSmall,
        color: context.tokens.muted,
      ),
      onChanged: onChanged,
    );
    final trailing = this.trailing;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        AppSpace.xxs,
        AppSpace.screen,
        6,
      ),
      child: trailing == null
          ? field
          : LayoutBuilder(
              builder: (context, constraints) => Row(
                children: [
                  Expanded(child: field),
                  const SizedBox(width: _gap),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: math.max(
                        0,
                        constraints.maxWidth - _gap - minSearchWidth,
                      ),
                    ),
                    child: trailing,
                  ),
                ],
              ),
            ),
    );
  }
}
