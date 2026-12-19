import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('Flex / Row / Column', () {
    testWidgets('Row lays out horizontally with Spacer and spacing', (
      tester,
    ) async {
      await tester.pumpWidget(
        const Row(
          spacing: 1,
          children: [Text('Left'), Spacer(), Text('Right')],
        ),
        size: const Size(20, 1),
      );

      expect(tester.lines, ['Left           Right']);
    });

    testWidgets('Column lays out vertically with Expanded', (tester) async {
      await tester.pumpWidget(
        const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Header'),
            Expanded(child: ColoredBox(color: Color.blue)),
            Text('Footer'),
          ],
        ),
        size: const Size(10, 4),
      );

      expect(tester.lines[0].trimRight(), 'Header');
      expect(tester.cellAt(x: 0, y: 1).style.background, Color.blue);
      expect(tester.cellAt(x: 0, y: 2).style.background, Color.blue);
      expect(tester.lines[3].trimRight(), 'Footer');
    });

    testWidgets('Row distributes flex proportionally', (tester) async {
      await tester.pumpWidget(
        const Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 1, child: ColoredBox(color: Color.red)),
            Expanded(flex: 2, child: ColoredBox(color: Color.green)),
          ],
        ),
        size: const Size(9, 1),
      );

      expect(tester.cellAt(x: 2, y: 0).style.background, Color.red);
      expect(tester.cellAt(x: 3, y: 0).style.background, Color.green);
      expect(tester.cellAt(x: 8, y: 0).style.background, Color.green);
    });
  });
}
