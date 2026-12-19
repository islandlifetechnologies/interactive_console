import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('Text', () {
    testWidgets('renders foreground, background, bold/italic, and alignment', (
      tester,
    ) async {
      await tester.pumpWidget(
        const Text(
          'Hi',
          alignment: TextAlignment.center,
          background: Color.blue,
          foreground: Color.white,
          style: TextStyle(bold: true, italic: true),
        ),
        size: const Size(6, 1),
      );

      expect(tester.lines, ['  Hi  ']);
      expect(tester.cellAt(x: 0, y: 0).style.background, Color.blue);
      expect(tester.cellAt(x: 2, y: 0).style.foreground, Color.white);
      expect(tester.cellAt(x: 2, y: 0).style.bold, isTrue);
      expect(tester.cellAt(x: 2, y: 0).style.italic, isTrue);
    });

    testWidgets('wraps and truncates with maxWidth and maxHeight', (
      tester,
    ) async {
      await tester.pumpWidget(
        const Text('one two three four', maxHeight: 2, maxWidth: 8),
        size: const Size(20, 4),
      );

      expect(tester.lines[0].trimRight(), 'one two');
      expect(tester.lines[1].trimRight(), 'three…');
      expect(tester.findElements(find.text('one two')).length, 1);
    });
  });

  group('RichText', () {
    testWidgets('renders mixed-style spans', (tester) async {
      await tester.pumpWidget(
        const RichText(
          text: TextSpan(
            children: [
              TextSpan(
                style: TextStyle(bold: true, foreground: Color.green),
                text: 'OK',
              ),
              TextSpan(text: ' '),
              TextSpan(
                style: TextStyle(foreground: Color.red),
                text: 'ERR',
              ),
            ],
          ),
        ),
        size: const Size(10, 1),
      );

      expect(tester.lines, ['OK ERR    ']);
      expect(tester.cellAt(x: 0, y: 0).style.foreground, Color.green);
      expect(tester.cellAt(x: 0, y: 0).style.bold, isTrue);
      expect(tester.cellAt(x: 3, y: 0).style.foreground, Color.red);
    });
  });
}
