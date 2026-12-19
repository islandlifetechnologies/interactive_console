import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('Divider, Border & Stack', () {
    testWidgets('Divider and VerticalDivider draw lines', (tester) async {
      await tester.pumpWidget(
        const Column(
          children: [
            Divider(),
            Expanded(child: Row(children: [VerticalDivider(), Text('Hi')])),
          ],
        ),
        size: const Size(6, 3),
      );

      expect(tester.lines, ['──────', '│Hi   ', '│     ']);
    });

    testWidgets('Border draws box with title and padding', (tester) async {
      await tester.pumpWidget(
        const Center(
          child: Border(
            borderStyle: BorderStyle.rounded,
            padding: EdgeInsets.symmetric(horizontal: 1),
            title: 'Box',
            child: Text('Hi'),
          ),
        ),
        size: const Size(13, 5),
      );

      expect(tester.lines, [
        '             ',
        '  ╭─ Box ─╮  ',
        '  │ Hi    │  ',
        '  ╰───────╯  ',
        '             ',
      ]);
    });

    testWidgets('Stack overlays Positioned and aligned children', (
      tester,
    ) async {
      await tester.pumpWidget(
        const Stack(
          children: [
            ColoredBox(color: Color.blue, child: SizedBox.expand()),
            Positioned(bottom: 0, right: 1, child: Text('OK')),
            Center(child: Text('Mid')),
          ],
        ),
        size: const Size(9, 3),
      );

      expect(tester.lines, ['         ', '   Mid   ', '      OK ']);
      expect(tester.cellAt(x: 0, y: 0).style.background, Color.blue);
    });
  });
}
