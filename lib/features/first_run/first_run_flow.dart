import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';

/// Ends the first-run flow (RUN-6, RUN-7): Skip, Start empty and the
/// presets' Add all land here. Sets `firstRunDone` and goes Home, which
/// replaces the flow's pages.
Future<void> finishFirstRun(BuildContext context, WidgetRef ref) async {
  await ref.read(installStateRepositoryProvider).setFirstRunDone();
  if (context.mounted) context.go(Routes.home);
}

/// The header's right side on Welcome and Units (59, 60): an 8 dp gap and
/// "Skip", 14/600 `muted`, right-aligned in a 44 dp target.
List<Widget> skipAction(VoidCallback onSkip) => [
  const SizedBox(width: AppSpace.xs),
  _SkipButton(onPressed: onSkip),
];

/// The header's right side on Start and Choose presets (61, 62): the gap
/// and an empty 44 dp slot, so the step bar stays centred.
const List<Widget> noSkipAction = [
  SizedBox(width: AppSpace.xs + AppSize.iconButton),
];

class _SkipButton extends StatelessWidget {
  const _SkipButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppRadius.iconButton),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppSize.iconButton,
              minHeight: AppSize.iconButton,
            ),
            child: Align(
              alignment: Alignment.centerRight,
              widthFactor: 1,
              child: Text(
                Strings.skip,
                style: context.text.buttonSmall.copyWith(
                  color: context.tokens.muted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The flow's bottom button (59, 60, 62, 63): 56 high, 20 from the sides and 28
/// above the bottom, plus the system inset (LAYOUT-2).
class FlowBottomButton extends StatelessWidget {
  const FlowBottomButton({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      AppSpace.screen,
      AppSpace.md,
      AppSpace.screen,
      28 + MediaQuery.viewPaddingOf(context).bottom,
    ),
    child: child,
  );
}
