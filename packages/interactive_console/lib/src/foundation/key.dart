import 'package:meta/meta.dart';

/// An identifier for [Widget]s and [Element]s used during reconciliation.
@immutable
abstract class const Key.empty() {
  /// Creates a [ValueKey] with the given string [value].
  const factory Key(String value) = ValueKey<String>;
}

/// A [Key] that is not global to the entire widget tree.
abstract class const LocalKey() extends Key {
  this : super.empty();
}

/// A [Key] that is unique only by object identity.
class UniqueKey() extends LocalKey {
  // Non-const token ensures each UniqueKey() instance has distinct identity.
  // ignore: unused_field
  final _token = Object();
}

/// A [Key] that uses a [value] of type [T] to identify itself.
@immutable
class const ValueKey<T>(
  /// The value used for equality comparison.
  final T value,
) extends LocalKey {
  @override
  int get hashCode => Object.hash(runtimeType, value);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ValueKey<T> &&
          other.runtimeType == runtimeType &&
          other.value == value;

  @override
  String toString() => "[<'$value'>]";
}

/// A [Key] that is unique across the entire application and provides access
/// to the associated [BuildContext] and [State].
@immutable
class const GlobalKey<T>({final String? debugLabel}) extends Key {
  this : super.empty();

  static final _elements = Expando<Object>('GlobalKey.elements');

  /// The element currently associated with this key, if mounted.
  Object? get currentElement => _elements[this];

  /// Associates [element] with this key (used by the framework).
  void attachElement(Object? element) {
    _elements[this] = element;
  }

  @override
  String toString() =>
      debugLabel == null ? '[GlobalKey#$hashCode]' : '[GlobalKey $debugLabel]';
}
