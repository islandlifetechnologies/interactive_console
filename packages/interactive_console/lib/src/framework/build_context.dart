import '../foundation/geometry.dart';
import '../terminal/capabilities.dart';
import 'widget.dart';

/// A handle to the location of a [Widget] in the element tree.
///
/// Passed to [Widget.build] and [State.build] during layout-driven building so
/// widgets can inspect their available [width] and [height], terminal
/// capabilities, and inherited configuration.
abstract interface class const BuildContext() {
  /// Capabilities of the active terminal.
  TerminalCapabilities get capabilities;

  /// Absolute 0-based column where this widget was placed on the last frame.
  int get column;

  /// The layout constraints passed to this widget for the current build.
  BoxConstraints get constraints;

  /// Available rows for this widget at build time.
  int get height;

  /// Absolute 0-based row where this widget was placed on the last frame.
  int get line;

  /// Whether this element is currently mounted in the tree.
  bool get mounted;

  /// Full terminal dimensions.
  Size get terminalSize;

  /// The current [Widget] configuration for this element.
  Widget get widget;

  /// Available columns for this widget at build time.
  int get width;

  /// Registers a dependency on the nearest ancestor [InheritedWidget] of type
  /// [T] and returns it, or `null` if none exists.
  T? dependOnInheritedWidgetOfExactType<T extends Widget>();

  /// Finds the nearest ancestor [State] of type [T], or `null` if none exists.
  T? findAncestorStateOfType<T extends State<StatefulWidget>>();

  /// Finds the nearest ancestor [Widget] of type [T], or `null` if none exists.
  T? findAncestorWidgetOfExactType<T extends Widget>();

  /// Schedules this element to be rebuilt on the next frame.
  void markNeedsBuild();
}
