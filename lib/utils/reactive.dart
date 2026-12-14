import 'package:flutter/widgets.dart';

// ─── Dependency tracking (reads during [Consumer] / [Computed] builds) ───

class Source {
  Source({this.name});

  final String? name;
  final Set<_SinkBinding> _sinks = {};

  T onRead<T>(T value) {
    final active = _SinkBinding.active;
    if (active != null) {
      _sinks.add(active);
      active._sources.add(this);
    }
    return value;
  }

  void notifySinks() {
    for (final sink in _sinks.toList()) {
      sink.notify();
    }
  }

  void unsubscribeSink(_SinkBinding binding) {
    _sinks.remove(binding);
  }

  VoidCallback subscribe(void Function() listener) {
    final binding = _SinkBinding(listener);
    _sinks.add(binding);
    return () => _sinks.remove(binding);
  }
}

class _SinkBinding {
  _SinkBinding(this._onNotify);

  static _SinkBinding? active;

  final void Function() _onNotify;
  final Set<Source> _sources = {};

  bool _running = false;

  void notify() {
    if (_running) return;
    _running = true;
    try {
      _onNotify();
    } finally {
      _running = false;
    }
  }

  /// Drops upstream subscriptions so the next tracked run can re-bind cleanly.
  void clearTrackedSources() {
    for (final source in _sources.toList()) {
      source.unsubscribeSink(this);
    }
    _sources.clear();
  }
}

/// Runs [fn] without registering reactive dependencies.
T untracked<T>(T Function() fn) {
  final previous = _SinkBinding.active;
  _SinkBinding.active = null;
  try {
    return fn();
  } finally {
    _SinkBinding.active = previous;
  }
}

// ─── Reactive values ───

class Signal<T> {
  Signal(this._value, {this.name}) : _source = Source(name: name);

  T _value;
  final Source _source;
  final String? name;

  T get value => _source.onRead(_value);

  set value(T next) => set(next);

  T call([T Function(T current)? applier]) {
    if (applier != null) {
      set(applier(_value));
      return _value;
    }
    return value;
  }

  T peek() => _value;

  bool set(T newValue, {bool Function(T current, T next)? equals}) {
    final same = equals != null ? equals(_value, newValue) : _value == newValue;
    if (same) return false;
    _value = newValue;
    _source.notifySinks();
    return true;
  }

  VoidCallback listen(void Function(T value) listener) {
    listener(_value);
    return _source.subscribe(() => listener(_value));
  }
}

Signal<T> signal<T>(T initial, {String? name}) =>
    Signal<T>(initial, name: name);

class ListSignal<E> extends Signal<List<E>> {
  ListSignal(super.initial, {super.name});
}

ListSignal<E> listSignal<E>(Iterable<E> initial, {String? name}) {
  return ListSignal<E>(List<E>.of(initial), name: name);
}

class Computed<T> {
  Computed(this._compute, {String? name}) : _source = Source(name: name) {
    _binding = _SinkBinding(_run);
    _run();
  }

  final T Function() _compute;
  final Source _source;
  late final _SinkBinding _binding;
  late T _value;

  void _run() {
    _binding.clearTrackedSources();
    _SinkBinding.active = _binding;
    try {
      _value = _compute();
    } finally {
      _SinkBinding.active = null;
    }
    _source.notifySinks();
  }

  T call() => _source.onRead(_value);

  T get value => call();
}

Computed<T> computed<T>(T Function() compute, {String? name}) =>
    Computed<T>(compute, name: name);

/// Runs [fn] now and again whenever a reactive value read inside changes.
///
/// Returns a dispose callback that stops the effect and releases subscriptions.
VoidCallback effect(void Function() fn) {
  var disposed = false;
  late final _SinkBinding binding;

  void run() {
    if (disposed) return;
    binding.clearTrackedSources();
    _SinkBinding.active = binding;
    try {
      fn();
    } finally {
      _SinkBinding.active = null;
    }
  }

  binding = _SinkBinding(run);
  run();

  return () {
    if (disposed) return;
    disposed = true;
    binding.clearTrackedSources();
  };
}

mixin SinkMixin {
  T track<T>(T Function() action) {
    _SinkBinding.active = _SinkBinding(() {});
    try {
      return action();
    } finally {
      _SinkBinding.active = null;
    }
  }
}

class Sink implements SinkMixin {
  Sink(this._onNotify, [this.name]);

  final void Function() _onNotify;
  final String? name;

  @override
  T track<T>(T Function() action) {
    final binding = _SinkBinding(_onNotify);
    _SinkBinding.active = binding;
    try {
      return action();
    } finally {
      _SinkBinding.active = null;
    }
  }
}

// ─── Flutter widgets ───

abstract class Consumer extends StatelessWidget {
  const Consumer({super.key});

  @override
  Widget build(BuildContext context);

  @override
  StatelessElement createElement() => _ConsumerElement(this);
}

class _ConsumerElement extends StatelessElement {
  _ConsumerElement(super.widget);

  late final SinkMixin sink = Sink(
    () {
      if (mounted) markNeedsBuild();
    },
    widget.runtimeType.toString(),
  );

  @override
  Widget build() => sink.track(() => (widget as Consumer).build(this));
}
