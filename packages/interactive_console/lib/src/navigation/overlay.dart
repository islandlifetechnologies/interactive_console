import '../framework/build_context.dart';
import '../framework/inherited_widget.dart';
import '../framework/widget.dart';
import '../widgets/stack.dart';
import 'route.dart';

/// A single entry displayed in an [Overlay] above all navigator routes.
class OverlayEntry({
  /// Builds the overlay widget.
  required final WidgetBuilder builder,
}) {
  OverlayState? _overlay;

  /// Marks the owning [Overlay] to rebuild.
  void markNeedsBuild() {
    _overlay?._markNeedsBuild();
  }

  /// Removes this entry from its [Overlay].
  void remove() {
    _overlay?.remove(this);
    _overlay = null;
  }
}

/// An app-level overlay layer rendered above all routes (used by `Toast`).
class const Overlay({
  super.key,

  /// The primary app content below overlay entries.
  required final Widget child,
}) extends StatefulWidget {
  /// Returns the nearest [OverlayState], or `null` if none exists.
  static OverlayState? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_OverlayScope>()?.state;

  /// Returns the nearest [OverlayState].
  static OverlayState of(BuildContext context) {
    final s = maybeOf(context);
    if (s == null) {
      throw StateError('No Overlay found in context.');
    }
    return s;
  }

  @override
  State createState() => OverlayState();
}

/// State for an [Overlay] widget, allowing entries to be inserted and removed.
class OverlayState() extends State<Overlay> {
  final _entries = <OverlayEntry>[];

  /// Inserts [entry] on top of existing overlay entries.
  void insert(OverlayEntry entry) {
    if (_entries.contains(entry)) {
      return;
    }
    entry._overlay = this;
    setState(() {
      _entries.add(entry);
    });
  }

  /// Removes [entry] from the overlay.
  void remove(OverlayEntry entry) {
    if (_entries.remove(entry) && mounted) {
      setState(() {});
    }
  }

  void _markNeedsBuild() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return _OverlayScope(
      state: this,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          widget.child,
          for (final entry in _entries) entry.builder(context),
        ],
      ),
    );
  }
}

class const _OverlayScope({
  required final OverlayState state,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_OverlayScope oldWidget) => state != oldWidget.state;
}
