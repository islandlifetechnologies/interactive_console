import 'package:meta/meta.dart';

import '../foundation/geometry.dart';
import '../terminal/capabilities.dart';
import 'build_context.dart';
import 'element.dart';
import 'widget.dart';

/// Base class for widgets that efficiently propagate information down the tree.
abstract class const InheritedWidget({
  super.key,

  /// The widget below this widget in the tree.
  required final Widget child,
}) extends Widget {
  @override
  InheritedElement createElement() => InheritedElement(this);

  /// Whether dependents should be notified when this widget is replaced by a
  /// new instance.
  @protected
  bool updateShouldNotify(covariant InheritedWidget oldWidget);

  @override
  Widget build(BuildContext context) => child;
}

/// Immutable terminal metrics and capabilities exposed by [MediaQuery].
@immutable
class const MediaQueryData({
  /// Capabilities of the active terminal.
  final TerminalCapabilities capabilities = TerminalCapabilities.full,

  /// Full terminal dimensions in cells.
  required final Size size,
}) {
  @override
  int get hashCode => Object.hash(size, capabilities);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MediaQueryData &&
          size == other.size &&
          capabilities == other.capabilities;

  @override
  String toString() =>
      'MediaQueryData(size: $size, capabilities: $capabilities)';
}

/// Provides [MediaQueryData] (terminal size and capabilities) to descendants.
class const MediaQuery({
  /// The terminal metrics for this subtree.
  required final MediaQueryData data,

  super.key,

  required super.child,
}) extends InheritedWidget {
  /// Returns the nearest [MediaQueryData] from [context], or `null` if none.
  static MediaQueryData? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MediaQuery>()?.data;

  /// Returns the nearest [MediaQueryData] from [context], or falls back to
  /// [BuildContext.terminalSize] and [BuildContext.capabilities].
  static MediaQueryData of(BuildContext context) =>
      maybeOf(context) ??
      MediaQueryData(
        capabilities: context.capabilities,
        size: context.terminalSize,
      );

  @override
  bool updateShouldNotify(MediaQuery oldWidget) => data != oldWidget.data;
}
