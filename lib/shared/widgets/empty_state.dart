import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';

/// The shared empty-state pattern (wireframes 15 to 23): a large rounded
/// icon square, a title, muted text and an optional primary button.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.accentIcon = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Accent-filled icon square (Home first run) instead of the muted one.
  final bool accentIcon;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.screen,
        vertical: AppSpace.xxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: AppSize.emptyIcon,
            height: AppSize.emptyIcon,
            decoration: BoxDecoration(
              color: accentIcon ? t.accent : t.surface,
              borderRadius: BorderRadius.circular(AppRadius.tile + 6),
              border: accentIcon ? null : Border.all(color: t.line),
            ),
            child: Icon(
              icon,
              size: 40,
              color: accentIcon ? t.onAccent : t.muted,
            ),
          ),
          const SizedBox(height: AppSpace.xxl),
          Text(title, style: text.display.copyWith(fontSize: 30)),
          const SizedBox(height: AppSpace.xs),
          Text(message, style: text.body.copyWith(color: t.muted)),
          if (actionLabel != null) ...[
            const SizedBox(height: AppSpace.xxl),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
