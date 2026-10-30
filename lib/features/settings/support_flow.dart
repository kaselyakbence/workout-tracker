import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/ads/ads_gateway.dart';
import '../../app/providers.dart';
import '../../core/strings.dart';
import '../../core/time.dart';
import '../../data/providers.dart';
import '../../domain/ads.dart';
import '../../shared/entry_time_pickers.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/confirm_dialog.dart';

/// The Settings SUPPORT card's row (SUP-1, SUP-4). Reads "today" from the
/// clock, so it also rebuilds on resume (a new local day).
final supportRowProvider = Provider.autoDispose<SupportRow>((ref) {
  ref.watch(resumeCountProvider);
  final stored = ref.watch(rewardedCountProvider);
  return SupportRules.row(
    allowed: ref.watch(adsAllowedProvider),
    loaded: stored.hasValue,
    stored: stored.value,
    today: LocalDate.fromDateTime(ref.watch(clockProvider).now()),
  );
});

/// Support the developer (SUP-2 to SUP-6): the intro dialog, one rewarded
/// request through the gateway, then the thank-you, the no-ad message or
/// nothing (closed early). The state is true while a flow runs, so a
/// second tap during the mock's delay sends no second request (SUP-6).
final supportFlowProvider = NotifierProvider<SupportFlow, bool>(
  SupportFlow.new,
);

class SupportFlow extends Notifier<bool> {
  @override
  bool build() => false;

  Future<void> run(BuildContext context) async {
    if (state) return;
    state = true;
    try {
      await _run(context);
    } finally {
      if (ref.mounted) state = false;
    }
  }

  Future<void> _run(BuildContext context) async {
    // Stacked full-width buttons (the Finish workout dialog's frame, 34):
    // "Watch sample ad" wraps in a half-width button at 390 dp.
    final watch = await showDialog<bool>(
      context: context,
      builder: (context) => StackedDialog(
        title: Strings.supportDeveloper,
        message: Strings.supportDialogBody,
        actions: [
          AppButton.primary(
            label: Strings.watchSampleAd,
            compact: true,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          AppButton.secondary(
            label: Strings.notNow,
            compact: true,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
    // SUP-3: nothing is requested before "Watch sample ad".
    if (watch != true || !context.mounted) return;
    // Re-checked at the tap: the cap or the Remove ads switch may have
    // changed while the dialog was open.
    if (ref.read(supportRowProvider) != SupportRow.available) return;
    final outcome = await ref.read(adsGatewayProvider).showRewarded(context);
    switch (outcome) {
      case RewardEarned():
        final today = LocalDate.fromDateTime(ref.read(clockProvider).now());
        await ref
            .read(installStateRepositoryProvider)
            .recordRewardedCompletion(today);
        if (context.mounted) await _thanks(context);
      case ClosedEarly():
        break;
      case RewardedNoFill():
        if (context.mounted) showAppSnack(context, Strings.noSampleAd);
    }
  }

  /// SUP-2: "Thanks for trying it!" with a Close button. Nothing unlocks.
  static Future<void> _thanks(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => AppDialog(
      title: Strings.supportThanks,
      body: const SizedBox.shrink(),
      actions: [
        AppButton.secondary(
          label: Strings.a11yClose,
          compact: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
  );
}
