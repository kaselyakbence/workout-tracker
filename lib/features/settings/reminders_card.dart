import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/services/streak_reminders.dart';
import '../../app/services/timer_alerts_watcher.dart';
import '../../app/services/timer_notifications.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/streak_reminders.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/app_switch.dart';

/// The REMINDERS card (REM-2, boards 110 to 112): the Streak saver switch,
/// off by default; with notifications refused, the switch is disabled and
/// the card explains it with a button to Android settings (REM-7).
class RemindersCard extends ConsumerWidget {
  const RemindersCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final text = context.text;
    final state =
        ref.watch(reminderStateProvider).value ??
        (enabled: false, denied: false);
    final card = ReminderRules.card(
      state,
      allowed: ref.watch(notificationsAllowedProvider).value,
    );
    final blocked = card == ReminderCard.blocked;
    return AppCard(
      radius: AppRadius.settingsCard,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.reminderRow),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(Strings.streakSaver, style: text.rowTitle),
                        const SizedBox(height: 3),
                        Text(Strings.streakSaverHint, style: text.flowNote),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  AppSwitch(
                    value: card == ReminderCard.on,
                    semanticLabel: Strings.streakSaver,
                    onChanged: blocked
                        ? null
                        : (on) => unawaited(setStreakSaver(context, on)),
                  ),
                ],
              ),
            ),
          ),
          if (blocked)
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: AppSpace.md,
              ),
              decoration: BoxDecoration(
                color: t.tint,
                border: Border.all(color: t.border2),
                borderRadius: BorderRadius.circular(AppRadius.reminderNotice),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      AppIcon(AppIcons.bellOff, size: 20, color: t.mark),
                      const SizedBox(width: AppSpace.sm),
                      Expanded(
                        child: Text(
                          Strings.notificationsOffNotice,
                          style: text.flowNote.copyWith(color: t.text),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.sm),
                  AppButton.secondary(
                    label: Strings.openAndroidSettings,
                    small: true,
                    strong: true,
                    expand: true,
                    radius: AppRadius.iconButton,
                    onPressed: () => unawaited(
                      ref
                          .read(systemSettingsOpenerProvider)
                          .openNotificationSettings(),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The switch (REM-2, REM-7). Off: saved at once. On: saved at once when
/// notifications are already allowed (A-row, X6); otherwise the question
/// first, then Android's prompt (Android 13 and later), the rest timer's
/// request. A refusal leaves the switch off and blocks it.
Future<void> setStreakSaver(BuildContext context, bool on) async {
  // The flow outlives a rebuild of the card: read through the container.
  final container = ProviderScope.containerOf(context, listen: false);
  final install = container.read(installStateRepositoryProvider);
  if (!on) return install.setStreakReminders(false);
  final notifier = container.read(timerNotifierProvider);
  if (await notifier.notificationsAllowed()) {
    await install.setRemindersDenied(false);
    await install.setStreakReminders(true);
    container.invalidate(notificationsAllowedProvider);
    return;
  }
  if (!context.mounted) return;
  if (!await showAllowRemindersDialog(context)) return;
  final granted = await notifier.requestNotifications();
  await install.setRemindersDenied(!granted);
  await install.setStreakReminders(granted);
  container.invalidate(notificationsAllowedProvider);
  // The rest timer reads the same permission (TIMER-7).
  unawaited(container.read(timerAlertStatusProvider.notifier).refresh());
}

/// "Allow reminders?" (REM-7, board 111): the bell, the question, Not now
/// and Continue. Resolves to `true` only on Continue.
Future<bool> showAllowRemindersDialog(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => const _AllowRemindersDialog(),
    ) ??
    false;

class _AllowRemindersDialog extends StatelessWidget {
  const _AllowRemindersDialog();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 30),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.xl + AppSize.border,
          22 + AppSize.border,
          AppSpace.xl + AppSize.border,
          14 + AppSize.border,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: AppSize.minTouch,
              height: AppSize.minTouch,
              decoration: BoxDecoration(color: t.tint, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: AppIcon(AppIcons.bell, size: 22, color: t.mark),
            ),
            const SizedBox(height: 14),
            Semantics(
              header: true,
              child: Text(Strings.allowRemindersTitle, style: text.dialogTitle),
            ),
            const SizedBox(height: AppSpace.xs),
            Text(Strings.allowRemindersBody, style: text.paragraph),
            const SizedBox(height: AppSpace.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 88),
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(88, AppSize.minTouch),
                      foregroundColor: t.muted,
                    ),
                    child: Text(
                      Strings.notNow,
                      style: text.buttonSmall.copyWith(
                        color: t.muted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.xs),
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 110),
                  child: AppButton.primary(
                    label: Strings.continueLabel,
                    small: true,
                    radius: AppRadius.reminderNotice,
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
