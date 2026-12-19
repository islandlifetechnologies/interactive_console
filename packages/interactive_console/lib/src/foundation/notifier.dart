import 'package:meta/meta.dart';

import '../framework/widget.dart';

/// An object that maintains a list of listeners.
abstract interface class const Listenable() {
  /// Registers a closure to be called when the object notifies its listeners.
  void addListener(VoidCallback listener);

  /// Removes a previously registered closure from the list of listeners.
  void removeListener(VoidCallback listener);
}

/// A [Listenable] that exposes a [value] of type [T].
abstract interface class const ValueListenable<T>() extends Listenable {
  /// The current value of the object.
  T get value;
}

/// A class that can be extended or mixed in to provide a change notification
/// API using [VoidCallback] for notifications.
class ChangeNotifier() implements Listenable {
  final _listeners = <VoidCallback>[];
  var _disposed = false;

  /// Whether any listeners are currently registered.
  @protected
  bool get hasListeners => _listeners.isNotEmpty;

  @override
  void addListener(VoidCallback listener) {
    if (_disposed) {
      return;
    }
    _listeners.add(listener);
  }

  /// Discards any resources used by the object.
  @mustCallSuper
  void dispose() {
    _listeners.clear();
    _disposed = true;
  }

  /// Calls all registered listeners.
  @protected
  void notifyListeners() {
    if (_disposed) {
      return;
    }
    for (final listener in List<VoidCallback>.of(_listeners)) {
      listener();
    }
  }

  @override
  void removeListener(VoidCallback listener) {
    _listeners.remove(listener);
  }
}

/// A [ChangeNotifier] that holds a single [value].
class ValueNotifier<T>(
  // ignore: use_declaring_parameters
  T value,
) extends ChangeNotifier implements ValueListenable<T> {
  this : _value = value;

  T _value;

  @override
  T get value => _value;

  /// Updates [value] and notifies listeners if it changed.
  set value(T newValue) {
    if (_value == newValue) {
      return;
    }
    _value = newValue;
    notifyListeners();
  }
}
