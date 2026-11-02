import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/strings.dart';
import '../data/providers.dart';
import '../shared/widgets/app_icon.dart';
import 'ads/ads_gateway.dart';
import 'routes.dart';
import 'theme/app_theme.dart';
import 'theme/app_tokens.dart';

/// The navigation drawer (wireframe 2, PRODUCT_SPEC SET-8).
///
/// Home, Exercises, Cardio, Routines, Tools (sprint 3: the Categories page
/// is gone, CAT-1; Cardio is its own area, CARDIO-1); Settings pinned at
/// the bottom below a divider. Sprint 4: the five above it are the swipe
/// pages; Settings opens over them as a sub-screen (NAV-19, NAV-26).
/// Sprint 5: the Remove ads switch is the last row (RM-1, screens 85, 86).
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  /// The top-level route a location belongs to, for highlighting.
  static String sectionFor(String location) {
    for (final r in const [
      Routes.exercises,
      Routes.cardio,
      Routes.routines,
      Routes.tools,
      Routes.settings,
    ]) {
      if (location == r || location.startsWith('$r/')) return r;
    }
    return Routes.home;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final active = sectionFor(GoRouterState.of(context).uri.path);
    void goTo(String route) {
      Navigator.of(context).pop(); // close the drawer
      if (route == Routes.settings) {
        // A sub-screen over the pager, closed with Back (NAV-26).
        context.push(route);
      } else if (route != active) {
        context.go(route);
      }
    }

    Widget item(String route, AppIconData icon, String label) => _DrawerItem(
      icon: icon,
      label: label,
      selected: active == route,
      onTap: () => goTo(route),
    );

    final column = Padding(
      // The right border takes layout space (CSS border-box).
      padding: const EdgeInsets.fromLTRB(16, 28, 16 + AppSize.border, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _DrawerHeader(),
          item(Routes.home, AppIcons.home, Strings.navHome),
          const SizedBox(height: AppSpace.xxs),
          item(Routes.exercises, AppIcons.barbell, Strings.navExercises),
          const SizedBox(height: AppSpace.xxs),
          item(Routes.cardio, AppIcons.cardio, Strings.navCardio),
          const SizedBox(height: AppSpace.xxs),
          item(Routes.routines, AppIcons.routines, Strings.navRoutines),
          const SizedBox(height: AppSpace.xxs),
          item(Routes.tools, AppIcons.tools, Strings.navTools),
          const Spacer(),
          // RM-6 (boards 85, 86): Remove ads right above the line over
          // Settings, which ends the menu.
          const _RemoveAdsRow(),
          const SizedBox(height: AppSpace.xs),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
            child: Divider(color: t.border, height: 1),
          ),
          item(Routes.settings, AppIcons.settings, Strings.navSettings),
        ],
      ),
    );

    return Drawer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(right: BorderSide(color: t.border)),
        ),
        child: SafeArea(
          // Remove ads and Settings sit at the bottom; when the rows don't
          // fit (1.3x font scale, sprint 5's extra row) the menu scrolls.
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: IntrinsicHeight(child: column),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 24),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: t.primary,
              borderRadius: BorderRadius.circular(AppRadius.logo),
            ),
            alignment: Alignment.center,
            child: AppIcon(
              AppIcons.barbell,
              size: 26,
              strokeWidth: 2.2,
              color: t.onPrimary,
            ),
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(Strings.appName, style: text.tileTitle),
                const SizedBox(height: 2),
                Text(Strings.appTagline, style: text.hint),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final AppIconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radius = BorderRadius.circular(AppRadius.drawerItem);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? t.track : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  AppIcon(icon, size: 22, strokeWidth: 1.9, color: t.text),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      label,
                      style: context.text.input.copyWith(
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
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

/// RM-1, RM-2: the whole 60 dp row is one switch. It flips `adsRemoved` and
/// leaves the menu open (screens 85, 86).
class _RemoveAdsRow extends ConsumerWidget {
  const _RemoveAdsRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final text = context.text;
    final removed = ref.watch(adsRemovedProvider).value ?? false;
    final radius = BorderRadius.circular(AppRadius.drawerItem);
    void toggle() =>
        ref.read(installStateRepositoryProvider).setAdsRemoved(!removed);
    final title = removed ? Strings.adsOff : Strings.removeAds;
    final subtitle = removed
        ? Strings.adsOffSubtitle
        : Strings.removeAdsSubtitle;
    return Semantics(
      container: true,
      toggled: removed,
      label: Strings.removeAds,
      value: removed ? Strings.adsOff : null,
      hint: subtitle,
      onTap: toggle,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: toggle,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.removeAdsRow),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  AppIcon(
                    AppIcons.noAds,
                    size: 22,
                    strokeWidth: 1.9,
                    color: t.text,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: text.input.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(subtitle, style: text.hint),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  _MenuSwitchTrack(on: removed),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The menu's 44 x 26 switch (board 85): off is a `border2` track with a
/// `text` knob at the left, on an `primary` track with an `onPrimary` knob at
/// the right. Drawn only; the row is the control.
class _MenuSwitchTrack extends StatelessWidget {
  const _MenuSwitchTrack({required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      width: AppSize.menuSwitchWidth,
      height: AppSize.menuSwitchHeight,
      padding: const EdgeInsets.all(AppSize.menuSwitchInset),
      decoration: BoxDecoration(
        color: on ? t.primary : t.border2,
        borderRadius: BorderRadius.circular(AppRadius.menuSwitch),
      ),
      alignment: on ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        width: AppSize.menuSwitchKnob,
        height: AppSize.menuSwitchKnob,
        decoration: BoxDecoration(
          color: on ? t.onPrimary : t.text,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
