import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import 'app_button.dart';
import 'app_icon.dart';

/// The shared empty-state pattern (wireframes 16 to 23): a centred
/// 96×96 icon box, title, muted text and an optional full-width primary
/// button with a plus icon.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final AppIconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(36, 0, 36, 80),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: AppSize.emptyIcon,
                  height: AppSize.emptyIcon,
                  decoration: BoxDecoration(
                    color: t.surface,
                    borderRadius: BorderRadius.circular(AppRadius.emptyIcon),
                    border: Border.all(color: t.line),
                  ),
                  alignment: Alignment.center,
                  child: AppIcon(
                    icon,
                    size: 44,
                    strokeWidth: 1.6,
                    color: t.muted,
                  ),
                ),
                const SizedBox(height: AppSpace.xxl),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: text.detailTitle.copyWith(letterSpacing: 0),
                ),
                const SizedBox(height: AppSpace.xs),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: text.bodyMuted,
                ),
                if (actionLabel != null) ...[
                  const SizedBox(height: AppSpace.xxl),
                  AppButton.primary(
                    label: actionLabel!,
                    onPressed: onAction,
                    icon: AppIcons.plus,
                    height: AppSize.emptyButtonHeight,
                    expand: true,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
