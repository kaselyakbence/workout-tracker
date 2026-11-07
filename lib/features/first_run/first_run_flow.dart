import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../shared/widgets/segmented_tabs.dart';
import '../settings/theme_icon_flow.dart';

/// Ends the first-run flow (RUN-6, RUN-7): Skip, Start empty and the
/// presets' Add all land here. Sets `firstRunDone`, goes Home, which
/// replaces the flow's pages, and then switches the icon to the theme
/// picked (RUN-12, once, after everything is stored: ICON-5).
Future<void> finishFirstRun(BuildContext context, WidgetRef ref) async {
  final container = ProviderScope.containerOf(context, listen: false);
  await ref.read(installStateRepositoryProvider).setFirstRunDone();
  if (context.mounted) context.go(Routes.home);
  await confirmThemeIcon(container);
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

/// The flow's bottom button (59, 60, 62, 63): 56 high, 20 from the sides and
/// [bottom] (28; 24 on the four-card Look step, board 87 since sprint 7)
/// above the bottom, plus the system inset (LAYOUT-2).
class FlowBottomButton extends StatelessWidget {
  const FlowBottomButton({super.key, required this.child, this.bottom = 28});

  final Widget child;
  final double bottom;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      AppSpace.screen,
      AppSpace.md,
      AppSpace.screen,
      bottom + MediaQuery.viewPaddingOf(context).bottom,
    ),
    child: child,
  );
}

/// A step's section label (60, 87): 12/700 caps `muted`, [top] above it
/// and [bottom] (10) below.
class FlowSectionLabel extends StatelessWidget {
  const FlowSectionLabel(
    this.value, {
    super.key,
    this.top = 26,
    this.bottom = AppSpace.sm,
  });

  final String value;
  final double top;
  final double bottom;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top, bottom: bottom),
    child: Semantics(
      header: true,
      child: Text(value.toUpperCase(), style: context.text.sectionLabel),
    ),
  );
}

/// The line under a step's choice (60, 87): 13 `muted`, 8 above, 2 in.
class FlowNote extends StatelessWidget {
  const FlowNote(this.value, {super.key});

  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.xs, left: 2),
    child: Text(value, style: context.text.flowNote),
  );
}

/// A step's segmented choice (60, 87): 48 high segments, 15 dp labels.
class FlowChoice<T> extends StatelessWidget {
  const FlowChoice({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  final List<Segment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => SegmentedTabs<T>(
    segments: segments,
    selected: selected,
    onChanged: onChanged,
    track: SegmentedTrack.tabs,
    segmentHeight: AppSize.flowSegment,
    labelStyle: context.text.segmentLarge,
  );
}
