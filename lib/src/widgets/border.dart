import 'dart:math' as math;

import '../foundation/geometry.dart';
import '../framework/render_widget.dart';
import '../rendering/border_style.dart';
import '../rendering/char_width.dart';
import '../rendering/color.dart';
import '../rendering/text_layout.dart';
import '../rendering/text_style.dart';

/// Draws a box border around its [child] with optional [padding] and [title].
class const Border({
  /// The border line style.
  final BorderStyle borderStyle = BorderStyle.single,

  /// Border foreground color (overrides [style.foreground]).
  final Color? color,

  super.key,

  /// Optional inner padding between the border and [child].
  final EdgeInsets padding = EdgeInsets.zero,

  /// Style applied to the border characters.
  final TextStyle? style,

  /// Optional title drawn on the top border line.
  final String? title,

  /// Style applied to [title] (defaults to [style]).
  final TextStyle? titleStyle,

  super.child,
}) extends SingleChildRenderWidget {
  EdgeInsets get _totalInsets => borderStyle == BorderStyle.none
      ? padding
      : padding + const EdgeInsets.all(1);

  @override
  int computeIntrinsicHeight(int width, RenderLayoutContext context) {
    final insets = _totalInsets;
    final child = context.child;
    if (child == null) {
      return insets.vertical;
    }
    final innerW = math.max(0, width - insets.horizontal);
    return context.intrinsicHeight(child, innerW) + insets.vertical;
  }

  @override
  int computeMaxIntrinsicWidth(int height, RenderLayoutContext context) {
    final insets = _totalInsets;
    final child = context.child;
    final childW = child == null
        ? 0
        : context.maxIntrinsicWidth(
            child,
            math.max(0, height - insets.vertical),
          );
    final titleW = title != null && borderStyle != BorderStyle.none
        ? displayWidth(title!) + 4
        : 0;
    return math.max(childW + insets.horizontal, titleW);
  }

  @override
  int computeMinIntrinsicWidth(int height, RenderLayoutContext context) {
    final insets = _totalInsets;
    final child = context.child;
    if (child == null) {
      return insets.horizontal;
    }
    final innerH = math.max(0, height - insets.vertical);
    return context.minIntrinsicWidth(child, innerH) + insets.horizontal;
  }

  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) {
    final insets = _totalInsets;
    final child = context.child;
    if (child == null) {
      return constraints.constrain(insets.collapsedSize);
    }
    final inner = constraints.deflate(insets);
    final childSize = context.layoutChild(child, inner);
    final titleMinW =
        (title != null && title!.isNotEmpty && borderStyle != BorderStyle.none)
        ? displayWidth(title!) + 6
        : 0;
    return constraints.constrain(
      Size(
        math.max(childSize.width + insets.horizontal, titleMinW),
        childSize.height + insets.vertical,
      ),
    );
  }

  @override
  void paint(PaintContext context) {
    final size = context.element.size;
    final insets = _totalInsets;
    final effectiveStyle = (style ?? TextStyle.empty).copyWith(
      foreground: color,
    );

    final effectiveBorder =
        borderStyle != BorderStyle.none &&
            !context.element.capabilities.supportsUnicode
        ? BorderStyle.ascii
        : borderStyle;

    if (effectiveBorder != BorderStyle.none &&
        size.width >= 2 &&
        size.height >= 2) {
      context.canvas.drawBox(
        borderStyle: effectiveBorder,
        rect: Rect.fromLTWH(
          height: size.height,
          left: 0,
          top: 0,
          width: size.width,
        ),
        style: effectiveStyle,
      );

      final t = title;
      if (t != null && t.isNotEmpty && size.width >= 6) {
        final maxTitleW = size.width - 4;
        final clipped = truncateText(' $t ', maxTitleW);
        context.canvas.drawText(
          offset: const Offset(2, 0),
          style: titleStyle ?? effectiveStyle,
          text: clipped,
        );
      }
    }

    final child = context.child;
    if (child != null) {
      context.paintChild(child, Offset(insets.left, insets.top));
    }
  }
}
