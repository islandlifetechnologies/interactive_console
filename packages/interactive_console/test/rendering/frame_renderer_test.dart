import 'package:characters/characters.dart';
import 'package:interactive_console/interactive_console.dart';
import 'package:test/test.dart';

/// Minimal ANSI interpreter for verifying FrameRenderer round-trips.
void _applyAnsiToBuffer(CellBuffer buffer, String output) {
  var cursorX = 0;
  var cursorY = 0;
  var currentStyle = TextStyle.empty;
  var i = 0;

  while (i < output.length) {
    if (output.codeUnitAt(i) == 0x1B &&
        i + 1 < output.length &&
        output[i + 1] == '[') {
      final end = output.indexOf(RegExp('[A-Za-z]'), i + 2);
      if (end != -1) {
        final cmd = output[end];
        final params = output.substring(i + 2, end);
        if (cmd == 'J' && params == '2') {
          buffer.clear();
        } else if (cmd == 'H') {
          if (params.isEmpty) {
            cursorX = 0;
            cursorY = 0;
          } else {
            final parts = params.split(';');
            cursorY = int.parse(parts[0]) - 1;
            cursorX = int.parse(parts[1]) - 1;
          }
        } else if (cmd == 'm') {
          currentStyle = _parseSgr(params, currentStyle);
        }
        i = end + 1;
        continue;
      }
    }
    // Read one grapheme cluster starting at i.
    final rest = output.substring(i);
    final g = rest.characters.first;
    final w = graphemeWidth(g);
    if (w == 2) {
      buffer.setCell(
        cell: Cell(grapheme: g, style: currentStyle),
        x: cursorX,
        y: cursorY,
      );
      buffer.setCell(
        cell: Cell.continuation(style: currentStyle),
        x: cursorX + 1,
        y: cursorY,
      );
      cursorX += 2;
    } else {
      buffer.setCell(
        cell: Cell(grapheme: g, style: currentStyle),
        x: cursorX,
        y: cursorY,
      );
      cursorX += 1;
    }
    i += g.length;
  }
}

TextStyle _parseSgr(String params, TextStyle current) {
  if (params.isEmpty || params == '0') {
    return TextStyle.empty;
  }
  final codes = params.split(';').map(int.parse).toList();
  var style = current;
  var i = 0;
  while (i < codes.length) {
    final c = codes[i];
    if (c == 0) {
      style = TextStyle.empty;
    } else if (c == 1) {
      style = style.copyWith(bold: true);
    } else if (c >= 30 && c <= 37) {
      style = style.copyWith(foreground: Color.ansi16(c - 30));
    } else if (c >= 90 && c <= 97) {
      style = style.copyWith(foreground: Color.ansi16(c - 90 + 8));
    } else if (c >= 40 && c <= 47) {
      style = style.copyWith(background: Color.ansi16(c - 40));
    } else if (c >= 100 && c <= 107) {
      style = style.copyWith(background: Color.ansi16(c - 100 + 8));
    } else if ((c == 38 || c == 48) &&
        i + 2 < codes.length &&
        codes[i + 1] == 5) {
      final color = Color.ansi256(codes[i + 2]);
      style = c == 38
          ? style.copyWith(foreground: color)
          : style.copyWith(background: color);
      i += 2;
    }
    i++;
  }
  return style;
}

void main() {
  group('FrameRenderer', () {
    test('returns empty string when frames are identical', () {
      const renderer = FrameRenderer();
      final a = CellBuffer(height: 3, width: 10);
      Canvas.fromBuffer(a).drawText(offset: Offset.zero, text: 'hello');
      final b = a.clone();
      expect(renderer.render(next: b, previous: a), '');
    });

    test('round-trips full render and incremental diff', () {
      const renderer = FrameRenderer();
      final screen = CellBuffer(height: 4, width: 12);

      final frame1 = CellBuffer(height: 4, width: 12);
      final c1 = Canvas.fromBuffer(frame1);
      c1.drawText(
        offset: const Offset(1, 0),
        style: const TextStyle(bold: true, foreground: Color.green),
        text: 'OK',
      );
      c1.drawText(offset: const Offset(0, 1), text: '日本');

      final fullOut = renderer.render(full: true, next: frame1);
      _applyAnsiToBuffer(screen, fullOut);
      expect(screen.toPlainLines(), frame1.toPlainLines());
      expect(screen.cellAt(x: 1, y: 0), frame1.cellAt(x: 1, y: 0));
      expect(screen.cellAt(x: 0, y: 1), frame1.cellAt(x: 0, y: 1));
      expect(screen.cellAt(x: 1, y: 1).isContinuation, isTrue);

      final frame2 = frame1.clone();
      Canvas.fromBuffer(frame2).drawText(
        offset: const Offset(1, 0),
        style: const TextStyle(foreground: Color.red),
        text: 'ERR',
      );

      final diffOut = renderer.render(next: frame2, previous: frame1);
      expect(diffOut.length, lessThan(fullOut.length));
      _applyAnsiToBuffer(screen, diffOut);
      expect(screen.toPlainLines(), frame2.toPlainLines());
      expect(screen.cellAt(x: 1, y: 0), frame2.cellAt(x: 1, y: 0));
      expect(screen.cellAt(x: 3, y: 0), frame2.cellAt(x: 3, y: 0));
    });
  });
}
