import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scaffold.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_icon.dart';
import 'first_run_flow.dart';
import 'first_run_progress.dart';

/// First run, step 1: Welcome (59, RUN-2). No back button: system Back
/// leaves the app on a first run, or returns to Settings on a replay.
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final text = context.text;
    return AppScaffold(
      title: '',
      titleWidget: const FirstRunProgress(step: 1),
      leading: AppBarLeading.none,
      actions: skipAction(() => finishFirstRun(context, ref)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(28, 36, 28, AppSpace.xl),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: AppSize.welcomeLogo,
              height: AppSize.welcomeLogo,
              decoration: BoxDecoration(
                color: t.primary,
                borderRadius: BorderRadius.circular(AppRadius.welcomeLogo),
              ),
              alignment: Alignment.center,
              child: AppIcon(
                AppIcons.barbell,
                size: AppSize.welcomeLogoIcon,
                strokeWidth: 2.2,
                color: t.onPrimary,
              ),
            ),
          ),
          const SizedBox(height: 28),
          Semantics(
            header: true,
            child: Text(Strings.appName, style: text.display),
          ),
          const SizedBox(height: AppSpace.sm),
          Text(Strings.welcomeLead, style: text.flowLead),
          const SizedBox(height: 32),
          for (final fact in Strings.welcomeFacts) ...[
            if (fact != Strings.welcomeFacts.first) const SizedBox(height: 18),
            Row(
              children: [
                Container(
                  width: AppSize.welcomeDot,
                  height: AppSize.welcomeDot,
                  decoration: BoxDecoration(
                    // A mark, so primaryText (D26).
                    color: t.primaryText,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(child: Text(fact, style: text.flowFact)),
              ],
            ),
          ],
        ],
      ),
      bottomBar: FlowBottomButton(
        child: AppButton.primary(
          label: Strings.getStarted,
          height: AppSize.emptyButtonHeight,
          expand: true,
          onPressed: () => context.push(Routes.firstRunUnits),
        ),
      ),
    );
  }
}
