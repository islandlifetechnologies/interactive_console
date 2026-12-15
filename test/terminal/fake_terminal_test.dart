import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console/testing.dart';
import 'package:test/test.dart';

void main() {
  group('FakeTerminal', () {
    test('tracks raw mode, alt screen, cursor visibility, and ANSI output', () {
      final term = FakeTerminal(size: const Size(20, 4));
      expect(term.size, const Size(20, 4));
      expect(term.isRawMode, isFalse);

      term.enterRawMode();
      expect(term.isRawMode, isTrue);

      term.write('$ansiEnterAltScreen$ansiHideCursor');
      expect(term.inAltScreen, isTrue);
      expect(term.cursorVisible, isFalse);

      final buf = CellBuffer(height: 4, width: 20);
      Canvas.fromBuffer(buf).drawText(
        offset: const Offset(2, 1),
        style: const TextStyle(
          bold: true,
          foreground: Color.rgb(blue: 10, green: 20, red: 30),
        ),
        text: 'Hi',
      );
      term.write(const FrameRenderer().render(full: true, next: buf));
      expect(term.lines[1].trimRight(), '  Hi');
      expect(term.cellAt(x: 2, y: 1).style.bold, isTrue);
      expect(
        term.cellAt(x: 2, y: 1).style.foreground,
        const Color.rgb(blue: 10, green: 20, red: 30),
      );

      // Idempotent restore
      term.restore();
      term.restore();
      expect(term.isRawMode, isFalse);
      expect(term.inAltScreen, isFalse);
      expect(term.cursorVisible, isTrue);
      term.dispose();
      expect(term.isDisposed, isTrue);
    });

    test('scripts input and resize events', () async {
      final term = FakeTerminal(size: const Size(10, 5));
      final inputs = <List<int>>[];
      final sizes = <Size>[];
      final sub1 = term.input.listen(inputs.add);
      final sub2 = term.onResize.listen(sizes.add);

      term.sendString('abc');
      term.resize(const Size(30, 10));
      await Future<void>.delayed(Duration.zero);

      expect(inputs, [
        [97, 98, 99],
      ]);
      expect(sizes, [const Size(30, 10)]);
      expect(term.size, const Size(30, 10));

      await sub1.cancel();
      await sub2.cancel();
      term.dispose();
    });
  });
}
