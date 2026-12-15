import '../foundation/geometry.dart';
import '../framework/render_widget.dart';
import '../rendering/color.dart';
import '../rendering/text_style.dart';

/// A 1-row horizontal line spanning the available width.
class const Divider({
  /// Custom character to repeat (defaults to `─`, or `-` without Unicode).
  final String? char,

  /// Line color (overrides [style.foreground]).
  final Color? color,

  super.key,

  /// Style applied to the divider line.
  final TextStyle? style,
}) extends RenderWidget {
  @override
  int computeIntrinsicHeight(int width, RenderLayoutContext context) => 1;

  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) {
    final w = constraints.hasBoundedWidth ? constraints.maxWidth : 1;
    return constraints.constrain(Size(w, 1));
  }

  @override
  void paint(PaintContext context) {
    final size = context.element.size;
    if (size.isEmpty) {
      return;
    }
    final ch =
        char ?? (context.element.capabilities.supportsUnicode ? '─' : '-');
    final effectiveStyle = (style ?? TextStyle.empty).copyWith(
      foreground: color,
    );
    context.canvas.drawText(
      offset: Offset.zero,
      style: effectiveStyle,
      text: ch * size.width,
    );
  }
}

/// A 1-column vertical line spanning the available height.
class const VerticalDivider({
  /// Custom character to repeat (defaults to `│`, or `|` without Unicode).
  final String? char,

  /// Line color (overrides [style.foreground]).
  final Color? color,

  super.key,

  /// Style applied to the divider line.
  final TextStyle? style,
}) extends RenderWidget {
  @override
  int computeMaxIntrinsicWidth(int height, RenderLayoutContext context) => 1;

  @override
  int computeMinIntrinsicWidth(int height, RenderLayoutContext context) => 1;

  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) {
    final h = constraints.hasBoundedHeight ? constraints.maxHeight : 1;
    return constraints.constrain(Size(1, h));
  }

  @override
  void paint(PaintContext context) {
    final size = context.element.size;
    if (size.isEmpty) {
      return;
    }
    final ch =
        char ?? (context.element.capabilities.supportsUnicode ? '│' : '|');
    final effectiveStyle = (style ?? TextStyle.empty).copyWith(
      foreground: color,
    );
    for (var y = 0; y < size.height; y++) {
      context.canvas.drawText(
        offset: Offset(0, y),
        style: effectiveStyle,
        text: ch,
      );
    }
  }
}
