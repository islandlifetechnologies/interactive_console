import 'package:interactive_console/interactive_console.dart';
import 'package:test/test.dart';

void main() {
  group('CellBuffer & Canvas', () {
    test('draws text, respects clipping and translation', () {
      final buffer = CellBuffer(height: 3, width: 10);
      final canvas = Canvas.fromBuffer(buffer);
      final sub = canvas.translated(
        const Offset(2, 1),
        bounds: const Rect.fromLTWH(height: 1, left: 2, top: 1, width: 5),
      );
      sub.drawText(
        offset: Offset.zero,
        style: const TextStyle(bold: true),
        text: 'hello world',
      );
      expect(buffer.toPlainLines(), ['          ', '  hello   ', '          ']);
      expect(buffer.cellAt(x: 2, y: 1).style.bold, isTrue);
    });

    test(
      'handles wide graphemes with continuation cells and clean overwrite',
      () {
        final buffer = CellBuffer(height: 1, width: 6);
        final canvas = Canvas.fromBuffer(buffer);
        canvas.drawText(offset: Offset.zero, text: '日本');
        expect(buffer.cellAt(x: 0, y: 0).grapheme, '日');
        expect(buffer.cellAt(x: 1, y: 0).isContinuation, isTrue);
        expect(buffer.toPlainLines(), ['日本  ']);

        // Overwriting the continuation cell clears the leading half.
        canvas.drawText(offset: const Offset(1, 0), text: 'A');
        expect(buffer.cellAt(x: 0, y: 0).grapheme, ' ');
        expect(buffer.cellAt(x: 1, y: 0).grapheme, 'A');
        expect(buffer.toPlainLines(), [' A本  ']);
      },
    );

    test('fill and drawBox paint rectangles and borders', () {
      final buffer = CellBuffer(height: 4, width: 6);
      final canvas = Canvas.fromBuffer(buffer);
      canvas.fill(
        rect: const Rect.fromLTWH(height: 4, left: 0, top: 0, width: 6),
        style: const TextStyle(background: Color.blue),
      );
      canvas.drawBox(
        borderStyle: BorderStyle.rounded,
        rect: const Rect.fromLTWH(height: 3, left: 1, top: 0, width: 4),
      );
      expect(buffer.toPlainLines(), [' ╭──╮ ', ' │  │ ', ' ╰──╯ ', '      ']);
    });
  });
}
