import 'package:meta/meta.dart';

import '../foundation/key.dart';
import 'build_context.dart';
import 'element.dart';

/// Signature for callbacks with no arguments and no return value.
typedef VoidCallback = void Function();

/// Immutable description of part of a terminal user interface.
@immutable
abstract class const Widget({
  /// Controls how one widget replaces another widget in the tree.
  final Key? key,
}) {
  /// Whether [newWidget] can update the element currently holding [oldWidget].
  static bool canUpdate(Widget oldWidget, Widget newWidget) =>
      oldWidget.runtimeType == newWidget.runtimeType &&
      oldWidget.key == newWidget.key;

  /// Creates the [Element] that manages this widget in the tree.
  Element createElement();

  /// Describes the part of the user interface represented by this widget.
  Widget build(BuildContext context);
}

/// A [Widget] that does not require mutable state.
abstract class const StatelessWidget({super.key}) extends Widget {
  @override
  Element createElement() => StatelessElement(this);
}

/// A [Widget] that has mutable [State].
abstract class const StatefulWidget({super.key}) extends Widget {
  @override
  Element createElement() => StatefulElement(this);

  /// Creates the mutable state for this widget at a given location in the tree.
  @protected
  @factory
  State createState();

  @override
  Widget build(BuildContext context) {
    throw StateError(
      'StatefulWidget.build() should not be called directly; '
      'StatefulElement delegates to State.build().',
    );
  }
}

/// The logic and internal state for a [StatefulWidget].
abstract class State<T extends StatefulWidget>() {
  BuildContext? _context;
  T? _widget;

  /// Called when this object is inserted into the tree.
  @protected
  @mustCallSuper
  void initState() {}

  /// Called when a dependency of this [State] object changes.
  @protected
  @mustCallSuper
  void didChangeDependencies() {}

  /// Called whenever the widget configuration changes.
  @protected
  @mustCallSuper
  void didUpdateWidget(covariant T oldWidget) {}

  /// Called when this object is removed from the tree permanently.
  @protected
  @mustCallSuper
  void dispose() {
    _context = null;
  }

  /// The location in the tree where this widget builds.
  BuildContext get context {
    final ctx = _context;
    if (ctx == null) {
      throw StateError('State.context accessed when not mounted.');
    }
    return ctx;
  }

  /// Whether this [State] object is currently in the tree.
  bool get mounted => _context != null;

  /// The current configuration for this [State].
  T get widget {
    final w = _widget;
    if (w == null) {
      throw StateError('State.widget accessed before mounting.');
    }
    return w;
  }

  /// Attaches this state to [context] and [widget] (framework internal).
  @internal
  void attach(BuildContext context, T widget) {
    _context = context;
    _widget = widget;
  }

  /// Notifies the framework that the internal state of this object has changed.
  @protected
  void setState(VoidCallback fn) {
    fn();
    _context?.markNeedsBuild();
  }

  /// Updates the attached [widget] reference (framework internal).
  @internal
  void updateWidget(T newWidget) {
    _widget = newWidget;
  }

  /// Describes the part of the user interface represented by this widget.
  @protected
  Widget build(BuildContext context);
}

/// A stateless utility widget that delegates building to a [builder] callback.
class const Builder({
  super.key,

  /// Called to obtain the child widget.
  required final Widget Function(BuildContext context) builder,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => builder(context);
}
