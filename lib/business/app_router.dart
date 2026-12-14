import 'package:flutter/material.dart';
import 'package:memories/features/memories/memories_screen.dart';
import 'package:memories/utils/provider.dart';
import 'package:memories/utils/reactive.dart';

final routerProvider = provider(
  (f) => MemoriesRouter(initialRoute: MemoriesScreen()),
);

extension MemoriesRouterContext on BuildContext {
  MemoriesRouter get router => routerProvider(this);
}

/// Route pages extend [Consumer] so reactive reads in [build] subscribe when
/// the route is mounted as the [MaterialPage] child.
abstract class AppScreen extends Consumer {
  const AppScreen({super.key});

  @override
  Widget build(BuildContext context);
}

// abstract class RouterInterface {
//   AppScreen get current;
//   void go(AppScreen route);
//   void push(AppScreen route);
//   void replace(AppScreen route);
//   void clearAndGo(AppScreen route);
//   void pop<T extends Object?>([T? result]);
//   bool canPop();
// }

class MemoriesRouter extends RouterConfig<List<AppScreen>>
// implements RouterInterface
{
  MemoriesRouter._({
    required SignalRouterDelegate delegate,
    RouteInformationParser<List<AppScreen>>? routeInformationParser,
    BackButtonDispatcher? backButtonDispatcher,
  }) : _delegate = delegate,
       super(
         routerDelegate: delegate,
         routeInformationParser: routeInformationParser,
         backButtonDispatcher:
             backButtonDispatcher ?? RootBackButtonDispatcher(),
       );

  final SignalRouterDelegate _delegate;

  factory MemoriesRouter({
    required AppScreen initialRoute,
    RouteInformationParser<List<AppScreen>>? routeInformationParser,
    BackButtonDispatcher? backButtonDispatcher,
  }) {
    final delegate = SignalRouterDelegate(initialRoute: initialRoute);
    return MemoriesRouter._(
      delegate: delegate,
      routeInformationParser: routeInformationParser,
      backButtonDispatcher: backButtonDispatcher,
    );
  }

  @override
  RouterDelegate<List<AppScreen>> get routerDelegate => _delegate;

  AppScreen get current => _delegate.current;

  void go(AppScreen route) => _delegate.go(route);

  void push(AppScreen route) => _delegate.push(route);

  void replace(AppScreen route) => _delegate.replace(route);

  void clearAndGo(AppScreen route) => _delegate.clearAndGo(route);

  void pop<T extends Object?>([T? result]) => _delegate.pop(result);

  bool canPop() => _delegate.canPop();
}

class RoutesSource extends Source {
  RoutesSource(this.initialRoute);

  final AppScreen initialRoute;
  List<AppScreen> _routes = [];

  List<AppScreen> get routes {
    if (_routes.isEmpty) {
      _routes = [initialRoute];
    }
    return onRead(_routes);
  }

  AppScreen get current =>
      onRead(_routes.isEmpty ? initialRoute : _routes.last);

  void replace(AppScreen route) {
    if (_routes.isEmpty) {
      _routes = [initialRoute];
    }
    if (_routes.last.runtimeType == route.runtimeType) return;
    _routes.removeLast();
    _routes.add(route);
    notifySinks();
  }

  void push(AppScreen route) {
    if (_routes.isEmpty) {
      _routes = [initialRoute];
    }
    _routes.add(route);
    notifySinks();
  }

  void clearAndGo(AppScreen route) {
    if (_routes.length == 1 && _routes.last.runtimeType == route.runtimeType) {
      return;
    }
    _routes = [route];
    notifySinks();
  }

  void pop() {
    if (_routes.length <= 1) return;
    _routes.removeLast();
    notifySinks();
  }

  void update(List<AppScreen> configuration) {
    if (configuration.length == _routes.length &&
        configuration.indexed.every(
          (entry) => _routes[entry.$1].runtimeType == entry.$2.runtimeType,
        )) {
      return;
    }
    _routes = configuration;
    notifySinks();
  }
}

class SignalRouterDelegate extends RouterDelegate<List<AppScreen>>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<List<AppScreen>>
// implements RouterInterface
{
  SignalRouterDelegate({required AppScreen initialRoute})
    : source = RoutesSource(initialRoute) {
    source.subscribe(notifyListeners);
  }

  final RoutesSource source;
  late final Sink sink = Sink(notifyListeners, 'ApplicationRouter');

  @override
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  AppScreen get current => source.current;

  List<AppScreen> get stack => List.unmodifiable(source.routes);

  void go(AppScreen route) {
    source.replace(route);
  }

  void push(AppScreen route) {
    source.push(route);
  }

  void replace(AppScreen route) {
    source.replace(route);
  }

  void clearAndGo(AppScreen route) {
    source.clearAndGo(route);
  }

  void pop<T extends Object?>([T? result]) {
    if (canPop()) {
      source.pop();
    }
  }

  bool canPop() => source.routes.length > 1;

  List<AppScreen>? get currentConfiguration => List.from(source.routes);

  Future<void> setNewRoutePath(List<AppScreen> configuration) async {
    if (configuration.isNotEmpty) {
      source.update(configuration);
    }
  }

  @override
  Widget build(BuildContext context) {
    return sink.track(
      () => Navigator(
        key: navigatorKey,
        pages: source.routes.map((route) {
          return MaterialPage(
            key: ValueKey(
              '${route.runtimeType}_${identityHashCode(route)}',
            ),
            child: route,
          );
        }).toList(),
        onDidRemovePage: (page) => pop(),
      ),
    );
  }
}

class SignalRouteInformationParser
    extends RouteInformationParser<List<AppScreen>> {
  final AppScreen Function(RouteInformation routeInformation) onParse;

  const SignalRouteInformationParser({required this.onParse});

  @override
  Future<List<AppScreen>> parseRouteInformation(
    RouteInformation routeInformation,
  ) async {
    return [onParse(routeInformation)];
  }
}
