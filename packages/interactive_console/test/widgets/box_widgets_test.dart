import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('Box widgets', () {
    testWidgets('Center and Padding position child correctly', (tester) async {
      await tester.pumpWidget(
        const Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 1, vertical: 1),
            child: Text('AB'),
          ),
        ),
        size: const Size(10, 5),
      );

      expect(tester.lines, [
        '          ',
        '          ',
        '    AB    ',
        '          ',
        '          ',
      ]);
    });

    testWidgets('ConstrainedBox limits child size', (tester) async {
      await tester.pumpWidget(
        const Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: 1, maxWidth: 4),
            child: Text('ABCDEFG'),
          ),
        ),
        size: const Size(10, 3),
      );

      expect(tester.lines[0].trimRight(), 'ABC…');
    });

    testWidgets(
      'ColoredBox and Container apply background, margin, and padding',
      (tester) async {
        await tester.pumpWidget(
          const Align(
            alignment: Alignment.topLeft,
            child: Container(
              color: Color.blue,
              height: 3,
              margin: EdgeInsets.only(left: 1, top: 1),
              padding: EdgeInsets.only(left: 1, top: 1),
              width: 5,
              child: Text('X'),
            ),
          ),
          size: const Size(8, 5),
        );

        expect(tester.cellAt(x: 0, y: 0).style.background, isNull);
        expect(tester.cellAt(x: 1, y: 1).style.background, Color.blue);
        expect(tester.cellAt(x: 2, y: 2).grapheme, 'X');
        expect(tester.cellAt(x: 2, y: 2).style.background, Color.blue);
      },
    );
  });
}
