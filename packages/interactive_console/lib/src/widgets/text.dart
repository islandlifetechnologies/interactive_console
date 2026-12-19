import 'dart:math' as math;

import '../foundation/geometry.dart';
import '../framework/build_context.dart';
import '../framework/inherited_widget.dart';
import '../framework/render_widget.dart';
import '../framework/widget.dart';
import '../rendering/char_width.dart';
import '../rendering/color.dart';
import '../rendering/text_layout.dart';
import '../rendering/text_style.dart';

/// Propagates a default [TextStyle] to descendant [Text] widgets.
class const DefaultTextStyle({
  super.key,

  /// The style inherited by descendant [Text] widgets.
  required final TextStyle style,

  required super.child,
}) extends InheritedWidget {
  /// Returns the nearest [DefaultTextStyle.style], or `null` if none exists.
  static TextStyle? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DefaultTextStyle>()?.style;

  @override
  bool updateShouldNotify(DefaultTextStyle oldWidget) =>
      style != oldWidget.style;
}

/// Displays a string of text with optional styling, alignment, wrapping, and
/// overflow truncation.
class const Text(
  /// The text string to display.
  final String data, {

  /// How lines are aligned horizontally within the resolved width.
  final TextAlignment alignment = TextAlignment.leading,

  /// Optional background color (overrides [style.background]).
  final Color? background,

  /// Optional foreground color (overrides [style.foreground]).
  final Color? foreground,

  super.key,

  /// Maximum number of lines to render.
  final int? maxHeight,

  /// Maximum width in columns before wrapping or truncating.
  final int? maxWidth,

  /// How text overflowing [maxWidth] or [maxHeight] is handled.
  final TextOverflow overflow = TextOverflow.ellipsis,

  /// Whether lines should wrap at soft break opportunities.
  final bool softWrap = true,

  /// Base style for the text.
  final TextStyle? style,
}) extends StatelessWidget {
  @override
  String toString() => 'Text("$data")';

  @override
  Widget build(BuildContext context) {
    final inherited = DefaultTextStyle.maybeOf(context) ?? TextStyle.empty;
    final effectiveStyle = inherited
        .merge(style)
        .copyWith(background: background, foreground: foreground);
    return _RenderText(
      data,
      alignment: alignment,
      maxHeight: maxHeight,
      maxWidth: maxWidth,
      overflow: overflow,
      softWrap: softWrap,
      style: effectiveStyle,
    );
  }
}

class const _RenderText(
  final String data, {
  required final TextAlignment alignment,
  final int? maxHeight,
  final int? maxWidth,
  required final TextOverflow overflow,
  required final bool softWrap,
  required final TextStyle style,
}) extends RenderWidget {
  TextStyle get _effectiveStyle => style;

  @override
  int computeIntrinsicHeight(int width, RenderLayoutContext context) {
    final effectiveWidth = _resolveMaxWidth(width);
    return layoutTextLines(
      data,
      maxHeight: maxHeight,
      maxWidth: effectiveWidth,
      overflow: overflow,
      softWrap: softWrap,
    ).length;
  }

  @override
  int computeMaxIntrinsicWidth(int height, RenderLayoutContext context) {
    var widest = 0;
    for (final line in data.split('\n')) {
      final w = displayWidth(line);
      if (w > widest) {
        widest = w;
      }
    }
    final cap = maxWidth;
    return cap != null ? math.min(widest, cap) : widest;
  }

  @override
  int computeMinIntrinsicWidth(int height, RenderLayoutContext context) {
    if (data.isEmpty) {
      return 0;
    }
    var widestWord = 0;
    for (final match in RegExp(r'\S+').allMatches(data)) {
      final w = displayWidth(match.group(0)!);
      if (w > widestWord) {
        widestWord = w;
      }
    }
    final cap = maxWidth;
    if (cap != null) {
      return math.min(widestWord, cap);
    }
    return widestWord;
  }

  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) {
    final effectiveMaxW = _resolveMaxWidth(
      constraints.hasBoundedWidth ? constraints.maxWidth : null,
    );
    final effectiveMaxH = _resolveMaxHeight(
      constraints.hasBoundedHeight ? constraints.maxHeight : null,
    );
    final lines = layoutTextLines(
      data,
      maxHeight: effectiveMaxH,
      maxWidth: effectiveMaxW,
      overflow: overflow,
      softWrap: softWrap,
    );

    var widest = 0;
    for (final line in lines) {
      final w = displayWidth(line);
      if (w > widest) {
        widest = w;
      }
    }

    final desiredWidth =
        (alignment != TextAlignment.leading && maxWidth != null)
        ? maxWidth!
        : widest;
    return constraints.constrain(Size(desiredWidth, lines.length));
  }

  @override
  void paint(PaintContext context) {
    final size = context.element.size;
    if (size.isEmpty) {
      return;
    }

    final effectiveStyle = _effectiveStyle;
    if (effectiveStyle.background != null) {
      context.canvas.fill(
        rect: Rect.fromLTWH(
          height: size.height,
          left: 0,
          top: 0,
          width: size.width,
        ),
        style: effectiveStyle,
      );
    }

    final lines = layoutTextLines(
      data,
      maxHeight: _resolveMaxHeight(size.height),
      maxWidth: _resolveMaxWidth(size.width),
      overflow: overflow,
      softWrap: softWrap,
    );

    for (var y = 0; y < lines.length && y < size.height; y++) {
      final line = lines[y];
      final lineW = displayWidth(line);
      final xOffset = switch (alignment) {
        TextAlignment.leading => 0,
        TextAlignment.trailing => math.max(0, size.width - lineW),
        TextAlignment.center => math.max(0, (size.width - lineW) ~/ 2),
      };
      context.canvas.drawText(
        offset: Offset(xOffset, y),
        style: effectiveStyle,
        text: line,
      );
    }
  }

  int? _resolveMaxHeight(int? constraintMax) {
    if (maxHeight != null && constraintMax != null) {
      return math.min(maxHeight!, constraintMax);
    }
    return maxHeight ?? constraintMax;
  }

  int? _resolveMaxWidth(int? constraintMax) {
    if (maxWidth != null && constraintMax != null) {
      return math.min(maxWidth!, constraintMax);
    }
    return maxWidth ?? constraintMax;
  }
}
