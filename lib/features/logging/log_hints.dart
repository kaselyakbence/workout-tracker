import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/hint_card.dart';

/// H1, under the Add set row (wireframe 65).
class FirstSetHintCard extends StatelessWidget {
  const FirstSetHintCard({super.key, required this.onDismiss});

  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return HintCard(
      // The markup's 14 dp bottom padding, less the button's -10 dp margin.
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: AppIcon(
              AppIcons.info,
              size: 20,
              color: context.tokens.primaryText,
            ),
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(Strings.hintFirstSet, style: context.text.hintLead),
                const SizedBox(height: 2),
                // The markup's -6 dp left margin: the label lines up with
                // the text while the target keeps its padding.
                Transform.translate(
                  offset: const Offset(-6, 0),
                  child: HintTextButton.gotIt(onPressed: onDismiss),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// H2, the date callout (wireframe 68): its arrow points at the date button.
class DateHintCallout extends StatelessWidget {
  const DateHintCallout({super.key, required this.onDismiss});

  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return HintCard(
      radius: AppRadius.hintCallout,
      arrowRight: 28,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(Strings.hintDateTitle, style: text.bannerTitle),
          const SizedBox(height: 3),
          Text(Strings.hintDateBody, style: text.smallNote),
          Align(
            alignment: Alignment.centerRight,
            child: HintTextButton.gotIt(onPressed: onDismiss),
          ),
        ],
      ),
    );
  }
}
