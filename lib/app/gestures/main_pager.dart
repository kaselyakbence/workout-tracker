import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/motion.dart';
import '../../core/strings.dart';
import '../../domain/pager_rules.dart';
import '../../features/streak/streak_pill.dart';
import '../../shared/widgets/app_fab.dart';
import '../app_scaffold.dart';
import '../motion.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import 'page_type.dart';

/// One main page (a drawer destination): its route, its header title, the
/// accessibility label of its + (null on pages without one, NAV-24) and
/// its body.
typedef MainPage = ({
  String route,
  String title,
  String? addLabel,
  Widget Function() build,
});

/// The five swipe pages (NAV-19) in one shell: a static header (menu
/// button, a title that cross-fades, the streak pill), the page bar, the
/// bodies side by side and one shared + (NAV-21 to NAV-24, screen 54).
///
/// Only the bodies are pages of the [PageView]; the header, the page bar
/// and the + stay put and follow the pager's position. A soft swipe moves
/// to the neighbouring page, with no wrap-around (NAV-11).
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

  /// Each page's + action, as its [MainPageBody] last reported it. Read at
  /// tap time, so it never needs a rebuild.
  final _adds = <int, VoidCallback>{};

  /// Whether each page shows the +. Until a body reports, a page with an
  /// [MainPage.addLabel] is assumed to show it, so the + does not flicker
  /// while a neighbour loads during a swipe.
  late final _addShown = ValueNotifier<List<bool>>([
    for (final p in widget.pages) p.addLabel != null,
  ]);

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
    _addShown.dispose();
    super.dispose();
  }

  /// The pager's position in pages; the route's page before it is laid out.
  double get _position {
    if (_controller.hasClients && _controller.position.haveDimensions) {
      return _controller.page!;
    }
    return widget.index.toDouble();
  }

  void _report(int index, VoidCallback? onAdd, {bool disposed = false}) {
    if (disposed) {
      // Scrolled away: its action dies with its state, but the + keeps
      // its last look for the next swipe back.
      _adds.remove(index);
      return;
    }
    if (onAdd == null) {
      _adds.remove(index);
    } else {
      _adds[index] = onAdd;
    }
    final shown = onAdd != null;
    if (_addShown.value[index] == shown) return;
    // Bodies report while they build; the + listens, so update after it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _addShown.value[index] == shown) return;
      _addShown.value = [..._addShown.value]..[index] = shown;
    });
  }

  bool _onScrollEnd(ScrollEndNotification n) {
    // Only the pager's own scrolling, not lists inside a page.
    if (n.depth != 0 || !_controller.hasClients) return false;
    final i = PagerRules.litPage(_controller.page!, widget.pages.length);
    if (i != widget.index) context.go(widget.pages[i].route);
    return false;
  }

  void _onDrawerChanged(bool open) {
    if (open != _drawerOpen) setState(() => _drawerOpen = open);
  }

  @override
  Widget build(BuildContext context) {
    final pages = widget.pages;
    return PopScope(
      // An open drawer takes Back itself (it closes, the page stays).
      canPop: widget.index == 0 || _drawerOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(pages.first.route);
      },
      child: PageTypeScope(
        type: PageType.main,
        child: MainPagerScope(
          onDrawerChanged: _onDrawerChanged,
          child: AppScaffold(
            title: pages[widget.index].title,
            titleWidget: _PagerTitle(
              controller: _controller,
              position: () => _position,
              titles: [for (final p in pages) p.title],
            ),
            // The streak pill at the header's right end (STREAK-10).
            actions: const [StreakPill()],
            floatingActionButton: _PagerAdd(
              controller: _controller,
              shown: _addShown,
              position: () => _position,
              pages: pages,
              onPressed: (i) => _adds[i]?.call(),
            ),
            body: Column(
              children: [
                _PageBar(
                  controller: _controller,
                  position: () => _position,
                  count: pages.length,
                ),
                Expanded(
                  child: NotificationListener<ScrollEndNotification>(
                    onNotification: _onScrollEnd,
                    child: PageView.builder(
                      controller: _controller,
                      physics: _drawerOpen
                          ? const NeverScrollableScrollPhysics()
                          : null,
                      // Only the visible body is built (a neighbour from the
                      // start of a swipe), so main pages never run offstage.
                      itemCount: pages.length,
                      itemBuilder: (_, i) => _MainPageSlot(
                        index: i,
                        report: _report,
                        // The pager's page node would otherwise merge the
                        // whole body (fields, buttons) into one TalkBack item.
                        child: Semantics(
                          container: true,
                          explicitChildNodes: true,
                          child: pages[i].build(),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A main page's body (NAV-24): [onAdd] is what the shared + does on this
/// page, or null where the page shows none (its empty state and while it
/// loads). Pages without a + (Home, Tools) need no wrapper.
class MainPageBody extends StatefulWidget {
  const MainPageBody({super.key, this.onAdd, required this.child});

  final VoidCallback? onAdd;
  final Widget child;

  @override
  State<MainPageBody> createState() => _MainPageBodyState();
}

class _MainPageBodyState extends State<MainPageBody> {
  _MainPageSlot? _slot;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _slot = context.getInheritedWidgetOfExactType<_MainPageSlot>();
    _slot?.report(_slot!.index, widget.onAdd);
  }

  @override
  void didUpdateWidget(MainPageBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    _slot?.report(_slot!.index, widget.onAdd);
  }

  @override
  void dispose() {
    _slot?.report(_slot!.index, null, disposed: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Tells a [MainPageBody] which page it is and where to report its +.
class _MainPageSlot extends InheritedWidget {
  const _MainPageSlot({
    required this.index,
    required this.report,
    required super.child,
  });

  final int index;
  final void Function(int index, VoidCallback? onAdd, {bool disposed}) report;

  @override
  bool updateShouldNotify(_MainPageSlot oldWidget) => false;
}

/// The header title (NAV-22): it names the page most on screen, the one
/// the page bar lights (FIX-37b), and when that changes (half-way through
/// a swipe, or a drawer jump) the two titles truly cross-fade over
/// `AppMotion.titleFade` (ANIM-8; it was a fade out, then in). With
/// reduced motion it simply switches. The header itself does not move.
class _PagerTitle extends StatelessWidget {
  const _PagerTitle({
    required this.controller,
    required this.position,
    required this.titles,
  });

  final PageController controller;
  final double Function() position;
  final List<String> titles;

  @override
  Widget build(BuildContext context) {
    final style = context.text.screenTitle;
    final duration = AppMotion.orNone(
      AppMotion.titleFade,
      reduced: reducedMotion(context),
    );
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final p = position().clamp(0, titles.length - 1).toDouble();
        final lit = PagerRules.litPage(p, titles.length);
        return Semantics(
          header: true,
          label: titles[lit],
          excludeSemantics: true,
          child: AnimatedSwitcher(
            duration: duration,
            switchInCurve: AppMotion.enter.curve,
            switchOutCurve: AppMotion.enter.curve,
            layoutBuilder: (current, previous) => Stack(
              alignment: AlignmentDirectional.centerStart,
              children: [...previous, ?current],
            ),
            child: Align(
              key: ValueKey(lit),
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                titles[lit],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The page bar under the header (NAV-23): one 4 dp segment per page.
/// Exactly one is lit, also during a swipe: the page most on screen
/// (FIX-37a).
class _PageBar extends StatelessWidget {
  const _PageBar({
    required this.controller,
    required this.position,
    required this.count,
  });

  final PageController controller;
  final double Function() position;
  final int count;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final current = PagerRules.litPage(position(), count);
        return Semantics(
          label: Strings.a11yPageOf(current + 1, count),
          child: SizedBox(
            height: AppSize.pageBarHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < count; i++) ...[
                    if (i > 0) const SizedBox(width: AppSpace.xxs),
                    Expanded(
                      child: Container(
                        height: AppSize.pageBarSegment,
                        decoration: BoxDecoration(
                          // A thin mark: primaryText, so it stays visible on
                          // the light background (D26).
                          color: i == current ? t.primaryText : t.border,
                          borderRadius: BorderRadius.circular(
                            AppRadius.pageBarSegment,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The shared + (NAV-24): it never slides; it fades towards a page that
/// shows none (Home, Tools, an empty state), and its label and action are
/// the nearest page's.
class _PagerAdd extends StatelessWidget {
  const _PagerAdd({
    required this.controller,
    required this.shown,
    required this.position,
    required this.pages,
    required this.onPressed,
  });

  final PageController controller;
  final ValueNotifier<List<bool>> shown;
  final double Function() position;
  final List<MainPage> pages;
  final ValueChanged<int> onPressed;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([controller, shown]),
      builder: (context, _) {
        final p = position().clamp(0, pages.length - 1).toDouble();
        final from = p.floor();
        final to = (from + 1).clamp(0, pages.length - 1);
        double on(int i) => shown.value[i] ? 1 : 0;
        final opacity = on(from) + (on(to) - on(from)) * (p - from);
        final current = PagerRules.litPage(p, pages.length);
        final active = shown.value[current];
        final label =
            pages[current].addLabel ??
            pages[current == from ? to : from].addLabel ??
            '';
        // Always in the tree: a FAB that comes and goes would make the
        // Scaffold animate it in and out.
        return IgnorePointer(
          ignoring: !active,
          child: ExcludeSemantics(
            excluding: !active,
            child: Opacity(
              opacity: opacity,
              child: AppFab(
                semanticLabel: label,
                onPressed: () => onPressed(current),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Lets the shell's scaffold tell the pager when its drawer opens or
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
