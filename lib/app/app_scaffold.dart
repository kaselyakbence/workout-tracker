import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/strings.dart';
import '../shared/widgets/app_fab.dart';
import '../shared/widgets/app_icon.dart';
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
/// It owns safe-area padding, the 64 dp app bar, the drawer, the FAB
/// position and the bottom area: an optional per-screen [bottomBar] above a
/// reserved banner slot that is empty in the MVP but keeps room for a future
/// ad banner without touching every screen.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.title,
    required this.body,
    this.leading = AppBarLeading.menu,
    this.onLeadingPressed,
    this.leadingSemanticLabel,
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

  /// Overrides the default "Back" / "Close" label.
  final String? leadingSemanticLabel;
  final List<Widget> actions;
  final Widget? floatingActionButton;
  final Widget? bottomBar;

  /// Uses the 22 dp detail-screen title.
  final bool detailTitle;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: leading == AppBarLeading.menu ? const AppDrawer() : null,
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: const WireframeFabLocation(),
      body: SafeArea(
        bottom: bottomBar == null,
        child: Column(
          children: [
            _TopBar(
              title: title,
              leading: leading,
              onLeadingPressed: onLeadingPressed,
              leadingSemanticLabel: leadingSemanticLabel,
              actions: actions,
              detailTitle: detailTitle,
            ),
            Expanded(child: body),
          ],
        ),
      ),
      bottomNavigationBar: bottomBar == null
          ? const _BannerSlot(holdsInset: true)
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // The bar handles the bottom system inset itself.
                bottomBar!,
                const _BannerSlot(holdsInset: false),
              ],
            ),
    );
  }
}

/// Reserved for a future bottom banner. Renders nothing in the MVP.
///
/// Because the Scaffold has a bottom bar (this slot), it takes the bottom
/// system inset away from the body and leaves it to the bar. So when there
/// is no [AppScaffold.bottomBar], the empty slot must be exactly as tall as
/// the inset (LAYOUT-2): the body, its lists and the FAB then end at the
/// safe area instead of under a 3-button navigation bar (TEST_NOTES 5, 6).
/// `padding` (not `viewPadding`) drops to 0 while the keyboard is open.
class _BannerSlot extends StatelessWidget {
  const _BannerSlot({required this.holdsInset});

  final bool holdsInset;

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: holdsInset ? MediaQuery.paddingOf(context).bottom : 0);
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.leading,
    required this.onLeadingPressed,
    required this.leadingSemanticLabel,
    required this.actions,
    required this.detailTitle,
  });

  final String title;
  final AppBarLeading leading;
  final VoidCallback? onLeadingPressed;
  final String? leadingSemanticLabel;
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
    final (
      AppIconData icon,
      double size,
      double stroke,
      String label,
      VoidCallback onTap,
    ) = switch (leading) {
      AppBarLeading.menu => (
        AppIcons.menu,
        22.0,
        2.0,
        Strings.a11yOpenMenu,
        () => Scaffold.of(context).openDrawer(),
      ),
      AppBarLeading.back => (
        AppIcons.back,
        22.0,
        2.0,
        leadingSemanticLabel ?? Strings.a11yBack,
        onLeadingPressed ?? () => _pop(context),
      ),
      AppBarLeading.close => (
        AppIcons.close,
        20.0,
        2.2,
        leadingSemanticLabel ?? Strings.a11yClose,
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
              iconSize: size,
              strokeWidth: stroke,
              semanticLabel: label,
              onPressed: onTap,
              style: IconSquareStyle.filled,
            ),
            const SizedBox(width: AppSpace.xs),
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
