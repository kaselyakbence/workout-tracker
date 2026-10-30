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

/// The surface right above the slot, which its separator row continues
/// (ADS-6; Q50: `line` over a page, `lineStrong` over a raised panel and
/// below the open menu, as boards 75, 79, 80 and 85 draw it).
enum BannerSurface { page, raised, menu }

/// Tracks which surface is above the slot: the top page route (popups such
/// as sheets and dialogs don't change it, their scrim ends above the slot),
/// whether that route shows a raised bottom panel ([BottomActionBar]), and
/// whether its menu is open. Registered as the router's observer.
class BannerSurfaces extends NavigatorObserver with ChangeNotifier {
  final _routes = <Route<dynamic>>[];
  final _raised = <Route<dynamic>, int>{};
  Route<dynamic>? _menuRoute;
  BannerSurface _notified = BannerSurface.page;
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
    if (identical(top, _menuRoute)) return BannerSurface.menu;
    return (_raised[top] ?? 0) > 0 ? BannerSurface.raised : BannerSurface.page;
  }

  /// A raised bottom panel appeared on (or left) [route].
  void setRaised(Route<dynamic> route, {required bool raised}) {
    final count = (_raised[route] ?? 0) + (raised ? 1 : -1);
    if (count > 0) {
      _raised[route] = count;
    } else {
      _raised.remove(route);
    }
    _changed();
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
        if (_disposed || surface == _notified) return;
        _notified = surface;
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
/// (a raised panel then drops its bottom padding, ADS-8) and where to
/// report a raised panel or an open menu.
class BannerSlotScope extends InheritedWidget {
  const BannerSlotScope({
    super.key,
    required this.shown,
    required this.surfaces,
    required super.child,
  });

  final bool shown;
  final BannerSurfaces surfaces;

  /// Whether the slot shows (a dependency: rebuilds when it changes).
  static bool shownOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BannerSlotScope>()?.shown ??
      false;

  /// The surface tracker, without a dependency (it never changes).
  static BannerSurfaces? surfacesOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<BannerSlotScope>()?.surfaces;

  @override
  bool updateShouldNotify(BannerSlotScope old) =>
      shown != old.shown || surfaces != old.surfaces;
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
    _path = _currentPath(router);
  }

  /// The top route's path. A pushed route (the sample ad, a first-run
  /// step) leaves the configuration's `uri` on the route it was pushed
  /// from; its own location is in its [ImperativeRouteMatch].
  static String _currentPath(GoRouter router) {
    final config = router.routerDelegate.currentConfiguration;
    return switch (config.lastOrNull) {
      final ImperativeRouteMatch top => top.matches.uri.path,
      _ => config.uri.path,
    };
  }

  void _onRoute() {
    final path = _currentPath(_router!);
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
    );
    // The navigator keeps its place in the tree whether or not the slot
    // shows, so no route loses its state when the banner arrives.
    return Column(
      children: [
        Expanded(
          child: MediaQuery(
            data: shown ? media.removePadding(removeBottom: true) : media,
            child: BannerSlotScope(
              shown: shown,
              surfaces: _surfaces,
              child: widget.child,
            ),
          ),
        ),
        if (shown && ad != null)
          BannerSlotView(
            ad: ad,
            surface: _surfaces.surface,
            bottomInset: media.padding.bottom,
          ),
      ],
    );
  }
}

/// The slot (ADS-5, ADS-6): the 24 dp separator row (SAMPLE AD) in the
/// colour of the surface above, the ad flush below it, then the system
/// navigation inset.
class BannerSlotView extends ConsumerWidget {
  const BannerSlotView({
    super.key,
    required this.ad,
    required this.surface,
    required this.bottomInset,
  });

  final BannerReady ad;
  final BannerSurface surface;
  final double bottomInset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final (background, line) = switch (surface) {
      BannerSurface.page => (t.bg, t.line),
      BannerSurface.raised => (t.surfaceDeep, t.lineStrong),
      BannerSurface.menu => (t.bg, t.lineStrong),
    };
    Widget rule() => Expanded(child: Container(height: 1, color: line));
    return Semantics(
      container: true,
      label: Strings.sampleAdSlot,
      // Outside the navigator there is no Material for text defaults.
      child: Material(
        color: t.bg,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: Container(
                key: const ValueKey('bannerSeparator'),
                height: BannerRules.separatorHeightDp.toDouble(),
                color: background,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.screen,
                ),
                child: Row(
                  children: [
                    rule(),
                    const SizedBox(width: 10),
                    Text(
                      Strings.sampleAdLabel,
                      maxLines: 1,
                      style: context.text.adLabel,
                    ),
                    const SizedBox(width: 10),
                    rule(),
                  ],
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
