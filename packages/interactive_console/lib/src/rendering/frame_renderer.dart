import 'ansi.dart';
import 'canvas.dart';
import 'color.dart';
import 'text_style.dart';

/// Converts [CellBuffer] frames into minimal ANSI escape sequence strings.
class const FrameRenderer({
  /// The color depth to encode SGR sequences for.
  final ColorDepth colorDepth = ColorDepth.trueColor,

  /// Whether color codes should be suppressed (`NO_COLOR`).
  final bool noColor = false,
}) {
  /// Renders [next] to an ANSI string, diffing against [previous] unless [full]
  /// is `true` or dimensions changed.
  String render({
    bool full = false,
    required CellBuffer next,
    CellBuffer? previous,
  }) {
    final isFull =
        full ||
        previous == null ||
        previous.width != next.width ||
        previous.height != next.height;

    final buf = StringBuffer();
    if (isFull) {
      buf.write(ansiReset);
      if (full) {
        buf.write(ansiClearScreen);
      }
      for (var y = 0; y < next.height; y++) {
        buf.write(ansiMoveTo(column: 1, row: y + 1));
        _writeRun(buf, endX: next.width, next: next, row: y, startX: 0);
      }
      return buf.toString();
    }

    for (var y = 0; y < next.height; y++) {
      var x = 0;
      while (x < next.width) {
        if (next.cellAt(x: x, y: y) == previous.cellAt(x: x, y: y)) {
          x++;
          continue;
        }
        var startX = x;
        if (next.cellAt(x: startX, y: y).isContinuation && startX > 0) {
          startX--;
        }
        var endX = x + 1;
        while (endX < next.width &&
            next.cellAt(x: endX, y: y) != previous.cellAt(x: endX, y: y)) {
          endX++;
        }
        buf.write(ansiMoveTo(column: startX + 1, row: y + 1));
        _writeRun(buf, endX: endX, next: next, row: y, startX: startX);
        x = endX;
      }
    }

    return buf.toString();
  }

  void _writeRun(
    StringBuffer buf, {
    required int endX,
    required CellBuffer next,
    required int row,
    required int startX,
  }) {
    var activeStyle = TextStyle.empty;
    for (var x = startX; x < endX; x++) {
      final cell = next.cellAt(x: x, y: row);
      if (cell.isContinuation) {
        continue;
      }
      if (cell.style != activeStyle) {
        if (!activeStyle.isEmpty) {
          buf.write(ansiReset);
        }
        if (!cell.style.isEmpty) {
          buf.write(ansiSgr(cell.style, depth: colorDepth, noColor: noColor));
        }
        activeStyle = cell.style;
      }
      buf.write(cell.grapheme);
    }
    if (!activeStyle.isEmpty) {
      buf.write(ansiReset);
    }
  }
}
