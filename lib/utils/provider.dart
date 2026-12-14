import 'package:flutter/widgets.dart';

typedef Create<T> = T Function(BuildContext context);

class Provider<T> {
  Provider(this._factory, {String? name}) : name = name ?? 'Provider<$T>';

  final Create<T> _factory;
  final String name;

  T call(BuildContext context) => context(this);
}

class LazyProvider<T> extends Provider<T> {
  LazyProvider({String? name})
      : super(
          (_) => throw UnimplementedError(),
          name: name ?? 'LazyProvider<$T>',
        );

  Override<T> override(T value) => Override(this, value);
}

Provider<T> provider<T>(Create<T> create, {String? name}) =>
    Provider<T>(create, name: name);

LazyProvider<T> lazyProvider<T>({String? name}) => LazyProvider<T>(name: name);

typedef Override<T> = MapEntry<Provider<T>, T>;

class ProviderContainer {
  ProviderContainer(this.overrides) {
    for (final override in overrides) {
      container[override.key] = override.value;
    }
  }

  final List<Override> overrides;
  final container = <Provider, dynamic>{};

  T call<T>(Provider<T> key, BuildContext context) {
    if (container.containsKey(key)) {
      return container[key] as T;
    }
    final created = key._factory(context);
    container[key] = created;
    return created;
  }
}

class ProviderScope extends InheritedWidget {
  ProviderScope({
    super.key,
    this.overrides = const [],
    required super.child,
  }) : providerContainer = ProviderContainer(overrides);

  final List<Override> overrides;
  final ProviderContainer providerContainer;

  @override
  bool updateShouldNotify(covariant ProviderScope oldWidget) => false;

  @override
  InheritedElement createElement() => InheritedElement(this);
}

extension ProviderContext on BuildContext {
  T call<T>(Provider<T> key) {
    return dependOnInheritedWidgetOfExactType<ProviderScope>()!
        .providerContainer
        .call(key, this);
  }
}