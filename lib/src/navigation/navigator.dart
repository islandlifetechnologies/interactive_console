import '../focus/focus_scope.dart';
import '../foundation/geometry.dart';
import '../framework/binding.dart';
import '../framework/build_context.dart';
import '../framework/inherited_widget.dart';
import '../framework/render_widget.dart';
import '../framework/widget.dart';
import '../widgets/basic.dart';
import '../widgets/stack.dart';
import 'route.dart';
import 'screen.dart';

/// Manages a stack of [ConsoleRoute]s (`ScreenRoute`, `DialogRoute`, etc.).
class const Navigator({
  /// Whether popping the last route exits the app via [ConsoleAppController.exit].
  final bool exitOnEmptyStack = true,

  /// Initial widget pushed as the root [ScreenRoute] when [initialRoute] is `null`.
  final Widget? home,

  /// Initial route on the stack.
  final ConsoleRoute<dynamic>? initialRoute,

  super.key,
}) extends StatefulWidget {
  this
    : assert(
        home != null || initialRoute != null,
        'Provide either home or initialRoute to Navigator.',
      );

  /// Returns the nearest [NavigatorState], or `null` if none exists.
  static NavigatorState? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_NavigatorScope>()?.state;

  /// Returns the nearest [NavigatorState].
  static NavigatorState of(BuildContext context) {
    final s = maybeOf(context);
    if (s == null) {
      throw StateError('No Navigator found in context.');
    }
    return s;
  }

  @override
  State createState() => NavigatorState();
}

/// State and navigation operations for a [Navigator].
class NavigatorState() extends State<Navigator> {
  final _routes = <ConsoleRoute<dynamic>>[];

  @override
  void initState() {
    super.initState();
    Screen.onMaybePop ??= (ctx) => Navigator.maybeOf(ctx)?.maybePop() ?? false;
    final initial =
        widget.initialRoute ?? ScreenRoute<void>(builder: (_) => widget.home!);
    _routes.add(initial);
  }

  /// Whether there is at least one route that can be popped.
  bool get canPop => _routes.length > 1 || widget.exitOnEmptyStack;

  /// Unmodifiable view of the current route stack (bottom to top).
  List<ConsoleRoute<dynamic>> get routes =>
      List<ConsoleRoute<dynamic>>.unmodifiable(_routes);

  /// Pops the top route if [canPop] is `true`, returning `true` if popped.
  bool maybePop<T>([T? result]) {
    if (!canPop || _routes.isEmpty) {
      return false;
    }
    pop(result);
    return true;
  }

  /// Pops the top route and completes its `popped` future with [result].
  ///
  /// If the stack becomes empty and [Navigator.exitOnEmptyStack] is `true`,
  /// exits the running [ConsoleApp].
  void pop<T>([T? result]) {
    if (_routes.isEmpty) {
      return;
    }
    if (_routes.length == 1 && !widget.exitOnEmptyStack) {
      return;
    }
    final removed = _routes.removeLast();
    removed.completePop(result);

    if (_routes.isEmpty) {
      ConsoleApp.maybeOf(context)?.exit();
      return;
    }

    final revealed = _routes.last;
    setState(() {});
    Future.microtask(() {
      if (mounted) {
        revealed.savedFocus?.requestFocus();
      }
    });
  }

  /// Pops routes until [predicate] returns `true` for the top route.
  void popUntil(bool Function(ConsoleRoute<dynamic> route) predicate) {
    while (_routes.length > 1 && !predicate(_routes.last)) {
      final removed = _routes.removeLast();
      removed.completePop(null);
    }
    final revealed = _routes.isNotEmpty ? _routes.last : null;
    setState(() {});
    if (revealed != null) {
      Future.microtask(() {
        if (mounted) {
          revealed.savedFocus?.requestFocus();
        }
      });
    }
  }

  /// Pushes [route] onto the stack and returns its `popped` future.
  Future<T?> push<T>(ConsoleRoute<T> route) {
    _saveCurrentFocus();
    setState(() {
      _routes.add(route);
    });
    return route.popped;
  }

  /// Replaces the current top route with [newRoute].
  Future<T?> pushReplacement<T, TO>(ConsoleRoute<T> newRoute, {TO? result}) {
    if (_routes.isNotEmpty) {
      final removed = _routes.removeLast();
      removed.completePop(result);
    }
    setState(() {
      _routes.add(newRoute);
    });
    return newRoute.popped;
  }

  /// Convenience wrapper that pushes a [ScreenRoute] for [builder].
  Future<T?> pushWidget<T>(WidgetBuilder builder, {String? name}) =>
      push<T>(ScreenRoute<T>(builder: builder, name: name));

  void _saveCurrentFocus() {
    if (_routes.isEmpty) {
      return;
    }
    final manager = FocusManagerScope.maybeOf(context);
    _routes.last.savedFocus = manager?.activeScope?.focusedNode;
  }

  @override
  Widget build(BuildContext context) {
    if (_routes.isEmpty) {
      return const SizedBox.shrink();
    }
    // Paint from the topmost opaque route up to the top of the stack.
    var firstVisible = _routes.length - 1;
    while (firstVisible > 0 && !_routes[firstVisible].opaque) {
      firstVisible--;
    }

    return _NavigatorScope(
      state: this,
      child: Stack(
        fit: StackFit.expand,
        children: [
          for (var i = 0; i < _routes.length; i++)
            _RouteHost(
              key: _routes[i].key,
              offstage: i < firstVisible,
              route: _routes[i],
            ),
        ],
      ),
    );
  }
}

class const _NavigatorScope({
  required final NavigatorState state,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_NavigatorScope oldWidget) =>
      state != oldWidget.state;
}

class const _Offstage({required final bool offstage, required super.child})
    extends SingleChildRenderWidget {
  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) {
    final c = context.child;
    if (c != null) {
      final childSize = context.layoutChild(c, constraints);
      if (!offstage) {
        return childSize;
      }
    }
    return constraints.smallest;
  }

  @override
  void paint(PaintContext context) {
    if (offstage) {
      return;
    }
    final c = context.child;
    if (c != null) {
      context.paintChild(c, Offset.zero);
    }
  }
}

class const _RouteHost({
  super.key,
  required final bool offstage,
  required final ConsoleRoute<dynamic> route,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return _Offstage(offstage: offstage, child: route.build(context));
  }
}
