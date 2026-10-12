import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/strings.dart';
import '../shared/widgets/section_label.dart';
import 'routes.dart';
import 'theme/app_theme.dart';
import 'theme/app_tokens.dart';

/// The navigation drawer (wireframe "Menu (open)", PRODUCT_SPEC SET-8).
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
    final active = sectionFor(GoRouterState.of(context).uri.path);
    void goTo(String route) {
      Navigator.of(context).pop(); // close the drawer
      if (route != active) context.go(route);
    }

    Widget item(String route, IconData icon, String label) => _DrawerItem(
      icon: icon,
      label: label,
      selected: active == route,
      onTap: () => goTo(route),
    );

    return Drawer(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.md,
            vertical: AppSpace.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _DrawerHeader(),
              const SizedBox(height: AppSpace.xxl),
              item(Routes.home, LucideIcons.house, Strings.navHome),
              item(
                Routes.exercises,
                LucideIcons.dumbbell,
                Strings.navExercises,
              ),
              item(
                Routes.categories,
                LucideIcons.layoutGrid,
                Strings.navCategories,
              ),
              item(Routes.tools, LucideIcons.wrench, Strings.navTools),
              const SizedBox(height: AppSpace.lg),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpace.lg),
                child: SectionLabel(Strings.navLater),
              ),
              const SizedBox(height: AppSpace.xs),
              const _DrawerItem(
                icon: LucideIcons.notebookText,
                label: Strings.navRoutines,
                selected: false,
                onTap: null,
                trailing: _SoonTag(),
              ),
              const Spacer(),
              Divider(color: context.tokens.line),
              const SizedBox(height: AppSpace.xs),
              item(Routes.settings, LucideIcons.settings, Strings.navSettings),
            ],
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
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: t.accent,
              borderRadius: BorderRadius.circular(AppRadius.iconButton),
            ),
            child: Icon(LucideIcons.dumbbell, color: t.onAccent),
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(Strings.appName, style: text.cardTitle),
                Text(Strings.appTagline, style: text.secondary),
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
    this.trailing,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final enabled = onTap != null;
    final color = enabled ? t.text : t.mutedDim;
    final radius = BorderRadius.circular(AppRadius.button);
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      child: Material(
        color: selected ? t.raised : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
              child: Row(
                children: [
                  Icon(icon, color: color),
                  const SizedBox(width: AppSpace.lg),
                  Expanded(
                    child: Text(
                      label,
                      style: context.text.bodyStrong.copyWith(
                        color: color,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        fontSize: 17,
                      ),
                    ),
                  ),
                  ?trailing,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SoonTag extends StatelessWidget {
  const _SoonTag();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.input),
        border: Border.all(color: t.lineStrong),
      ),
      child: Text(Strings.navSoon, style: context.text.caption),
    );
  }
}
