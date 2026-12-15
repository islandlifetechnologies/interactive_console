import 'package:characters/characters.dart';

import '../foundation/geometry.dart';
import 'border_style.dart';
import 'cell.dart';
import 'char_width.dart';
import 'text_style.dart';

/// A 2D grid of terminal [Cell]s representing a rendered frame.
class CellBuffer({
  /// The number of rows in this buffer.
  required final int height,

  /// The number of columns in this buffer.
  required final int width,
}) {
  this
    : assert(width >= 0 && height >= 0, 'dimensions must be non-negative'),
      _cells = List<Cell>.filled(width * height, Cell.blank);

  final List<Cell> _cells;

  /// Returns the bounds of this buffer as a [Rect] at `(0, 0)`.
  Rect get bounds =>
      Rect.fromLTWH(height: height, left: 0, top: 0, width: width);

  /// Returns the [Cell] at `([x], [y])`.
  Cell cellAt({required int x, required int y}) {
    RangeError.checkValueInInterval(x, 0, width - 1, 'x');
    RangeError.checkValueInInterval(y, 0, height - 1, 'y');
    return _cells[y * width + x];
  }

  /// Resets all cells in this buffer to a space with [style].
  void clear([TextStyle style = TextStyle.empty]) {
    final fillCell = style.isEmpty ? Cell.blank : Cell(style: style);
    _cells.fillRange(0, _cells.length, fillCell);
  }

  /// Returns a deep copy of this buffer.
  CellBuffer clone() {
    final copy = CellBuffer(height: height, width: width);
    copy._cells.setAll(0, _cells);
    return copy;
  }

  /// Writes [cell] at `([x], [y])`, ignoring out-of-bounds coordinates and
  /// cleaning up any orphaned half of a wide grapheme.
  void setCell({required Cell cell, required int x, required int y}) {
    if (x < 0 || x >= width || y < 0 || y >= height) {
      return;
    }
    final idx = y * width + x;
    final existing = _cells[idx];
    if (existing.isContinuation && x > 0) {
      _cells[idx - 1] = Cell.blank;
    } else if (!existing.isContinuation &&
        graphemeWidth(existing.grapheme) == 2 &&
        x + 1 < width &&
        _cells[idx + 1].isContinuation) {
      _cells[idx + 1] = Cell.blank;
    }
    _cells[idx] = cell;
  }

  /// Converts the buffer into plain-text lines (one per row).
  List<String> toPlainLines() {
    final lines = <String>[];
    for (var y = 0; y < height; y++) {
      final buf = StringBuffer();
      final rowStart = y * width;
      for (var x = 0; x < width; x++) {
        final cell = _cells[rowStart + x];
        if (!cell.isContinuation) {
          buf.write(cell.grapheme);
        }
      }
      lines.add(buf.toString());
    }
    return lines;
  }
}

/// A clipped, translated drawing surface backed by a [CellBuffer].
class const Canvas({
  /// The backing cell buffer.
  required final CellBuffer buffer,

  /// The clipping rectangle in buffer coordinates.
  required final Rect clipRect,

  /// The translation origin in buffer coordinates.
  final Offset origin = Offset.zero,
}) {
  /// Creates a canvas covering the entire [buffer].
  Canvas.fromBuffer(CellBuffer buffer)
    : this(buffer: buffer, clipRect: buffer.bounds);

  /// Returns a new canvas further clipped to [rect] (in local coordinates).
  Canvas clipped(Rect rect) {
    final globalRect = rect.translate(origin.dx, origin.dy);
    return Canvas(
      buffer: buffer,
      clipRect: clipRect.intersect(globalRect),
      origin: origin,
    );
  }

  /// Draws a box border around [rect] using [borderStyle] and [style].
  void drawBox({
    BorderStyle borderStyle = BorderStyle.single,
    required Rect rect,
    TextStyle style = TextStyle.empty,
  }) {
    final chars = BorderChars.of(borderStyle);
    if (chars == null || rect.width < 2 || rect.height < 2) {
      return;
    }
    final l = rect.left;
    final t = rect.top;
    final r = rect.right - 1;
    final b = rect.bottom - 1;

    _putGrapheme(grapheme: chars.topLeft, style: style, x: l, y: t);
    _putGrapheme(grapheme: chars.topRight, style: style, x: r, y: t);
    _putGrapheme(grapheme: chars.bottomLeft, style: style, x: l, y: b);
    _putGrapheme(grapheme: chars.bottomRight, style: style, x: r, y: b);

    for (var x = l + 1; x < r; x++) {
      _putGrapheme(grapheme: chars.horizontal, style: style, x: x, y: t);
      _putGrapheme(grapheme: chars.horizontal, style: style, x: x, y: b);
    }
    for (var y = t + 1; y < b; y++) {
      _putGrapheme(grapheme: chars.vertical, style: style, x: l, y: y);
      _putGrapheme(grapheme: chars.vertical, style: style, x: r, y: y);
    }
  }

  /// Draws [text] starting at local [offset] with [style].
  void drawText({
    required Offset offset,
    TextStyle style = TextStyle.empty,
    required String text,
  }) {
    var col = offset.dx;
    final row = offset.dy;
    for (final g in text.characters) {
      final w = graphemeWidth(g);
      if (w == 0) {
        continue;
      }
      if (w == 2) {
        final gx = origin.dx + col;
        final gy = origin.dy + row;
        if (_inClip(x: gx, y: gy) && _inClip(x: gx + 1, y: gy)) {
          final resolvedStyle = _resolveStyle(style: style, x: gx, y: gy);
          buffer.setCell(
            cell: Cell(grapheme: g, style: resolvedStyle),
            x: gx,
            y: gy,
          );
          buffer.setCell(
            cell: Cell.continuation(style: resolvedStyle),
            x: gx + 1,
            y: gy,
          );
        }
        col += 2;
      } else {
        _putGrapheme(grapheme: g, style: style, x: col, y: row);
        col += 1;
      }
    }
  }

  /// Fills [rect] (in local coordinates) with [grapheme] and [style].
  void fill({
    String grapheme = ' ',
    required Rect rect,
    required TextStyle style,
  }) {
    final globalRect = rect.translate(origin.dx, origin.dy);
    final clipped = clipRect.intersect(globalRect);
    if (clipped.isEmpty) {
      return;
    }
    final cell = Cell(grapheme: grapheme, style: style);
    for (var y = clipped.top; y < clipped.bottom; y++) {
      for (var x = clipped.left; x < clipped.right; x++) {
        buffer.setCell(cell: cell, x: x, y: y);
      }
    }
  }

  /// Returns a new canvas translated by [delta] and optionally clipped to [bounds].
  Canvas translated(Offset delta, {Rect? bounds}) {
    final nextOrigin = origin + delta;
    if (bounds == null) {
      return Canvas(buffer: buffer, clipRect: clipRect, origin: nextOrigin);
    }
    final globalBounds = bounds.translate(origin.dx, origin.dy);
    return Canvas(
      buffer: buffer,
      clipRect: clipRect.intersect(globalBounds),
      origin: nextOrigin,
    );
  }

  bool _inClip({required int x, required int y}) =>
      clipRect.contains(Offset(x, y));

  void _putGrapheme({
    required String grapheme,
    required TextStyle style,
    required int x,
    required int y,
  }) {
    final gx = origin.dx + x;
    final gy = origin.dy + y;
    if (!_inClip(x: gx, y: gy)) {
      return;
    }
    final resolvedStyle = _resolveStyle(style: style, x: gx, y: gy);
    buffer.setCell(
      cell: Cell(grapheme: grapheme, style: resolvedStyle),
      x: gx,
      y: gy,
    );
  }

  TextStyle _resolveStyle({
    required TextStyle style,
    required int x,
    required int y,
  }) {
    if (style.background != null) {
      return style;
    }
    final existingBg = buffer.cellAt(x: x, y: y).style.background;
    if (existingBg == null) {
      return style;
    }
    return style.copyWith(background: existingBg);
  }
}
