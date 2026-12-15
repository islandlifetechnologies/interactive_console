import 'dart:math' as math;

import 'package:characters/characters.dart';
import 'package:meta/meta.dart';

import '../foundation/geometry.dart';
import '../framework/render_widget.dart';
import '../rendering/char_width.dart';
import '../rendering/text_layout.dart';
import '../rendering/text_style.dart';

/// An immutable span of styled text within a [RichText] widget.
@immutable
class const TextSpan({
  /// Child spans rendered after [text], inheriting [style].
  final List<TextSpan> children = const [],

  /// Style applied to this span and inherited by [children].
  final TextStyle? style,

  /// Plain text contained directly in this span.
  final String? text,
}) {
  /// Flattens this span tree into a plain string without styles.
  String toPlainText() {
    final buf = StringBuffer();
    if (text != null) {
      buf.write(text);
    }
    for (final child in children) {
      buf.write(child.toPlainText());
    }
    return buf.toString();
  }

  List<_StyledRun> _flatten([TextStyle parentStyle = TextStyle.empty]) {
    final merged = parentStyle.merge(style);
    final runs = <_StyledRun>[];
    if (text != null && text!.isNotEmpty) {
      runs.add(_StyledRun(merged, text!));
    }
    for (final child in children) {
      runs.addAll(child._flatten(merged));
    }
    return runs;
  }
}

/// Displays a tree of [TextSpan]s with mixed styles.
class const RichText({
  /// How lines are aligned horizontally within the resolved width.
  final TextAlignment alignment = TextAlignment.leading,

  super.key,

  /// Maximum number of lines to render.
  final int? maxHeight,

  /// Maximum width in columns before wrapping or truncating.
  final int? maxWidth,

  /// How overflowing text is handled.
  final TextOverflow overflow = TextOverflow.ellipsis,

  /// Whether lines wrap at soft break opportunities.
  final bool softWrap = true,

  /// The root [TextSpan] to display.
  required final TextSpan text,
}) extends RenderWidget {
  static int _lineWidth(List<_StyledRun> line) {
    var w = 0;
    for (final run in line) {
      w += displayWidth(run.text);
    }
    return w;
  }

  static List<_StyledRun> _truncateStyledLine(
    List<_StyledRun> line,
    int maxWidth, {
    required bool addEllipsis,
  }) {
    if (maxWidth <= 0) {
      return const [];
    }
    final budget = addEllipsis ? math.max(0, maxWidth - 1) : maxWidth;
    final out = <_StyledRun>[];
    var used = 0;
    TextStyle? lastStyle;

    for (final run in line) {
      lastStyle = run.style;
      final buf = StringBuffer();
      for (final g in run.text.characters) {
        final gw = graphemeWidth(g);
        if (used + gw > budget) {
          if (buf.isNotEmpty) {
            out.add(_StyledRun(run.style, buf.toString()));
          }
          if (addEllipsis && maxWidth >= 1) {
            out.add(_StyledRun(lastStyle, '…'));
          }
          return out;
        }
        buf.write(g);
        used += gw;
      }
      if (buf.isNotEmpty) {
        out.add(_StyledRun(run.style, buf.toString()));
      }
    }

    if (addEllipsis && maxWidth >= 1) {
      out.add(_StyledRun(lastStyle ?? TextStyle.empty, '…'));
    }
    return out;
  }

  static List<List<_StyledRun>> _wrapStyledLine(
    List<_StyledRun> line,
    int maxWidth,
  ) {
    if (line.isEmpty) {
      return const [<_StyledRun>[]];
    }
    final out = <List<_StyledRun>>[<_StyledRun>[]];
    var col = 0;

    for (final run in line) {
      for (final g in run.text.characters) {
        final gw = graphemeWidth(g);
        if (col + gw > maxWidth && col > 0) {
          out.add(<_StyledRun>[]);
          col = 0;
          if (g == ' ') {
            continue;
          }
        }
        final currentLine = out.last;
        if (currentLine.isNotEmpty && currentLine.last.style == run.style) {
          final prev = currentLine.removeLast();
          currentLine.add(_StyledRun(run.style, '${prev.text}$g'));
        } else {
          currentLine.add(_StyledRun(run.style, g));
        }
        col += gw;
      }
    }
    return out;
  }

  @override
  int computeIntrinsicHeight(int width, RenderLayoutContext context) {
    final effectiveW = _resolveMaxWidth(width);
    return _layoutLines(maxHeight: maxHeight, maxWidth: effectiveW).length;
  }

  @override
  int computeMaxIntrinsicWidth(int height, RenderLayoutContext context) {
    var widest = 0;
    for (final line in text.toPlainText().split('\n')) {
      final w = displayWidth(line);
      if (w > widest) {
        widest = w;
      }
    }
    return maxWidth != null ? math.min(widest, maxWidth!) : widest;
  }

  @override
  int computeMinIntrinsicWidth(int height, RenderLayoutContext context) {
    final plain = text.toPlainText();
    if (plain.isEmpty) {
      return 0;
    }
    var widestWord = 0;
    for (final match in RegExp(r'\S+').allMatches(plain)) {
      final w = displayWidth(match.group(0)!);
      if (w > widestWord) {
        widestWord = w;
      }
    }
    return maxWidth != null ? math.min(widestWord, maxWidth!) : widestWord;
  }

  @override
  Size layout(BoxConstraints constraints, RenderLayoutContext context) {
    final effectiveW = _resolveMaxWidth(
      constraints.hasBoundedWidth ? constraints.maxWidth : null,
    );
    final effectiveH = _resolveMaxHeight(
      constraints.hasBoundedHeight ? constraints.maxHeight : null,
    );
    final lines = _layoutLines(maxHeight: effectiveH, maxWidth: effectiveW);
    var widest = 0;
    for (final line in lines) {
      final w = _lineWidth(line);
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
    final lines = _layoutLines(
      maxHeight: _resolveMaxHeight(size.height),
      maxWidth: _resolveMaxWidth(size.width),
    );
    for (var y = 0; y < lines.length && y < size.height; y++) {
      final line = lines[y];
      final lineW = _lineWidth(line);
      var x = switch (alignment) {
        TextAlignment.leading => 0,
        TextAlignment.trailing => math.max(0, size.width - lineW),
        TextAlignment.center => math.max(0, (size.width - lineW) ~/ 2),
      };
      for (final run in line) {
        context.canvas.drawText(
          offset: Offset(x, y),
          style: run.style,
          text: run.text,
        );
        x += displayWidth(run.text);
      }
    }
  }

  @override
  String toString() => 'RichText("${text.toPlainText()}")';

  List<List<_StyledRun>> _layoutLines({int? maxHeight, int? maxWidth}) {
    final runs = text._flatten();
    if (maxHeight != null && maxHeight <= 0) {
      return const [];
    }
    if (maxWidth != null && maxWidth <= 0) {
      return const [];
    }

    // Split runs on explicit '\n' into logical lines.
    final lines = <List<_StyledRun>>[<_StyledRun>[]];
    for (final run in runs) {
      final parts = run.text.split('\n');
      for (var i = 0; i < parts.length; i++) {
        if (i > 0) {
          lines.add(<_StyledRun>[]);
        }
        if (parts[i].isNotEmpty) {
          lines.last.add(_StyledRun(run.style, parts[i]));
        }
      }
    }

    final wrapped = <List<_StyledRun>>[];
    for (final line in lines) {
      if (maxWidth == null || !softWrap) {
        wrapped.add(line);
      } else {
        wrapped.addAll(_wrapStyledLine(line, maxWidth));
      }
    }

    final capped = (maxHeight != null && wrapped.length > maxHeight)
        ? wrapped.sublist(0, maxHeight)
        : wrapped;
    final truncatedByHeight = maxHeight != null && wrapped.length > maxHeight;

    if (maxWidth == null) {
      return capped;
    }

    final result = <List<_StyledRun>>[];
    for (var i = 0; i < capped.length; i++) {
      var line = capped[i];
      final isLast = i == capped.length - 1;
      if (isLast && truncatedByHeight && overflow == TextOverflow.ellipsis) {
        line = _truncateStyledLine(line, maxWidth, addEllipsis: true);
      } else if (_lineWidth(line) > maxWidth) {
        line = _truncateStyledLine(
          line,
          maxWidth,
          addEllipsis: overflow == TextOverflow.ellipsis,
        );
      }
      result.add(line);
    }
    return result;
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

class const _StyledRun(final TextStyle style, final String text) {}
