import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'page_type.dart';

/// One main page (a drawer destination): its route and its screen.
typedef MainPage = ({String route, Widget Function() build});

/// The main pages side by side, in drawer order (NAV-11): a soft swipe
/// moves to the neighbouring page, with no wrap-around.
///
/// Every main route shows this same widget on one navigator page (see
/// [AppRoute.main]), so going to another main page (drawer, swipe, back)
/// only moves the pager. The URL follows the pager when a swipe settles,
/// so the drawer highlight and deep links stay right. Hard right is the
/// drawer's own edge drag (`AppScaffold`). While the drawer is open the
/// pager does not move (NAV-15).
///
/// System back on any main page but the first returns to it, as when the
/// main pages were stacked on Home; with the drawer open, Back only closes
/// the drawer.
class MainPager extends StatefulWidget {
  const MainPager({super.key, required this.pages, required this.index});

  final List<MainPage> pages;

  /// The page the current route asks for.
  final int index;

  @override
  State<MainPager> createState() => _MainPagerState();
}

class _MainPagerState extends State<MainPager> {
  late final _controller = PageController(initialPage: widget.index);
  bool _drawerOpen = false;

  @override
  void didUpdateWidget(MainPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A route change (drawer, back): jump straight there, like the drawer
    // did before, instead of sliding through the pages in between.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      if (_controller.page?.round() != widget.index) {
        _controller.jumpToPage(widget.index);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _onScrollEnd(ScrollEndNotification n) {
    // Only the pager's own scrolling, not lists inside a page.
    if (n.depth != 0 || !_controller.hasClients) return false;
    final i = _controller.page!.round();
    if (i != widget.index) context.go(widget.pages[i].route);
    return false;
  }

  void _onDrawerChanged(bool open) {
    if (open != _drawerOpen) setState(() => _drawerOpen = open);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // An open drawer takes Back itself (it closes, the page stays).
      canPop: widget.index == 0 || _drawerOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(widget.pages.first.route);
      },
      child: MainPagerScope(
        onDrawerChanged: _onDrawerChanged,
        child: NotificationListener<ScrollEndNotification>(
          onNotification: _onScrollEnd,
          child: PageView.builder(
            controller: _controller,
            physics: _drawerOpen ? const NeverScrollableScrollPhysics() : null,
            // Only the visible page is built (a neighbour from the start of
            // a swipe), so main pages never run offstage.
            itemCount: widget.pages.length,
            itemBuilder: (_, i) => PageTypeScope(
              type: PageType.main,
              // The pager's page node would otherwise merge the whole page
              // (title, fields, buttons) into one TalkBack item.
              child: Semantics(
                container: true,
                explicitChildNodes: true,
                child: widget.pages[i].build(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lets a main page's scaffold tell the pager when its drawer opens or
/// closes (NAV-15).
class MainPagerScope extends InheritedWidget {
  const MainPagerScope({
    super.key,
    required this.onDrawerChanged,
    required super.child,
  });

  final ValueChanged<bool> onDrawerChanged;

  static MainPagerScope? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<MainPagerScope>();

  @override
  bool updateShouldNotify(MainPagerScope oldWidget) => false;
}
