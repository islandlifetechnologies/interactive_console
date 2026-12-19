import 'dart:async';

import '../focus/focus_node.dart';
import '../foundation/key.dart';
import '../framework/build_context.dart';
import '../framework/widget.dart';

/// Signature for building a widget given a [BuildContext].
typedef WidgetBuilder = Widget Function(BuildContext context);

/// A route managed by a [Navigator].
abstract class ConsoleRoute<T>({
  /// Optional route name for debugging or [NavigatorState.popUntil].
  final String? name,
}) {
  /// Unique key preserving the route's element state in the navigator [Stack].
  final Key key = UniqueKey();

  /// The [FocusNode] that was focused in this route before it was covered.
  FocusNode? savedFocus;

  final _completer = Completer<T?>();

  /// Whether this route obscures routes below it.
  bool get opaque => true;

  /// Completes with the result passed to [NavigatorState.pop] when popped.
  Future<T?> get popped => _completer.future;

  /// Builds the widget tree for this route.
  Widget build(BuildContext context);

  /// Completes [popped] with [result] (called by [NavigatorState]).
  void completePop([T? result]) {
    if (!_completer.isCompleted) {
      _completer.complete(result);
    }
  }
}

/// A full-screen [ConsoleRoute] built by a [builder].
class ScreenRoute<T>({
  /// Builds the screen widget for this route.
  required final WidgetBuilder builder,

  super.name,

  /// Whether this route obscures routes below it.
  @override final bool opaque = true,
}) extends ConsoleRoute<T> {
  @override
  Widget build(BuildContext context) => builder(context);
}
