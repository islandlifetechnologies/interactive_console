import 'dart:math' as math;

import '../foundation/geometry.dart';
import '../framework/build_context.dart';
import '../framework/element.dart';
import '../framework/render_widget.dart';
import '../framework/widget.dart';
import 'basic.dart';

/// The primary layout direction for [Flex], [Row], and [Column].
enum Axis {
  /// Left to right.
  horizontal,

  /// Top to bottom.
  vertical,
}

/// How children are aligned along the cross axis in a [Flex].
enum CrossAxisAlignment {
  /// Aligns children to the start of the cross axis.
  start,

  /// Aligns children to the end of the cross axis.
  end,

  /// Centers children along the cross axis.
  center,

  /// Forces children to fill the cross axis.
  stretch,
}

/// How a [Flexible] child is inscribed into its allocated space.
enum FlexFit {
  /// The child is forced to fill the allocated space.
  tight,

  /// The child can be at most the allocated space, or smaller.
  loose,
}

/// How children are aligned along the main axis in a [Flex].
enum MainAxisAlignment {
  /// Places children at the start of the main axis.
  start,

  /// Places children at the end of the main axis.
  end,

  /// Centers children along the main axis.
  center,

  /// Places even space between children, with no space at the edges.
  spaceBetween,

  /// Places even space around each child.
  spaceAround,

  /// Places equal space between children and at both edges.
  spaceEvenly,
}

/// How much space a [Flex] should occupy along its main axis.
enum MainAxisSize {
  /// Shrinks to fit the children along the main axis.
  min,

  /// Expands to fill the maximum available main-axis space.
  max,
}

/// Layout data stored on children of a [Flex] widget.
class FlexParentData({
  /// How a flexible child fills its allocated main-axis space.
  final FlexFit fit = FlexFit.loose,

  /// Flex factor (`0` for non-flexible children).
  final int flex = 0,
}) {
  /// Resolved paint offset relative to the [Flex] origin.
  var offset = Offset.zero;
}

/// Controls how a child of a [Row], [Column], or [Flex] flexes.
class const Flexible({
  /// How the child fills its allocated space.
  final FlexFit fit = FlexFit.loose,

  /// The flex factor to use for this child.
  final int flex = 1,

  super.key,

  required Widget super.child,
}) extends SingleChildRenderWidget {
  @override
  int computeIntrinsicHeight(int width, RenderLayoutContext context) {
    final c = context.child;
    return c == null ? 0 : context.intrinsicHeight(c, width);
  }

  @override
  int computeMaxIntrinsicWidth(int height, RenderLayoutContext context) {
    final c = context.child;
    return c == null ? 0 : context.maxIntrinsicWidth(c, height);
  }

  @override
  int computeMinIntrinsicWidth(int height, RenderLayoutContext context) {
    final c = context.child;
    return c == null ? 0 : context.minIntrinsicWidth(c, height);
  }

  @override
  SingleChildRenderElement createElement() => _FlexibleElement(this);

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

/// A [Flexible] widget that forces its child to fill the available space.
class const Expanded({super.flex, super.key, required super.child})
    extends Flexible {
  this : super(fit: FlexFit.tight);
}

/// An empty flexible space used inside a [Row], [Column], or [Flex].
class const Spacer({
  /// Flex factor controlling how much space this spacer takes.
  final int flex = 1,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Expanded(flex: flex, child: const SizedBox.shrink());
}

/// Lays out [children] in a 1D array along [direction].
class const Flex({
  /// How children are aligned along the cross axis.
  final CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.center,

  /// The primary layout direction.
  required final Axis direction,

  super.key,

  /// How children are aligned along the main axis.
  final MainAxisAlignment mainAxisAlignment = MainAxisAlignment.start,

  /// How much main-axis space this widget should occupy.
  final MainAxisSize mainAxisSize = MainAxisSize.max,

  /// Fixed gap in cells inserted between adjacent children.
  final int spacing = 0,

  super.children,
}) extends MultiChildRenderWidget {
  @override
  int computeIntrinsicHeight(int width, RenderLayoutContext context) {
    if (direction == Axis.vertical) {
      var total = 0;
      for (final c in context.children) {
        total += context.intrinsicHeight(c, width);
      }
      if (context.children.length > 1) {
        total += spacing * (context.children.length - 1);
      }
      return total;
    }
    var maxH = 0;
    for (final c in context.children) {
      final h = context.intrinsicHeight(c, width);
      if (h > maxH) {
        maxH = h;
      }
    }
    return maxH;
  }

  @override
  int computeMaxIntrinsicWidth(int height, RenderLayoutContext context) {
    if (direction == Axis.horizontal) {
      var total = 0;
      for (final c in context.children) {
        total += context.maxIntrinsicWidth(c, height);
      }
      if (context.children.length > 1) {
        total += spacing * (context.children.length - 1);
      }
      return total;
    }
    var maxW = 0;
    for (final c in context.children) {
      final w = context.maxIntrinsicWidth(c, height);
      if (w > maxW) {
        maxW = w;
      }
    }
    return maxW;
  }

  @override
  int computeMinIntrinsicWidth(int height, RenderLayoutContext context) {
    if (direction == Axis.horizontal) {
      var total = 0;
      for (final c in context.children) {
        total += context.minIntrinsicWidth(c, height);
      }
      if (context.children.length > 1) {
        total += spacing * (context.children.length - 1);
      }
      return total;
    }
    var maxW = 0;
    for (final c in context.children) {
      final w = context.minIntrinsicWidth(c, height);
      if (w > maxW) {
        maxW = w;
      }
    }
    return maxW;
  }

  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) {
    final children = context.children;
    final hasBoundedMain = direction == Axis.horizontal
        ? constraints.hasBoundedWidth
        : constraints.hasBoundedHeight;
    final maxMain = direction == Axis.horizontal
        ? constraints.maxWidth
        : constraints.maxHeight;
    final maxCross = direction == Axis.horizontal
        ? constraints.maxHeight
        : constraints.maxWidth;
    final totalSpacing = children.length > 1
        ? spacing * (children.length - 1)
        : 0;

    var allocatedMain = 0;
    var totalFlex = 0;
    var crossSize = 0;

    // Pass 1: lay out non-flex children.
    for (final child in children) {
      final pd = _ensureParentData(child);
      if (pd.flex > 0) {
        totalFlex += pd.flex;
        continue;
      }
      final childConstraints = _childConstraints(
        maxCross: maxCross,
        maxMain: infinity,
        minMain: 0,
      );
      final childSize = context.layoutChild(child, childConstraints);
      allocatedMain += _mainExtent(childSize);
      crossSize = math.max(crossSize, _crossExtent(childSize));
    }

    // Pass 2: distribute remaining main space among flex children.
    if (totalFlex > 0) {
      final availableMain = hasBoundedMain
          ? math.max(0, maxMain - totalSpacing - allocatedMain)
          : 0;
      var remainder = hasBoundedMain ? availableMain % totalFlex : 0;

      for (final child in children) {
        final pd = _ensureParentData(child);
        if (pd.flex <= 0) {
          continue;
        }
        var share = hasBoundedMain ? (availableMain * pd.flex) ~/ totalFlex : 0;
        if (remainder > 0) {
          final extra = math.min(remainder, pd.flex);
          share += extra;
          remainder -= extra;
        }
        final childConstraints = _childConstraints(
          maxCross: maxCross,
          maxMain: hasBoundedMain ? share : infinity,
          minMain: pd.fit == FlexFit.tight && hasBoundedMain ? share : 0,
        );
        final childSize = context.layoutChild(child, childConstraints);
        allocatedMain += _mainExtent(childSize);
        crossSize = math.max(crossSize, _crossExtent(childSize));
      }
    }

    final idealMain = allocatedMain + totalSpacing;
    final actualMain = (mainAxisSize == MainAxisSize.max && hasBoundedMain)
        ? constraints.constrain(_toSize(cross: crossSize, main: maxMain))
        : constraints.constrain(_toSize(cross: crossSize, main: idealMain));

    final resolvedMain = _mainExtent(actualMain);
    final resolvedCross = _crossExtent(actualMain);
    final freeSpace = math.max(0, resolvedMain - idealMain);

    final (leadingSpace, betweenSpace) = _distributeMainSpace(
      childCount: children.length,
      freeSpace: freeSpace,
    );

    var cursor = leadingSpace;
    for (var i = 0; i < children.length; i++) {
      final child = children[i];
      final pd = _ensureParentData(child);
      final cMain = _mainExtent(child.size);
      final cCross = _crossExtent(child.size);
      final crossOffset = switch (crossAxisAlignment) {
        CrossAxisAlignment.start || CrossAxisAlignment.stretch => 0,
        CrossAxisAlignment.end => math.max(0, resolvedCross - cCross),
        CrossAxisAlignment.center => math.max(0, (resolvedCross - cCross) ~/ 2),
      };
      pd.offset = direction == Axis.horizontal
          ? Offset(cursor, crossOffset)
          : Offset(crossOffset, cursor);
      cursor += cMain + spacing + betweenSpace;
    }

    return actualMain;
  }

  @override
  void paint(PaintContext context) {
    for (final child in context.children) {
      final pd = _ensureParentData(child);
      context.paintChild(child, pd.offset);
    }
  }

  BoxConstraints _childConstraints({
    required int maxCross,
    required int maxMain,
    required int minMain,
  }) {
    final minCross =
        crossAxisAlignment == CrossAxisAlignment.stretch && maxCross < infinity
        ? maxCross
        : 0;
    if (direction == Axis.horizontal) {
      return BoxConstraints(
        maxHeight: maxCross,
        maxWidth: maxMain,
        minHeight: minCross,
        minWidth: minMain,
      );
    }
    return BoxConstraints(
      maxHeight: maxMain,
      maxWidth: maxCross,
      minHeight: minMain,
      minWidth: minCross,
    );
  }

  int _crossExtent(Size size) =>
      direction == Axis.horizontal ? size.height : size.width;

  (int leading, int between) _distributeMainSpace({
    required int childCount,
    required int freeSpace,
  }) {
    if (childCount == 0 || freeSpace <= 0) {
      return (0, 0);
    }
    return switch (mainAxisAlignment) {
      MainAxisAlignment.start => (0, 0),
      MainAxisAlignment.end => (freeSpace, 0),
      MainAxisAlignment.center => (freeSpace ~/ 2, 0),
      MainAxisAlignment.spaceBetween =>
        childCount > 1 ? (0, freeSpace ~/ (childCount - 1)) : (0, 0),
      MainAxisAlignment.spaceAround => () {
        final unit = freeSpace ~/ childCount;
        return (unit ~/ 2, unit);
      }(),
      MainAxisAlignment.spaceEvenly => () {
        final unit = freeSpace ~/ (childCount + 1);
        return (unit, unit);
      }(),
    };
  }

  FlexParentData _ensureParentData(Element child) {
    final existing = child.parentData;
    if (existing is FlexParentData) {
      return existing;
    }
    Element? cur = child;
    while (cur is ComponentElement) {
      cur = cur.child;
      if (cur != null && cur.parentData is FlexParentData) {
        final found = cur.parentData! as FlexParentData;
        final copy = FlexParentData(fit: found.fit, flex: found.flex);
        child.parentData = copy;
        return copy;
      }
    }
    final created = FlexParentData();
    child.parentData = created;
    return created;
  }

  int _mainExtent(Size size) =>
      direction == Axis.horizontal ? size.width : size.height;

  Size _toSize({required int cross, required int main}) =>
      direction == Axis.horizontal ? Size(main, cross) : Size(cross, main);
}

/// Lays out [children] horizontally.
class const Row({
  super.crossAxisAlignment,
  super.key,
  super.mainAxisAlignment,
  super.mainAxisSize,
  super.spacing,
  super.children,
}) extends Flex {
  this : super(direction: Axis.horizontal);
}

/// Lays out [children] vertically.
class const Column({
  super.crossAxisAlignment,
  super.key,
  super.mainAxisAlignment,
  super.mainAxisSize,
  super.spacing,
  super.children,
}) extends Flex {
  this : super(direction: Axis.vertical);
}

class _FlexibleElement(Flexible super.widget) extends SingleChildRenderElement {
  @override
  Flexible get widget => super.widget as Flexible;

  @override
  void mount(Element? parent, Object? slot) {
    parentData = FlexParentData(fit: widget.fit, flex: widget.flex);
    super.mount(parent, slot);
  }

  @override
  void update(Flexible newWidget) {
    parentData = FlexParentData(fit: newWidget.fit, flex: newWidget.flex);
    super.update(newWidget);
  }
}
