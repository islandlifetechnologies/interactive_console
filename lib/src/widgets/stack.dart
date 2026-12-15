import 'dart:math' as math;

import '../foundation/geometry.dart';
import '../framework/element.dart';
import '../framework/render_widget.dart';
import '../framework/widget.dart';
import 'basic.dart';

/// How non-positioned children in a [Stack] are sized.
enum StackFit {
  /// Loose constraints from 0 up to the stack's max size.
  loose,

  /// Tight constraints matching the stack's size.
  expand,

  /// Passes the stack's incoming constraints unchanged.
  passthrough,
}

/// Layout data for a [Positioned] child of a [Stack].
class StackParentData({
  /// Distance from the bottom edge.
  final int? bottom,

  /// Explicit height override.
  final int? height,

  /// Distance from the left edge.
  final int? left,

  /// Distance from the right edge.
  final int? right,

  /// Distance from the top edge.
  final int? top,

  /// Explicit width override.
  final int? width,
}) {
  /// Resolved paint offset computed during [Stack.layout].
  var offset = Offset.zero;

  /// Whether any positioning edge or dimension is set.
  bool get isPositioned =>
      top != null ||
      right != null ||
      bottom != null ||
      left != null ||
      width != null ||
      height != null;
}

/// Positions a child within a [Stack].
class const Positioned({
  /// Distance from the bottom edge of the stack.
  final int? bottom,

  /// Explicit height of the child.
  final int? height,

  super.key,

  /// Distance from the left edge of the stack.
  final int? left,

  /// Distance from the right edge of the stack.
  final int? right,

  /// Distance from the top edge of the stack.
  final int? top,

  /// Explicit width of the child.
  final int? width,

  required Widget super.child,
}) extends SingleChildRenderWidget {
  @override
  SingleChildRenderElement createElement() => _PositionedElement(this);

  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) {
    final c = context.child;
    if (c == null) {
      return constraints.smallest;
    }
    return context.layoutChild(c, constraints);
  }

  @override
  void paint(PaintContext context) {
    final c = context.child;
    if (c != null) {
      context.paintChild(c, Offset.zero);
    }
  }
}

/// Overlays [children] on top of one another, painting in list order.
class const Stack({
  /// How non-positioned children are aligned within the stack.
  final Alignment alignment = Alignment.topLeft,

  /// How non-positioned children are sized.
  final StackFit fit = StackFit.loose,

  super.key,

  super.children,
}) extends MultiChildRenderWidget {
  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) {
    final children = context.children;
    if (children.isEmpty) {
      return constraints.biggest.isFinite
          ? constraints.biggest
          : constraints.smallest;
    }

    final nonPositionedConstraints = switch (fit) {
      StackFit.loose => constraints.loosen(),
      StackFit.expand => BoxConstraints.tight(
        constraints.biggest.isFinite
            ? constraints.biggest
            : constraints.smallest,
      ),
      StackFit.passthrough => constraints,
    };

    var width = constraints.minWidth;
    var height = constraints.minHeight;
    var hasNonPositioned = false;

    for (final child in children) {
      final pd = _ensureParentData(child);
      if (!pd.isPositioned) {
        hasNonPositioned = true;
        final childSize = context.layoutChild(child, nonPositionedConstraints);
        width = math.max(width, childSize.width);
        height = math.max(height, childSize.height);
      }
    }

    if (!hasNonPositioned && constraints.biggest.isFinite) {
      width = constraints.biggest.width;
      height = constraints.biggest.height;
    }

    final stackSize = constraints.constrain(Size(width, height));

    for (final child in children) {
      final pd = _ensureParentData(child);
      if (!pd.isPositioned) {
        pd.offset = alignment.alongSize(stackSize, child.size);
        continue;
      }

      var childMinW = 0;
      var childMaxW = stackSize.width;
      if (pd.left != null && pd.right != null) {
        final w = math.max(0, stackSize.width - pd.left! - pd.right!);
        childMinW = w;
        childMaxW = w;
      } else if (pd.width != null) {
        childMinW = pd.width!;
        childMaxW = pd.width!;
      }

      var childMinH = 0;
      var childMaxH = stackSize.height;
      if (pd.top != null && pd.bottom != null) {
        final h = math.max(0, stackSize.height - pd.top! - pd.bottom!);
        childMinH = h;
        childMaxH = h;
      } else if (pd.height != null) {
        childMinH = pd.height!;
        childMaxH = pd.height!;
      }

      final childSize = context.layoutChild(
        child,
        BoxConstraints(
          maxHeight: childMaxH,
          maxWidth: childMaxW,
          minHeight: childMinH,
          minWidth: childMinW,
        ),
      );

      final x =
          pd.left ??
          (pd.right != null
              ? stackSize.width - pd.right! - childSize.width
              : alignment.alongSize(stackSize, childSize).dx);
      final y =
          pd.top ??
          (pd.bottom != null
              ? stackSize.height - pd.bottom! - childSize.height
              : alignment.alongSize(stackSize, childSize).dy);
      pd.offset = Offset(x, y);
    }

    return stackSize;
  }

  @override
  void paint(PaintContext context) {
    final size = context.element.size;
    final bounds = Rect.fromLTWH(
      height: size.height,
      left: 0,
      top: 0,
      width: size.width,
    );
    for (final child in context.children) {
      final pd = _ensureParentData(child);
      context.paintChild(child, pd.offset, bounds: bounds);
    }
  }

  StackParentData _ensureParentData(Element child) {
    final existing = child.parentData;
    if (existing is StackParentData) {
      return existing;
    }
    Element? cur = child;
    while (cur is ComponentElement) {
      cur = cur.child;
      if (cur != null && cur.parentData is StackParentData) {
        final found = cur.parentData! as StackParentData;
        child.parentData = found;
        return found;
      }
    }
    final created = StackParentData();
    child.parentData = created;
    return created;
  }
}

class _PositionedElement(Positioned super.widget)
    extends SingleChildRenderElement {
  @override
  Positioned get widget => super.widget as Positioned;

  @override
  void mount(Element? parent, Object? slot) {
    parentData = StackParentData(
      bottom: widget.bottom,
      height: widget.height,
      left: widget.left,
      right: widget.right,
      top: widget.top,
      width: widget.width,
    );
    super.mount(parent, slot);
  }

  @override
  void update(Positioned newWidget) {
    parentData = StackParentData(
      bottom: newWidget.bottom,
      height: newWidget.height,
      left: newWidget.left,
      right: newWidget.right,
      top: newWidget.top,
      width: newWidget.width,
    );
    super.update(newWidget);
  }
}
