import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../domain/hints.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/hint_card.dart';

/// H4, the swipe hint (wireframe 66): a card at the top of Home.
class SwipeHintCard extends StatelessWidget {
  const SwipeHintCard({super.key, required this.onDismiss});

  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return HintCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      child: Row(
        children: [
          AppIcon(
            AppIcons.swipe,
            size: 44,
            height: 28,
            color: context.tokens.primaryText,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(Strings.hintSwipeTitle, style: text.bannerTitle),
                const SizedBox(height: 3),
                Text(Strings.hintSwipeBody, style: text.flowNote),
              ],
            ),
          ),
          const SizedBox(width: 14),
          HintTextButton.gotIt(horizontalPadding: 10, onPressed: onDismiss),
        ],
      ),
    );
  }
}

/// H6, the backup reminder (wireframes 70 and 71, BKP-2 to BKP-5).
class BackupHintCard extends StatelessWidget {
  const BackupHintCard({
    super.key,
    required this.reminder,
    required this.onOpen,
    required this.onDismiss,
  });

  final BackupReminder reminder;
  final VoidCallback onOpen;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final weeks = reminder.weeksOld;
    return HintCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppIcon(AppIcons.download, size: 20, color: t.primaryText),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Text(
                  weeks == null
                      ? Strings.backupHintTitle
                      : Strings.backupHintOldTitle(weeks),
                  style: text.bannerTitle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(Strings.backupHintBody, style: text.smallNote),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Wraps rather than overflows with very large text.
              Flexible(
                child: HintTextButton(
                  label: Strings.openImportExport,
                  horizontalPadding: 0,
                  onPressed: onOpen,
                ),
              ),
              HintTextButton.gotIt(color: t.muted, onPressed: onDismiss),
            ],
          ),
        ],
      ),
    );
  }
}

/// H3, under the unfinished banner (wireframe 69): the arrow points at the
/// banner's chevron.
class UnfinishedHintCallout extends StatelessWidget {
  const UnfinishedHintCallout({super.key, required this.onDismiss});

  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return HintCard(
      radius: AppRadius.hintCallout,
      arrowRight: 27,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(Strings.hintUnfinished, style: context.text.smallNote),
          Align(
            alignment: Alignment.centerRight,
            child: HintTextButton.gotIt(onPressed: onDismiss),
          ),
        ],
      ),
    );
  }
}

/// H5, the streak callout (wireframe 67): 268 dp wide, 20 dp from the
/// right, its arrow under the header's streak pill.
class StreakHintCallout extends StatelessWidget {
  const StreakHintCallout({super.key, required this.onDismiss});

  static const width = 268.0;

  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return SizedBox(
      width: width,
      child: HintCard(
        radius: AppRadius.hintCallout,
        arrowRight: 57,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(Strings.hintStreakTitle, style: text.bannerTitle),
            const SizedBox(height: 3),
            Text(Strings.hintStreakBody, style: text.smallNote),
            Align(
              alignment: Alignment.centerRight,
              child: HintTextButton.gotIt(onPressed: onDismiss),
            ),
          ],
        ),
      ),
    );
  }
}
