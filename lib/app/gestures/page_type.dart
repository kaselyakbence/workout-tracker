import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// What a page is, for the swipe convention (NAV-10 to NAV-18).
///
/// | Type   | Hard right (edge swipe) | Soft left / right            |
/// |--------|-------------------------|------------------------------|
/// | main   | opens the menu          | neighbouring main page       |
/// | detail | back (= back arrow / X) | nothing                      |
/// | tabbed | back                    | previous / next tab          |
/// | period | back                    | earlier / later period       |
///
/// Right = earlier, left = later, everywhere.
enum PageType {
  /// A drawer destination, one page of the main pager (NAV-11).
  main,

  /// Anything with a back arrow or close X (NAV-12).
  detail,

  /// A detail page whose tabs swipe ([SwipeTabView], NAV-13).
  tabbed,

  /// A detail page whose period swipes (`AppScaffold.periodSwipe`, NAV-14).
  period;

  /// Whether a hard right goes back (every type except main).
  bool get edgeGoesBack => this != PageType.main;
}

/// Tells the widgets of a page which [PageType] its route declared.
/// [AppScaffold] and [SwipeTabView] check against it in debug builds.
class PageTypeScope extends InheritedWidget {
  const PageTypeScope({super.key, required this.type, required super.child});

  final PageType type;

  static PageType? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PageTypeScope>()?.type;

  @override
  bool updateShouldNotify(PageTypeScope oldWidget) => type != oldWidget.type;
}

/// A [GoRoute] that declares its page's [PageType] (NAV-17).
///
/// Every route of the app is an [AppRoute]; a test walks the route tree
/// and fails on any plain [GoRoute]. (React analogy: a `<Route>` wrapper
/// with a required `kind` prop.)
class AppRoute extends GoRoute {
  AppRoute({
    required super.path,
    required this.type,
    required GoRouterWidgetBuilder builder,
    super.routes,
  }) : super(
         builder: (context, state) =>
             PageTypeScope(type: type, child: builder(context, state)),
       );

  /// A main page: every main route shows the same pager page, so moving
  /// between them (drawer, swipe, back) keeps one pager alive.
  AppRoute.main({
    required super.path,
    required GoRouterPageBuilder super.pageBuilder,
    super.routes,
  }) : type = PageType.main;

  final PageType type;
}
