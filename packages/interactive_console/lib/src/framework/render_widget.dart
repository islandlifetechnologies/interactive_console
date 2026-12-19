import 'package:meta/meta.dart';

import '../foundation/geometry.dart';
import '../rendering/canvas.dart';
import '../terminal/capabilities.dart';
import 'build_context.dart';
import 'element.dart';
import 'widget.dart';

/// Context passed to [RenderWidget.layout] for laying out children and querying
/// intrinsics.
class const RenderLayoutContext({
  /// Capabilities of the active terminal.
  required final TerminalCapabilities capabilities,

  /// The [RenderElement] being laid out.
  required final RenderElement element,

  /// Full terminal dimensions.
  required final Size terminalSize,
}) {
  /// The single child element, if [element] is a [SingleChildRenderElement].
  Element? get child => element is SingleChildRenderElement
      ? (element as SingleChildRenderElement).child
      : null;

  /// The child elements, if [element] is a [MultiChildRenderElement].
  List<Element> get children => element is MultiChildRenderElement
      ? (element as MultiChildRenderElement).children
      : const [];

  /// Returns the intrinsic height of [target] for the given [width].
  int intrinsicHeight(Element target, int width) =>
      target.computeIntrinsicHeight(width, this);

  /// Lays out [target] with [constraints] and returns its resolved [Size].
  Size layoutChild(Element target, BoxConstraints constraints) =>
      target.performLayout(constraints, this);

  /// Returns the maximum intrinsic width of [target] for the given [height].
  int maxIntrinsicWidth(Element target, int height) =>
      target.computeMaxIntrinsicWidth(height, this);

  /// Returns the minimum intrinsic width of [target] for the given [height].
  int minIntrinsicWidth(Element target, int height) =>
      target.computeMinIntrinsicWidth(height, this);
}

/// Context passed to [RenderWidget.paint] for drawing onto [canvas] and
/// painting children.
class const PaintContext({
  /// The clipped, translated drawing surface for this widget.
  required final Canvas canvas,

  /// The [RenderElement] being painted.
  required final RenderElement element,
}) {
  /// The single child element, if [element] is a [SingleChildRenderElement].
  Element? get child => element is SingleChildRenderElement
      ? (element as SingleChildRenderElement).child
      : null;

  /// The child elements, if [element] is a [MultiChildRenderElement].
  List<Element> get children => element is MultiChildRenderElement
      ? (element as MultiChildRenderElement).children
      : const [];

  /// Paints [target] translated by [offset] and optionally clipped to [bounds].
  void paintChild(Element target, Offset offset, {Rect? bounds}) {
    final childCanvas = canvas.translated(offset, bounds: bounds);
    target.performPaint(childCanvas);
  }
}

/// Base class for leaf and layout widgets that directly measure and paint to
/// a [Canvas].
abstract class const RenderWidget({super.key}) extends Widget {
  /// Computes the intrinsic height of this widget for the given [width].
  @protected
  int computeIntrinsicHeight(int width, RenderLayoutContext context) => 0;

  /// Computes the maximum intrinsic width of this widget for the given [height].
  @protected
  int computeMaxIntrinsicWidth(int height, RenderLayoutContext context) => 0;

  /// Computes the minimum intrinsic width of this widget for the given [height].
  @protected
  int computeMinIntrinsicWidth(int height, RenderLayoutContext context) => 0;

  @override
  RenderElement createElement() => RenderElement(this);

  /// Computes this widget's [Size] given [constraints] and lays out children.
  @protected
  Size layout(BoxConstraints constraints, RenderLayoutContext context);

  /// Paints this widget and its children onto [context.canvas].
  @protected
  void paint(PaintContext context);

  @override
  Widget build(BuildContext context) => this;
}

/// A [RenderWidget] with an optional single [child].
abstract class const SingleChildRenderWidget({
  super.key,

  /// The child below this widget in the tree.
  final Widget? child,
}) extends RenderWidget {
  @override
  SingleChildRenderElement createElement() => SingleChildRenderElement(this);
}

/// A [RenderWidget] with an ordered list of [children].
abstract class const MultiChildRenderWidget({
  super.key,

  /// The child widgets laid out by this widget.
  final List<Widget> children = const [],
}) extends RenderWidget {
  @override
  MultiChildRenderElement createElement() => MultiChildRenderElement(this);
}

/// [Element] for a leaf [RenderWidget].
class RenderElement(RenderWidget super.widget) extends Element {
  @override
  RenderWidget get widget => super.widget as RenderWidget;

  @override
  int computeIntrinsicHeight(int width, RenderLayoutContext context) =>
      // ignore: invalid_use_of_protected_member
      widget.computeIntrinsicHeight(width, context);

  @override
  int computeMaxIntrinsicWidth(int height, RenderLayoutContext context) =>
      // ignore: invalid_use_of_protected_member
      widget.computeMaxIntrinsicWidth(height, context);

  @override
  int computeMinIntrinsicWidth(int height, RenderLayoutContext context) =>
      // ignore: invalid_use_of_protected_member
      widget.computeMinIntrinsicWidth(height, context);

  @override
  Size performLayout(BoxConstraints constraints, RenderLayoutContext context) {
    updateBuildEnvironment(
      capabilities: context.capabilities,
      constraints: constraints,
      terminalSize: context.terminalSize,
    );
    final childCtx = RenderLayoutContext(
      capabilities: context.capabilities,
      element: this,
      terminalSize: context.terminalSize,
    );
    // ignore: invalid_use_of_protected_member
    final resolved = constraints.constrain(
      widget.layout(constraints, childCtx),
    );
    updateLayoutSize(resolved);
    return resolved;
  }

  @override
  void performPaint(Canvas canvas) {
    updatePaintOffset(canvas.origin);
    // ignore: invalid_use_of_protected_member
    widget.paint(PaintContext(canvas: canvas, element: this));
  }

  @override
  void performRebuild() {
    clearDirty();
  }
}

/// [Element] for a [SingleChildRenderWidget].
class SingleChildRenderElement(SingleChildRenderWidget super.widget)
    extends RenderElement {
  Element? _child;

  /// The current child element, if any.
  Element? get child => _child;

  @override
  SingleChildRenderWidget get widget => super.widget as SingleChildRenderWidget;

  @override
  void mount(Element? parent, Object? slot) {
    super.mount(parent, slot);
    _child = updateChild(child: _child, newWidget: widget.child, slot: null);
  }

  @override
  void update(SingleChildRenderWidget newWidget) {
    super.update(newWidget);
    _child = updateChild(child: _child, newWidget: newWidget.child, slot: null);
  }

  @override
  void visitChildren(void Function(Element child) visitor) {
    final c = _child;
    if (c != null) {
      visitor(c);
    }
  }
}

/// [Element] for a [MultiChildRenderWidget].
class MultiChildRenderElement(MultiChildRenderWidget super.widget)
    extends RenderElement {
  var _children = <Element>[];

  /// The current list of child elements.
  List<Element> get children => _children;

  @override
  MultiChildRenderWidget get widget => super.widget as MultiChildRenderWidget;

  @override
  void mount(Element? parent, Object? slot) {
    super.mount(parent, slot);
    _children = updateChildren(_children, widget.children);
  }

  @override
  void update(MultiChildRenderWidget newWidget) {
    super.update(newWidget);
    _children = updateChildren(_children, newWidget.children);
  }

  @override
  void visitChildren(void Function(Element child) visitor) {
    for (final c in _children) {
      visitor(c);
    }
  }
}
