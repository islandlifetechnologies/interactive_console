import '../foundation/geometry.dart';
import '../framework/build_context.dart';
import '../framework/inherited_widget.dart';
import '../framework/render_widget.dart';
import '../framework/widget.dart';

/// Controls whether [child] is painted and occupies space, and excludes
/// hidden interactive descendants from keyboard focus traversal.
class const Visibility({
  super.key,

  /// Whether to keep laying out [child] to reserve its space when hidden.
  final bool maintainSize = false,

  /// Whether [child] is visible and focusable.
  final bool visible = true,

  /// The widget to show or hide.
  required final Widget child,
}) extends StatelessWidget {
  /// Returns `false` if any ancestor [Visibility] has `visible: false`.
  static bool isVisible(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_VisibilityScope>()?.visible ??
      true;

  @override
  Widget build(BuildContext context) {
    final parentVisible =
        context
            .dependOnInheritedWidgetOfExactType<_VisibilityScope>()
            ?.visible ??
        true;
    return _VisibilityScope(
      visible: parentVisible && visible,
      child: _VisibilityRender(
        maintainSize: maintainSize,
        visible: visible,
        child: child,
      ),
    );
  }
}

class const _VisibilityRender({
  required final bool maintainSize,
  required final bool visible,
  required Widget super.child,
}) extends SingleChildRenderWidget {
  @override
  int computeIntrinsicHeight(int width, RenderLayoutContext context) {
    if (!visible && !maintainSize) {
      return 0;
    }
    final c = context.child;
    return c == null ? 0 : context.intrinsicHeight(c, width);
  }

  @override
  int computeMaxIntrinsicWidth(int height, RenderLayoutContext context) {
    if (!visible && !maintainSize) {
      return 0;
    }
    final c = context.child;
    return c == null ? 0 : context.maxIntrinsicWidth(c, height);
  }

  @override
  int computeMinIntrinsicWidth(int height, RenderLayoutContext context) {
    if (!visible && !maintainSize) {
      return 0;
    }
    final c = context.child;
    return c == null ? 0 : context.minIntrinsicWidth(c, height);
  }

  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) {
    final c = context.child;
    if (c == null) {
      return constraints.smallest;
    }
    if (!visible && !maintainSize) {
      return constraints.smallest;
    }
    return context.layoutChild(c, constraints);
  }

  @override
  void paint(PaintContext context) {
    if (!visible) {
      return;
    }
    final c = context.child;
    if (c != null) {
      context.paintChild(c, Offset.zero);
    }
  }
}

class const _VisibilityScope({
  required final bool visible,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_VisibilityScope oldWidget) =>
      visible != oldWidget.visible;
}
