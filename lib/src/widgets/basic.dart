import 'dart:math' as math;

import 'package:meta/meta.dart';

import '../foundation/geometry.dart';
import '../foundation/key.dart';
import '../framework/render_widget.dart';
import '../framework/widget.dart';
import '../rendering/color.dart';
import '../rendering/text_style.dart';

/// A point within a rectangle used by [Align] and [Container].
@immutable
class const Alignment(
  /// Horizontal fraction from `-1.0` (left) to `1.0` (right).
  final double x,

  /// Vertical fraction from `-1.0` (top) to `1.0` (bottom).
  final double y,
) {
  /// Bottom-center alignment.
  static const bottomCenter = Alignment(0.0, 1.0);

  /// Bottom-left alignment.
  static const bottomLeft = Alignment(-1.0, 1.0);

  /// Bottom-right alignment.
  static const bottomRight = Alignment(1.0, 1.0);

  /// Center alignment.
  static const center = Alignment(0.0, 0.0);

  /// Center-left alignment.
  static const centerLeft = Alignment(-1.0, 0.0);

  /// Center-right alignment.
  static const centerRight = Alignment(1.0, 0.0);

  /// Top-center alignment.
  static const topCenter = Alignment(0.0, -1.0);

  /// Top-left alignment.
  static const topLeft = Alignment(-1.0, -1.0);

  /// Top-right alignment.
  static const topRight = Alignment(1.0, -1.0);

  @override
  int get hashCode => Object.hash(x, y);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Alignment && x == other.x && y == other.y;

  /// Computes the top-left [Offset] for placing [childSize] inside [parentSize].
  Offset alongSize(Size parentSize, Size childSize) {
    final dx = ((parentSize.width - childSize.width) * (x + 1.0) / 2.0).round();
    final dy = ((parentSize.height - childSize.height) * (y + 1.0) / 2.0)
        .round();
    return Offset(
      dx.clamp(0, math.max(0, parentSize.width - childSize.width)),
      dy.clamp(0, math.max(0, parentSize.height - childSize.height)),
    );
  }
}

/// Imposes additional [constraints] on its [child].
class const ConstrainedBox({
  /// Additional constraints enforced on [child].
  required final BoxConstraints constraints,

  super.key,

  super.child,
}) extends SingleChildRenderWidget {
  @override
  int computeIntrinsicHeight(int width, RenderLayoutContext context) {
    final child = context.child;
    final boundedW = constraints.constrainWidth(width);
    final childH = child != null ? context.intrinsicHeight(child, boundedW) : 0;
    return constraints.constrainHeight(childH);
  }

  @override
  int computeMaxIntrinsicWidth(int height, RenderLayoutContext context) {
    final child = context.child;
    final boundedH = constraints.constrainHeight(height);
    final childW = child != null
        ? context.maxIntrinsicWidth(child, boundedH)
        : 0;
    return constraints.constrainWidth(childW);
  }

  @override
  int computeMinIntrinsicWidth(int height, RenderLayoutContext context) {
    final child = context.child;
    final boundedH = constraints.constrainHeight(height);
    final childW = child != null
        ? context.minIntrinsicWidth(child, boundedH)
        : 0;
    return constraints.constrainWidth(childW);
  }

  @override
  Size layout(BoxConstraints parentConstraints, RenderLayoutContext context) {
    final effective = constraints.enforce(parentConstraints);
    final child = context.child;
    if (child == null) {
      return effective.smallest;
    }
    return context.layoutChild(child, effective);
  }

  @override
  void paint(PaintContext context) {
    final child = context.child;
    if (child != null) {
      context.paintChild(child, Offset.zero);
    }
  }
}

/// A box with a specified [width] and/or [height].
class const SizedBox({
  /// Target height in rows, or `null` to leave unconstrained.
  final int? height,

  super.key,

  /// Target width in columns, or `null` to leave unconstrained.
  final int? width,

  super.child,
}) extends SingleChildRenderWidget {
  /// Creates a box that expands as large as its parent permits.
  const SizedBox.expand({Key? key, Widget? child})
    : this(child: child, height: infinity, key: key, width: infinity);

  /// Creates a zero-sized box.
  const SizedBox.shrink({Key? key, Widget? child})
    : this(child: child, height: 0, key: key, width: 0);

  BoxConstraints get _additionalConstraints =>
      BoxConstraints.tightFor(height: height, width: width);

  @override
  int computeIntrinsicHeight(int width, RenderLayoutContext context) {
    if (height != null && height! < infinity) {
      return height!;
    }
    final child = context.child;
    if (child == null) {
      return 0;
    }
    final w = this.width != null && this.width! < infinity
        ? this.width!
        : width;
    return context.intrinsicHeight(child, w);
  }

  @override
  int computeMaxIntrinsicWidth(int height, RenderLayoutContext context) {
    if (width != null && width! < infinity) {
      return width!;
    }
    final child = context.child;
    if (child == null) {
      return 0;
    }
    final h = this.height != null && this.height! < infinity
        ? this.height!
        : height;
    return context.maxIntrinsicWidth(child, h);
  }

  @override
  int computeMinIntrinsicWidth(int height, RenderLayoutContext context) {
    if (width != null && width! < infinity) {
      return width!;
    }
    final child = context.child;
    if (child == null) {
      return 0;
    }
    final h = this.height != null && this.height! < infinity
        ? this.height!
        : height;
    return context.minIntrinsicWidth(child, h);
  }

  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) {
    final effective = _additionalConstraints.enforce(constraints);
    final child = context.child;
    if (child == null) {
      return effective.smallest;
    }
    return context.layoutChild(child, effective);
  }

  @override
  void paint(PaintContext context) {
    final child = context.child;
    if (child != null) {
      context.paintChild(child, Offset.zero);
    }
  }
}

/// Insets its [child] by [padding] cells.
class const Padding({
  super.key,

  /// The amount of empty space around [child].
  required final EdgeInsets padding,

  super.child,
}) extends SingleChildRenderWidget {
  @override
  int computeIntrinsicHeight(int width, RenderLayoutContext context) {
    final child = context.child;
    if (child == null) {
      return padding.vertical;
    }
    final innerW = math.max(0, width - padding.horizontal);
    return context.intrinsicHeight(child, innerW) + padding.vertical;
  }

  @override
  int computeMaxIntrinsicWidth(int height, RenderLayoutContext context) {
    final child = context.child;
    if (child == null) {
      return padding.horizontal;
    }
    final innerH = math.max(0, height - padding.vertical);
    return context.maxIntrinsicWidth(child, innerH) + padding.horizontal;
  }

  @override
  int computeMinIntrinsicWidth(int height, RenderLayoutContext context) {
    final child = context.child;
    if (child == null) {
      return padding.horizontal;
    }
    final innerH = math.max(0, height - padding.vertical);
    return context.minIntrinsicWidth(child, innerH) + padding.horizontal;
  }

  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) {
    final child = context.child;
    if (child == null) {
      return constraints.constrain(padding.collapsedSize);
    }
    final inner = constraints.deflate(padding);
    final childSize = context.layoutChild(child, inner);
    return constraints.constrain(
      Size(
        childSize.width + padding.horizontal,
        childSize.height + padding.vertical,
      ),
    );
  }

  @override
  void paint(PaintContext context) {
    final child = context.child;
    if (child != null) {
      context.paintChild(child, Offset(padding.left, padding.top));
    }
  }
}

/// Aligns its [child] within itself according to [alignment].
class const Align({
  /// How to position [child] inside the available space.
  final Alignment alignment = Alignment.center,

  super.key,

  super.child,
}) extends SingleChildRenderWidget {
  @override
  int computeIntrinsicHeight(int width, RenderLayoutContext context) {
    final child = context.child;
    return child == null ? 0 : context.intrinsicHeight(child, width);
  }

  @override
  int computeMaxIntrinsicWidth(int height, RenderLayoutContext context) {
    final child = context.child;
    return child == null ? 0 : context.maxIntrinsicWidth(child, height);
  }

  @override
  int computeMinIntrinsicWidth(int height, RenderLayoutContext context) {
    final child = context.child;
    return child == null ? 0 : context.minIntrinsicWidth(child, height);
  }

  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) {
    final child = context.child;
    if (child == null) {
      return constraints.biggest.isFinite
          ? constraints.biggest
          : constraints.smallest;
    }
    final childSize = context.layoutChild(child, constraints.loosen());
    final w = constraints.hasBoundedWidth
        ? constraints.maxWidth
        : childSize.width;
    final h = constraints.hasBoundedHeight
        ? constraints.maxHeight
        : childSize.height;
    return constraints.constrain(Size(w, h));
  }

  @override
  void paint(PaintContext context) {
    final child = context.child;
    if (child == null) {
      return;
    }
    final offset = alignment.alongSize(context.element.size, child.size);
    context.paintChild(child, offset);
  }
}

/// Centers its [child] within itself.
class const Center({super.key, super.child}) extends Align {
  this : super(alignment: Alignment.center);
}

/// Fills its layout bounds with a solid background [color] behind [child].
class const ColoredBox({
  /// The background color to fill.
  required final Color color,

  super.key,

  super.child,
}) extends SingleChildRenderWidget {
  @override
  int computeIntrinsicHeight(int width, RenderLayoutContext context) {
    final child = context.child;
    return child == null ? 0 : context.intrinsicHeight(child, width);
  }

  @override
  int computeMaxIntrinsicWidth(int height, RenderLayoutContext context) {
    final child = context.child;
    return child == null ? 0 : context.maxIntrinsicWidth(child, height);
  }

  @override
  int computeMinIntrinsicWidth(int height, RenderLayoutContext context) {
    final child = context.child;
    return child == null ? 0 : context.minIntrinsicWidth(child, height);
  }

  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) {
    final child = context.child;
    if (child == null) {
      return constraints.smallest;
    }
    return context.layoutChild(child, constraints);
  }

  @override
  void paint(PaintContext context) {
    final size = context.element.size;
    if (!size.isEmpty) {
      context.canvas.fill(
        rect: Rect.fromLTWH(
          height: size.height,
          left: 0,
          top: 0,
          width: size.width,
        ),
        style: TextStyle(background: color),
      );
    }
    final child = context.child;
    if (child != null) {
      context.paintChild(child, Offset.zero);
    }
  }
}
