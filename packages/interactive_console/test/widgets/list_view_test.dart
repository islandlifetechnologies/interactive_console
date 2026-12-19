import 'package:interactive_console/interactive_console.dart';
import 'package:interactive_console_test/interactive_console_test.dart';
import 'package:test/test.dart';

void main() {
  group('ListView', () {
    testWidgets('lazily builds only visible items in ListView.builder', (
      tester,
    ) async {
      final builtIndices = <int>[];

      await tester.pumpWidget(
        ListView.builder(
          itemCount: 100,
          itemBuilder: (_, index) {
            builtIndices.add(index);
            return Text('Item $index');
          },
        ),
        size: const Size(15, 3),
      );

      expect(builtIndices.toSet(), {0, 1, 2});
      expect(tester.lines[0], 'Item 0        ▐');
      expect(tester.cellAt(x: 14, y: 0).grapheme, '▐');
    });

    testWidgets(
      'selectable mode tracks cursor, j/k, scroll-follow, and activate',
      (tester) async {
        var activated = -1;

        await tester.pumpWidget(
          ListView.builder(
            itemCount: 6,
            onActivateItem: (i) => activated = i,
            selectable: true,
            itemBuilder: (_, index) => Text('Pkg $index'),
          ),
          size: const Size(12, 3),
        );

        // Initial cursor at 0 with selection highlight.
        expect(
          tester.cellAt(x: 0, y: 0).style.background,
          ConsoleThemeData.dark.selection.background,
        );

        // Move down with 'j' past viewport height (3) -> scrolls down.
        await tester.sendKey(LogicalKey.character, character: 'j');
        await tester.sendKey(LogicalKey.character, character: 'j');
        await tester.sendKey(LogicalKey.character, character: 'j');

        expect(tester.lines[0].substring(0, 5), 'Pkg 1');
        expect(tester.lines[2].substring(0, 5), 'Pkg 3');

        await tester.sendKey(LogicalKey.enter);
        expect(activated, 3);
      },
    );
  });
}
