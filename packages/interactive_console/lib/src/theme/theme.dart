import '../framework/build_context.dart';
import '../framework/inherited_widget.dart';
import 'console_theme_data.dart';

/// Convenience getter for [Theme.of] on [BuildContext].
extension BuildContextTheme on BuildContext {
  /// The nearest [ConsoleThemeData] in the widget tree.
  ConsoleThemeData get theme => Theme.of(this);
}

/// Propagates [ConsoleThemeData] down the widget tree.
class const Theme({
  /// The theme data for this subtree.
  required final ConsoleThemeData data,

  super.key,

  required super.child,
}) extends InheritedWidget {
  /// Returns the nearest [ConsoleThemeData], or `null` if no [Theme] ancestor
  /// exists.
  static ConsoleThemeData? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Theme>()?.data;

  /// Returns the nearest [ConsoleThemeData], defaulting to [ConsoleThemeData.dark].
  static ConsoleThemeData of(BuildContext context) =>
      maybeOf(context) ?? ConsoleThemeData.dark;

  @override
  bool updateShouldNotify(Theme oldWidget) => data != oldWidget.data;
}
