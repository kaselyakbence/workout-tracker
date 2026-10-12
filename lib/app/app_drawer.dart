import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/strings.dart';
import '../shared/widgets/app_icon.dart';
import 'routes.dart';
import 'theme/app_theme.dart';
import 'theme/app_tokens.dart';

/// The navigation drawer (wireframe 2, PRODUCT_SPEC SET-8).
///
/// Home, Exercises, Categories, Tools; a "Later" group with the disabled
/// Routines item; Settings pinned at the bottom below a divider.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  /// The top-level route a location belongs to, for highlighting.
  static String sectionFor(String location) {
    for (final r in const [
      Routes.exercises,
      Routes.categories,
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
      if (route != active) context.go(route);
    }

    Widget item(String route, AppIconData icon, String label) => _DrawerItem(
      icon: icon,
      label: label,
      selected: active == route,
      onTap: () => goTo(route),
    );

    return Drawer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(right: BorderSide(color: t.line)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 28, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _DrawerHeader(),
                item(Routes.home, AppIcons.home, Strings.navHome),
                const SizedBox(height: AppSpace.xxs),
                item(Routes.exercises, AppIcons.barbell, Strings.navExercises),
                const SizedBox(height: AppSpace.xxs),
                item(Routes.categories, AppIcons.grid, Strings.navCategories),
                const SizedBox(height: AppSpace.xxs),
                item(Routes.tools, AppIcons.tools, Strings.navTools),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 20, 14, 8),
                  child: Text(
                    Strings.navLater.toUpperCase(),
                    style: context.text.sectionLabel.copyWith(
                      fontSize: 11,
                      letterSpacing: 0.88,
                    ),
                  ),
                ),
                const _RoutinesItem(),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                  child: Divider(color: t.line, height: 1),
                ),
                item(Routes.settings, AppIcons.settings, Strings.navSettings),
              ],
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
              color: t.accent,
              borderRadius: BorderRadius.circular(AppRadius.logo),
            ),
            alignment: Alignment.center,
            child: AppIcon(
              AppIcons.barbell,
              size: 26,
              strokeWidth: 2.2,
              color: t.onAccent,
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
        color: selected ? t.raised : Colors.transparent,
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

class _RoutinesItem extends StatelessWidget {
  const _RoutinesItem();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      enabled: false,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              AppIcon(
                AppIcons.routines,
                size: 22,
                strokeWidth: 1.9,
                color: t.muted,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  Strings.navRoutines,
                  style: context.text.body.copyWith(color: t.muted),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.soonTag),
                  border: Border.all(color: t.line),
                ),
                child: Text(Strings.navSoon, style: context.text.caption),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
