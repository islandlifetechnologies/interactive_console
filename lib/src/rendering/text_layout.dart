import 'package:characters/characters.dart';

import 'ansi.dart';
import 'char_width.dart';

/// Horizontal text alignment within a fixed-width box.
enum TextAlignment {
  /// Aligns text to the start (left) edge.
  leading,

  /// Centers text horizontally.
  center,

  /// Aligns text to the end (right) edge.
  trailing,
}

/// How overflowing text should be handled.
enum TextOverflow {
  /// Cuts off text at the boundary without an indicator.
  clip,

  /// Truncates overflowing text with a single `…` character.
  ellipsis,
}

/// Pads [text] with spaces to [width] cells according to [alignment].
///
/// If [text] is already at least [width] cells wide, it is returned unchanged.
String alignText(
  String text,
  int width, {
  TextAlignment alignment = TextAlignment.leading,
}) {
  if (width <= 0) {
    return '';
  }
  final w = displayWidth(text);
  if (w >= width) {
    return text;
  }
  final gap = width - w;
  return switch (alignment) {
    TextAlignment.leading => '$text${' ' * gap}',
    TextAlignment.trailing => '${' ' * gap}$text',
    TextAlignment.center => () {
      final left = gap ~/ 2;
      final right = gap - left;
      return '${' ' * left}$text${' ' * right}';
    }(),
  };
}

/// Lays out [text] into lines constrained by [maxWidth] and [maxHeight].
///
/// Splits on explicit `\n` newlines, wraps lines when [softWrap] is `true`,
/// applies [overflow] truncation on the last visible line if needed, and pads
/// each line according to [alignment] when [alignToWidth] is `true` and
/// [maxWidth] is provided.
List<String> layoutTextLines(
  String text, {
  bool alignToWidth = false,
  TextAlignment alignment = TextAlignment.leading,
  int? maxHeight,
  int? maxWidth,
  TextOverflow overflow = TextOverflow.ellipsis,
  bool softWrap = true,
}) {
  if (maxHeight != null && maxHeight <= 0) {
    return const [];
  }
  if (maxWidth != null && maxWidth <= 0) {
    return const [];
  }

  final rawParagraphs = stripAnsi(text).split('\n');
  final wrapped = <String>[];

  for (final para in rawParagraphs) {
    if (maxWidth == null || !softWrap) {
      wrapped.add(para);
    } else {
      wrapped.addAll(_wrapParagraph(para, maxWidth));
    }
  }

  var truncated = false;
  List<String> visible;
  if (maxHeight != null && wrapped.length > maxHeight) {
    visible = wrapped.sublist(0, maxHeight);
    truncated = true;
  } else {
    visible = wrapped;
  }

  final result = <String>[];
  for (var i = 0; i < visible.length; i++) {
    var line = visible[i];
    final isLast = i == visible.length - 1;
    if (maxWidth != null) {
      if (isLast && truncated && overflow == TextOverflow.ellipsis) {
        if (displayWidth(line) >= maxWidth) {
          line = truncateText(line, maxWidth, overflow: TextOverflow.ellipsis);
        } else {
          line = truncateText(
            '$line…',
            maxWidth,
            overflow: TextOverflow.ellipsis,
          );
          if (!line.endsWith('…') && maxWidth >= 1) {
            line =
                '${truncateText(line, maxWidth - 1, overflow: TextOverflow.clip)}…';
          }
        }
      } else if (displayWidth(line) > maxWidth) {
        line = truncateText(line, maxWidth, overflow: overflow);
      }
      if (alignToWidth) {
        line = alignText(line, maxWidth, alignment: alignment);
      }
    }
    result.add(line);
  }
  return result;
}

/// Truncates [text] so its display width is at most [maxWidth] cells.
String truncateText(
  String text,
  int maxWidth, {
  TextOverflow overflow = TextOverflow.ellipsis,
}) {
  if (maxWidth <= 0) {
    return '';
  }
  final plain = stripAnsi(text);
  if (displayWidth(plain) <= maxWidth) {
    return plain;
  }
  if (overflow == TextOverflow.ellipsis) {
    if (maxWidth == 1) {
      return '…';
    }
    final budget = maxWidth - 1;
    final buf = StringBuffer();
    var used = 0;
    for (final g in plain.characters) {
      final w = graphemeWidth(g);
      if (used + w > budget) {
        break;
      }
      buf.write(g);
      used += w;
    }
    buf.write('…');
    return buf.toString();
  }
  final buf = StringBuffer();
  var used = 0;
  for (final g in plain.characters) {
    final w = graphemeWidth(g);
    if (used + w > maxWidth) {
      break;
    }
    buf.write(g);
    used += w;
  }
  return buf.toString();
}

List<String> _wrapParagraph(String paragraph, int maxWidth) {
  if (paragraph.isEmpty) {
    return [''];
  }
  if (displayWidth(paragraph) <= maxWidth) {
    return [paragraph];
  }

  final lines = <String>[];
  final current = StringBuffer();
  var currentWidth = 0;

  // Split into alternating word and whitespace tokens.
  final tokens = RegExp(r'\S+|\s+')
      .allMatches(paragraph)
      .map((m) => m.group(0)!);
  for (final token in tokens) {
    final tokenWidth = displayWidth(token);
    final isSpace = token.trim().isEmpty;

    if (currentWidth == 0 && isSpace) {
      continue;
    }

    if (currentWidth + tokenWidth <= maxWidth) {
      current.write(token);
      currentWidth += tokenWidth;
      continue;
    }

    if (isSpace) {
      lines.add(current.toString());
      current.clear();
      currentWidth = 0;
      continue;
    }

    if (currentWidth > 0) {
      lines.add(current.toString().trimRight());
      current.clear();
      currentWidth = 0;
    }

    if (tokenWidth <= maxWidth) {
      current.write(token);
      currentWidth = tokenWidth;
    } else {
      // Break a word that is wider than maxWidth across multiple lines.
      for (final g in token.characters) {
        final gw = graphemeWidth(g);
        if (currentWidth + gw > maxWidth && currentWidth > 0) {
          lines.add(current.toString());
          current.clear();
          currentWidth = 0;
        }
        current.write(g);
        currentWidth += gw;
      }
    }
  }

  if (currentWidth > 0 || lines.isEmpty) {
    lines.add(current.toString());
  }
  return lines;
}
