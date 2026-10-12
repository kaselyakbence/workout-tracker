import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/strings.dart';
import '../shared/widgets/icon_square_button.dart';
import 'app_drawer.dart';
import 'routes.dart';
import 'theme/app_theme.dart';
import 'theme/app_tokens.dart';

/// What the leading app-bar button does.
enum AppBarLeading {
  /// Hamburger that opens the drawer (top-level screens).
  menu,

  /// Back arrow (detail and sub screens).
  back,

  /// Close X (edit screens).
  close,
}

/// The one scaffold every screen is built in.
///
/// It owns safe-area padding, the 64 px app bar, the drawer, and the bottom
/// area: an optional per-screen [bottomBar] (timer, Save buttons) above a
/// reserved banner slot that is empty in the MVP but keeps room for a future
/// ad banner without touching every screen.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.title,
    required this.body,
    this.leading = AppBarLeading.menu,
    this.onLeadingPressed,
    this.actions = const [],
    this.floatingActionButton,
    this.bottomBar,
    this.detailTitle = false,
  });

  final String title;
  final Widget body;
  final AppBarLeading leading;

  /// Overrides the default back/close behaviour (e.g. to confirm unsaved
  /// changes). Ignored for [AppBarLeading.menu].
  final VoidCallback? onLeadingPressed;
  final List<Widget> actions;
  final Widget? floatingActionButton;
  final Widget? bottomBar;

  /// Uses the slightly smaller detail-screen title style.
  final bool detailTitle;

  @override
  Widget build(BuildContext context) {
    final bottom = Column(
      mainAxisSize: MainAxisSize.min,
      children: [?bottomBar, const _BannerSlot()],
    );
    return Scaffold(
      drawer: leading == AppBarLeading.menu ? const AppDrawer() : null,
      floatingActionButton: floatingActionButton,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _TopBar(
              title: title,
              leading: leading,
              onLeadingPressed: onLeadingPressed,
              actions: actions,
              detailTitle: detailTitle,
            ),
            Expanded(child: body),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(top: false, child: bottom),
    );
  }
}

/// Reserved for a future bottom banner. Renders nothing in the MVP.
class _BannerSlot extends StatelessWidget {
  const _BannerSlot();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.leading,
    required this.onLeadingPressed,
    required this.actions,
    required this.detailTitle,
  });

  final String title;
  final AppBarLeading leading;
  final VoidCallback? onLeadingPressed;
  final List<Widget> actions;
  final bool detailTitle;

  void _pop(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final (IconData icon, String label, VoidCallback onTap) = switch (leading) {
      AppBarLeading.menu => (
        LucideIcons.menu,
        Strings.a11yOpenMenu,
        () => Scaffold.of(context).openDrawer(),
      ),
      AppBarLeading.back => (
        LucideIcons.chevronLeft,
        Strings.a11yBack,
        onLeadingPressed ?? () => _pop(context),
      ),
      AppBarLeading.close => (
        LucideIcons.x,
        Strings.a11yClose,
        onLeadingPressed ?? () => _pop(context),
      ),
    };
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSize.appBarHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
        child: Row(
          children: [
            IconSquareButton(
              icon: icon,
              semanticLabel: label,
              onPressed: onTap,
              filled: true,
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: detailTitle ? text.detailTitle : text.screenTitle,
                ),
              ),
            ),
            ...actions,
          ],
        ),
      ),
    );
  }
}
