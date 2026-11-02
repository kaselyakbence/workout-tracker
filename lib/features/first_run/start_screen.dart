import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scaffold.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/icon_square_button.dart';
import 'first_run_flow.dart';
import 'first_run_progress.dart';

/// First run, step 3: Start (61, RUN-5). "Load presets" opens Choose
/// presets (62); "Start empty" ends the flow like Skip.
class StartScreen extends ConsumerWidget {
  const StartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = context.text;
    return AppScaffold(
      title: '',
      titleWidget: const FirstRunProgress(step: 3),
      leading: AppBarLeading.back,
      leadingStyle: IconSquareStyle.plain,
      actions: noSkipAction,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.screen,
          AppSpace.xl,
          AppSpace.screen,
          AppSpace.xl,
        ),
        children: [
          Semantics(
            header: true,
            child: Text(Strings.startTitle, style: text.flowTitle),
          ),
          const SizedBox(height: AppSpace.sm),
          Text(Strings.startIntro, style: text.bodyMuted),
          const SizedBox(height: 28),
          _ChoiceCard(
            icon: AppIcons.menu,
            title: Strings.loadPresets,
            body: Strings.startPresetsBody,
            highlighted: true,
            onTap: () => context.push(Routes.firstRunPresets),
          ),
          const SizedBox(height: 14),
          _ChoiceCard(
            icon: AppIcons.plus,
            title: Strings.startEmpty,
            body: Strings.startEmptyBody,
            highlighted: false,
            onTap: () => finishFirstRun(context, ref),
          ),
        ],
      ),
    );
  }
}

/// A Start card (61): `surface`, radius 20, padding 20; the highlighted
/// one has a 1.5 dp `primaryText` outline and an accent icon square, the
/// other a 1 dp `border` outline and a `bg` square with a `border` border.
class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.highlighted,
    required this.onTap,
  });

  final AppIconData icon;
  final String title;
  final String body;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final radius = BorderRadius.circular(AppRadius.choiceCard);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: t.surface,
          borderRadius: radius,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Container(
              padding: const EdgeInsets.all(AppSpace.screen),
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: highlighted ? t.primaryText : t.border,
                  width: highlighted ? AppSize.accentOutline : AppSize.border,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: AppSize.choiceIcon,
                    height: AppSize.choiceIcon,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: highlighted ? t.primary : t.bg,
                      borderRadius: BorderRadius.circular(AppRadius.choiceIcon),
                      border: highlighted ? null : Border.all(color: t.border),
                    ),
                    child: AppIcon(
                      icon,
                      size: 26,
                      strokeWidth: 2,
                      color: highlighted ? t.onPrimary : t.muted,
                    ),
                  ),
                  const SizedBox(width: AppSpace.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: text.tileTitle),
                        const SizedBox(height: AppSpace.xxs),
                        Text(body, style: text.choiceBody),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpace.lg),
                  AppIcon(
                    AppIcons.chevronRight,
                    size: 20,
                    strokeWidth: 1.8,
                    color: t.muted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
