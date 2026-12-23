import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/strings.dart';
import '../shared/widgets/app_fab.dart';
import '../shared/widgets/app_icon.dart';
import '../shared/widgets/icon_square_button.dart';
import 'ads/banner_slot.dart';
import 'app_drawer.dart';
import 'gestures/main_pager.dart';
import 'gestures/page_type.dart';
import 'gestures/swipe_detectors.dart';
import 'routes.dart';
import 'theme/app_text.dart';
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

  /// A chevron down that returns to the screen below while the work goes
  /// on (the stopwatch, TIME-6 (sprint 8)); a hard right does the same.
  minimize,

  /// An empty 44 dp slot and no hard right (the first-run Welcome, 59:
  /// system Back leaves the flow, or the app on a first run).
  none,

  /// No app bar at all: the page draws its own heading (the rating page,
  /// 170). A hard right still runs [AppScaffold.onLeadingPressed], like
  /// system Back.
  hidden,
}

/// The one scaffold every screen is built in.
///
/// It owns safe-area padding, the 64 dp app bar, the drawer, the FAB
/// position and the bottom area: an optional per-screen [bottomBar] above
/// the bottom inset. The ad banner is below the navigator, not in here
/// (`BannerSlotHost`, sprint 5).
///
/// Sprint 3: it is also where the swipe convention meets every page
/// (NAV-10 to NAV-18). A menu page opens the drawer on a hard right; any
/// other page goes back on a hard right, through the same action as its
/// back arrow or X (so edit screens ask first exactly when Close does). A
/// page with a period passes [periodSwipe]. In debug builds it checks the
/// page against the [PageType] its route declared.
///
/// Sprint 4: the menu mode is used only by the main pager's shell, which
/// keeps the header and the + still while the bodies slide (NAV-21 to
/// NAV-24, `MainPager`).
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.title,
    this.titleWidget,
    required this.body,
    this.leading = AppBarLeading.menu,
    this.onLeadingPressed,
    this.leadingSemanticLabel,
    this.leadingStyle = IconSquareStyle.filled,
    this.actions = const [],
    this.floatingActionButton,
    this.bottomBar,
    this.detailTitle = false,
    this.periodSwipe,
  });

  final String title;

  /// Replaces the [title] text: the main pager's cross-fading title
  /// (NAV-22). It provides its own header semantics.
  final Widget? titleWidget;
  final Widget body;
  final AppBarLeading leading;

  /// Overrides the default back/close behaviour (e.g. to confirm unsaved
  /// changes). Ignored for [AppBarLeading.menu].
  final VoidCallback? onLeadingPressed;

  /// Overrides the default "Back" / "Close" label.
  final String? leadingSemanticLabel;

  /// The leading button's look: filled, or plain in the first-run flow
  /// (wireframes 60 to 62).
  final IconSquareStyle leadingStyle;
  final List<Widget> actions;
  final Widget? floatingActionButton;
  final Widget? bottomBar;

  /// Uses the 22 dp detail-screen title.
  final bool detailTitle;

  /// Soft swipes that move the page's period (NAV-14). Only for pages
  /// declared [PageType.period].
  final PeriodSwipe? periodSwipe;

  /// Back to where the user came from, or Home when there is nothing to
  /// pop (a screen opened directly).
  static void popOrHome(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.home);
    }
  }

  bool _matchesDeclaredType(BuildContext context) {
    final type = PageTypeScope.maybeOf(context);
    if (type == null) return true; // built outside the router (tests)
    return (type == PageType.main) == (leading == AppBarLeading.menu) &&
        (type == PageType.period) == (periodSwipe != null);
  }

  void _drawerChanged(BuildContext context, bool open) {
    MainPagerScope.maybeOf(context)?.onDrawerChanged(open);
    // The separator row below the open menu (board 85, ADS-10).
    BannerSlotScope.surfacesOf(
      context,
    )?.setMenuOpen(ModalRoute.of(context), open: open);
  }

  @override
  Widget build(BuildContext context) {
    assert(
      _matchesDeclaredType(context),
      "AppScaffold does not match its route's PageType "
      '(${PageTypeScope.maybeOf(context)}): main pages use the menu, '
      'period pages pass periodSwipe.',
    );
    final isMain = leading == AppBarLeading.menu;
    final back = onLeadingPressed ?? () => popOrHome(context);
    final periodSwipe = this.periodSwipe;
    final scaffold = Scaffold(
      drawer: isMain ? const AppDrawer() : null,
      // Hard right (NAV-10), unless the system owns the left edge (gesture
      // navigation: its Back, never both; NAV-16). The menu button stays.
      drawerEdgeDragWidth: MediaQuery.systemGestureInsetsOf(context).left > 0
          ? 0
          : SwipeGestures.edgeWidth,
      onDrawerChanged: isMain ? (open) => _drawerChanged(context, open) : null,
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: const WireframeFabLocation(),
      body: SafeArea(
        bottom: bottomBar == null,
        child: Column(
          children: [
            if (leading != AppBarLeading.hidden)
              _TopBar(
                title: title,
                titleWidget: titleWidget,
                leading: leading,
                leadingSemanticLabel: leadingSemanticLabel,
                leadingStyle: leadingStyle,
                actions: actions,
                detailTitle: detailTitle,
                onBack: back,
              ),
            Expanded(
              child: periodSwipe == null
                  ? body
                  : PeriodSwipeDetector(swipe: periodSwipe, child: body),
            ),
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
    if (isMain || leading == AppBarLeading.none) return scaffold;
    return Stack(
      children: [
        scaffold,
        EdgeBackStrip(onBack: back),
      ],
    );
  }
}

/// Holds the bottom system inset. The banner itself is outside the
/// navigator (`BannerSlotHost`, ADS-6); while it shows, the navigator has
/// no bottom inset, so this is 0.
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
    required this.titleWidget,
    required this.leading,
    required this.leadingSemanticLabel,
    required this.leadingStyle,
    required this.actions,
    required this.detailTitle,
    required this.onBack,
  });

  final String title;
  final Widget? titleWidget;
  final AppBarLeading leading;
  final String? leadingSemanticLabel;
  final IconSquareStyle leadingStyle;
  final List<Widget> actions;
  final bool detailTitle;

  /// The back arrow's or X's action (also the hard right, NAV-12).
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    if (leading == AppBarLeading.none) return _row(context, text, null);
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
        onBack,
      ),
      AppBarLeading.close => (
        AppIcons.close,
        20.0,
        2.2,
        leadingSemanticLabel ?? Strings.a11yClose,
        onBack,
      ),
      AppBarLeading.minimize => (
        AppIcons.chevronDown,
        22.0,
        2.2,
        leadingSemanticLabel ?? Strings.minimize,
        onBack,
      ),
      AppBarLeading.none ||
      AppBarLeading.hidden => throw StateError('handled above'),
    };
    return _row(
      context,
      text,
      IconSquareButton(
        icon: icon,
        iconSize: size,
        strokeWidth: stroke,
        semanticLabel: label,
        onPressed: onTap,
        style: leadingStyle,
      ),
    );
  }

  Widget _row(BuildContext context, AppText text, Widget? leadingButton) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSize.appBarHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
        child: Row(
          children: [
            leadingButton ??
                const SizedBox(
                  width: AppSize.iconButton,
                  height: AppSize.iconButton,
                ),
            const SizedBox(width: AppSpace.xs),
            Expanded(
              child: titleWidget ?? AppBarTitle(title, detail: detailTitle),
            ),
            ...actions,
          ],
        ),
      ),
    );
  }
}

/// The app bar's plain title: one line, a heading for screen readers.
/// Public so a custom `titleWidget` can fall back to it.
class AppBarTitle extends StatelessWidget {
  const AppBarTitle(this.title, {super.key, this.detail = false});

  final String title;

  /// `detailTitle` (22) instead of `screenTitle` (24).
  final bool detail;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return Semantics(
      header: true,
      child: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: detail ? text.detailTitle : text.screenTitle,
      ),
    );
  }
}
