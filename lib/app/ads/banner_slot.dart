import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/strings.dart';
import '../../domain/ads.dart';
import '../providers.dart';
import '../router.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import 'ads_gateway.dart';
import 'banner_placement.dart';

/// The banner for this session (ADS-7): the first loaded ad is kept until
/// Remove ads is switched on (RM-2), which drops it, so switching ads back
/// on shows the slot only after a new ad has loaded.
@immutable
final class BannerSlotState {
  const BannerSlotState({this.ad, this.loading = false, this.lastNoFillAt});

  final BannerReady? ad;
  final bool loading;

  /// When the last request returned no ad, in epoch ms (ADS-4 retry).
  final int? lastNoFillAt;
}

class BannerController extends Notifier<BannerSlotState> {
  // Bumped when ads are removed, so a request still on its way is dropped.
  int _generation = 0;

  @override
  BannerSlotState build() {
    ref.listen(adsAllowedProvider, (_, allowed) {
      if (allowed) return;
      _generation++;
      state = const BannerSlotState();
    });
    return const BannerSlotState();
  }

  /// Asks the gateway for a banner when [BannerRules.shouldRequest] says
  /// so; a no-fill waits for the next screen change or resume after 30 s
  /// (no timer runs in the background).
  Future<void> request({required bool placementShows}) async {
    final clock = ref.read(clockProvider);
    final current = state;
    if (!BannerRules.shouldRequest(
      allowed: ref.read(adsAllowedProvider),
      hasAd: current.ad != null,
      loading: current.loading,
      placementShows: placementShows,
      lastNoFillAtMillis: current.lastNoFillAt,
      nowMillis: clock.now().millisecondsSinceEpoch,
    )) {
      return;
    }
    final generation = _generation;
    state = BannerSlotState(loading: true, lastNoFillAt: current.lastNoFillAt);
    BannerLoad result;
    try {
      result = await ref.read(adsGatewayProvider).loadBanner();
    } on Object {
      result = const BannerNoFill(); // a failing gateway is no ad
    }
    if (!ref.mounted || generation != _generation) return;
    state = switch (result) {
      final BannerReady ad => BannerSlotState(ad: ad),
      BannerNoFill() => BannerSlotState(
        lastNoFillAt: clock.now().millisecondsSinceEpoch,
      ),
    };
  }
}

final bannerControllerProvider =
    NotifierProvider<BannerController, BannerSlotState>(BannerController.new);

/// The surface right above the slot, which the 24 dp gap of a bottom-action
/// screen continues (ADS-19): the page, or a raised panel (boards 75, 102).
enum BannerSurface { page, raised }

/// Tracks which surface is above the slot: the top page route (popups such
/// as sheets and dialogs don't change it, their scrim ends above the slot),
/// whether that route shows a raised bottom panel ([BottomActionBar]), and
/// whether its menu is open (the slot hides then, ADS-14). Registered as the
/// router's observer.
class BannerSurfaces extends NavigatorObserver with ChangeNotifier {
  final _routes = <Route<dynamic>>[];
  final _raised = <Route<dynamic>, int>{};
  Route<dynamic>? _menuRoute;
  (BannerSurface, bool) _notified = (BannerSurface.page, false);
  bool _scheduled = false;
  bool _disposed = false;

  Route<dynamic>? get _topPage {
    for (final route in _routes.reversed) {
      if (route is PageRoute) return route;
    }
    return null;
  }

  BannerSurface get surface {
    final top = _topPage;
    if (top == null) return BannerSurface.page;
    return (_raised[top] ?? 0) > 0 ? BannerSurface.raised : BannerSurface.page;
  }

  /// Whether the top page's menu is open (ADS-14).
  bool get menuOpen {
    final top = _topPage;
    return top != null && identical(top, _menuRoute);
  }

  /// A raised bottom panel appeared on (or left) [route].
  void setRaised(Route<dynamic> route, {required bool raised}) {
    _count(_raised, route, raised);
    _changed();
  }

  static void _count(
    Map<Route<dynamic>, int> map,
    Route<dynamic> route,
    bool up,
  ) {
    final count = (map[route] ?? 0) + (up ? 1 : -1);
    if (count > 0) {
      map[route] = count;
    } else {
      map.remove(route);
    }
  }

  /// The menu of [route] opened or closed.
  void setMenuOpen(Route<dynamic>? route, {required bool open}) {
    if (open) {
      _menuRoute = route;
    } else if (identical(route, _menuRoute) || route == null) {
      _menuRoute = null;
    }
    _changed();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    final at = previousRoute == null ? -1 : _routes.indexOf(previousRoute);
    _routes.insert(at < 0 ? _routes.length : at + 1, route);
    _changed();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _forget(route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _forget(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final at = oldRoute == null ? -1 : _routes.indexOf(oldRoute);
    if (oldRoute != null) _forget(oldRoute);
    if (newRoute != null) {
      _routes.insert(at < 0 ? _routes.length : at, newRoute);
    }
    _changed();
  }

  void _forget(Route<dynamic> route) {
    _routes.remove(route);
    _raised.remove(route);
    if (identical(route, _menuRoute)) _menuRoute = null;
    _changed();
  }

  // Navigator callbacks arrive during builds: tell the slot after the
  // frame (the separator colour may follow one frame late).
  void _changed() {
    if (_scheduled || _disposed) return;
    _scheduled = true;
    SchedulerBinding.instance
      ..addPostFrameCallback((_) {
        _scheduled = false;
        final now = (surface, menuOpen);
        if (_disposed || now == _notified) return;
        _notified = now;
        notifyListeners();
      })
      ..ensureVisualUpdate();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

final bannerSurfacesProvider = Provider<BannerSurfaces>((ref) {
  final surfaces = BannerSurfaces();
  ref.onDispose(surfaces.dispose);
  return surfaces;
});

/// What screens inside the navigator know about the slot: whether it shows
/// (a sheet then keeps 24 dp below its content), whether it has the 24 dp
/// gap of a bottom-action screen (a bottom panel then drops its bottom
/// padding, ADS-19) and where to report a raised panel or an open menu.
class BannerSlotScope extends InheritedWidget {
  const BannerSlotScope({
    super.key,
    required this.shown,
    this.gap = false,
    required this.surfaces,
    required super.child,
  });

  final bool shown;
  final bool gap;
  final BannerSurfaces surfaces;

  /// Whether the slot shows (a dependency: rebuilds when it changes).
  static bool shownOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BannerSlotScope>()?.shown ??
      false;

  /// Whether the slot shows with the gap and line above the ad (ADS-19).
  static bool gapOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BannerSlotScope>()?.gap ??
      false;

  /// The surface tracker, without a dependency (it never changes).
  static BannerSurfaces? surfacesOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<BannerSlotScope>()?.surfaces;

  @override
  bool updateShouldNotify(BannerSlotScope old) =>
      shown != old.shown || gap != old.gap || surfaces != old.surfaces;
}

/// Wraps the app's navigator (`MaterialApp.router(builder:)`) in a column
/// with the banner slot below it (ADS-6, ADS-10, V0 check 2). Routes,
/// sheets, dialogs, the menu and the + live in the navigator, so they end
/// above the slot by construction and no touch on them reaches the ad.
/// While the slot shows, the navigator loses the bottom system inset,
/// which the slot pads below the ad instead.
class BannerSlotHost extends ConsumerStatefulWidget {
  const BannerSlotHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<BannerSlotHost> createState() => _BannerSlotHostState();
}

class _BannerSlotHostState extends ConsumerState<BannerSlotHost> {
  late final BannerSurfaces _surfaces = ref.read(bannerSurfacesProvider);
  GoRouter? _router;
  String _path = '';

  @override
  void initState() {
    super.initState();
    _surfaces.addListener(_rebuild);
    WidgetsBinding.instance.addPostFrameCallback((_) => _request());
  }

  @override
  void dispose() {
    _surfaces.removeListener(_rebuild);
    _router?.routerDelegate.removeListener(_onRoute);
    super.dispose();
  }

  void _listenTo(GoRouter router) {
    if (identical(router, _router)) return;
    _router?.routerDelegate.removeListener(_onRoute);
    _router = router..routerDelegate.addListener(_onRoute);
    _path = _currentRoute(router);
  }

  /// The top route's template (`/exercises/:id`; the path itself for a
  /// route without parameters), as the placement list names it. A pushed
  /// route (the sample ad, a first-run step) leaves the configuration on
  /// the route it was pushed from; its own match is its
  /// [ImperativeRouteMatch].
  static String _currentRoute(GoRouter router) {
    final config = router.routerDelegate.currentConfiguration;
    return switch (config.lastOrNull) {
      final ImperativeRouteMatch top => top.matches.fullPath,
      _ => config.fullPath,
    };
  }

  void _onRoute() {
    final path = _currentRoute(_router!);
    if (path != _path) {
      _path = path;
      _rebuild();
    }
    _request();
  }

  void _rebuild() {
    if (!mounted) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _rebuild());
    } else {
      setState(() {});
    }
  }

  // Outside the current build or provider notification.
  void _request() => Future.microtask(() {
    if (!mounted) return;
    ref
        .read(bannerControllerProvider.notifier)
        .request(placementShows: BannerPlacement.showsBanner(_path));
  });

  @override
  Widget build(BuildContext context) {
    _listenTo(ref.watch(routerProvider));
    ref
      ..listen(adsAllowedProvider, (_, allowed) {
        if (allowed) _request();
      })
      ..listen(resumeCountProvider, (_, _) => _request());
    final allowed = ref.watch(adsAllowedProvider);
    final ad = ref.watch(bannerControllerProvider).ad;
    final media = MediaQuery.of(context);
    final shown = BannerRules.visible(
      allowed: allowed,
      hasAd: ad != null,
      placementShows: BannerPlacement.showsBanner(_path),
      keyboardOpen: media.viewInsets.bottom > 0,
      menuOpen: _surfaces.menuOpen,
    );
    final gap = shown && BannerPlacement.hasBottomAction(_path);
    // The navigator keeps its place in the tree whether or not the slot
    // shows, so no route loses its state when the banner arrives.
    return Column(
      children: [
        Expanded(
          child: MediaQuery(
            data: shown ? media.removePadding(removeBottom: true) : media,
            child: BannerSlotScope(
              shown: shown,
              gap: gap,
              surfaces: _surfaces,
              child: widget.child,
            ),
          ),
        ),
        if (shown && ad != null)
          BannerSlotView(
            ad: ad,
            gap: gap,
            surface: _surfaces.surface,
            bottomInset: media.padding.bottom,
          ),
      ],
    );
  }
}

/// The slot (ADS-5, ADS-19): the ad right under the content; on a screen
/// with a bottom action, a 24 dp gap above it in the colour of the surface
/// above with a plain 1 dp `border2` line (FIX-51); then the system
/// navigation inset.
class BannerSlotView extends ConsumerWidget {
  const BannerSlotView({
    super.key,
    required this.ad,
    required this.gap,
    required this.surface,
    required this.bottomInset,
  });

  final BannerReady ad;

  /// The bottom-action gap and line (ADS-19).
  final bool gap;
  final BannerSurface surface;
  final double bottomInset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final background = surface == BannerSurface.page ? t.bg : t.surface;
    return Semantics(
      key: const ValueKey('bannerSlot'),
      container: true,
      label: Strings.sampleAdSlot,
      // Outside the navigator there is no Material for text defaults.
      child: Material(
        color: t.bg,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (gap)
              ExcludeSemantics(
                child: Container(
                  key: const ValueKey('bannerSeparator'),
                  height: BannerRules.gapDp(bottomAction: true).toDouble(),
                  color: background,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.screen,
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    key: const ValueKey('bannerLine'),
                    height: 1,
                    color: t.border2,
                  ),
                ),
              ),
            SizedBox(
              height: ad.heightDp.toDouble(),
              child: ref.read(adsGatewayProvider).bannerView(ad),
            ),
            SizedBox(height: bottomInset),
          ],
        ),
      ),
    );
  }
}
